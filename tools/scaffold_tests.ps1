#Requires -Version 7.0
# Run directly to exercise both CLI templates in disposable output directories.
param([switch]$Build)
$ErrorActionPreference = 'Stop'
$cli = Join-Path $PSScriptRoot '../dracula.ps1'
$licenseHash = (Get-FileHash -LiteralPath "$PSScriptRoot/../LICENSE").Hash
$work = Join-Path $PSScriptRoot "../dist/scaffold-$([guid]::NewGuid().ToString('N'))"
foreach ($tray in $false,$true) {
    $name = if ($tray) { 'TrayTest' } else { 'My Notes' }
    $dest = Join-Path $work $name
    & $cli new $dest -Tray:$tray
    if ((Test-Path -LiteralPath "$dest/pkg/dracula_tray") -ne $tray) { throw 'Incorrect plugin set.' }
    if (Test-Path -LiteralPath "$dest/LICENSE") { throw 'Unexpected app license.' }
    foreach ($pkg in Get-ChildItem -LiteralPath "$dest/pkg" -Directory) {
        if ((Get-FileHash -LiteralPath "$($pkg.FullName)/LICENSE").Hash -ne $licenseHash) {
            throw "Incorrect license for $($pkg.Name)."
        }
    }
    try {
        & $cli new $dest
        throw 'Existing project was accepted.'
    } catch {
        if ($_.Exception.Message -notlike 'Destination already exists*') { throw }
    }

    Add-Content -LiteralPath "$dest/app/main.blood" -Value '// app-owned changes'
    $app = (Get-FileHash -LiteralPath "$dest/app/main.blood").Hash
    & $cli sync $dest
    if ((Get-FileHash -LiteralPath "$dest/app/main.blood").Hash -ne $app) { throw 'sync changed app code.' }
    if ($Build) {
        & "$dest/dracula.ps1" test
        & "$dest/dracula.ps1" build
    }

    # An edit to a framework file must stop the sync before any file is changed.
    $file = "$dest/pkg/dracula/app.blood"
    Add-Content -LiteralPath $file -Value '// consumer change'
    $modified = (Get-FileHash -LiteralPath $file).Hash
    try {
        & $cli sync $dest
        throw 'Local edit was missed.'
    } catch {
        if ($_.Exception.Message -notlike 'Local changes*') { throw }
    }
    if ((Get-FileHash -LiteralPath $file).Hash -ne $modified) { throw 'sync overwrote an edit.' }
}
# Exercise a root-level Blood package with its own build steps.
$dest = Join-Path $work 'Existing desktop'
$null = New-Item -ItemType Directory -Path $dest
Copy-Item -LiteralPath "$work/My Notes/app/package.blood","$work/My Notes/app/main.blood","$work/My Notes/package.lock" -Destination $dest
Set-Content -LiteralPath "$dest/workspace.blood" -Value 'Workspace { members: [".", "pkg/dracula"], toolchain: "0.0.26" }'
Set-Content -LiteralPath "$dest/LICENSE" -Value 'App-owned license'
$owned = Get-ChildItem -LiteralPath $dest -File | Get-FileHash
& $cli adopt $dest
if ((Get-FileHash -LiteralPath "$dest/pkg/dracula/LICENSE").Hash -ne $licenseHash) {
    throw 'adopt did not install the framework license.'
}
if (!(Test-Path -LiteralPath "$dest/pkg/dracula/pump.blood") -or (Test-Path -LiteralPath "$dest/pkg/dracula_tray")) {
    throw 'adopt installed the wrong packages.'
}
try {
    & $cli adopt $dest
    throw 'adopt overwrote an existing installation.'
} catch {
    if ($_.Exception.Message -notlike 'Existing dracula.lock*') { throw }
}
$file = "$dest/pkg/dracula/kit.blood"
$lf = [IO.File]::ReadAllText($file).Replace("`r`n","`n")
[IO.File]::WriteAllText($file, $lf.Replace("`n","`r`n"))
& $cli sync $dest
foreach ($item in $owned) {
    if ((Get-FileHash -LiteralPath $item.Path).Hash -ne $item.Hash) { throw "Changed app file $($item.Path)" }
}
Write-Host 'Scaffolding, adoption and sync checks passed.'
