#Requires -Version 7.0
# End-to-end desktop test. Requires an interactive session, the Blood package
# cache and web/docs dev dependencies. The generated application needs no Node.
param(
    [string]$TypeScript = (Join-Path $PSScriptRoot '../web/docs/node_modules/typescript/bin/tsc'),
    [ValidateRange(1,300)][int]$TimeoutSeconds = 75
)
$ErrorActionPreference = 'Stop'
if (!$IsMacOS -and !$IsWindows -and !$IsLinux) { throw 'Run the bridge smoke test on a desktop platform.' }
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
@derive(Copy, std.Json)
struct Report { reads: u64 }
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

fn echo_items(mut _model: Model, move _input: Count, ctx: dracula.web.StreamContext,
    move item: Option<Item>) -> dracula.web.StreamStep<Item, Report> {
    if ctx.ended { return .Done(Report { reads: ctx.received }) }
    if move item is .Some(value) {
        if value.name == "unsafe" { value.serial = 9007199254740992 }
        return .Send(move value)
    }
    .Pull
}

fn read_items(mut _model: Model, move _input: Count, ctx: dracula.web.StreamContext,
    move _item: Option<Item>) -> dracula.web.StreamStep<Report, Report> {
    if ctx.ended { return .Done(Report { reads: ctx.received }) }
    .Pull
}
'@ | Add-Content -LiteralPath "$project/app/main.blood" -Encoding utf8NoBOM
    $schema = Get-Content -Raw -LiteralPath "$project/dracula.bridge.json" | ConvertFrom-Json -AsHashtable
    $schema.calls['items.echo'] = @{ handler='echo_batch'; input='Batch'; output='Batch' }
    $schema.streams['items.stream'] = @{ handler='echo_items'; input='Count'; output='Report'; source='Item'; chunk='Item' }
    $schema.streams['items.read'] = @{ handler='read_items'; input='Count'; output='Report'; source='Item' }
    $schema | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath "$project/dracula.bridge.json" -Encoding utf8NoBOM
    & "$project/dracula.ps1" bindings
    & "$project/dracula.ps1" bindings --check

    # Compile the real client and its consumer as one inline ES module. Only
    # Test-only lifecycle acknowledgements are outside the application schema.
    $probe = @'
declare const dracula: {
  call(name: string, input: object): Promise<unknown>
  stream(name: string, input: object, options?: object): { result: Promise<unknown> }
}

async function expectFailure(result: Promise<unknown>, message: string) {
  try { await result } catch (error) {
    if (error instanceof Error && error.message === message) return
    throw error
  }
  throw new Error('Expected ' + message)
}

