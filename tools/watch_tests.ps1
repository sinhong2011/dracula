#Requires -Version 7.0
# Integration test against a real compiler. Only package downloads are shared.
param([string]$WorkingDirectory = (Join-Path $PSScriptRoot '../dist'))
$ErrorActionPreference = 'Stop'
$cli = Join-Path $PSScriptRoot '../dracula.ps1'
$base = Join-Path $WorkingDirectory "watch-$([guid]::NewGuid().ToString('N'))"
$base = (New-Item -ItemType Directory -Path $base).FullName
$project = Join-Path $base 'Watch app'
& $cli new $project
$source = Join-Path $project 'app/main.blood'
$original = [IO.File]::ReadAllText($source)
$binary = Join-Path $project 'dist/Watch app'
if ($IsWindows) { $binary += '.exe' }
$report = Join-Path $project 'dist/Watch app.profile.json'

$shell = if ($IsWindows) { "$PSHOME/pwsh.exe" } else { "$PSHOME/pwsh" }
$start = [Diagnostics.ProcessStartInfo]::new($shell)
$start.UseShellExecute = $false
$start.CreateNoWindow = $true
$start.WorkingDirectory = $base
$start.RedirectStandardOutput = $true
$start.RedirectStandardError = $true
foreach ($arg in '-NoLogo','-NoProfile','-NonInteractive','-File',$cli,'build','--watch','--profile','--json','--project',$project) {
    $start.ArgumentList.Add($arg)
}
if (!$env:BLOOD_PKG_CACHE) {
    $existing = & $cli cache stats --json | ConvertFrom-Json
    $start.Environment['BLOOD_PKG_CACHE'] = $existing.packages.path
}
$start.Environment['BLOOD_CACHE_DIR'] = Join-Path $base 'cache'
foreach ($key in 'BLOOD_DB','BLOOD_OBJ_CACHE') { $null = $start.Environment.Remove($key) }

# Keep a pending read on each pipe across edits. A compiler error must not block
# the watcher while the test waits for a profile, or leak diagnostics to stdout.
function Wait-DraculaWatch([string]$Expect, [string]$Marker, [int]$TimeoutMs = 180000) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($clock.ElapsedMilliseconds -lt $TimeoutMs) {
        if ($watcher.HasExited) { throw "Watcher exited with code $($watcher.ExitCode) while waiting for $Expect." }
        $ready = [Threading.Tasks.Task]::WaitAny($pending, 100)
        if ($ready -lt 0) { continue }
        $line = $pending[$ready].GetAwaiter().GetResult()
        if ($null -eq $line) { throw "Watcher closed a pipe while waiting for $Expect." }
        if ($ready -eq 1) {
            $pending[1] = $watcher.StandardError.ReadLineAsync()
            if ($line -notmatch 'Build failed') { continue }
            if ($Expect -ne 'failure') { throw "Unexpected build failure while waiting for $Expect." }
            return
        }
        $pending[0] = $watcher.StandardOutput.ReadLineAsync()
        if ($Expect -ne 'profile') { throw "Unexpected stdout while waiting for $Expect." }
        if ($line -notmatch '^\s*\{"profile":') { throw 'Expected one raw Blood profile on stdout.' }
        $metrics = $line | ConvertFrom-Json
        if (!$metrics.wall_ns -or $line -cne [IO.File]::ReadAllText($report).Trim()) {
            throw 'Invalid or stale watch profile.'
        }
        if (![Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($binary)).Contains($Marker)) {
            throw "The executable did not contain '$Marker'."
        }
        return
    }
    if ($Expect -ne 'quiet') { throw "Timed out waiting for $Expect." }
}

$watcher = [Diagnostics.Process]::Start($start)
try {
    [Threading.Tasks.Task[]]$pending = @($watcher.StandardOutput.ReadLineAsync(), $watcher.StandardError.ReadLineAsync())
    Wait-DraculaWatch profile 'Watch app'
    [IO.File]::WriteAllText($source, $original.Replace('"Watch app"', '"After watch edit 913"'))
    Wait-DraculaWatch profile 'After watch edit 913'
    [IO.File]::AppendAllText($source, [Environment]::NewLine + 'fn incomplete(')
    Wait-DraculaWatch failure
    [IO.File]::WriteAllText($source, $original.Replace('"Watch app"', '"After recovery 672"'))
    Wait-DraculaWatch profile 'After recovery 672'

    # Even a source-like filename under dist must not trigger another build.
    [IO.File]::WriteAllText((Join-Path $project 'dist/ignored.blood'), 'fn incomplete(')
    Wait-DraculaWatch quiet -TimeoutMs 3000
    Write-Host 'Initial build, edit, failure, recovery and dist exclusion checks passed.'
} finally {
    try {
        if (!$watcher.HasExited) {
            $watcher.Kill($true)
            if (!$watcher.WaitForExit(5000)) { throw 'Watcher did not exit.' }
        }
    } finally { $watcher.Dispose() }
}
