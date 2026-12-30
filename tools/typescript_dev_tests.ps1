#Requires -Version 7.0
# Real dev pipe and WebView. Requires dracula frontend setup, a warm SDK and
# an interactive desktop session. All edits are confined to a fresh app.
param([string]$WorkingDirectory = [IO.Path]::GetTempPath())
$ErrorActionPreference = 'Stop'
if (!$IsWindows -and !$IsMacOS -and !$IsLinux) { throw 'This test requires a desktop WebView.' }
$cli = Join-Path $PSScriptRoot '../dracula.ps1'
$base = (Get-Item -LiteralPath $WorkingDirectory -Force).FullName
$leaf = 'dracula-ts-dev-' + [guid]::NewGuid().ToString('N')
$work = (New-Item -ItemType Directory -Path (Join-Path $base $leaf)).FullName
$project = "$work/Live TS"
$web = "$project/web"
$asset = "$project/app/dracula_assets.blood"
$native = "$project/dist/Live TS-web-dev"
$profile = "$native.profile.json"
if ($IsWindows) { $native += '.exe' }
$messages = [Collections.Generic.Queue[string]]::new()
$session = @{}

# Every successful edit must receive two messages. The runtime sends the
# first after applying the update. The probe sends the second only after
# checking the controls, listener count and native model inside the WebView.
function Wait-TypeScriptEvent([string]$Expected, [int]$TimeoutMs = 20000) {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    while ($timer.ElapsedMilliseconds -lt $TimeoutMs) {
        if ($watcher.HasExited) { throw "CLI exited before $Expected (exit $($watcher.ExitCode))." }
        $index = [Threading.Tasks.Task]::WaitAny($pending, 100)
        if ($index -lt 0) { continue }
        $line = $pending[$index].GetAwaiter().GetResult()
        if ($null -eq $line) { throw "CLI closed a pipe before $Expected." }
        $pending[$index] = $pipes[$index].ReadLineAsync()
        $line = $line.Trim()
        if (!$line) { continue }
        $messages.Enqueue($line)
        if ($messages.Count -gt 20) { $null = $messages.Dequeue() }
        $event = switch -Regex ($line) {
            '^Started .+ \(pid ([0-9]+)\)\.$' { $session.pid = [int]$Matches[1]; 'started'; break }
            '^WebUI ready\.$' { 'ready'; break }
            '^WebUI updated\.$' { 'updated'; break }
            '^WebUI update failed\.' { 'failed'; break }
            '^Build failed\.' { 'rejected'; break }
        }
        if (!$event) { continue }
        if ($event -ne $Expected) { throw "Expected $Expected but received $line" }
        return
    }
    if ($Expected -ne 'quiet') { throw "Timed out waiting for $Expected." }
}

function Assert-TypeScriptEdit([string]$Name, [string]$Path, [string]$Text, [string]$Expected = 'updated') {
    $before = (Get-FileHash -LiteralPath $asset).Hash
    $timer = [Diagnostics.Stopwatch]::StartNew()
    [IO.File]::WriteAllText($Path, $Text)
    Wait-TypeScriptEvent $Expected
    if ($Expected -eq 'updated') { Wait-TypeScriptEvent updated }
    $elapsed = $timer.ElapsedMilliseconds
    Wait-TypeScriptEvent quiet 500
    if ($preview.HasExited) { throw 'The original dev process exited.' }
    foreach ($file in $baseline) {
        if ((Get-FileHash -LiteralPath $file.Path).Hash -cne $file.Hash) { throw "$Name changed $($file.Path)." }
    }
    $changed = (Get-FileHash -LiteralPath $asset).Hash -cne $before
    if ($changed -eq ($Expected -eq 'rejected')) { throw "Unexpected generated asset change during $Name." }
    Write-Host "$Name produced $Expected in $elapsed ms in process $($preview.Id), with no native build."
}

