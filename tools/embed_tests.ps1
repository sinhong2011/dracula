#Requires -Version 7.0
# Build a tiny native ABI fixture without UI or network. The independent
# desktop host tests exercise the real scene, native controls and lifetimes.
$ErrorActionPreference = 'Stop'
$cli = Join-Path $PSScriptRoot '../dracula.ps1'
$embed = Join-Path $PSScriptRoot 'embed.ps1'
$compiler = $env:BLOOD_EXE
if (!$compiler -and $IsWindows) { $compiler = "$env:LOCALAPPDATA/Programs/Blood-0.0.26/bin/blood.exe" }
if (!$compiler -or !(Test-Path -LiteralPath $compiler -PathType Leaf)) {
    $compiler = (Get-Command blood -CommandType Application | Select-Object -First 1).Source
}
$compiler = (Resolve-Path -LiteralPath $compiler).ProviderPath
if ($IsWindows) {
    $platform = 'windows-x64'
    $binary = 'dracula_view.dll'
    $adapter = 'dracula_win.c'
    $hostSource = 'examples/windows.c'
} elseif ($IsMacOS) {
    $platform = 'macos-arm64'
    $binary = 'libdracula_view.dylib'
    $adapter = 'dracula_mac.m'
    $hostSource = 'examples/macos.m'
} elseif ($IsLinux) {
    $platform = 'linux-x64'
    $binary = 'libdracula_view.so'
    $adapter = 'dracula_gtk.c'
    $hostSource = 'examples/linux.c'
} else { throw 'Use an SDK host to test embedding.' }
$manifest = @'
Package {
    name: "demo"
    version: "0.1.0"
    caps: []
    ffi: Ffi { symbols: ["dracula_embed_*"] }
    deps: []
}
'@
$source = @'
namespace demo
@export("dracula_embed_abi")
pub fn abi() -> u32 { 1u32 }
@export("dracula_embed_open")
pub fn open(_msg: [u8]) -> u64 { 1u64 }
@export("dracula_embed_close")
pub fn close(_id: u64) -> u32 { 1u32 }
@export("dracula_embed_input")
pub fn input(_id: u64, _kind: u32, _x: f32, _y: f32, _dx: f32, _dy: f32,
    _key: u32, _mods: u32, _text: [u8]) -> u32 { 1u32 }
@export("dracula_embed_frame")
pub fn frame(_id: u64, _w: u32, _h: u32, _scale: u32, _time: u64) -> u64 { 0u64 }
@export("dracula_embed_pixels")
pub fn pixels(_id: u64, mut _out: [u8]) -> u64 { 0u64 }
@export("dracula_embed_call")
pub fn call(_id: u64, _request: [u8], mut _out: [u8]) -> i32 { -1i32 }
@export("dracula_embed_take")
pub fn take(_id: u64, mut _out: [u8]) -> i32 { 0i32 }
@export("dracula_embed_active")
pub fn active(_id: u64) -> u32 { 0u32 }
'@

function Assert-DraculaEmbedRejected([string]$Expected) {
    try { & $embed -Workspace $project -Compiler $compiler }
    catch {
        if ($_.Exception.Message -notmatch $Expected) { throw }
        return
    }
    throw "Expected embed rejection matching $Expected."
}

