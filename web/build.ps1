#Requires -Version 7.0
[CmdletBinding()]
param([switch]$Offline, [switch]$Gallery, [switch]$Replies)
$ErrorActionPreference = 'Stop'
if ($Gallery -and $Replies) { throw 'Select one web target per build.' }
$root = Split-Path -Parent $PSScriptRoot
$stage = Join-Path $PSScriptRoot ('dist/build-' + [guid]::NewGuid().ToString('N'))
$target = Join-Path $root $(if ($Gallery) { 'docs/gallery/components.wasm' } elseif ($Replies) { 'docs/replies/replies.wasm' } else { 'docs/live/surface.wasm' })
$blood = if ($env:BLOOD_EXE) { (Resolve-Path -LiteralPath $env:BLOOD_EXE).Path }
    else { (Get-Command blood -CommandType Application).Source }
if (!((& $blood --version) -match '^blood 0\.0\.26 ')) { throw 'Select Blood 0.0.26 via BLOOD_EXE or PATH.' }
if (!$env:BLOOD_WASM_LD -and !(Get-Command wasm-ld -CommandType Application -ErrorAction SilentlyContinue)) {
    throw 'Install LLVM with wasm-ld, or point BLOOD_WASM_LD at the linker.'
}
# Stage the same framework sources as desktop builds. Keep the web lockfile isolated.
$null = New-Item -ItemType Directory -Path "$stage/pkg" -Force
Copy-Item -LiteralPath "$PSScriptRoot/workspace.blood","$PSScriptRoot/package.lock" -Destination $stage
if ($Gallery -or $Replies) {
    $app = if ($Gallery) { 'gallery/app' } else { 'replies' }
    Copy-Item -LiteralPath "$PSScriptRoot/$app" -Destination "$stage/app" -Recurse
    Copy-Item -LiteralPath "$PSScriptRoot/app/bridge.blood" -Destination "$stage/app"
} else {
    Copy-Item -LiteralPath "$PSScriptRoot/app" -Destination $stage -Recurse
}
Copy-Item -LiteralPath "$root/pkg/dracula" -Destination "$stage/pkg" -Recurse
$priorJobs = $env:BLOOD_JOBS
$priorToolchain = $env:BLOOD_TOOLCHAIN
Push-Location -LiteralPath "$stage/app"
try {
    $env:BLOOD_TOOLCHAIN = 'local'
    if (!$env:BLOOD_JOBS) { $env:BLOOD_JOBS = '3' }
    if (!$Offline) {
        & $blood pkg fetch
        if ($LASTEXITCODE) { throw 'Could not fetch locked web dependencies.' }
    }
    & $blood check --frozen
    if ($LASTEXITCODE) { throw 'Web workspace check failed.' }
    & $blood build --target wasm32-unknown-unknown --emit cdylib --release --frozen -o "$stage/surface.wasm"
    if ($LASTEXITCODE) { throw 'WebAssembly compilation failed.' }
    Copy-Item -LiteralPath "$stage/surface.wasm" -Destination $target -Force
    Write-Host "Built $target"
} finally {
    Pop-Location
    $env:BLOOD_TOOLCHAIN = $priorToolchain
    $env:BLOOD_JOBS = $priorJobs
}
