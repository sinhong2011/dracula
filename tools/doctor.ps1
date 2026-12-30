#Requires -Version 7.0
param([string]$Compiler,[string]$RequiredVersion)
$ErrorActionPreference = 'Stop'
$issues = [Collections.Generic.List[string]]::new()
function Test-DraculaTool([string]$Name,[string]$Instruction) {
    $tool = Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($tool) { Write-Host "[ok] $Name  $($tool.Source)" }
    else { $issues.Add("$Name is missing. $Instruction") }
}
Write-Host "[ok] PowerShell $($PSVersionTable.PSVersion) on $([Runtime.InteropServices.RuntimeInformation]::OSDescription)"
$install = "Install Blood $RequiredVersion from https://github.com/anomalyco/blood/releases/tag/v$RequiredVersion and set BLOOD_EXE to the compiler path."
try {
    if (!$Compiler) { $Compiler = (Get-Command blood -CommandType Application | Select-Object -First 1).Source }
    if (!(Test-Path -LiteralPath $Compiler -PathType Leaf)) { throw "No compiler at $Compiler" }
    $version = & $Compiler --version 2>&1 | Out-String
    if ($LASTEXITCODE -or !$version.StartsWith("blood $RequiredVersion ")) { throw "Expected blood $RequiredVersion. Got $($version.Trim())" }
    Write-Host "[ok] $($version.Trim())  $Compiler"
} catch { $issues.Add("Blood unavailable. $install $($_.Exception.Message)") }
Test-DraculaTool git 'Install Git and add it to PATH to fetch Blood packages.'
if ($IsWindows) {
    $builder = 'Install Visual Studio Build Tools with Desktop development with C++ and the Windows SDK.'
    try {
        if ($env:VSCMD_ARG_TGT_ARCH -ne 'x64' -or !$env:LIB) {
            $where = Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Microsoft Visual Studio\Installer\vswhere.exe'
            $vs = & $where -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
            if (!$vs) { throw 'Missing VS' }
            & "$vs\Common7\Tools\Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation | Out-Null
        }
        if (!$env:WindowsSDKVersion -or !(Test-Path -LiteralPath "$env:WindowsSdkDir/Include/$env:WindowsSDKVersion/um/Windows.h")) {
            $issues.Add("Missing Windows SDK headers. $builder")
        } else { Write-Host "[ok] Windows SDK $env:WindowsSDKVersion" }
        Test-DraculaTool editbin.exe $builder
    } catch { $issues.Add($builder) }
    $env:PATH = "$env:ProgramFiles\LLVM\bin;$env:PATH"
    Test-DraculaTool clang.exe 'Install LLVM and add its bin directory to PATH.'
    Test-DraculaTool lld-link.exe 'Install LLVM with LLD.'
} elseif ($IsMacOS) {
    Test-DraculaTool clang 'Run xcode-select --install.'
    try {
        $sdk = & xcrun --sdk macosx --show-sdk-path 2>$null
        if ($LASTEXITCODE -or !$sdk) { throw 'Missing SDK' }
        Write-Host "[ok] macOS SDK  $sdk"
    } catch { $issues.Add('Install Xcode Command Line Tools with xcode-select --install.') }
} elseif ($IsLinux -and [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture -eq 'X64') {
    $hint = 'See docs/linux.md for the Linux x64 toolchain.'
    Test-DraculaTool clang $hint
    Test-DraculaTool readelf 'Install binutils.'
    Test-DraculaTool pkg-config $hint
    foreach ($file in '/usr/local/include/webgpu/webgpu.h','/usr/local/include/webgpu/wgpu.h','/usr/local/lib/libwgpu_native.so') {
        if (Test-Path -LiteralPath $file -PathType Leaf) { Write-Host "[ok] $file" }
        else { $issues.Add("Missing $file from wgpu-native 29. $hint") }
    }
    if (Get-Command pkg-config -CommandType Application -ErrorAction SilentlyContinue) {
        foreach ($lib in 'wayland-client','xcb','xkbcommon','freetype2','harfbuzz','fontconfig') {
            & pkg-config --exists $lib
            if ($LASTEXITCODE) { $issues.Add("Install development files for $lib. $hint") }
        }
        & pkg-config --atleast-version=4.14 gtk4
        if ($LASTEXITCODE) { Write-Host '[optional] Install GTK 4.14 development headers to build the GTK host.' }
        else { Write-Host '[ok] GTK 4.14+ for embedding' }
        & pkg-config --atleast-version=2.42 webkitgtk-6.0
        if ($LASTEXITCODE) { Write-Host '[optional] Install libwebkitgtk-6.0-dev for Linux WebUI. Otherwise previews fall back to native content.' }
        else { Write-Host '[ok] WebKitGTK 6.0 for WebUI' }
        & pkg-config --exists sqlite3
        if ($LASTEXITCODE) { Write-Host '[optional] Install libsqlite3-dev to build dracula.sqlite and run the full workspace tests.' }
        else { Write-Host '[ok] SQLite 3 for dracula.sqlite' }
    }
    if (!(Get-Command patchelf -CommandType Application -ErrorAction SilentlyContinue)) {
        Write-Host '[optional] Install patchelf for relocatable packages and embed SDKs.'
    }
} else { $issues.Add('The desktop kits target Windows x64, macOS arm64 and Linux x64.') }
if ($issues.Count) {
    foreach ($issue in $issues) { [Console]::Error.WriteLine("[fix] $issue") }
    exit 1
}
Write-Host 'Ready. Try dracula new MyApp --template minimal --run'
exit 0