$watcher = $null
$preview = $null
try {
    & $cli new $project --template typescript --offline
    [IO.File]::AppendAllText("$web/index.html", '<input id="draft" aria-label="Draft">')
    $manifest = "$project/dracula.web.json"
    $config = Get-Content -Raw -LiteralPath $manifest | ConvertFrom-Json -AsHashtable
    $config.entry = 'web/probe.ts'
    $config | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $manifest -Encoding utf8NoBOM
    $null = New-Item -ItemType Directory -Path "$web/check"
    $css = "$web/check/theme.css"
    $dependency = "$web/check/version.ts"
    [IO.File]::WriteAllText($css, '#dracula-root { --fixture: original }')
    [IO.File]::WriteAllText($dependency, "export const revision: string = 'first'")
    @'
import { mount as counter } from './main'
import { call, on } from './dracula'
import { revision } from './check/version'
import './check/theme.css'

interface Proof {
  root: HTMLElement
  signal: AbortSignal
  releases: number
  events: number[]
  phase: number
}

const host = window as typeof window & {
  dracula: { call(name: string, input: object): Promise<unknown> }
  liveProof?: Proof
}
function insist(ok: boolean) { if (!ok) throw new Error('TypeScript dev assertion failed') }
const pass = () => host.dracula.call('dracula.dev.applied', {})
const fail = () => host.dracula.call('dracula.dev.failed', {})

export function mount(root: HTMLElement, signal: AbortSignal) {
  const previous = host.liveProof
  const state: Proof = previous ?? {root, signal, releases:0, events:[], phase:0}
  const field = root.querySelector<HTMLInputElement>('#draft')!
  const output = root.querySelector('output')!
  const css = () => getComputedStyle(root).getPropertyValue('--fixture').trim()
  function checkDraft() {
    insist(document.activeElement === field && field.value === 'draft 文件')
    insist(field.selectionStart === 1 && field.selectionEnd === 4)
    insist(root.isConnected && !signal.aborted && css() === 'changed')
  }

  // Intentionally never call off(). The generated client must scope this
  // listener to the current mount even if that mount itself throws.
  on('counter.changed', ({count}) => { state.events.push(count) })
  if (revision === 'throw') throw new Error('Expected failed mount')
  const release = counter(root, signal)

  async function verify() {
    const phase = state.phase
    const count = phase === 0 ? 0 : phase - 1
    insist((await call('counter.add', {delta:0})).count === count)
    if (previous) {
      insist(phase === 2 || phase === 3)
      insist(revision === (phase === 2 ? 'second' : 'repair'))
      insist(previous.signal.aborted && !previous.root.isConnected && previous.root !== root)
      insist(previous.releases === count)
      checkDraft()
    } else {
      insist(revision === 'first' && css() === 'original')
      field.value = 'draft 文件'
      field.focus({preventScroll:true})
      field.setSelectionRange(1,4)
    }

    root.querySelector<HTMLButtonElement>('#add')!.click()
    for (let i = 0; i < 250 && state.events.length <= count; ++i) {
      await new Promise(resolve => setTimeout(resolve, 20))
    }
    insist((await call('counter.add', {delta:0})).count === count + 1)
    insist(state.events.length === count + 1 && state.events[count] === count + 1)
    insist(output.textContent?.trim().replace(/\s+/g, ' ') === 'Web · ' + (count + 1))
    state.phase++
    state.root = root
    state.signal = signal
    host.liveProof = state
    if (!previous) {
      const observer = new MutationObserver(() => {
        observer.disconnect()
        void call('counter.add', {delta:0}).then(({count}) => {
          checkDraft()
          insist(state.phase === 1 && state.releases === 0 && count === 1)
          insist(document.getElementById('draft') === field && document.getElementById('dracula-root') === root)
          state.phase++
          return pass()
        }).catch(fail)
      })
      observer.observe(document.getElementById('dracula-style')!, {childList:true, subtree:true, characterData:true})
    }
    await pass()
  }
  void verify().catch(fail)
  return () => { state.releases++; release() }
}
'@ | Set-Content -LiteralPath "$web/probe.ts" -Encoding utf8NoBOM

    $shell = if ($IsWindows) { "$PSHOME/pwsh.exe" } else { "$PSHOME/pwsh" }
    $start = [Diagnostics.ProcessStartInfo]::new($shell)
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.WorkingDirectory = $work
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($arg in '-NoLogo','-NoProfile','-NonInteractive','-File',$cli,'dev','--profile','--offline','--project',$project) {
        $start.ArgumentList.Add($arg)
    }
    $watcher = [Diagnostics.Process]::Start($start)
    $pipes = @($watcher.StandardOutput, $watcher.StandardError)
    [Threading.Tasks.Task[]]$pending = @($pipes[0].ReadLineAsync(), $pipes[1].ReadLineAsync())
    Wait-TypeScriptEvent started 240000
    Wait-TypeScriptEvent ready 45000
    Wait-TypeScriptEvent updated
    Wait-TypeScriptEvent quiet 500
    $preview = [Diagnostics.Process]::GetProcessById($session.pid)
    $baseline = Get-FileHash -LiteralPath $native,$profile
    Assert-TypeScriptEdit 'Imported CSS and DOM identity' $css '#dracula-root { --fixture: changed }'
    Assert-TypeScriptEdit 'Imported TypeScript and scoped events' $dependency "export const revision: string = 'second'"
    Assert-TypeScriptEdit 'Invalid TypeScript' $dependency 'export const revision: string = ;' rejected
    Assert-TypeScriptEdit 'Missing import' $dependency "export { revision } from './missing'" rejected
    Assert-TypeScriptEdit 'Failed mount' $dependency "export const revision: string = 'throw'" failed
    Assert-TypeScriptEdit 'Recovery with retained focus and no leaked listeners' $dependency "export const revision: string = 'repair'"
    & $cli assets --project $project --check
} catch {
    [Console]::Error.WriteLine(($messages -join [Environment]::NewLine))
    throw
} finally {
    if ($preview) { $preview.Dispose() }
    if ($watcher) {
        try {
            if (!$watcher.HasExited) {
                $watcher.Kill($true)
                if (!$watcher.WaitForExit(5000)) { throw 'TypeScript dev watcher did not exit.' }
            }
        } finally { $watcher.Dispose() }
    }
    $dir = Get-Item -LiteralPath $work -Force
    if (!$dir.LinkType -and $dir.Name -ceq $leaf -and $dir.Parent.FullName -ceq $base.TrimEnd([IO.Path]::DirectorySeparatorChar)) {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