$before = $env:BLOOD_TOOLCHAIN
$leaf = "dracula-embed-$([guid]::NewGuid().ToString('N'))"
$base = Get-Item -LiteralPath ([IO.Path]::GetTempPath())
$work = (New-Item -ItemType Directory -Path "$($base.FullName)/$leaf").FullName
$project = "$work/Host SDK"
$target = "$project/dist/embed/$platform"
try {
    $env:BLOOD_TOOLCHAIN = 'local'
    # A standalone root package may have only exports. The generated form
    # under app/ can also provide an entry for the regular run command.
    foreach ($rootPackage in $true,$false) {
        $dir = if ($rootPackage) { "$work/Root" } else { "$project/app" }
        $null = [IO.Directory]::CreateDirectory($dir)
        $folder = if ($rootPackage) { $dir } else { $project }
        $member = if ($rootPackage) { '.' } else { 'app' }
        $file = if ($rootPackage) { $manifest }
            else { $manifest.Replace('name: "demo"','name: "demo"' + [char]10 + '    entry: "demo.main"') }
        [IO.File]::WriteAllText("$dir/package.blood", $file)
        $main = if ($rootPackage) { $source } else { $source + [char]10 + 'pub fn main() -> u8 { 0u8 }' }
        [IO.File]::WriteAllText("$dir/main.blood", $main)
        [IO.File]::WriteAllText("$folder/workspace.blood", 'Workspace { members: ["' + $member + '"], toolchain: "0.0.26" }')
        [IO.File]::WriteAllText("$folder/package.lock", 'Lock { deps: [] }')
        [IO.File]::WriteAllText("$folder/LICENSE", 'Example app license')
        & $cli embed --project $folder
        if ($LASTEXITCODE) { throw 'Embedding through the public CLI failed.' }
        foreach ($name in 'dracula.h','dracula_internal.h','dracula_host.c','dracula_abi.h',$adapter,$binary,
                          $hostSource,'LICENSE','.dracula-embed.sha256') {
            if (!(Get-Item -Force -LiteralPath "$folder/dist/embed/$platform/$name").Length) {
                throw "Missing SDK artifact $name."
            }
        }
        if ((Get-FileHash -LiteralPath "$folder/dist/embed/$platform/LICENSE").Hash -ne
            (Get-FileHash -LiteralPath "$PSScriptRoot/../LICENSE").Hash) { throw 'Wrong license in SDK.' }
    }
    if ($IsWindows -and ($env:VSCMD_ARG_TGT_ARCH -ne 'x64' -or !$env:LIB)) {
        $vs = & "$([Environment]::GetFolderPath('ProgramFilesX86'))/Microsoft Visual Studio/Installer/vswhere.exe" -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
        & "$vs/Common7/Tools/Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation | Out-Null
        $env:Path = "$env:ProgramFiles/LLVM/bin;$env:Path"
    }
    [IO.File]::WriteAllText("$target/foreign", 'keep')
    # The project-local command has a separate app-owned LICENSE.
    $null = [IO.Directory]::CreateDirectory("$project/pkg/dracula")
    $null = [IO.Directory]::CreateDirectory("$project/tools")
    [IO.File]::Copy("$PSScriptRoot/../LICENSE", "$project/pkg/dracula/LICENSE")
    [IO.File]::Copy($embed, "$project/tools/embed.ps1")
    [IO.File]::Copy("$PSScriptRoot/linux.ps1", "$project/tools/linux.ps1")
    & "$PSScriptRoot/embed-copy.ps1" -Target $project
    & "$project/tools/embed.ps1" -Workspace $project -Compiler $compiler -Release
    if ((Get-FileHash -LiteralPath "$target/LICENSE").Hash -ne
        (Get-FileHash -LiteralPath "$project/pkg/dracula/LICENSE").Hash) { throw 'SDK copied the app license.' }
    if (![IO.File]::ReadAllText("$target/foreign").Equals('keep')) { throw 'Rebuild changed another file.' }
    $hash = (Get-FileHash -LiteralPath "$target/$binary").Hash

    if ($IsLinux) {
        # A valid ABI and launch program alone are insufficient for UI apps.
        # A local dependency with no renderer simulates missing GPU headers.
        $stub = "$project/pkg/dracula"
        [IO.File]::WriteAllText("$stub/package.blood", 'Package { name: "dracula", version: "0.1.0", caps: [], deps: [] }')
        [IO.File]::WriteAllText("$stub/stub.blood", 'namespace dracula' + [char]10 + 'pub fn stub() -> bool { true }')
        $workspace = [IO.File]::ReadAllText("$project/workspace.blood")
        [IO.File]::WriteAllText("$project/workspace.blood", $workspace.Replace('["app"]', '["app","pkg/dracula"]'))
        [IO.File]::WriteAllText("$project/app/package.blood", $file.Replace('deps: []','deps: [Dep { name: "dracula" }]'))
        try { Assert-DraculaEmbedRejected 'wgpu-native 29' }
        finally {
            [IO.File]::WriteAllText("$project/app/package.blood", $file)
            [IO.File]::WriteAllText("$project/workspace.blood", $workspace)
        }
        if ((Get-FileHash -LiteralPath "$target/$binary").Hash -ne $hash) { throw 'Published a view without its renderer.' }
    }

    [IO.File]::WriteAllText("$project/app/main.blood", $main.Replace('dracula_embed_take','dracula_embed_other'))
    Assert-DraculaEmbedRejected 'Missing export dracula_embed_take'
    [IO.File]::WriteAllText("$project/app/main.blood", $main.Replace('mut _out: [u8]', '_out: [u8]'))
    Assert-DraculaEmbedRejected 'Wrong ABI for dracula_embed_'
    [IO.File]::WriteAllText("$project/app/main.blood", $main)

    # A running Windows host can prevent the last file from moving. The
    # installer must put back every preceding file before reporting failure.
    if ($IsWindows) {
        $lock = [IO.File]::Open("$target/$binary",'Open','Read','Read')
        try { Assert-DraculaEmbedRejected 'Move' }
        finally { $lock.Dispose() }
        & $embed -Workspace $project -Compiler $compiler -Release
        $hash = (Get-FileHash -LiteralPath "$target/$binary").Hash
    }

    [IO.File]::AppendAllText("$target/$hostSource", [char]10 + '// hand edit')
    Assert-DraculaEmbedRejected 'Local edits'
    if (![IO.File]::ReadAllText("$target/$hostSource").EndsWith('// hand edit')) { throw 'Changed a local edit.' }
    [IO.File]::Delete("$target/.dracula-embed.sha256")
    Assert-DraculaEmbedRejected 'unmanaged SDK'
    if ((Get-FileHash -LiteralPath "$target/$binary").Hash -ne $hash) { throw 'Changed SDK on failed publication.' }
    if (Get-ChildItem -Force -LiteralPath "$project/dist/embed" | Where-Object Name -ne $platform) {
        throw 'Embed staging directory or lock leaked.'
    }
    $project = "$work/Linked"
    $null = [IO.Directory]::CreateDirectory($project)
    foreach ($name in 'workspace.blood','package.blood') {
        [IO.File]::Copy("$work/Root/$name", "$project/$name")
    }
    $kind = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
    $null = New-Item -ItemType $kind -Path "$project/dist" -Target "$work/Root"
    try { Assert-DraculaEmbedRejected 'regular SDK path' }
    finally { Remove-Item -LiteralPath "$project/dist" -Force }
    Write-Host 'Embedded SDK CLI, ABI validation, rebuilds and local edit protection passed.'
} finally {
    $env:BLOOD_TOOLCHAIN = $before
    $item = Get-Item -LiteralPath $work -Force
    if (!$item.LinkType -and $item.Parent.FullName -eq $base.FullName.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $item.Name -ceq $leaf) {
        Remove-Item -LiteralPath $item.FullName -Recurse -Force
    }
}
