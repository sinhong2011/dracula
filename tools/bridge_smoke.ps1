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

    # Extend the disposable app with a second, non-Copy request. Both
    # languages must agree on nested data and preserve a null option.
    @'

@derive(std.Json)
struct Item { name: str, checked: bool, weight: f64, serial: u64 }
@derive(std.Json)
struct Batch { items: Vec<Item>, note: Option<str> }
'@ | Add-Content -LiteralPath "$project/app/contract.blood" -Encoding utf8NoBOM
    @'

fn echo_batch(mut _model: Model, move batch: Batch) -> Result<Batch, str> {
    if batch.note is .Some(note) {
        if note == "oversize" {
            return .Ok { value: Batch { items: [], note: .Some(std.text.repeat("x", 65500)) } }
        }
        if note == "escaped" { return .Err { error: std.text.repeat("\n", 32768) } }
    }
    .Ok { value: move batch }
}
'@ | Add-Content -LiteralPath "$project/app/main.blood" -Encoding utf8NoBOM
    $schema = Get-Content -Raw -LiteralPath "$project/dracula.bridge.json" | ConvertFrom-Json -AsHashtable
    $schema.calls['items.echo'] = @{ handler='echo_batch'; input='Batch'; output='Batch' }
    $schema | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath "$project/dracula.bridge.json" -Encoding utf8NoBOM
    & "$project/dracula.ps1" bindings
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
  // Bypass the generated client to exercise the independent native checks.
  for (const payload of [{delta:1, extra:true}, {delta:"1"}, {}, {delta:0.5}, {delta:2 ** 53}]) {
    await dracula.call('counter.add', payload).then(
      () => { throw new Error('Invalid payload accepted') },
      e => { if (e.message !== 'Invalid input') throw e })
  }
  const item = {name:'檔案 📁', checked:true, weight:1.5, serial:Number.MAX_SAFE_INTEGER}
  for (const note of [null, '簡報']) {
    const batch = await call('items.echo', {items:[item], note})
    const copy = batch.items[0]
    if (batch.note !== note || batch.items.length !== 1 || copy.name !== item.name ||
        !copy.checked || copy.weight !== item.weight || copy.serial !== item.serial)
      throw new Error('Nested record mismatch')
  }
  await dracula.call('items.echo', {items:[{...item, extra:'x'}], note:null}).then(
    () => { throw new Error('Unknown nested field accepted') },
    e => { if (e.message !== 'Invalid input') throw e })
  for (const note of ['oversize', 'escaped']) {
    await call('items.echo', {items:[], note}).then(
      () => { throw new Error('Overflow accepted') },
      e => { if (e.message !== 'Reply too large') throw e })
  }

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
