#Requires -Version 7.0
# End-to-end test in a logged-in desktop session with cached Blood dependencies
# and, on Windows, the cached WebView2 SDK. Only this private fixture is edited.
param([string]$WorkingDirectory = [IO.Path]::GetTempPath())
$ErrorActionPreference = 'Stop'
if (!$IsWindows -and !$IsMacOS -and !$IsLinux) { throw 'This test needs a desktop WebView.' }
$root = (Get-Item -LiteralPath $WorkingDirectory).FullName
$work = Join-Path $root "dracula-web-dev-$([guid]::NewGuid().ToString('N'))"
$project = "$work/Live bridge"
$cli = Join-Path $PSScriptRoot '../dracula.ps1'
$assets = "$project/app/dracula_assets.blood"
$main = "$project/app/main.blood"
$html = "$project/web/index.html"
$css = "$project/web/style.css"
$js = "$project/web/counter.js"
$binary = "$project/dist/Live bridge-web-dev"
$profile = "$binary.profile.json"
if ($IsWindows) { $binary += '.exe' }

# Read both pipes so compiler output cannot stall the process. Only the fixed
# native receipts count as successful updates. A late restart fails the test.
function Wait-DevEvent([string]$Expected, [int]$TimeoutMs = 15000) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($clock.ElapsedMilliseconds -lt $TimeoutMs) {
        if ($watcher.HasExited) { throw "CLI exited before $Expected with code $($watcher.ExitCode)." }
        $index = [Threading.Tasks.Task]::WaitAny($pending, 100)
        if ($index -lt 0) { continue }
        $line = $pending[$index].GetAwaiter().GetResult()
        if ($null -eq $line) { throw "CLI closed a pipe before $Expected." }
        $pending[$index] = $pipes[$index].ReadLineAsync()
        $line = $line.Trim()
        if (!$line) { continue }
        $messages.Enqueue($line)
        if ($messages.Count -gt 14) { $null = $messages.Dequeue() }
        $kind = switch -Regex ($line) {
            '^Started .+ \(pid ([0-9]+)\)\.$' { $run.processId = [int]$Matches[1]; 'started'; break }
            '^WebUI ready\.$' { 'ready'; break }
            '^WebUI updated\.$' { 'updated'; break }
            '^WebUI update failed\.' { 'failed'; break }
            '^Build failed\.' { 'build-error'; break }
        }
        if (!$kind) { continue }
        if ($kind -ne $Expected) { throw "Expected $Expected but received $line" }
        return
    }
    if ($Expected -ne 'quiet') { throw "Timed out waiting for $Expected." }
}

function Wait-DevStart {
    Wait-DevEvent started 180000
    Wait-DevEvent ready 45000
    # The probe sends a second receipt only after the native counter round trip.
    Wait-DevEvent updated
    Wait-DevEvent quiet 600
    Write-Host "Verified startup in process $($run.processId)."
}

function Assert-DevEdit([string]$Label, [string]$Path, [string]$Text, [string]$Expected = 'updated', [switch]$Generate) {
    $before = (Get-FileHash -LiteralPath $assets).Hash
    $timer = [Diagnostics.Stopwatch]::StartNew()
    [IO.File]::WriteAllText($Path, $Text)
    # A second CLI can regenerate the source during the debounce window.
    if ($Generate) { & $cli assets --project $project }
    Wait-DevEvent $Expected
    if ($Expected -eq 'updated') { Wait-DevEvent updated }
    $elapsed = $timer.ElapsedMilliseconds
    Wait-DevEvent quiet 600
    if ($preview.HasExited) { throw 'The original preview process exited.' }
    foreach ($file in $baseline) {
        if ((Get-FileHash -LiteralPath $file.Path).Hash -cne $file.Hash) { throw "$Label changed $($file.Path)." }
    }
    $changed = (Get-FileHash -LiteralPath $assets).Hash -cne $before
    if ($changed -eq ($Expected -eq 'build-error')) { throw "Unexpected generated asset change during $Label." }
    Write-Host "$Label produced $Expected in $elapsed ms without a native build."
}

