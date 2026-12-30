#Requires -Version 7.0
# Exercise consumer workspaces without touching the checkout or the user's apps.
param([switch]$Build)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$cli = Join-Path $root 'dracula.ps1'
$work = Join-Path ([IO.Path]::GetTempPath()) "dracula-web-$([guid]::NewGuid().ToString('N'))"

function Assert-WebPackage([string]$Project, [bool]$Tray) {
    $state = Get-Content -LiteralPath "$Project/dracula.lock" -Raw | ConvertFrom-Json -AsHashtable
    if (!$state.web -or $state.tray -ne $Tray -or (Test-Path -LiteralPath "$Project/pkg/dracula_tray") -ne $Tray) {
        throw 'Unexpected optional packages after sync.'
    }
    $manifest = if (Test-Path -LiteralPath "$Project/app/package.blood") { "$Project/app/package.blood" } else { "$Project/package.blood" }
    $text = [IO.File]::ReadAllText($manifest) -replace '(?m)//.*$', ''
    if ([regex]::Matches($text, 'name:\s*"dracula\.web"').Count -ne 1 -or
        $text -notmatch 'name:\s*"dracula\.web", allow_ffi: true' -or
        [regex]::Matches($text, 'name:\s*"dracula\.tray"').Count -ne [int]$Tray) {
        throw 'Incorrect web or tray dependency.'
    }
    $sources = @(Get-ChildItem -LiteralPath "$root/pkg/dracula_web" -File | Where-Object Extension -In '.blood','.c','.h','.m')
    $sources += Get-Item -LiteralPath "$root/LICENSE"
    foreach ($file in $sources) {
        $key = "pkg/dracula_web/$($file.Name)"
        if (!$state.files.Contains($key) -or
            (Get-FileHash -LiteralPath "$Project/$key").Hash -ne (Get-FileHash -LiteralPath $file.FullName).Hash) {
            throw "Missing or stale web package file $key"
        }
    }
    if ($Build) { & $cli check --project $Project }
}

function Assert-Refusal([scriptblock]$Action, [string]$Reason) {
    try { & $Action } catch {
        if ($_.Exception.Message -notlike $Reason) { throw }
        return
    }
    throw "Expected refusal matching $Reason"
}

# A v1 lock without a web field must keep existing tray support. Adding web
# twice and syncing preserves app-owned files and the wildcard workspace.
$project = Join-Path $work 'Tray app'
& $cli new $project -Tray -Offline
$lock = "$project/dracula.lock"
$old = Get-Content -LiteralPath $lock -Raw | ConvertFrom-Json -AsHashtable
$old.Remove('web')
$old | ConvertTo-Json | Set-Content -LiteralPath $lock
$owned = Get-FileHash -LiteralPath "$project/workspace.blood","$project/app/main.blood","$project/package.lock"
& $cli add web --project $project
& $cli add web --project $project
& $cli update --project $project
Assert-WebPackage $project $true
foreach ($file in $owned) {
    if ((Get-FileHash -LiteralPath $file.Path).Hash -ne $file.Hash) { throw "Modified $($file.Path)" }
}
$source = "$project/pkg/dracula_web/web_mac.m"
Add-Content -LiteralPath $source -Value '// local edit'
$before = Get-FileHash -LiteralPath $lock,$source
Assert-Refusal { & $cli sync $project } 'Local changes in pkg/dracula_web/web_mac.m*'
foreach ($file in $before) {
    if ((Get-FileHash -LiteralPath $file.Path).Hash -ne $file.Hash) { throw 'Sync overwrote local changes.' }
}

# Adopted projects may use explicit members and keep the manifest in the root.
$project = Join-Path $work 'Existing project'
$null = New-Item -ItemType Directory -Path $project
Copy-Item -LiteralPath "$root/examples/minimal/main.blood","$root/examples/minimal/package.blood","$root/package.lock" -Destination $project
Add-Content -LiteralPath "$project/package.blood" -Value '// Dep { name: "dracula.web", allow_ffi: false }'
Set-Content -LiteralPath "$project/workspace.blood" -Value @'
Workspace {
    members: [".", "pkg/dracula" // "pkg/dracula_web"
    ]
    toolchain: "0.0.26"
}
'@
& $cli adopt $project
& $cli add web --project $project
& $cli add tray --project $project
& $cli add web --project $project
& $cli sync $project
Assert-WebPackage $project $true
$members = [IO.File]::ReadAllText("$project/workspace.blood") -replace '(?m)//.*$', ''
if ([regex]::Matches($members, '"pkg/dracula_web"').Count -ne 1 -or $members.Contains('"pkg/*"')) {
    throw 'Expected one explicit web member.'
}

# A consumer-owned package or a local core edit must stop installation before
# app dependencies or framework state change.
$project = Join-Path $work 'Conflict'
& $cli new $project -Offline
$before = Get-FileHash -LiteralPath "$project/app/package.blood","$project/dracula.lock","$project/workspace.blood"
Add-Content -LiteralPath "$project/pkg/dracula/kit.blood" -Value '// local edit'
Assert-Refusal { & $cli add web --project $project } 'Local changes in pkg/dracula/kit.blood*'
if (Test-Path -LiteralPath "$project/pkg/dracula_web") { throw 'Partially installed web package.' }
$null = New-Item -ItemType Directory -Path "$project/pkg/dracula_web"
Assert-Refusal { & $cli add web --project $project } 'Existing unmanaged web package*'
foreach ($file in $before) {
    if ((Get-FileHash -LiteralPath $file.Path).Hash -ne $file.Hash) { throw 'Failed add changed project state.' }
}

$project = Join-Path $work 'Web only'
$null = New-Item -ItemType Directory -Path $project
& "$PSScriptRoot/packages.ps1" -Target $project -Initialize -Web
if (!(Test-Path -LiteralPath "$project/pkg/dracula_web/package.blood") -or (Test-Path -LiteralPath "$project/pkg/dracula_tray")) {
    throw 'Incorrect initial web package set.'
}
Write-Host 'Web package installation, adoption, coexistence and local edit checks passed.'
