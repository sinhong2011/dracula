#Requires -Version 7.0
# Exercise actual editor saves and renames without starting a compiler or app.
param([ValidateSet('web','native','unmanaged')][string]$Worker)
$ErrorActionPreference = 'Stop'
if ($Worker) {
    $modules = @{ Files = @('web/.theme.css') }
    & "$PSScriptRoot/watch.ps1" -ModuleSession $modules -ManagedBindings:($Worker -ne 'unmanaged') -WebAssets:($Worker -ne 'native') -Build {
        param([bool]$WebOnly)
        [Console]::Out.WriteLine($(if ($WebOnly) { 'web' } else { 'native' }))
        # The parent can hold the build open while making additional edits.
        $null = [Console]::In.ReadLine()
    }
    return
}

$base = [IO.Directory]::CreateDirectory([IO.Path]::GetTempPath()).FullName
$project = Join-Path $base "dracula-web-watch-$([guid]::NewGuid().ToString('N'))"
$shell = Join-Path $PSHOME $(if ($IsWindows) { 'pwsh.exe' } else { 'pwsh' })

function Write-WatchFixture([string]$Path) {
    [IO.File]::WriteAllText("$project/$Path", [guid]::NewGuid().ToString('N'))
}
function Assert-WatchEvent([string]$Expected, [string]$Action, [switch]$Hold) {
    $quiet = $Expected -eq 'quiet'
    $timeout = if ($quiet) { 650 } else { 15000 }
    if (!$session.read.Wait($timeout)) {
        if ($quiet) { return }
        throw "$Action timed out before a $Expected build."
    }
    $line = $session.read.GetAwaiter().GetResult()
    if ($null -eq $line -or $session.child.HasExited) {
        throw "Watcher stopped during $Action. $($session.child.StandardError.ReadToEnd())"
    }
    if ($line -cne $Expected) { throw "$Action expected $Expected, received $line." }
    $session.read = $session.child.StandardOutput.ReadLineAsync()
    if (!$Hold) { $session.child.StandardInput.WriteLine('continue') }
}
function Invoke-WatchFixture([string]$Mode, [scriptblock]$Test) {
    $start = [Diagnostics.ProcessStartInfo]::new($shell)
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.WorkingDirectory = $project
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.RedirectStandardInput = $true
    foreach ($arg in '-NoLogo','-NoProfile','-NonInteractive','-File',$PSCommandPath,'-Worker',$Mode) {
        $start.ArgumentList.Add($arg)
    }
    $child = [Diagnostics.Process]::Start($start)
    try {
        $session = @{ child = $child; read = $child.StandardOutput.ReadLineAsync() }
        Assert-WatchEvent native "Initial $Mode build"
        & $Test
        Assert-WatchEvent quiet "Duplicate $Mode builds"
    } finally {
        if (!$child.HasExited) { $child.Kill($true); $child.WaitForExit() }
        $child.Dispose()
    }
}

try {
    foreach ($dir in 'app','web/dist','web/node_modules','web/.cache','dist','pkg/other') {
        $null = [IO.Directory]::CreateDirectory("$project/$dir")
    }
    Invoke-WatchFixture web {
        foreach ($path in 'web/dracula.ts','app/dracula_bindings.blood','app/dracula_assets.blood',
            'dracula_assets.blood','dist/report.json','web/node_modules/bundle.js','web/.cache/build.js',
            'web/.style.css.swp','web/main.js~','web/index.html.tmp') { Write-WatchFixture $path }
        Assert-WatchEvent quiet 'Generator writes and excluded paths'
        [IO.File]::Move("$project/web/index.html.tmp", "$project/web/index.html")
        Assert-WatchEvent web 'Atomic save'
        foreach ($path in 'web/app.css','web/dist/app.js','web/dist/logo.webp','web/component.tsx','web/.theme.css','dracula.web.json') {
            Write-WatchFixture $path
            Assert-WatchEvent web $path
        }
        [IO.File]::Move("$project/web/index.html", "$project/web/.old")
        Assert-WatchEvent web 'Rename out of watched files'
        [IO.File]::Move("$project/web/.old", "$project/web/index.html")
        Assert-WatchEvent web 'Rename into watched files'

        # Hold the worker in the callback long enough for events from both
        # sides of each move to arrive before the worker takes pending work.
        Write-WatchFixture 'app/main.blood'
        Assert-WatchEvent native 'Native source' -Hold
        [IO.File]::Move("$project/app/main.blood", "$project/web/moved.js")
        Start-Sleep -Milliseconds 350
        $session.child.StandardInput.WriteLine('continue')
        Assert-WatchEvent native 'Mixed rename' -Hold
        foreach ($path in 'web/app.css','app/contract.blood','web/app.js') { Write-WatchFixture $path }
        Start-Sleep -Milliseconds 350
        $session.child.StandardInput.WriteLine('continue')
        Assert-WatchEvent native 'Mixed saves while compiling'
        Write-WatchFixture 'pkg/other/dracula_assets.blood'
        Assert-WatchEvent native 'Unrelated source with the same basename'
    }
    Invoke-WatchFixture native {
        foreach ($path in 'web/index.html','web/app.css','web/dist/app.js') { Write-WatchFixture $path }
        Assert-WatchEvent quiet 'Web assets disabled'
        Write-WatchFixture 'web/logo.svg'
        Assert-WatchEvent native 'Legacy SVG input'
        Write-WatchFixture 'app/dracula_assets.blood'
        Assert-WatchEvent native 'Legacy Blood input'
    }
    Invoke-WatchFixture unmanaged {
        Write-WatchFixture 'web/dracula.ts'
        Assert-WatchEvent web 'User-owned script'
    }
    Write-Host 'Web-only changes, mixed edits, editor renames and native watcher compatibility passed.'
} finally {
    $dir = Get-Item -LiteralPath $project -ErrorAction SilentlyContinue
    if ($dir -and !$dir.LinkType -and $dir.Parent.FullName -eq $base.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $dir.Name -cmatch '^dracula-web-watch-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