$messages = [Collections.Generic.Queue[string]]::new()
$run = @{}
$watcher = $null
$preview = $null
$null = New-Item -ItemType Directory -Path $work
try {
    & $cli new $project --template bridge --offline
    $markup = [IO.File]::ReadAllText($html) + @'
<input id="draft" value="original" data-proof="before">
<input id="flag" type="checkbox">
<select id="choice"><option>A</option><option>B</option></select>
<div data-key="list" style="height:32px;overflow:auto"><div style="height:500px"></div></div>
'@
    $sheet = [IO.File]::ReadAllText($css)
    # Each successful injection triggers one automatic host receipt. Issue a
    # second receipt only after assertions inside the live WebView have passed.
    # The page stores identities across remounts, never across native restarts.
    $script = [IO.File]::ReadAllText($js) + [Environment]::NewLine + @'
const revision = 'first'
const field = root.querySelector('#draft')
const flag = root.querySelector('#flag')
const choice = root.querySelector('#choice')
const list = root.querySelector('[data-key="list"]')
const proof = window.__proof
const insist = ok => { if (!ok) throw new Error('WebUI state mismatch') }
const checkState = () => {
  insist(field.value === 'draft 文件' && field.selectionStart === 1 && field.selectionEnd === 4)
  insist(document.activeElement === field && flag.checked && choice.value === 'B')
  insist(Math.abs(list.scrollTop - 61) < 1 && root.isConnected && !signal.aborted)
}
const fail = () => window.dracula.call('dracula.dev.failed', {})
const pass = () => window.dracula.call('dracula.dev.applied', {})
function checkCounter(done) {
  dracula.call('counter.add', {delta:0}).then(({count}) => {
    insist(count === 1)
    checkState()
    done()
    return pass()
  }).catch(fail)
}
if (!proof) {
  const mixed = revision === 'mixed'
  insist(mixed || revision === 'first')
  if (mixed) insist(getComputedStyle(root).getPropertyValue('--fixture').trim() === 'mixed')
  dracula.call('counter.add', {delta:1}).then(({count}) => {
    insist(count === 1)
    field.value = 'draft 文件'
    field.focus({preventScroll:true})
    field.setSelectionRange(1,4)
    flag.checked = true
    choice.value = 'B'
    list.scrollTop = 61
    checkState()
    const state = window.__proof = {root, signal, phase:1}
    const observer = new MutationObserver(() => {
      observer.disconnect()
      checkCounter(() => {
        insist(state.phase === 1 && document.getElementById('dracula-root') === root)
        insist(document.getElementById('draft') === field)
        insist(getComputedStyle(root).getPropertyValue('--fixture').trim() === 'fresh')
        state.phase = 2
      })
    })
    observer.observe(document.getElementById('dracula-style'), {childList:true, subtree:true, characterData:true})
    return pass()
  }).catch(fail)
} else {
  checkState()
  insist(proof.phase >= 2 && proof.phase <= 4 && field.dataset.proof === 'after')
  insist(revision === ['first', 'second', 'repair'][proof.phase - 2])
  insist(root !== proof.root && !proof.signal.aborted)
  checkCounter(() => {
    insist(proof.signal.aborted && !proof.root.isConnected)
    proof.phase++
    proof.signal = signal
    proof.root = root
  })
}
'@
    [IO.File]::WriteAllText($html, $markup)
    [IO.File]::WriteAllText($js, $script)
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
    Wait-DevStart
    if ((Test-Path -LiteralPath "$project/dist/Live bridge") -or
        (Test-Path -LiteralPath "$project/dist/Live bridge.exe")) { throw 'Preview wrote to the release path.' }
    $preview = [Diagnostics.Process]::GetProcessById($run.processId)
    $baseline = Get-FileHash -LiteralPath $binary,$profile

    Assert-DevEdit 'CSS and DOM identity' $css ($sheet + '#dracula-root{--fixture:fresh}')
    Assert-DevEdit 'Keyed HTML and focus' $html ($markup.Replace('data-proof="before"','data-proof="after"')) -Generate
    Assert-DevEdit 'JavaScript and native state' $js ($script.Replace("revision = 'first'","revision = 'second'"))
    Assert-DevEdit 'Malformed JavaScript' $js 'const broken = ;' failed
    # This saved script needs multiple 32 KiB native reads. Its Unicode must
    # survive arbitrary pipe boundaries and arrive as one complete snapshot.
    $repair = $script.Replace("revision = 'first'","revision = 'repair'") + "`n/*" + ('資料📦' * 18000) + '*/'
    Assert-DevEdit 'Large JavaScript recovery' $js $repair
    Assert-DevEdit 'Invalid stylesheet' $css ($sheet + '</style>') build-error

    # A native edit and web edits in the same save burst require one restart.
    $source = [IO.File]::ReadAllText($main).Replace('+1 from Blood', 'Increment from Blood')
    [IO.File]::WriteAllText($main, $source)
    [IO.File]::WriteAllText($css, $sheet + '#dracula-root{--fixture:mixed}')
    [IO.File]::WriteAllText($js, $script.Replace("revision = 'first'","revision = 'mixed'"))
    Wait-DevStart
    if (!$preview.HasExited -or $run.processId -eq $preview.Id) { throw 'Mixed edits did not restart the preview.' }
    foreach ($file in $baseline) {
        if ((Get-FileHash -LiteralPath $file.Path).Hash -ceq $file.Hash) { throw "Stale output $($file.Path)." }
    }
    & $cli assets --project $project --check
    Write-Host 'Live WebUI updates, state preservation, error recovery and mixed rebuild passed.'
} catch {
    [Console]::Error.WriteLine(($messages -join [Environment]::NewLine))
    throw
} finally {
    if ($preview) { $preview.Dispose() }
    if ($watcher) {
        try {
            if (!$watcher.HasExited) {
                $watcher.Kill($true)
                if (!$watcher.WaitForExit(5000)) { throw 'Dev watcher did not exit.' }
            }
        } finally { $watcher.Dispose() }
    }
    $dir = Get-Item -LiteralPath $work -ErrorAction SilentlyContinue
    if ($dir -and !$dir.LinkType -and $dir.Parent.FullName -eq $root.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $dir.Name -cmatch '^dracula-web-dev-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
