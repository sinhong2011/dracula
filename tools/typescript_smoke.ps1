#Requires -Version 7.0
# Run after dracula frontend setup, with a warm Blood/desktop SDK cache.
# Only the temporary project enables the counter's verification endpoint.
param(
    [string]$TypeScript,
    [ValidateRange(10,300)][int]$TimeoutSeconds = 75
)
$ErrorActionPreference = 'Stop'
if (!$IsWindows -and !$IsMacOS -and !$IsLinux) { throw 'This test requires a desktop WebView.' }
$cli = Join-Path $PSScriptRoot '../dracula.ps1'
$base = [IO.Directory]::CreateDirectory([IO.Path]::GetTempPath()).FullName
$leaf = "dracula-ts-$([guid]::NewGuid().ToString('N'))"
$work = (New-Item -ItemType Directory -Path "$base/$leaf").FullName
$name = 'Typed desk'
$project = "$work/$name"
$web = "$project/web"
$unpacked = "$work/unpacked"
try {
    & $cli new $project --template typescript --offline
    & $cli bindings --project $project --check
    & "$project/dracula.ps1" assets --check
    if ($TypeScript) {
        & node (Get-Item -LiteralPath $TypeScript).FullName --project "$web/tsconfig.json" --noEmit --strict
        if ($LASTEXITCODE) { throw 'TypeScript rejected the generated template.' }
    }

    # Wrap the actual template. Drive both controls, import the generated
    # client directly and wait for effects in the packaged WebView.
    $null = New-Item -ItemType Directory -Path "$web/check"
    $manifest = "$project/dracula.web.json"
    $config = Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json -AsHashtable
    $config.entry = 'web/check/probe.ts'
    $config | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $manifest -Encoding utf8NoBOM
    @'
import { mount as counter } from '../main'
import { call, on, stream } from '../dracula'
import { checkLabel } from './caption'

const host = window as typeof window & {
  dracula: { call(name: string, data: object): Promise<unknown> }
  __draculaLive?: unknown
}
let stage = 20
function check(ok: boolean) { if (!ok) throw new Error('Verification failed') }
async function waitFor(test: () => boolean) {
  for (let i = 0; i < 500; ++i) {
    if (test()) return
    await new Promise(resolve => setTimeout(resolve, 20))
  }
  throw new Error('Counter did not update')
}

async function verify(root: HTMLElement) {
  const add = root.querySelector<HTMLButtonElement>('#add')!
  const auto = root.querySelector<HTMLButtonElement>('#run')!
  const output = root.querySelector('output')!
  const displayed = (n: number) => output.textContent?.trim().replace(/\s+/g, ' ') === 'Web · ' + n
  const idle = () => auto.textContent?.trim() === 'Auto +5'
  check(root.isConnected && host.__draculaLive === undefined && checkLabel === '離線')
  stage = 21
  check(getComputedStyle(root).getPropertyValue('--packaged-check').trim() === 'ready')
  stage = 26
  const style = getComputedStyle(add, '::before')
  const mask = style.maskImage || style.getPropertyValue('-webkit-mask-image')
  // CSSOM escapes embedded quotes in the SVG when serializing url(...).
  const source = mask.slice(4, -1).replace(/^["']|["']$/g, '').replace(/\\(["'\\])/g, '$1')
  check(mask.startsWith('url(') && source.startsWith('data:image/svg+xml'))
  stage = 27
  const image = new Image()
  image.src = source
  await image.decode()
  stage = 22
  const counts: number[] = []
  const off = on('counter.changed', value => counts.push(value.count))
  await waitFor(() => displayed(0) && idle() && !add.disabled)
  add.click()
  await waitFor(() => displayed(1) && counts.includes(1))
  check((await call('counter.add', {delta: 0})).count === 1)
  stage = 23
  const steps = stream('counter.run', {steps: 2, delay_ms: 0})
  const seen: number[] = []
  for await (const item of steps) seen.push(item.count)
  check(seen.join(',') === '2,3' && (await steps.result).count === 3)
  await waitFor(() => displayed(3))
  stage = 24
  auto.click()
  check(auto.textContent?.trim() === 'Stop')
  auto.click()
  await waitFor(idle)
  check((await call('counter.add', {delta: 0})).count === 3)
  stage = 25
  auto.click()
  await waitFor(() => idle() && displayed(8) && counts.includes(8))
  off()
  check((await call('counter.add', {delta: 0})).count === 8)
  await host.dracula.call('verify.done', {count: 8})
}

