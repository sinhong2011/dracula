#Requires -Version 7.0
# Native UI code can link with stubs when WebGPU headers are absent.
function Assert-DraculaLinuxRenderer([string]$Library) {
    # Blood's Linux UI can link without WebGPU headers, leaving an unusable
    # renderer. Check the ELF imports without executing the app in the CLI.
    $reader = Get-Command readelf -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (!$reader) { throw 'Install binutils for readelf to verify the Linux view. See docs/linux.md.' }
    $elf = & $reader.Source --wide --dynamic --dyn-syms $Library
    if ($LASTEXITCODE) { throw 'Cannot inspect the Linux UI binary.' }
    if (!($elf -cmatch '\(NEEDED\).*\[libwgpu_native\.so(?:\.\d+)*\]') -or
        !($elf -cmatch '\bUND\s+wgpuCreateInstance(?:@|\s|$)')) {
        throw 'Linux UI builds need wgpu-native 29. Install headers in /usr/local/include/webgpu and libwgpu_native.so in /usr/local/lib, then rebuild. See docs/linux.md.'
    }
}

# Use a private copy of the matching release runtime in the staged artifact.
# Patchelf never operates on the developer's program or system library.
function Copy-DraculaLinuxRenderer {
    param([string]$Binary, [string]$LibraryDir, [string]$NoticeDir, [string]$RunPath)
    Assert-DraculaLinuxRenderer $Binary
    $runtime = '/usr/local/lib/libwgpu_native.so'
    $tool = Get-Command patchelf -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (!$tool) { throw 'Install patchelf to package a relocatable Linux program or embed SDK.' }
    $null = [IO.Directory]::CreateDirectory($LibraryDir)
    $copy = Join-Path $LibraryDir 'libwgpu_native.so'
    [IO.File]::Copy($runtime, $copy)
    if ((Get-FileHash -LiteralPath $copy).Hash -ne 'be0d8270dd9d78e1039eeb413ee21be8a89776a752e56d6b0f57eefbbc2d749c') {
        throw "Expected the pinned wgpu-native 29.0.1.1 Linux x86_64 release in $runtime. See docs/linux.md."
    }
    [IO.File]::Copy("$PSScriptRoot/wgpu-LICENSE.txt", "$NoticeDir/wgpu-LICENSE.txt")
    & $tool.Source --set-rpath $RunPath $Binary
    if ($LASTEXITCODE) { throw 'Cannot configure the Linux runtime search path.' }
    $actual = & $tool.Source --print-rpath $Binary
    if ($LASTEXITCODE -or $actual -cne $RunPath) { throw 'Unexpected Linux runtime search path.' }
}
