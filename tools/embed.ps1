#Requires -Version 7.0
# Called by blood.ps1 after the pinned toolchain and platform SDK are ready.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Workspace,
    [Parameter(Mandatory)][string]$Compiler,
    [switch]$Release
)
$ErrorActionPreference = 'Stop'

function Get-DraculaEmbedItem([string]$Path, [switch]$Directory, [switch]$Create) {
    if ($Directory -and $Create -and !(Test-Path -LiteralPath $Path)) {
        $null = [IO.Directory]::CreateDirectory($Path)
    }
    $item = Get-Item -Force -LiteralPath $Path
    if ($item.LinkType -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
        $item.PSIsContainer -ne [bool]$Directory -or (!$Directory -and !$item.Length)) {
        throw "Expected a regular SDK path at $Path."
    }
    $item
}

# These signatures are called through function pointers in dracula_host.c.
# Validate the generated types, including span lengths and mutability. Never
# load a library in the CLI just to discover its interface.
function Assert-DraculaEmbedAbi([string]$Header) {
    $expected = @{
        abi    = 'uint32_t(void)'
        open   = 'uint64_t(const uint8_t *,size_t)'
        close  = 'uint32_t(uint64_t)'
        input  = 'uint32_t(uint64_t,uint32_t,float,float,float,float,uint32_t,uint32_t,const uint8_t *,size_t)'
        frame  = 'uint64_t(uint64_t,uint32_t,uint32_t,uint32_t,uint64_t)'
        pixels = 'uint64_t(uint64_t,uint8_t *,size_t)'
        call   = 'int32_t(uint64_t,const uint8_t *,size_t,uint8_t *,size_t)'
        take   = 'int32_t(uint64_t,uint8_t *,size_t)'
        active = 'uint32_t(uint64_t)'
    }
    $text = [IO.File]::ReadAllText($Header)
    foreach ($name in $expected.Keys) {
        $symbol = "dracula_embed_$name"
        $found = [regex]::Matches($text, "(?m)^extern (\w+) $symbol\(([^)]*)\);")
        if ($found.Count -ne 1) { throw "Missing export $symbol. Use the embed template's @export declarations." }
        $argsList = foreach ($arg in $found[0].Groups[2].Value.Split(',')) {
            if ($arg -ceq 'void') { 'void' }
            else { ($arg.Trim() -creplace '[A-Za-z_][A-Za-z0-9_]*$', '').TrimEnd() }
        }
        $signature = $found[0].Groups[1].Value + '(' + ($argsList -join ',') + ')'
        if ($signature -cne $expected[$name]) { throw "Wrong ABI for $symbol. Expected $($expected[$name])." }
    }
}

function Get-DraculaEmbedHashes([string]$Folder, [string[]]$Files) {
    $rows = foreach ($relative in $Files) {
        $file = Get-DraculaEmbedItem (Join-Path $Folder $relative)
        $digest = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        "$digest  $relative"
    }
    ($rows -join [char]10) + [char]10
}

# Replace only known outputs, so a separately compiled host can stay in the
# SDK folder. Ignore filenames in the checksum file, comparing its entire
# contents with hashes computed over our own fixed list instead.
function Publish-DraculaEmbed([string]$Folder, [string]$Stage, [string[]]$Files) {
    $marker = '.dracula-embed.sha256'
    $lock = [IO.FileStream]::new("$Folder.lock",'CreateNew','Write','None',1,[IO.FileOptions]::DeleteOnClose)
    $backup = Join-Path $Stage 'previous'
    $saved = @()
    $installed = @()
    try {
        $null = Get-DraculaEmbedItem $Folder -Directory -Create
        $null = Get-DraculaEmbedItem "$Folder/examples" -Directory -Create
        $null = [IO.Directory]::CreateDirectory("$backup/examples")
        $managed = Test-Path -LiteralPath "$Folder/$marker"
        if ($managed) {
            $previous = Get-DraculaEmbedItem "$Folder/$marker"
            if ($previous.Length -gt 4096 -or
                ![IO.File]::ReadAllText($previous.FullName).Equals((Get-DraculaEmbedHashes $Folder $Files))) {
                throw "Local edits in $Folder. Save them and move the old SDK before rebuilding."
            }
        }
        [IO.File]::WriteAllText("$Stage/$marker", (Get-DraculaEmbedHashes $Stage $Files))
        # Validate every destination before moving a single file.
        if (!$managed) {
            foreach ($relative in $Files) {
                if (Test-Path -LiteralPath "$Folder/$relative") {
                    throw "Refusing to overwrite unmanaged SDK file $Folder/$relative."
                }
            }
        }
        foreach ($relative in ($Files + $marker)) {
            if ($managed) {
                [IO.File]::Move("$Folder/$relative", "$backup/$relative")
                $saved += $relative
            }
            [IO.File]::Move("$Stage/$relative", "$Folder/$relative")
            $installed += $relative
        }
    } catch {
        try {
            foreach ($relative in $installed) { [IO.File]::Move("$Folder/$relative", "$Stage/$relative") }
            foreach ($relative in $saved) { [IO.File]::Move("$backup/$relative", "$Folder/$relative") }
        } catch {
            $script:preserveStage = $true
            throw "Could not restore every SDK file. Close running hosts and recover the previous files from $backup."
        }
        throw
    } finally { $lock.Dispose() }
}

