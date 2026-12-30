#Requires -Version 7.0
# Use disposable consumers so no local project is adopted or updated.
param([switch]$Build)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$cli = Join-Path $root 'dracula.ps1'
$work = Join-Path ([IO.Path]::GetTempPath()) "dracula-watch-add-$([guid]::NewGuid().ToString('N'))"

function Assert-WatchSources([string]$Project, [string]$Manifest) {
    $state = Get-Content -LiteralPath "$Project/dracula.lock" -Raw | ConvertFrom-Json -AsHashtable
    $code = [IO.File]::ReadAllText($Manifest) -replace '(?m)//.*$', ''
    if ($state.format -ne 1 -or !$state.watch -or
        [regex]::Matches($code, 'name:\s*"dracula\.watch", allow_ffi: true').Count -ne 1) {
        throw 'Expected exactly one managed dracula.watch dependency with allow_ffi.'
    }
    $files = @(Get-ChildItem -LiteralPath "$root/pkg/dracula_watch" -File | Where-Object Extension -In '.blood','.c','.h','.m')
    $files += Get-Item -LiteralPath "$root/LICENSE"
    foreach ($file in $files) {
        $key = "pkg/dracula_watch/$($file.Name)"
        if (!$state.files.Contains($key) -or
            (Get-FileHash -LiteralPath "$Project/$key").Hash -ne (Get-FileHash -LiteralPath $file.FullName).Hash) {
            throw "Missing or stale watcher file $key."
        }
    }
    if (!$state.files.Contains('pkg/dracula_watch/watch.c')) { throw 'Missing native watch implementation.' }
    if ($Build) { & $cli check --project $Project }
}

# Existing applications stay opted out until they explicitly run add watch.
$project = Join-Path $work 'Tray and web'
& $cli new $project -Tray -Offline
& $cli add web --project $project
$lock = "$project/dracula.lock"
$old = Get-Content -LiteralPath $lock -Raw | ConvertFrom-Json -AsHashtable
$old.Remove('watch')
$old | ConvertTo-Json | Set-Content -LiteralPath $lock
$owned = Get-FileHash -LiteralPath "$project/workspace.blood","$project/app/main.blood","$project/package.lock"
& $cli update --project $project
if (Test-Path -LiteralPath "$project/pkg/dracula_watch") { throw 'Update opted in an older app.' }
& $cli add watch --project $project
& $cli add watch --project $project
& $cli update --project $project
Assert-WatchSources $project "$project/app/package.blood"
$state = Get-Content -LiteralPath $lock -Raw | ConvertFrom-Json -AsHashtable
if (!$state.web -or !$state.tray -or !$state.files.Contains('pkg/dracula_tray/tray.c') -or
    !$state.files.Contains('pkg/dracula_web/web_mac.m')) { throw 'Existing package ownership was lost.' }
foreach ($file in $owned) {
    if ((Get-FileHash -LiteralPath $file.Path).Hash -ne $file.Hash) { throw "Changed $($file.Path)" }
}

# A user edit must stop update before it writes a new package or lock.
$source = "$project/pkg/dracula_watch/watch.c"
Add-Content -LiteralPath $source -Value '// local edit'
$before = Get-FileHash -LiteralPath $lock,$source
try {
    & $cli update --project $project
    throw 'Update accepted a local edit to watch.c.'
} catch {
    if ($_.Exception.Message -notlike 'Local changes in pkg/dracula_watch/watch.c*') { throw }
}
foreach ($file in $before) {
    if ((Get-FileHash -LiteralPath $file.Path).Hash -ne $file.Hash) { throw "Overwrote $($file.Path)" }
}

# Explicit membership works both before and after adding sibling packages.
$project = Join-Path $work 'Existing app'
$null = New-Item -ItemType Directory -Path $project
Copy-Item -LiteralPath "$root/examples/minimal/main.blood","$root/examples/minimal/package.blood","$root/package.lock" -Destination $project
Set-Content -LiteralPath "$project/workspace.blood" -Value @'
Workspace {
    members: [".", "pkg/dracula"]
    toolchain: "0.0.26"
}
'@
& $cli adopt $project
& $cli add watch --project $project
& $cli add tray --project $project
& $cli sync $project
Assert-WatchSources $project "$project/package.blood"
$members = [IO.File]::ReadAllText("$project/workspace.blood")
if ([regex]::Matches($members, '"pkg/dracula_watch"').Count -ne 1 -or $members.Contains('"pkg/*"')) {
    throw 'Expected one explicit watcher member.'
}

# Never take ownership of a consumer's folder just because the name matches.
$project = Join-Path $work 'Unmanaged'
& $cli new $project -Offline
$null = New-Item -ItemType Directory -Path "$project/pkg/dracula_watch"
Set-Content -LiteralPath "$project/pkg/dracula_watch/watch.c" -Value '// consumer owned'
$before = Get-FileHash -LiteralPath "$project/pkg/dracula_watch/watch.c","$project/dracula.lock","$project/app/package.blood"
try {
    & $cli add watch --project $project
    throw 'Added an unmanaged watcher.'
} catch {
    if ($_.Exception.Message -notlike 'Existing unmanaged watch package*') { throw }
}
foreach ($file in $before) {
    if ((Get-FileHash -LiteralPath $file.Path).Hash -ne $file.Hash) { throw "Overwrote $($file.Path)" }
}
Write-Host 'Watch install, legacy lock, coexistence, adoption and edit protection passed.'
