#Requires -Version 7.0
param(
    [string]$Command, [string]$Entry, [switch]$Release,
    [string]$Workspace = (Split-Path $PSScriptRoot -Parent),
    [switch]$BuildProfile, [switch]$Json, [switch]$DryRun, [switch]$All, [switch]$Watch, [switch]$ViaClang,
    [string]$PreviewBinary, [switch]$Offline,
    [switch]$Installer, [switch]$Sign, [switch]$Notarize, [switch]$Updates
)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $Workspace
if ($Command -eq 'package') {
    if ($IsLinux -and $Updates) { throw '--updates currently supports Windows and macOS.' }
    . "$PSScriptRoot/signing.ps1"
    Assert-DraculaSigning -Sign:$Sign -Notarize:$Notarize
}
$version = '0.0.26'
$env:BLOOD_TOOLCHAIN = 'local'
if ($ViaClang) {
    if ($IsWindows) { $env:BLOOD_WIN_DIRECT_LLD = '0' }
    else { $env:BLOOD_DIRECT_LD = '0' }
}
$compiler = $env:BLOOD_EXE
if (!$compiler -and $IsWindows) {
    $local = "$env:LOCALAPPDATA\Programs\Blood-$version\bin\blood.exe"
    if (Test-Path -LiteralPath $local) { $compiler = $local }
}
if ($Command -eq 'doctor') {
    & "$PSScriptRoot/doctor.ps1" -Compiler $compiler -RequiredVersion $version
    exit $LASTEXITCODE
}
if (!$compiler) { $compiler = (Get-Command blood -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source }
if (!$compiler -or !(Test-Path -LiteralPath $compiler -PathType Leaf)) {
    throw "Blood $version not found. Set BLOOD_EXE, or run dracula doctor for setup instructions."
}
$compiler = (Resolve-Path -LiteralPath $compiler).Path
$banner = & $compiler --version 2>&1 | Out-String
if ($LASTEXITCODE -or !$banner.StartsWith("blood $version ")) {
    throw "Blood $version is required. Point BLOOD_EXE to the compiler. Found $banner"
}
if ($Command -eq 'fetch') { & $compiler pkg fetch; exit $LASTEXITCODE }
if ($Command -eq 'cache') {
    & "$PSScriptRoot/cache.ps1" -Action $Entry -Compiler $compiler -DryRun:$DryRun -All:$All -Json:$Json
    exit 0
}
if ($IsWindows) {
    if ($env:VSCMD_ARG_TGT_ARCH -ne 'x64' -or !$env:LIB) {
        $vswhere = Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Microsoft Visual Studio\Installer\vswhere.exe'
        $vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
        if (!$vs) { throw 'Install Visual Studio x64 C++ Build Tools and the Windows SDK.' }
        & "$vs\Common7\Tools\Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation | Out-Null
    }
    $env:Path = "$env:ProgramFiles\LLVM\bin;$env:Path"
}
$mode = if ($Release) { '--release' } else { '--dev' }
function Sync-DraculaContract {
    # Use only the kit's reader. The project contributes data, never a script.
    if ((Test-Path -LiteralPath "$Workspace/dracula.bridge.json" -PathType Leaf) -or
        (Test-Path -LiteralPath "$Workspace/app/dracula_bindings.blood" -PathType Leaf) -or
        (Test-Path -LiteralPath "$Workspace/dracula_bindings.blood" -PathType Leaf)) {
        & "$PSScriptRoot/bindings.ps1" -Managed -Check:(!$Watch) 6>$null
    }
}
$assets = Test-Path -LiteralPath "$Workspace/dracula.web.json" -PathType Leaf
$modules = if ($Watch) { @{} }
$appDir = if (Test-Path -LiteralPath "$Workspace/app/package.blood") { "$Workspace/app" } else { $Workspace }
function Sync-DraculaAssets([switch]$Check, [switch]$PassThru) {
    if ($assets -or (Test-Path -LiteralPath "$appDir/dracula_assets.blood")) {
        & "$PSScriptRoot/assets.ps1" -Root $Workspace -Managed -Check:$Check -PassThru:$PassThru -ModuleSession $modules
    }
}
if ($Command -eq 'embed') {
    Sync-DraculaContract
    Sync-DraculaAssets -Check
    & "$PSScriptRoot/embed.ps1" -Workspace $Workspace -Compiler $compiler -Release:$Release
    return
}
if ($Command -in 'check','lint','test') {
    Sync-DraculaContract
    Sync-DraculaAssets -Check
}
switch ($Command) {
    'check' { & $compiler check --frozen; exit $LASTEXITCODE }
    'lint'  { & $compiler lint --frozen; exit $LASTEXITCODE }
    'test'  { & $compiler test --engine native --frozen $mode; exit $LASTEXITCODE }
    'ui-review' {
        # The review adapter supplies a Blood entry and a private output path.
        & $compiler build $Entry --frozen --dev -o $PreviewBinary
        exit $LASTEXITCODE
    }
    'preview' { $Entry = 'starter.preview' }
}
$name = if ($Entry -eq 'app') { Split-Path (Get-Location).Path -Leaf } else { $Entry }
$live = $assets -and $Command -eq 'dev' -and (Test-Path -LiteralPath "$appDir/dev.blood" -PathType Leaf) -and
    ((Get-Content -LiteralPath "$appDir/dev.blood" -Raw) -cmatch ('(?m)^namespace\s+' + [regex]::Escape($Entry) + '\.dev\s*$'))
# A simultaneous package must never pick up a development entry point.
if ($live) { $name += '-web-dev' }
$report = Join-Path $PWD "dist/$name.profile.json"
if ($IsWindows) { $name += '.exe' }
$null = [IO.Directory]::CreateDirectory((Join-Path $PWD 'dist'))
$binary = Join-Path $PWD "dist/$name"
if ($Command -eq 'package') {
    $dist = Get-Item -LiteralPath (Split-Path -Parent $binary)
    if ($dist.LinkType) { throw 'Expected a regular dist directory for packaging.' }
}
# An app that explicitly depends on dracula.web needs the SDK at compile
# time and its signed loader next to the executable. A plain Blood build
# without the SDK still uses the portable native-only fallback.
$webView = $false
if ($IsWindows -and $Command -in 'build','run','dev','package') {
    $appManifest = if (Test-Path -LiteralPath "$Workspace/app/package.blood") { "$Workspace/app/package.blood" }
        elseif (Test-Path -LiteralPath "$Workspace/package.blood") { "$Workspace/package.blood" }
        else { "$Workspace/examples/$Entry/package.blood" }
    if ((Test-Path -LiteralPath $appManifest) -and
        ((Get-Content -Raw -LiteralPath $appManifest) -replace '(?m)//[^\r\n]*','') -match 'Dep\s*\{[^{}]*\bname:\s*"dracula\.web"') {
        & "$PSScriptRoot/webview2.ps1" -Destination (Split-Path -Parent $binary) -Offline:$Offline
        $webView = $true
    }
}
function Invoke-DraculaBuild([hashtable]$Preview) {
    Sync-DraculaContract
    if ($live) { $Preview.pack = (Sync-DraculaAssets -PassThru).Pack }
    else { Sync-DraculaAssets }
    $target = if ($live) { "$Entry.dev.main" } else { "$Entry.main" }
    $buildArgs = @('build', $target, '--frozen', $mode, '-o', $binary)
    if ($BuildProfile) {
        # The profile shares stderr with compiler and linker diagnostics.
        $raw = $null
        & $compiler @buildArgs --self-profile-json 2>&1 | ForEach-Object {
            foreach ($line in ($_.ToString() -split '\r?\n')) {
                if ($line -match '^\s*\{"profile":') { $raw = $line }
                elseif ($line -and !($Json -and $line -like 'ok: built *')) { [Console]::Error.WriteLine($line) }
            }
        }
    } else {
        & $compiler @buildArgs
    }
    if ($LASTEXITCODE) { if ($Watch) { throw "Process exited with code $LASTEXITCODE." }; exit $LASTEXITCODE }
    if ($IsLinux -and $Command -in 'build','run','dev','gallery','preview') {
        . "$PSScriptRoot/linux.ps1"
        Assert-DraculaLinuxRenderer $binary
    }
    if ($IsWindows -and $Command -ne 'preview') {
        & editbin.exe /NOLOGO /SUBSYSTEM:WINDOWS $binary
        if ($LASTEXITCODE) { if ($Watch) { throw "Process exited with code $LASTEXITCODE." }; exit $LASTEXITCODE }
    }
    if ($BuildProfile) {
        if (!$raw) { throw 'Blood did not return a compiler profile.' }
        $metrics = $raw | ConvertFrom-Json
        [IO.File]::WriteAllText($report, $raw + [Environment]::NewLine)
        if ($Json) { Write-Output $raw; return }
        Write-Host ('Blood   {0:N2} s    {1}    {2}' -f ($metrics.wall_ns / 1e9), $mode, $binary)
        foreach ($row in $metrics.stages) {
            if ($row.calls -and $row.stage -in 'check','emit','clang','lib_llvm','link') {
                if ($row.stage -eq 'link') {
                    Write-Host ('  link       {0,9:N1} ms   includes native dependencies' -f ($row.exclusive_ns / 1e6))
                } else {
                    Write-Host ('  {0,-10} {1,9:N1} ms   {2} hits   {3} misses' -f $row.stage, ($row.exclusive_ns / 1e6), $row.hits, $row.misses)
                }
            }
        }
        if ($metrics.emit.artifact_hit) { Write-Host 'Reused the finished executable.' }
        elseif ($null -ne $metrics.emit.compiled) { Write-Host "Native objects compiled: $($metrics.emit.compiled)" }
        Write-Host "Profile saved to $report"
    }
}
function Send-DraculaAssets([hashtable]$Session) {
    $snapshot = Sync-DraculaAssets -PassThru
    # A parallel build may already have updated dracula_assets.blood. Only
    # this child knows which complete snapshot it received most recently.
    $same = $true
    foreach ($field in 'Html','Css','Js') {
        if (![string]::Equals($Session.pack.$field, $snapshot.Pack.$field, [StringComparison]::Ordinal)) { $same = $false }
    }
    if ($same) { return }
    # Dot and newline are outside the base64 alphabet. Limit each write
    # to one bounded snapshot, even if this app stops pumping messages.
    $parts = foreach ($field in 'Html','Css','Js') {
        [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($snapshot.Pack.$field))
    }
    $packet = [Text.Encoding]::ASCII.GetBytes(($parts -join '.') + [char]10)
    $pipe = $Session.process.StandardInput.BaseStream
    $write = $pipe.WriteAsync($packet, 0, $packet.Length)
    if (!$write.Wait(10000)) {
        $Session.rebuild = $true
        throw 'WebUI is not consuming updates. The next save will restart the preview.'
    }
    $pipe.Flush()
    $Session.pack = $snapshot.Pack
}
function Stop-DraculaPreview([hashtable]$Session) {
    $child = $Session.process
    if ($child) {
        try {
            if (!$child.HasExited) {
                if (!$child.CloseMainWindow() -or !$child.WaitForExit(800)) { $child.Kill(); $child.WaitForExit() }
            }
        } finally { $child.Dispose(); $Session.process = $null }
    }
    if ($Session.file -and (Test-Path -LiteralPath $Session.file)) {
        Remove-Item -LiteralPath $Session.file -ErrorAction SilentlyContinue
        $Session.file = $null
    }
}
if ($Watch) {
    $session = @{}
    try {
        & "$PSScriptRoot/watch.ps1" -ModuleSession $modules -WebAssets:$assets -ManagedBindings:(Test-Path -LiteralPath "$Workspace/dracula.bridge.json" -PathType Leaf) -Build {
            param([bool]$WebOnly)
            if ($WebOnly -and $live -and !$session.rebuild -and $session.process -and !$session.process.HasExited) {
                Send-DraculaAssets $session
                return
            }
            $session.rebuild = $true
            Invoke-DraculaBuild $session
            if ($Command -eq 'dev') {
                # Do not lock the compiler's target on Windows. A failed build
                # leaves the previous, still working instance alone.
                $ext = [IO.Path]::GetExtension($binary)
                $runPath = Join-Path (Split-Path $binary -Parent) "dracula-dev-$([guid]::NewGuid().ToString('N'))$ext"
                [IO.File]::Copy($binary, $runPath)
                Stop-DraculaPreview $session
                $session.file = $runPath
                $start = [Diagnostics.ProcessStartInfo]::new($runPath)
                $start.UseShellExecute = $false
                $start.WorkingDirectory = $Workspace
                $start.RedirectStandardInput = $live
                $session.process = [Diagnostics.Process]::Start($start)
                [Console]::Error.WriteLine("Started $name (pid $($session.process.Id)).")
                $session.rebuild = $false
            }
        }
    } finally {
        try { Stop-DraculaPreview $session }
        finally {
            if ($modules.Worker) {
                . "$PSScriptRoot/web-pack.ps1"
                Stop-DraculaModuleWorker $modules
            }
        }
    }
    return
}
if ($Command -eq 'package') {
    # Never sign an output that another build or a dev session can replace.
    $scratch = Join-Path $dist.FullName "release-$([guid]::NewGuid().ToString('N'))"
    $null = New-Item -ItemType Directory -Path $scratch
    $binary = Join-Path $scratch $name
    try {
        Invoke-DraculaBuild
        & "$PSScriptRoot/package.ps1" -Binary $binary -Workspace $Workspace -Entry $Entry -WebView:$webView `
            -Installer:$Installer -Sign:$Sign -Notarize:$Notarize -Updates:$Updates -ExportBinary
    } finally {
        $dir = Get-Item -LiteralPath $scratch -Force
        if (!$dir.LinkType -and $dir.Parent.FullName -eq $dist.FullName -and $dir.Name -match '^release-[a-f0-9]{32}$') {
            Remove-Item -LiteralPath $dir.FullName -Recurse -Force
        }
    }
    return
}
Invoke-DraculaBuild
if ($Command -eq 'preview') { Set-Location -LiteralPath dist }
if ($Command -in 'run','preview','gallery') {
    & $binary | Out-Host
    exit $LASTEXITCODE
}