$arch = [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString()
if ($IsWindows -and $arch -eq 'X64') {
    $platform = 'windows-x64'
    $binary = 'dracula_view.dll'
    $adapter = 'dracula_win.c'
    $example = 'examples/windows.c'
} elseif ($IsMacOS -and $arch -eq 'Arm64') {
    $platform = 'macos-arm64'
    $binary = 'libdracula_view.dylib'
    $adapter = 'dracula_mac.m'
    $example = 'examples/macos.m'
} elseif ($IsLinux -and $arch -eq 'X64') {
    $platform = 'linux-x64'
    $binary = 'libdracula_view.so'
    $adapter = 'dracula_gtk.c'
    $example = 'examples/linux.c'
} else { throw 'Build the embed SDK on Windows x64, macOS arm64 or Linux x64.' }

$root = (Get-DraculaEmbedItem $Workspace -Directory).FullName
$null = Get-DraculaEmbedItem "$root/workspace.blood"
$app = if (Test-Path -LiteralPath "$root/app/package.blood") {
    (Get-DraculaEmbedItem "$root/app" -Directory).FullName
} else { $root }
$manifest = Get-DraculaEmbedItem "$app/package.blood"
if ($manifest.Length -gt 64KB) { throw 'Oversized package manifest.' }
# Read the package name, never an entry point or a name inside a Dep block.
$definition = [IO.File]::ReadAllText($manifest.FullName)
$depth = 0
$package = ''
foreach ($token in [regex]::Matches($definition, '//[^\r\n]*|\bname\s*:\s*"([A-Za-z_][A-Za-z_0-9.]*)"|"(?:\\.|[^"\\])*"|[{}]')) {
    if ($token.Value -eq '{') { $depth++ }
    elseif ($token.Value -eq '}') { $depth-- }
    elseif ($depth -eq 1 -and $token.Groups[1].Success) { $package = $token.Groups[1].Value; break }
}
if (!$package) { throw 'Expected a package name in package.blood.' }
$kit = (Get-DraculaEmbedItem "$PSScriptRoot/../sdk" -Directory).FullName
$source = (Get-DraculaEmbedItem "$kit/embed" -Directory).FullName
$null = Get-DraculaEmbedItem "$source/examples" -Directory
# A generated app can add its own unrelated LICENSE. Its managed copy of
# Dracula carries the framework notice. The installed toolkit owns its root.
$license = if ((Test-Path -LiteralPath "$PSScriptRoot/../dracula.lock") -or
               (Test-Path -LiteralPath "$PSScriptRoot/../app/package.blood")) {
    "$PSScriptRoot/../pkg/dracula/LICENSE"
} else { "$PSScriptRoot/../LICENSE" }
$dist = (Get-DraculaEmbedItem "$root/dist" -Directory -Create).FullName
$base = (Get-DraculaEmbedItem "$dist/embed" -Directory -Create).FullName
$leaf = ".staging-$([guid]::NewGuid().ToString('N'))"
$stage = (New-Item -ItemType Directory -Path "$base/$leaf").FullName
$script:preserveStage = $false
$files = 'dracula.h','dracula_internal.h','dracula_host.c',$adapter,$example
try {
    $null = [IO.Directory]::CreateDirectory("$stage/examples")
    foreach ($relative in $files) {
        $inputFile = Get-DraculaEmbedItem "$source/$relative"
        [IO.File]::Copy($inputFile.FullName, "$stage/$relative")
    }
    [IO.File]::Copy((Get-DraculaEmbedItem $license).FullName, "$stage/LICENSE")
    $mode = if ($Release) { '--release' } else { '--dev' }
    Push-Location -LiteralPath $root
    try {
        & $Compiler build $package --frozen $mode --emit cdylib --emit-header "$stage/dracula_abi.h" -o "$stage/$binary"
        if ($LASTEXITCODE) { throw "Embedded view build failed (exit $LASTEXITCODE)." }
    } finally { Pop-Location }
    Assert-DraculaEmbedAbi "$stage/dracula_abi.h"
    if ($IsMacOS) {
        & /usr/bin/codesign --verify --strict "$stage/$binary"
        if ($LASTEXITCODE) { throw 'Embedded library signature verification failed.' }
    } elseif ($IsLinux -and ($definition -replace '(?m)//[^\r\n]*','') -cmatch '\bDep\s*\{[^{}]*\bname\s*:\s*"(?:dracula|ui|ui\.app)"') {
        . "$PSScriptRoot/linux.ps1"
        Copy-DraculaLinuxRenderer "$stage/$binary" $stage $stage '$ORIGIN'
        $files += 'libwgpu_native.so','wgpu-LICENSE.txt'
    }
    Publish-DraculaEmbed "$base/$platform" $stage ($files + @('LICENSE','dracula_abi.h',$binary))
    Write-Host "Created embed SDK in $base/$platform"
} finally {
    $dir = Get-Item -LiteralPath $stage -Force
    if (!$script:preserveStage -and !$dir.LinkType -and $dir.Parent.FullName -eq $base -and $dir.Name -ceq $leaf) {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
