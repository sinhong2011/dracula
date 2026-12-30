#Requires -Version 7.0
# Run dracula frontend setup first. All mutations use an isolated cache.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$helper = Join-Path $PSScriptRoot 'frontend.ps1'
$original = $env:DRACULA_FRONTEND_CACHE
$options = $env:NODE_OPTIONS
$binary = $env:ESBUILD_BINARY_PATH
$base = (Get-Item -LiteralPath ([IO.Path]::GetTempPath())).FullName
$leaf = 'dracula-frontend-' + [guid]::NewGuid().ToString('N')
$work = (New-Item -ItemType Directory -Path (Join-Path $base $leaf)).FullName
$network = @{ Requests = 0 }

# No network activity is allowed. Exercise archive verification with a
# deliberately invalid body before populating the isolated cache.
function Invoke-WebRequest($Uri, $OutFile, $TimeoutSec, $MaximumRedirection) {
    $network.Requests++
    [IO.File]::WriteAllText($OutFile, 'corrupt archive')
}

function Assert-FrontendRefused([scriptblock]$Action, [string]$Pattern) {
    try { & $Action }
    catch {
        if ($_.Exception.Message -notmatch $Pattern) { throw }
        return
    }
    throw "Expected frontend setup to report '$Pattern'."
}

try {
    $source = & $helper -PassThru -Offline
    $platform = (Get-Item -LiteralPath $source.Module).Directory.Parent
    $version = $platform.Parent.Name
    $env:DRACULA_FRONTEND_CACHE = './local'
    Assert-FrontendRefused { & $helper } 'absolute local'
    $env:DRACULA_FRONTEND_CACHE = Join-Path $work '工具 cache'
    Assert-FrontendRefused { & $helper } 'not cached'
    Assert-FrontendRefused { & $helper -Install -Offline } 'not cached'
    if ($network.Requests -or (Test-Path -LiteralPath $env:DRACULA_FRONTEND_CACHE)) {
        throw 'A cache miss tried to install tools.'
    }
    Assert-FrontendRefused { & $helper -Install } 'Unexpected SHA-512'
    $parent = Join-Path $env:DRACULA_FRONTEND_CACHE $version
    if ($network.Requests -ne 1 -or @(Get-ChildItem -Force -LiteralPath $parent).Count) {
        throw 'Invalid archive left a partial install.'
    }
    Copy-Item -LiteralPath $platform.FullName -Destination $parent -Recurse
    $env:NODE_OPTIONS = '--require=dracula-missing-preload'
    $result = @(& $helper -Install -PassThru)
    $env:NODE_OPTIONS = $null
    if ($result.Count -ne 1 -or $network.Requests -ne 1) { throw 'Expected a single offline toolchain.' }
    $sdk = $result[0]
    $private = (Get-Item -LiteralPath $sdk.Module).Directory.Parent
    if ($private.Parent.Name -cne $version -or $private.Parent.Parent.Name -cne '工具 cache' -or
        $private.Parent.Parent.Parent.Name -cne $leaf -or $private.FullName -eq $platform.FullName) {
        throw 'Expected the private copy of the toolchain.'
    }
    $env:ESBUILD_BINARY_PATH = $sdk.Binary
    $js = "const api=require(process.argv[1]); if(api.version!==process.argv[2] || !api.transformSync('let n: number = 42', {loader:'ts'}).code.includes('42'))process.exit(1)"
    & $sdk.Node -e $js $sdk.Module $version
    if ($LASTEXITCODE) { throw 'The pinned JS API could not start the cached binary.' }
    foreach ($path in $sdk.Module, $sdk.Binary, "$private/LICENSE.md", "$private/package.json") {
        $old = [IO.FileInfo]::new($path).Length
        [IO.File]::AppendAllText($path, 'changed')
        Assert-FrontendRefused { & $helper -Offline } 'Invalid esbuild file'
        $stream = [IO.File]::OpenWrite($path)
        try { $stream.SetLength($old) } finally { $stream.Dispose() }
    }
    $extra = Join-Path $work 'second-link'
    $null = New-Item -ItemType HardLink -Path $extra -Value $sdk.Module
    Assert-FrontendRefused { & $helper -Offline } 'linked esbuild'
    Remove-Item -LiteralPath $extra
    $lib = Split-Path -Parent $sdk.Module
    $redirected = Join-Path $work 'redirected'
    [IO.Directory]::Move($lib, $redirected)
    $kind = if ($IsWindows) { 'Junction' } else { 'SymbolicLink' }
    $null = New-Item -ItemType $kind -Path $lib -Value $redirected
    Assert-FrontendRefused { & $helper -Install } 'linked esbuild'
    Remove-Item -LiteralPath $lib
    [IO.Directory]::Move($redirected, $lib)
    $null = & $helper -Offline -PassThru
    if ($network.Requests -ne 1) { throw 'Unexpected network request for a cached toolchain.' }
    Write-Host "esbuild $version passed offline, archive, payload, link and TypeScript tests."
} finally {
    $env:DRACULA_FRONTEND_CACHE = $original
    $env:NODE_OPTIONS = $options
    $env:ESBUILD_BINARY_PATH = $binary
    $dir = Get-Item -Force -LiteralPath $work
    if (!$dir.LinkType -and $dir.Name -ceq $leaf -and
        $dir.Parent.FullName -ceq $base.TrimEnd([IO.Path]::DirectorySeparatorChar)) {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
