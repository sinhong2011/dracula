#Requires -Version 7.0
# Run against the real compiler and watcher, using cached Blood dependencies.
# Only the private fixture is edited. No app or WebView is launched.
param([string]$WorkingDirectory = [IO.Path]::GetTempPath())
$ErrorActionPreference = 'Stop'
$cli = Join-Path $PSScriptRoot '../dracula.ps1'
$root = (Get-Item -LiteralPath $WorkingDirectory).FullName
$work = Join-Path $root "dracula-bridge-watch-$([guid]::NewGuid().ToString('N'))"
$project = Join-Path $work 'Bridge watch'
$contract = "$project/app/contract.blood"
$schema = "$project/dracula.bridge.json"
$client = "$project/web/dracula.ts"
$native = "$project/app/dracula_bindings.blood"
$binary = "$project/dist/Bridge watch"
if ($IsWindows) { $binary += '.exe' }
$report = "$project/dist/Bridge watch.profile.json"

# Keep draining both pipes across saves. One expected save yields one JSON
# profile or one diagnostic, never diagnostics mixed into profile output.
function Wait-BridgeBuild([string]$Expect, [string]$Reason, [int]$TimeoutMs = 180000) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($clock.ElapsedMilliseconds -lt $TimeoutMs) {
        if ($watcher.HasExited) { throw "Watcher exited with code $($watcher.ExitCode) before $Expect." }
        $ready = [Threading.Tasks.Task]::WaitAny($pending, 100)
        if ($ready -lt 0) { continue }
        $line = $pending[$ready].GetAwaiter().GetResult()
        if ($null -eq $line) { throw "Watcher closed a pipe before $Expect." }
        $pending[$ready] = $pipes[$ready].ReadLineAsync()
        if ($ready -eq 1) {
            if ($line -notmatch '^Build failed') { continue }
            if ($Expect -ne 'failure' -or $line -notmatch $Reason) { throw "Unexpected build failure. $line" }
            return
        }
        if ($Expect -ne 'profile') { throw "Unexpected build output while expecting $Expect. Check for duplicate builds." }
        if ($line -notmatch '^\s*\{"profile":' -or !($line | ConvertFrom-Json).wall_ns -or
            $line -cne [IO.File]::ReadAllText($report).Trim()) {
            throw 'Expected one raw JSON profile matching the saved build report.'
        }
        return
    }
    if ($Expect -ne 'quiet') { throw "Timed out waiting for $Expect." }
}

function Assert-BridgeBuild([string]$Marker) {
    Wait-BridgeBuild profile
    foreach ($path in $client, $native, $binary) {
        if (![Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($path)).Contains($Marker)) {
            throw "Missing $Marker in $path after a successful watch build."
        }
    }
    & $cli bindings --check --project $project
    # Both generated source files changed. They must not retrigger the watcher.
    Wait-BridgeBuild quiet -TimeoutMs 3000
    Write-Host "Regenerated and compiled $Marker once."
}

function Assert-BridgeFailure([string]$Path, [string]$Broken, [string]$Reason) {
    $before = Get-FileHash -LiteralPath $client,$native,$binary,$report
    [IO.File]::WriteAllText($Path, $Broken)
    Wait-BridgeBuild failure $Reason
    Wait-BridgeBuild quiet -TimeoutMs 500
    foreach ($file in $before) {
        if ((Get-FileHash -LiteralPath $file.Path).Hash -ne $file.Hash) {
            throw "Malformed input changed $($file.Path)."
        }
    }
}

$null = New-Item -ItemType Directory -Path $work
$watcher = $null
try {
    & $cli new $project --template bridge --offline
    & $cli bindings --project $project --check
    $original = [IO.File]::ReadAllText($schema)
    $first = $original.Replace('counter.add', 'counter.watch_initial_117')
    $before = Get-FileHash -LiteralPath $client,$native
    [IO.File]::WriteAllText($schema, $first)
    try {
        & $cli bindings --project $project --check
        throw 'Stale bindings passed the CLI check.'
    } catch {
        if ($_.Exception.Message -notmatch 'Bindings missing or stale') { throw }
    }
    foreach ($file in $before) {
        if ((Get-FileHash -LiteralPath $file.Path).Hash -ne $file.Hash) { throw 'Check modified a binding.' }
    }

    $shell = if ($IsWindows) { "$PSHOME/pwsh.exe" } else { "$PSHOME/pwsh" }
    $start = [Diagnostics.ProcessStartInfo]::new($shell)
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.WorkingDirectory = $work
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($arg in '-NoLogo','-NoProfile','-NonInteractive','-File',$cli,'build','--watch','--profile','--json','--project',$project) {
        $start.ArgumentList.Add($arg)
    }
    if (!$env:BLOOD_PKG_CACHE) {
        $start.Environment['BLOOD_PKG_CACHE'] = (& $cli cache stats --json | ConvertFrom-Json).packages.path
    }
    $start.Environment['BLOOD_CACHE_DIR'] = Join-Path $work 'cache'
    foreach ($key in 'BLOOD_DB','BLOOD_OBJ_CACHE') { $null = $start.Environment.Remove($key) }

    $watcher = [Diagnostics.Process]::Start($start)
    $pipes = @($watcher.StandardOutput, $watcher.StandardError)
    [Threading.Tasks.Task[]]$pending = @($pipes[0].ReadLineAsync(), $pipes[1].ReadLineAsync())
    Assert-BridgeBuild 'counter.watch_initial_117'

    $edited = [IO.File]::ReadAllText($contract).Replace('delta: i64', 'delta: i64, watch_contract_flag_208: bool')
    Assert-BridgeFailure $contract ($edited.Replace('flag_208: bool', 'flag_208: MissingRecord')) 'Unknown type'
    [IO.File]::WriteAllText($contract, $edited)
    Assert-BridgeBuild 'watch_contract_flag_208'

    Assert-BridgeFailure $schema ($first.Replace('"Change"', '"MissingRecord"')) 'Unknown contract record'
    [IO.File]::WriteAllText($schema, $original.Replace('counter.add', 'counter.watch_recovered_329'))
    Assert-BridgeBuild 'counter.watch_recovered_329'
    # build --watch publishes a fresh executable for frontend-only saves.
    $style = "$project/web/style.css"
    $marker = 'dracula_web_rebuilt_442'
    [IO.File]::AppendAllText($style, "/* $marker */")
    Wait-BridgeBuild profile
    foreach ($path in "$project/app/dracula_assets.blood",$binary) {
        if (![Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($path)).Contains($marker)) {
            throw "Missing asset change in $path."
        }
    }
    & $cli assets --check --project $project
    Wait-BridgeBuild quiet -TimeoutMs 3000
    Write-Host 'Embedded the CSS edit in a fresh binary exactly once.'
    Write-Host 'Bridge stale check, native and JSON edits, failed builds and recovery passed.'
} finally {
    if ($watcher) {
        try {
            if (!$watcher.HasExited) {
                $watcher.Kill($true)
                if (!$watcher.WaitForExit(5000)) { throw 'Bridge watcher did not exit.' }
            }
        } finally { $watcher.Dispose() }
    }
    $dir = Get-Item -LiteralPath $work
    if (!$dir.LinkType -and $dir.Parent.FullName -eq $root.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $dir.Name -match '^dracula-bridge-watch-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