export function mount(root: HTMLElement, signal: AbortSignal) {
  const release = counter(root, signal)
  void verify(root).catch(() => host.dracula.call('verify.done', {count: -stage}))
  return release
}
'@ | Set-Content -LiteralPath "$web/check/probe.ts" -Encoding utf8NoBOM
    [IO.File]::WriteAllText("$web/check/caption.ts", "export const checkLabel: string = '離線'")
    & $cli assets --project $project

    # An unsynced import must be included by package. Map a failed stage to
    # a distinct exit code so a missing SVG is distinguishable from a bad call.
    [IO.File]::AppendAllText("$web/style.css", ' #dracula-root { --packaged-check: ready }')
    $main = "$project/app/main.blood"
    $code = [IO.File]::ReadAllText($main)
    $hook = 'return if app.state.count == ack.count'
    if (!$code.Contains('run(PAGE, .App)') -or !$code.Contains($hook)) { throw 'Missing counter verification entry.' }
    $code = $code.Replace('run(PAGE, .App)', 'run(PAGE, .Verify)')
    $code = $code.Replace($hook, ('if ack.count < 0 && ack.count > -100 { return (-ack.count).to_u8() }' +
        [Environment]::NewLine + '                ' + $hook))
    [IO.File]::WriteAllText($main, $code)
    & "$project/dracula.ps1" package
    & $cli assets --project $project --check

    $filter = if ($IsLinux) { '*.tar.gz' } else { '*.zip' }
    $archives = @(Get-ChildItem -LiteralPath "$project/dist" -Filter $filter -File)
    if ($archives.Count -ne 1) { throw 'Expected one application package.' }
    $archive = $archives[0].FullName
    $hash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
    if ([IO.File]::ReadAllText("$archive.sha256").Trim() -cne "$hash  $($archives[0].Name)") {
        throw 'Incorrect package checksum.'
    }
    if ($IsWindows) {
        [IO.Compression.ZipFile]::ExtractToDirectory($archive, $unpacked)
        $exe = "$unpacked/$name.exe"
        if (!(Test-Path -LiteralPath "$unpacked/WebView2Loader.dll" -PathType Leaf)) { throw 'Missing WebView2 loader.' }
    } elseif ($IsLinux) {
        $null = New-Item -ItemType Directory -Path $unpacked
        & tar -xzf $archive -C $unpacked
        if ($LASTEXITCODE) { throw 'Cannot extract Linux archive.' }
        $exe = "$unpacked/app.dracula.typed-desk/bin/app.dracula.typed-desk"
    } else {
        & /usr/bin/ditto -x -k $archive $unpacked
        if ($LASTEXITCODE) { throw 'Cannot extract macOS archive.' }
        & /usr/bin/codesign --verify --strict "$unpacked/$name.app"
        if ($LASTEXITCODE) { throw 'Invalid macOS signature.' }
        $exe = "$unpacked/$name.app/Contents/MacOS/$name"
    }
    if (Get-ChildItem -LiteralPath $unpacked -Recurse -File | Where-Object {
        $_.Extension -in '.html','.js','.ts','.css','.svg','.map' -or $_.BaseName -in 'node','esbuild'
    }) { throw 'Found loose frontend files or build tools in the app.' }
    [IO.Directory]::Move($web, "$work/unused")
    $start = [Diagnostics.ProcessStartInfo]::new($exe)
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.WorkingDirectory = $unpacked
    $child = [Diagnostics.Process]::Start($start)
    try {
        if (!$child.WaitForExit(1000 * $TimeoutSeconds)) { throw 'Packaged TypeScript app timed out.' }
        if ($child.ExitCode) { throw "Packaged TypeScript app failed (exit $($child.ExitCode))." }
    } finally {
        if (!$child.HasExited) { $child.Kill($true); $child.WaitForExit() }
        $child.Dispose()
    }
    Write-Host "Verified $($archives[0].Name) with embedded CSS and SVG, TypeScript imports, native calls, events, streams and Stop."
} finally {
    $dir = Get-Item -LiteralPath $work -Force
    if (!$dir.LinkType -and $dir.Name -ceq $leaf -and $dir.Parent.FullName -ceq $base.TrimEnd([IO.Path]::DirectorySeparatorChar)) {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
