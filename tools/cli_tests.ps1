#Requires -Version 7.0
# Integration test. Only ever prune a new cache outside both test workspaces.
param([string]$WorkingDirectory = (Join-Path $PSScriptRoot '../dist'))
$ErrorActionPreference = 'Stop'
$cli = Join-Path $PSScriptRoot '../dracula.ps1'
$base = Join-Path $WorkingDirectory "cli-$([guid]::NewGuid().ToString('N'))"
$saved = @{}
$directKey = if ($IsWindows) { 'BLOOD_WIN_DIRECT_LLD' } else { 'BLOOD_DIRECT_LD' }
foreach ($key in 'BLOOD_CACHE_DIR','BLOOD_PKG_CACHE','BLOOD_OBJ_CACHE','BLOOD_DB',$directKey) {
    $saved[$key] = [Environment]::GetEnvironmentVariable($key)
}
try {
    $base = (New-Item -ItemType Directory -Path $base).FullName
    if (!$env:BLOOD_PKG_CACHE) {
        $old = & $cli cache stats --json | ConvertFrom-Json
        $env:BLOOD_PKG_CACHE = $old.packages.path
    }
    $env:BLOOD_DB = $null
    $env:BLOOD_OBJ_CACHE = $null
    $env:BLOOD_CACHE_DIR = Join-Path $base 'cache'
    $a = Join-Path $base 'First app'
    $b = Join-Path $base 'Second'
    & $cli new $a
    & $cli new $b
    $first = Join-Path $a 'dracula.ps1'
    $initial = & $first cache stats --json | ConvertFrom-Json
    if ($initial.root -ne $env:BLOOD_CACHE_DIR -or $initial.current.bytes) { throw 'Unexpected initial cache.' }
    $originalLocation = $PWD.Path
    $originalPath = $env:PATH
    $originalToolchain = $env:BLOOD_TOOLCHAIN
    $originalCompiler = $env:BLOOD_EXE
    [Environment]::SetEnvironmentVariable($directKey, '1')
    try {
        $env:BLOOD_EXE = Join-Path $base 'nonexistent-blood'
        $env:BLOOD_TOOLCHAIN = 'caller'
        $rejected = $false
        try { & $first build --profile --linker clang 2>$null } catch { $rejected = $true }
        if (!$rejected -or $PWD.Path -cne $originalLocation -or $env:PATH -cne $originalPath -or
            [Environment]::GetEnvironmentVariable($directKey) -cne '1' -or
            $env:BLOOD_TOOLCHAIN -cne 'caller') { throw 'Failed build affected the calling shell.' }
    } finally {
        $env:BLOOD_EXE = $originalCompiler
        $env:BLOOD_TOOLCHAIN = $originalToolchain
    }
    & $first build --profile --linker auto
    if ($PWD.Path -cne $originalLocation -or $env:PATH -cne $originalPath -or
        [Environment]::GetEnvironmentVariable($directKey) -cne '1' -or
        $env:BLOOD_TOOLCHAIN -cne $originalToolchain) { throw 'Build affected the calling shell.' }
    $report = Join-Path $a 'dist/First app.profile.json'
    $cold = Get-Content -Raw -LiteralPath $report | ConvertFrom-Json
    if (!$cold.wall_ns -or !$cold.emit.compiled) { throw 'Missing cold profile.' }
    $source = Join-Path $a 'app/main.blood'
    $text = [IO.File]::ReadAllText($source).Replace('"First app"','"Edited title 913"')
    [IO.File]::WriteAllText($source, $text)
    $edited = & $cli build --project $a --profile --json --linker clang | ConvertFrom-Json
    if ([Environment]::GetEnvironmentVariable($directKey) -cne '1') { throw 'Linker override leaked.' }
    $savedProfile = Get-Content -Raw -LiteralPath $report | ConvertFrom-Json
    if ($edited.emit.artifact_hit -or !$edited.emit.compiled -or $edited.wall_ns -ne $savedProfile.wall_ns) {
        throw 'Edited profile missing or stale.'
    }
    $exe = if ($IsWindows) { 'First app.exe' } else { 'First app' }
    $binary = Join-Path $a "dist/$exe"
    if (![Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($binary)).Contains('Edited title 913')) {
        throw 'The build did not include the edit.'
    }
    & "$b/dracula.ps1" check
    $before = & $first cache stats --json | ConvertFrom-Json
    $other = & $cli cache stats -Project $b -Json | ConvertFrom-Json
    if (!$before.current.bytes -or !$other.current.bytes -or $before.current.path -eq $other.current.path) {
        throw 'Missing distinct workspace stores.'
    }
    $dry = & $first cache clean --dry-run --json | ConvertFrom-Json
    if (!$dry.dry_run -or $dry.freed_bytes -ne $before.current.bytes -or !(Test-Path -LiteralPath $before.current.path)) {
        throw 'Dry run changed the workspace or reported the wrong size.'
    }
    $lease = [IO.File]::Open((Join-Path $before.current.path '.prune.lock'), 'Open', 'ReadWrite', 'None')
    try {
        $refused = $false
        try { & $first cache clean 2>$null } catch { $refused = $true }
        if (!$refused -or !(Test-Path -LiteralPath $before.current.path)) { throw 'Busy store was not protected.' }
    } finally { $lease.Dispose() }
    $removed = & $cli cache clean --project $a --json | ConvertFrom-Json
    $after = & $first cache stats --json | ConvertFrom-Json
    if (!$removed.ok -or $after.current.bytes -or $before.objects.bytes -ne $after.objects.bytes -or
        !(Test-Path -LiteralPath $other.current.path) -or !(Test-Path -LiteralPath $binary)) {
        throw 'Unexpected project cleanup scope.'
    }
    $again = & $first cache clean -Json | ConvertFrom-Json
    if ($again.freed_bytes) { throw 'Expected idempotent cleanup.' }
    # Keep the broad-clean test independent even from the original package cache.
    $env:BLOOD_PKG_CACHE = Join-Path $base 'downloads'
    $null = New-Item -ItemType Directory -Path $env:BLOOD_PKG_CACHE
    $preview = & $first cache clean --all --dry-run --json | ConvertFrom-Json
    if (!$preview.dry_run -or $preview.scope -ne 'all' -or !(Test-Path -LiteralPath $other.current.path)) {
        throw 'Invalid full-cache dry run.'
    }
    $all = & $first cache clean -All -Json | ConvertFrom-Json
    if (!$all.ok -or !$all.freed_bytes -or (Test-Path -LiteralPath $other.current.path)) { throw 'Expected full cleanup.' }
    Write-Host 'Profile, edit, cache ownership, dry run, busy and full cleanup checks passed.'
} finally {
    foreach ($key in $saved.Keys) { [Environment]::SetEnvironmentVariable($key, $saved[$key]) }
}
