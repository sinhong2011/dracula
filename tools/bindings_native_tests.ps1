#Requires -Version 7.0
# Validate native and TypeScript generation in a disposable consumer workspace.
# -Build also checks the handler signatures against the installed Blood compiler.
param([switch]$Build)
$ErrorActionPreference = 'Stop'
$cli = Join-Path $PSScriptRoot '../dracula.ps1'
$base = [IO.Directory]::CreateDirectory([IO.Path]::GetTempPath()).FullName
$project = Join-Path $base "dracula-contract-$([guid]::NewGuid().ToString('N'))"

function Assert-BindingFailure([scriptblock]$Action, [string]$Message) {
    try { & $Action }
    catch {
        if ($_.Exception.Message -notmatch $Message) { throw }
        return
    }
    throw "Expected failure matching $Message."
}

try {
    & $cli new $project --template bridge --offline
    $contract = "$project/app/contract.blood"
    $manifest = "$project/dracula.bridge.json"
    $generated = "$project/app/dracula_bindings.blood"
    $ts = "$project/web/dracula.ts"
    $source = [IO.File]::ReadAllText($contract)
    $client = [IO.File]::ReadAllText($ts)
    $dispatcher = [IO.File]::ReadAllText($generated)
    $schema = [IO.File]::ReadAllText($manifest)
    if (!$dispatcher.Contains('namespace app') -or !$dispatcher.Contains('increment(mut state, move request)') -or
        !$client.Contains('"delta": "i64"') -or !$dispatcher.Contains('count_up(mut state, move request, job.context)') -or
        !$client.Contains('"counter.run": { input: "Sequence", output: "Count", chunk: "Count" }')) {
        throw 'Unexpected generated contract.'
    }

    # A drift check must detect a change on either side without fixing it.
    foreach ($target in $ts,$generated) {
        $before = [IO.File]::ReadAllText($target)
        [IO.File]::AppendAllText($target, '// drift')
        Assert-BindingFailure { & $cli bindings --project $project --check } 'missing or stale'
        if (![IO.File]::ReadAllText($target).EndsWith('// drift')) { throw 'Check modified a generated file.' }
        & $cli bindings --project $project
        if ([IO.File]::ReadAllText($target) -cne $before) { throw 'Regeneration is not deterministic.' }
    }
    [IO.File]::WriteAllText($contract, $source.Replace('delta: i64','step: u64'))
    Assert-BindingFailure { & $cli bindings --project $project --check } 'missing or stale'
    # A handwritten native file must also prevent overwriting the TS client.
    [IO.File]::WriteAllText($generated, '// native customization')
    Assert-BindingFailure { & $cli bindings --project $project } 'handwritten'
    if ([IO.File]::ReadAllText($ts) -cne $client) { throw 'One side changed after preflight failed.' }
    [IO.File]::WriteAllText($generated, $dispatcher)
    & $cli bindings --project $project
    if (![IO.File]::ReadAllText($ts).Contains('"step": "u64"') -or
        ![IO.File]::ReadAllText($generated).Contains('name: "step", kind: "u64"')) { throw 'Field rename missed an output.' }
    [IO.File]::WriteAllText($contract,$source)
    & $cli bindings --project $project

    $cases = [ordered]@{
        'reserved extension channel dracula.extensions.trial' = $schema.Replace('"counter.add"', '"dracula.extensions.trial"')
        'reserved extension channel dracula.extensions.command' = $schema.Replace('"counter.changed"', '"dracula.extensions.command"')
        'reserved extension channel dracula.extensions.done' = $schema.Replace('"counter.run"', '"dracula.extensions.done"')
        'reserved plugin channel plugin.watch.status' = $schema.Replace('"counter.add"', '"plugin.watch.status"')
        'reserved plugin channel plugin.watch.changed' = $schema.Replace('"counter.changed"', '"plugin.watch.changed"')
        'reserved plugin channel plugin.watch.read' = $schema.Replace('"counter.run"', '"plugin.watch.read"')
        'unknown contract record' = $schema.Replace('"Change"', '"change"')
        'local Blood handler' = $schema.Replace('"increment"', '"external.danger()"')
        'local Blood state' = $schema.Replace('"Model"', '"Model)"')
        'duplicate generated event' = $schema.Replace('"counter.changed":', '"counter-changed": "Count", "counter.changed":')
        'duplicate name' = $schema.Replace('"state":', '"state": "Other", "state":')
        'missing .*handler' = $schema.Replace('"handler": "increment",','')
        'unknown key' = $schema.Replace('"output":','"other": "Count", "output":')
        'both call and stream' = $schema.Replace('"counter.run"', '"counter.add"')
        'expected chunk or source' = $schema.Replace('"chunk": "Count",','')
        'unknown contract record at streams.*source' = $schema.Replace('"chunk": "Count"', '"source": "Absent"')
        'unknown contract record at streams.*chunk' = $schema.Replace('"chunk": "Count"', '"chunk": "Absent"')
        'local Blood handler identifier at streams' = $schema.Replace('"count_up"', '"external.step()"')
    }
    foreach ($case in $cases.GetEnumerator()) {
        [IO.File]::WriteAllText($manifest,$case.Value)
        Assert-BindingFailure { & $cli bindings --project $project } $case.Key
    }
    # Removing or downgrading the manifest must never keep a stale native API.
    $generator = Join-Path $PSScriptRoot 'bindings.ps1'
    [IO.File]::Move($manifest,"$manifest.bak")
    Assert-BindingFailure { & $generator -Schema $manifest -OutFile $ts -Managed } 'orphaned v2'
    [IO.File]::WriteAllText($manifest,'{"version":1,"calls":{},"events":{}}')
    Assert-BindingFailure { & $cli bindings --project $project --check } 'orphaned v2'
    Assert-BindingFailure { & $generator -Schema $manifest -OutFile $ts -Managed } 'orphaned v2'
    # V1 consumers that manage custom clients themselves still build.
    [IO.File]::Move($generated,"$generated.bak")
    & $generator -Schema $manifest -OutFile "$project/legacy.ts" -Managed -Check
    & $generator -Schema $manifest -OutFile "$project/legacy.ts" -Managed
    if (Test-Path -LiteralPath "$project/legacy.ts") { throw 'Legacy client generated during a build.' }
    [IO.File]::Move("$generated.bak",$generated)
    $legacy = $schema | ConvertFrom-Json -AsHashtable
    $legacy.Remove('streams')
    [IO.File]::WriteAllText($manifest,($legacy | ConvertTo-Json -Depth 8))
    & $cli bindings --project $project
    if (![IO.File]::ReadAllText($ts).Contains('const streams = {') -or
        [IO.File]::ReadAllText($generated).Contains('BridgeApi.pump')) { throw 'V2 without streams is not compatible.' }
    [IO.File]::WriteAllText($manifest,$schema)
    & $cli bindings --project $project
    & "$project/dracula.ps1" bindings --check

    if ($Build) {
        & $cli check --project $project
        $only = $schema | ConvertFrom-Json -AsHashtable
        $only.calls = @{}
        [IO.File]::WriteAllText($manifest,($only | ConvertTo-Json -Depth 8))
        & $cli bindings --project $project
        & $cli check --project $project
        # A valid manifest can still refer to the wrong native signature.
        # Generate it, then require the actual compiler to reject dispatch.
        [IO.File]::WriteAllText($manifest,$schema.Replace('"output": "Count"', '"output": "Change"'))
        & $cli bindings --project $project
        $shell = if ($IsWindows) { "$PSHOME/pwsh.exe" } else { "$PSHOME/pwsh" }
        $diagnostic = & $shell -NoProfile -File $cli check --project $project 2>&1 | Out-String
        if (!$LASTEXITCODE -or $diagnostic -notmatch 'dracula_bindings\.blood' -or
            $diagnostic -notmatch 'Change' -or $diagnostic -notmatch 'Count') {
            throw "Missing handler type diagnostic. $diagnostic"
        }
        [IO.File]::WriteAllText($manifest,$schema)
        & $cli bindings --project $project
        & $cli check --project $project
    }
    Write-Host 'Native dispatch, TypeScript client, manifest validation and drift checks passed.'
} finally {
    $dir = Get-Item -LiteralPath $project -ErrorAction SilentlyContinue
    if ($dir -and !$dir.LinkType -and $dir.Parent.FullName -eq $base.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
            $dir.Name -match '^dracula-contract-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