async function verifyBridge() {
  const root = document.documentElement
  if (root.lang !== 'zh-Hant' || !getComputedStyle(root).fontFamily.includes('Microsoft JhengHei UI')) {
    throw new Error('Missing Traditional Chinese system font stack')
  }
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
  await expectFailure(dracula.stream('counter.add', {delta:1}).result, 'Unknown stream')
  await expectFailure(dracula.stream('counter.run', {steps:1}).result, 'Invalid input')
  await expectFailure(stream('counter.run', {steps:101, delay_ms:0}).result, 'Invalid sequence')
  const first = stream('counter.run', {steps:20, delay_ms:0})
  const second = stream('counter.run', {steps:3, delay_ms:0})
  const counts: number[] = []
  for await (const value of first) { counts.push(value.count); break }
  await first.result.then(() => { throw new Error('Break did not cancel') },
    e => { if (e.name !== 'AbortError') throw e })
  for await (const value of second) counts.push(value.count)
  if ((await second.result).count !== 5 || counts.sort().join(',') !== '2,3,4,5')
    throw new Error('Crossed streams or extra step')

  const stop = new AbortController()
  const idle = stream('counter.run', {steps:3, delay_ms:5000}, {signal:stop.signal})
  const blocked = idle.next()
  await call('counter.add', {delta:0})
  stop.abort(new Error('Stopped by consumer'))
  await expectFailure(blocked, 'Stopped by consumer')
  await expectFailure(idle.result, 'Stopped by consumer')

  let reads = 0
  async function* items() {
    reads++; yield item
    reads++; yield {...item, name:'二'}
  }
  const echo = stream('items.stream', {count:0}, {source:items()})
  const names: string[] = []
  for await (const value of echo) {
    names.push(value.name)
    if (reads !== names.length) throw new Error('Read ahead')
  }
  if ((await echo.result).reads !== 2 || names.join() !== '檔案 📁,二') throw new Error('Item mismatch')
  const upload = stream('items.read', {count:0}, {source:[item,item,item]})
  if ((await upload.result).reads !== 3) throw new Error('Incorrect upload count')
  await expectFailure(dracula.stream('items.read', {count:0}, {source:[{...item, checked:1}]}).result, 'Invalid source')
  await expectFailure(stream('items.stream', {count:0}, {source:[{...item, name:'unsafe'}]}).result, 'Invalid chunk')
  const final = await call('counter.add', {delta:0})
  if (final.count !== 5) throw new Error('A canceled job changed native state')
  await dracula.call('verify.idle', final)
  const pending = stream('counter.run', {steps:10, delay_ms:0})
  const next = await pending.next()
  if (next.done || next.value.count !== 6) throw new Error('Missing pending stream')
  // Leave pending unacknowledged. The host must discard it on navigation.
  await dracula.call('verify.replace', next.value)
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
    if (!$code.Contains('run(PAGE, .App)')) { throw 'Unexpected bridge template entry point.' }
    $code = $code.Replace('AppPage.trusted(fragment)', 'AppPage.trusted(fragment, false, .ZhHant)')
    # Instrument only this private project. Check the job count in Blood
    # after replacing the same slot and after closing another live stream.
    $anchor = 'if verify && call.kind == "call" && call.name == "verify.done" {'
    if (!$code.Contains($anchor)) { throw 'Missing verification hook.' }
    $lifecycle = @'
if verify && call.kind == "call" && call.name == "verify.idle" {
                if view.stream_count() != 0 || app.state.count != 5 { return 10 }
                if !view.reply(call, Count { count: app.state.count }) { return 11 }
                continue
            }
            if verify && call.kind == "call" && call.name == "verify.replace" {
                if view.stream_count() != 1 || app.state.count != 6 { return 12 }
                let .Some(next_page) = dracula.web.AppPage.trusted(r#"<script>
                ;(async () => {
                  const root = document.documentElement
                  if (root.lang !== 'zh-Hans' || !getComputedStyle(root).fontFamily.includes('Microsoft YaHei UI')) {
                    await dracula.call('verify.done', {count: -1})
                    return
                  }
                  await dracula.call('verify.new', {})
                  const last = dracula.stream('counter.run', {steps:10, delay_ms:0})
                  const item = await last.next()
                  if (!item.done && item.value.count === 7) await dracula.call('verify.close', item.value)
                })()
                </script>"#, false, .ZhHans) else { return 13 }
                page = move next_page
                runner.wake_now()
                break
            }
            if verify && call.kind == "call" && call.name == "verify.new" {
                if view.stream_count() != 0 || app.state.count != 6 { return 14 }
                if !view.reply(call, Count { count: app.state.count }) { return 15 }
                continue
            }
            if verify && call.kind == "call" && call.name == "verify.close" {
                if view.stream_count() != 1 || app.state.count != 7 || sent != 7 { return 16 }
                view.close()
                return if view.stream_count() == 0 { 0u8 } else { 17u8 }
            }
'@
    $code = $code.Replace($anchor, $lifecycle + [Environment]::NewLine + '            ' + $anchor)
    $entry = 'run(r#"<script type="module">' + $js + '</script>"#, .Verify)'
    [IO.File]::WriteAllText($main, $code.Replace('run(PAGE, .App)', $entry))
    & "$project/dracula.ps1" package

    # Exercise the archive, including its loader and notices, away from dist.
    $filter = if ($IsLinux) { '*.tar.gz' } else { '*.zip' }
    $archives = @(Get-ChildItem -LiteralPath "$project/dist" -Filter $filter -File)
    if ($archives.Count -ne 1) { throw 'Expected a single package.' }
    $archive = $archives[0].FullName
    $hash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
    if ([IO.File]::ReadAllText("$archive.sha256").Trim() -cne "$hash  $($archives[0].Name)") {
        throw 'Incorrect package checksum.'
    }
    if ($IsWindows) {
        [IO.Compression.ZipFile]::ExtractToDirectory($archive, $unpacked)
        $exe = "$unpacked/$name.exe"
        foreach ($file in "$name.exe",'WebView2Loader.dll','WebView2-LICENSE.txt','WebView2-NOTICE.txt') {
            if ((Get-FileHash -LiteralPath "$unpacked/$file").Hash -ne (Get-FileHash -LiteralPath "$project/dist/$file").Hash) {
                throw "Packaged $file differs from the release build."
            }
        }
    } elseif ($IsLinux) {
        $null = New-Item -ItemType Directory -Path $unpacked
        & tar -xzf $archive -C $unpacked
        if ($LASTEXITCODE) { throw 'Could not extract the Linux package.' }
        $unpacked = "$unpacked/app.dracula.bridge-test"
        $exe = "$unpacked/bin/app.dracula.bridge-test"
        $imports = & readelf --wide --dynamic $exe
        if ($LASTEXITCODE -or !($imports -cmatch '\(NEEDED\).*\[libwebkitgtk-6\.0\.so\.')) {
            throw 'Linux bridge verification requires WebKitGTK 6.0. See docs/linux.md.'
        }
    } else {
        & /usr/bin/ditto -x -k $archive $unpacked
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
        Write-Host "Verified $($archives[0].Name) with typed calls, events, concurrent streams, cancellation, duplex records, page replacement and close."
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
