#Requires -Version 7.0
# Build from a user's installed template and exercise only the emitted SDK.
# The host creates its own controls and window. Input stays in that process.
param([string]$Cli = (Join-Path $PSScriptRoot '../dracula.ps1'))
$ErrorActionPreference = 'Stop'
if (!$IsWindows -and !$IsMacOS) { throw 'Use Windows x64 or Apple silicon macOS.' }
$root = [IO.Path]::GetTempPath()
$job = 'dracula-host-' + [guid]::NewGuid().ToString('N')
$work = (New-Item -ItemType Directory -Path (Join-Path $root $job)).FullName
$project = Join-Path $work 'Hosted Counter'
$platform = if ($IsWindows) { 'windows-x64' } else { 'macos-arm64' }
$binary = if ($IsWindows) { 'dracula_view.dll' } else { 'libdracula_view.dylib' }
$example = if ($IsWindows) { 'counter.exe' } else { 'counter' }
$probe = if ($IsWindows) { 'test-core.exe' } else { 'test-core' }
$prefix = "$project/dist/embed/$platform"
$kit = Join-Path $work 'Host SDK 字'
try {
    & $Cli new $project --template embed --offline
    if ($LASTEXITCODE -or !(Test-Path -LiteralPath "$project/app/exports.blood")) { throw 'Failed to create embed project.' }
    # Local and installed launchers must both accept a managed project.
    & "$project/dracula.ps1" embed
    if ($LASTEXITCODE -or !(Test-Path -LiteralPath "$prefix/$binary")) { throw 'Local SDK build failed.' }
    & $Cli embed --release --project $project
    if ($LASTEXITCODE) { throw 'Release build failed.' }
    $null = New-Item -ItemType Directory -Path "$kit/examples"
    $files = 'dracula_abi.h','dracula.h','dracula_internal.h','dracula_host.c',$binary,'LICENSE'
    $files += if ($IsWindows) { 'dracula_win.c','examples/windows.c' } else { 'dracula_mac.m','examples/macos.m' }
    foreach ($name in $files) {
        Copy-Item -LiteralPath "$prefix/$name" -Destination "$kit/$name"
    }
    if ($IsWindows -and ($env:VSCMD_ARG_TGT_ARCH -ne 'x64' -or !$env:LIB)) {
        $vs = & "$([Environment]::GetFolderPath('ProgramFilesX86'))/Microsoft Visual Studio/Installer/vswhere.exe" -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
        if (!$vs) { throw 'Visual Studio x64 tools not found.' }
        & "$vs/Common7/Tools/Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation | Out-Null
        $env:Path = "$env:ProgramFiles/LLVM/bin;$env:Path"
    }
    Push-Location -LiteralPath $kit
    try {
        $flags = '-std=c11','-Wall','-Wextra','-Werror','-O2','-I.','dracula_host.c','-o',$example
        if ($IsWindows) {
            & clang @flags dracula_win.c examples/windows.c -luser32 -lgdi32 -limm32 -lshell32
        } else {
            & /usr/bin/codesign --verify --strict ./$binary
            if ($LASTEXITCODE) { throw 'Mac library verification failed.' }
            & clang @flags -fobjc-arc dracula_mac.m examples/macos.m -framework AppKit -framework CoreGraphics
        }
        if ($LASTEXITCODE) { throw 'Unable to build example from SDK.' }
        $probeFlags = '-std=c11','-Wall','-Wextra','-Werror','-O2','-I.','dracula_host.c','-o',$probe
        if ($IsWindows) { $probeFlags += '-lshell32' }
        & clang @probeFlags "$PSScriptRoot/embed_core_tests.c"
        if ($LASTEXITCODE) { throw 'Unable to build host core test.' }
    } finally { Pop-Location }
    foreach ($program in $probe,$example) {
        $start = [Diagnostics.ProcessStartInfo]::new((Join-Path $kit $program))
        $start.UseShellExecute = $false
        $start.WorkingDirectory = $kit
        $start.ArgumentList.Add((Join-Path $kit $binary))
        if ($program -eq $example) { $start.ArgumentList.Add('--test') }
        $child = [Diagnostics.Process]::Start($start)
        try {
            if (!$child.WaitForExit(60000)) { throw 'Embedded host did not exit within 60 seconds.' }
            if ($child.ExitCode) { throw "Native host test failed ($($child.ExitCode))." }
        } finally {
            if (!$child.HasExited) { $child.Kill($true); $child.WaitForExit() }
            $child.Dispose()
        }
    }
    Write-Host "Standalone $platform host passed from the relocated release SDK."
} finally {
    $folder = Get-Item -LiteralPath $work -Force
    if (!$folder.LinkType -and $folder.Parent.FullName -eq $root.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $folder.Name -ceq $job) {
        Remove-Item -LiteralPath $folder.FullName -Recurse -Force
    }
}
