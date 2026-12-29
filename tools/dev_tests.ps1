#Requires -Version 7.0
# Exercise the real dev watcher on Windows without opening an app window.
param([string]$WorkingDirectory = [IO.Path]::GetTempPath())
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { Write-Host 'Skipping Windows dev process test.'; return }

$cli = Join-Path $PSScriptRoot '../dracula.ps1'
$base = Join-Path $WorkingDirectory "dev-$([guid]::NewGuid().ToString('N'))"
$base = (New-Item -ItemType Directory -Path $base).FullName
$project = Join-Path $base 'Dev sample'
$null = New-Item -ItemType Directory -Path "$project/app"
$source = Join-Path $project 'app/main.blood'
$marker = Join-Path $project 'dist/started.txt'

# A standalone Blood program writes its own stamp, then blocks without spinning.
# The timeout bounds its lifetime even if the test runner itself is terminated.
Set-Content -LiteralPath "$project/workspace.blood" -Value 'Workspace { members: ["app"], toolchain: "0.0.26" }'
Set-Content -LiteralPath "$project/package.lock" -Value 'Lock { deps: [] }'
@'
Package {
    name: "app"
    version: "0.1.0"
    entry: "app.main"
    caps: [.Fs, .Clock]
}
'@ | Set-Content -LiteralPath "$project/app/package.blood"
$original = @'
namespace app

pub fn main() fails { std.sys.IoError } {
    provide { std.sys.Host } {
        std.sys.write_text("dist/started.txt", "first")?
        std.time.sleep(std.time.seconds(300))
    }
}
'@
[IO.File]::WriteAllText($source, $original)

$start = [Diagnostics.ProcessStartInfo]::new("$PSHOME/pwsh.exe")
$start.UseShellExecute = $false
$start.CreateNoWindow = $true
$start.WorkingDirectory = $base
$start.RedirectStandardOutput = $true
$start.RedirectStandardError = $true
foreach ($arg in '-NoLogo','-NoProfile','-NonInteractive','-File',$cli,'dev','--offline','--project',$project) {
    $start.ArgumentList.Add($arg)
}
# Keep compiler stores out of the checkout even when WorkingDirectory is dist/.
$store = Join-Path ([IO.Path]::GetTempPath()) (Split-Path -Leaf $base)
$start.Environment['BLOOD_CACHE_DIR'] = Join-Path $store 'cache'
$start.Environment['BLOOD_PKG_CACHE'] = Join-Path $store 'packages'
foreach ($key in 'BLOOD_DB','BLOOD_OBJ_CACHE') { $null = $start.Environment.Remove($key) }

$children = [Collections.Generic.List[Diagnostics.Process]]::new()
function Wait-DraculaDevEvent([string]$Expected) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $recent = [Collections.Generic.Queue[string]]::new()
    while ($clock.Elapsed.TotalSeconds -lt 180) {
        $ready = [Threading.Tasks.Task]::WaitAny($pending, 100)
        if ($ready -lt 0) { continue }
        $line = $pending[$ready].GetAwaiter().GetResult()
        if ($null -eq $line) { break }
        $pending[$ready] = $pipes[$ready].ReadLineAsync()
        $recent.Enqueue($line)
        if ($recent.Count -gt 16) { $null = $recent.Dequeue() }
        if ($line -match '^Build failed\.') {
            if ($Expected -eq 'failure') { return }
            throw "Unexpected build failure while waiting for $Expected. $($recent -join [Environment]::NewLine)"
        }
        if ($line -notmatch '^Started Dev sample\.exe \(pid (\d+)\)\.$') { continue }
        $child = [Diagnostics.Process]::GetProcessById([int]$Matches[1])
        # Windows can report a PID before the loader publishes MainModule.
        $startup = [Diagnostics.Stopwatch]::StartNew()
        do {
            if ($child.HasExited) { throw "Preview exited early with code $($child.ExitCode)." }
            $child.Refresh()
            $path = $child.MainModule.FileName
            if ($path) { break }
            Start-Sleep -Milliseconds 50
        } while ($startup.Elapsed.TotalSeconds -lt 10)
        if (!$path) { throw 'Preview module was never loaded.' }
        if ((Split-Path -Parent $path) -ne "$project\dist" -or
            (Split-Path -Leaf $path) -notmatch '^dracula-dev-[a-f0-9]{32}\.exe$') {
            $child.Dispose()
            throw "Unexpected preview executable $path."
        }
        $children.Add($child)
        if ($Expected -eq 'failure') { throw 'A broken build started a new app.' }
        foreach ($previous in $children) {
            if ($previous -ne $child -and !$previous.HasExited) { throw 'Two preview processes are running.' }
        }
        # The watcher can announce the process before its main function runs.
        $startup.Restart()
        while ($startup.Elapsed.TotalSeconds -lt 10) {
            if ($child.HasExited) { throw "Preview exited early with code $($child.ExitCode)." }
            try {
                if ([IO.File]::ReadAllText($marker) -ceq $Expected) { return $child }
            } catch [IO.IOException] { }
            Start-Sleep -Milliseconds 50
        }
        throw "The running app did not write '$Expected'."
    }
    throw "No dev event for $Expected. $($recent -join [Environment]::NewLine)"
}

$watcher = [Diagnostics.Process]::Start($start)
try {
    $pipes = @($watcher.StandardOutput, $watcher.StandardError)
    [Threading.Tasks.Task[]]$pending = @($pipes[0].ReadLineAsync(), $pipes[1].ReadLineAsync())
    $first = Wait-DraculaDevEvent first
    [IO.File]::WriteAllText($source, $original.Replace('"first"', '"edited"'))
    $edited = Wait-DraculaDevEvent edited
    if (!$first.HasExited) { throw 'Initial app survived the first restart.' }

    [IO.File]::AppendAllText($source, [Environment]::NewLine + 'fn unfinished(')
    Wait-DraculaDevEvent failure
    if ($edited.HasExited -or [IO.File]::ReadAllText($marker) -cne 'edited') {
        throw 'Failed build interrupted the last good app.'
    }

    [IO.File]::WriteAllText($source, $original.Replace('"first"', '"recovered"'))
    $recovered = Wait-DraculaDevEvent recovered
    if (!$edited.HasExited -or $recovered.HasExited) { throw 'Recovery did not replace the running app.' }
    $copies = @(Get-ChildItem -LiteralPath "$project/dist" -File -Filter 'dracula-dev-*.exe')
    if ($copies.Count -ne 1 -or $copies[0].FullName -ne $recovered.MainModule.FileName) {
        throw 'Obsolete preview executables remain in dist.'
    }
} finally {
    try {
        if (!$watcher.HasExited) { $watcher.Kill($true) }
        if (!$watcher.WaitForExit(5000)) { throw 'Watcher did not exit.' }
    } finally {
        $watcher.Dispose()
        foreach ($child in $children) {
            try {
                if (!$child.WaitForExit(5000)) {
                    $child.Kill()
                    $child.WaitForExit()
                    throw 'Watcher shutdown left an orphaned preview.'
                }
            } finally { $child.Dispose() }
        }
    }
}
Write-Host 'Dev startup, restart, failed build preservation, recovery and process cleanup passed.'
