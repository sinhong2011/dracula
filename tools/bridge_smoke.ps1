#Requires -Version 7.0
# End-to-end desktop test. Requires an interactive session, the Blood package
# cache and web/docs dev dependencies. The generated application needs no Node.
param(
    [string]$TypeScript = (Join-Path $PSScriptRoot '../web/docs/node_modules/typescript/bin/tsc'),
    [ValidateRange(1,300)][int]$TimeoutSeconds = 75
)
$ErrorActionPreference = 'Stop'
if (!$IsMacOS -and !$IsWindows) { throw 'Run the bridge smoke test on Windows or macOS.' }
$compiler = (Get-Item -LiteralPath $TypeScript).FullName
$cli = Join-Path $PSScriptRoot '../dracula.ps1'
$base = [IO.Directory]::CreateDirectory([IO.Path]::GetTempPath()).FullName
$work = Join-Path $base "dracula-bridge-$([guid]::NewGuid().ToString('N'))"
$name = 'Bridge test'
$project = Join-Path $work $name
$unpacked = Join-Path $work 'unpacked'
$null = New-Item -ItemType Directory -Path $work
try {
    & $cli new $project --template bridge --offline
    & $cli bindings --project $project --check
    & "$project/dracula.ps1" bindings --check

    # Compile the real client and its consumer as one inline ES module. Only
    # verify.done and the unregistered method are outside the application schema.
    $probe = @'
declare const dracula: { call(name: string, input: object): Promise<unknown> }

async function verifyBridge() {
  await dracula.call('unregistered', {}).then(
    () => { throw new Error('Unknown method accepted') },
    e => { if (e.message !== 'Unknown method') throw e })
  await call('counter.add', {delta: 9}).then(
    () => { throw new Error('Invalid value accepted') },
    e => { if (e.message !== 'Invalid delta') throw e })

  const changed = new Promise<number>(resolve => {
    const stop = on('counter.changed', ({count}) => { stop(); resolve(count) })
  })
  const result = await call('counter.add', {delta: 1})
  const event = await changed
  if (result.count !== 1 || event !== 1) throw new Error('Result and event did not match')
  await dracula.call('verify.done', {count: event})
}
verifyBridge().catch(() => dracula.call('verify.done', {count: -1}))
'@
    $client = [IO.File]::ReadAllText("$project/web/dracula.ts")
    [IO.File]::WriteAllText("$work/probe.ts", $client + [Environment]::NewLine + $probe)
    & node $compiler --strict --target es2020 --module es2020 --noEmitOnError "$work/probe.ts"
    if ($LASTEXITCODE) { throw 'Could not compile the bridge client and consumer.' }
    $js = [IO.File]::ReadAllText("$work/probe.js")
    if (!$js -or $js -match '</script|"#') { throw 'Cannot embed this JavaScript as a Blood raw string.' }
    $main = "$project/app/main.blood"
    $code = [IO.File]::ReadAllText($main)
    if (!$code.Contains('run(PAGE, false)')) { throw 'Unexpected bridge template entry point.' }
    $entry = 'run(r#"<script type="module">' + $js + '</script>"#, true)'
    [IO.File]::WriteAllText($main, $code.Replace('run(PAGE, false)', $entry))
    & "$project/dracula.ps1" package

    # Exercise the archive, including its loader and notices, away from dist.
    $archives = @(Get-ChildItem -LiteralPath "$project/dist" -Filter '*.zip' -File)
    if ($archives.Count -ne 1) { throw 'Expected a single package.' }
    $zip = $archives[0].FullName
    $hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
    if ([IO.File]::ReadAllText("$zip.sha256").Trim() -cne "$hash  $($archives[0].Name)") {
        throw 'Incorrect package checksum.'
    }
    if ($IsWindows) {
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $unpacked)
        $exe = "$unpacked/$name.exe"
        foreach ($file in "$name.exe",'WebView2Loader.dll','WebView2-LICENSE.txt','WebView2-NOTICE.txt') {
            if ((Get-FileHash -LiteralPath "$unpacked/$file").Hash -ne (Get-FileHash -LiteralPath "$project/dist/$file").Hash) {
                throw "Packaged $file differs from the release build."
            }
        }
    } else {
        & /usr/bin/ditto -x -k $zip $unpacked
        if ($LASTEXITCODE) { throw 'Could not extract the macOS package.' }
        $app = "$unpacked/$name.app"
        & /usr/bin/codesign --verify --strict $app
        if ($LASTEXITCODE) { throw 'Extracted macOS signature verification failed.' }
        $exe = "$app/Contents/MacOS/$name"
    }
    if ((Get-FileHash -LiteralPath "$unpacked/Dracula-LICENSE.txt").Hash -ne
        (Get-FileHash -LiteralPath "$project/pkg/dracula/LICENSE").Hash) { throw 'Incorrect Dracula license.' }

    $start = [Diagnostics.ProcessStartInfo]::new($exe)
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.WorkingDirectory = $unpacked
    $child = [Diagnostics.Process]::Start($start)
    try {
        if (!$child.WaitForExit(1000 * $TimeoutSeconds)) { throw 'Packaged bridge timed out.' }
        if ($child.ExitCode -ne 0) { throw "Packaged bridge verification failed (exit $($child.ExitCode))." }
        Write-Host "Verified $($archives[0].Name) with a typed call, error responses, an event and a native acknowledgement."
    } finally {
        if (!$child.HasExited) { $child.Kill($true); $child.WaitForExit() }
        $child.Dispose()
    }
} finally {
    $dir = Get-Item -LiteralPath $work
    if (!$dir.LinkType -and $dir.Parent.FullName -eq $base.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $dir.Name -match '^dracula-bridge-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
