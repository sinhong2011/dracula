#Requires -Version 7.0
param(
    [string]$Command, [string]$Entry, [switch]$Release,
    [string]$Workspace = (Split-Path $PSScriptRoot -Parent),
    [switch]$BuildProfile, [switch]$Json, [switch]$DryRun, [switch]$All, [switch]$Watch, [switch]$ViaClang
)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $Workspace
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
if (!$compiler) { $compiler = (Get-Command blood -CommandType Application).Source }
$compiler = (Resolve-Path -LiteralPath $compiler).Path
$banner = & $compiler --version 2>&1 | Out-String
if ($LASTEXITCODE -or !$banner.StartsWith("blood $version ")) {
    throw "Blood $version is required. Point BLOOD_EXE to the compiler. Found $banner"
}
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
    if ($Command -eq 'doctor') { $null = Get-Command lld-link.exe,editbin.exe }
}
$mode = if ($Release) { '--release' } else { '--dev' }
switch ($Command) {
    'doctor' {
        $clang = (Get-Command clang -CommandType Application | Select-Object -First 1).Source
        Write-Host "$($banner.Trim()) at $compiler"
        Write-Host "clang at $clang"
        if ($IsWindows) { Write-Host "Windows SDK $env:WindowsSDKVersion" }
        exit 0
    }
    'fetch' { & $compiler pkg fetch; exit $LASTEXITCODE }
    'check' { & $compiler check --frozen; exit $LASTEXITCODE }
    'lint'  { & $compiler lint --frozen; exit $LASTEXITCODE }
    'test'  { & $compiler test --engine native --frozen $mode; exit $LASTEXITCODE }
    'preview' { $Entry = 'starter.preview' }
}
$name = if ($Entry -eq 'app') { Split-Path (Get-Location).Path -Leaf } else { $Entry }
$report = Join-Path $PWD "dist/$name.profile.json"
if ($IsWindows) { $name += '.exe' }
$null = [IO.Directory]::CreateDirectory((Join-Path $PWD 'dist'))
$binary = Join-Path $PWD "dist/$name"
function Invoke-DraculaBuild {
    $buildArgs = @('build', "$Entry.main", '--frozen', $mode, '-o', $binary)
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
if ($Watch) {
    & "$PSScriptRoot/watch.ps1" -Build { Invoke-DraculaBuild }
    return
}
Invoke-DraculaBuild
if ($Command -eq 'preview') { Set-Location -LiteralPath dist }
if ($Command -in 'run','preview') {
    & $binary | Out-Host
    exit $LASTEXITCODE
}
