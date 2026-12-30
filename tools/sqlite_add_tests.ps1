#Requires -Version 7.0
# Exercise native-only adoption separately from the WebUI notes template.
param([switch]$Build)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$cli = "$root/dracula.ps1"
$work = Join-Path $root "dist/sqlite-add-$([guid]::NewGuid().ToString('N'))"

function Assert-SQLiteProject([string]$Path, [string]$Manifest) {
    $state = Get-Content -LiteralPath "$Path/dracula.lock" -Raw | ConvertFrom-Json -AsHashtable
    $code = [IO.File]::ReadAllText($Manifest) -replace '(?m)//.*$', ''
    if ($state.format -ne 1 -or !$state.sqlite -or $state.web -or
        [regex]::Matches($code, 'name:\s*"dracula\.sqlite", allow_ffi: true').Count -ne 1) {
        throw 'Expected a single native-only dracula.sqlite dependency.'
    }
    foreach ($file in 'database.c','paths.c','package.blood','LICENSE') {
        $key = "pkg/dracula_sqlite/$file"
        $source = if ($file -eq 'LICENSE') { "$root/LICENSE" } else { "$root/$key" }
        if (!$state.files.Contains($key) -or
            (Get-FileHash -LiteralPath "$Path/$key").Hash -ne (Get-FileHash -LiteralPath $source).Hash) {
            throw "Missing or stale SQLite file $key."
        }
    }
    if ($Build) { & $cli check --project $Path }
}

# Format 1 projects stay opted out through sync, and keep their existing features.
$project = Join-Path $work 'Native notes'
& $cli new $project --template minimal --offline
& $cli add watch --project $project
$lock = "$project/dracula.lock"
$snapshot = Get-Content -LiteralPath $lock -Raw | ConvertFrom-Json -AsHashtable
$snapshot.Remove('sqlite')
$snapshot | ConvertTo-Json | Set-Content -LiteralPath $lock
& $cli update --project $project
if (Test-Path -LiteralPath "$project/pkg/dracula_sqlite") { throw 'Update installed SQLite without a request.' }
$owned = Get-FileHash -LiteralPath "$project/workspace.blood","$project/app/main.blood","$project/package.lock"
& $cli add sqlite --project $project
& $cli add sqlite --project $project
& $cli update --project $project
Assert-SQLiteProject $project "$project/app/package.blood"
$lint = Get-Content -LiteralPath "$project/blood-lint.json" -Raw | ConvertFrom-Json
if ('dracula.sqlite.Database' -cnotin $lint.affine) { throw 'Missing SQLite lifetime checks.' }
if (!(Test-Path -LiteralPath "$project/pkg/dracula_watch/watch.c")) { throw 'Lost the file watcher.' }
foreach ($file in $owned) {
    if ((Get-FileHash -LiteralPath $file.Path).Hash -ne $file.Hash) { throw "Changed $($file.Path)" }
}

# Do not replace local C source or change ownership when an update is rejected.
$hostFile = "$project/pkg/dracula_sqlite/paths.c"
Add-Content -LiteralPath $hostFile -Value '// local path policy'
$before = Get-FileHash -LiteralPath $lock,$hostFile
try {
    & $cli sync $project
    throw 'Sync accepted an edited SQLite implementation.'
} catch {
    if ($_.Exception.Message -notlike 'Local changes in pkg/dracula_sqlite/paths.c*') { throw }
}
foreach ($file in $before) {
    if ((Get-FileHash -LiteralPath $file.Path).Hash -ne $file.Hash) { throw "Changed $($file.Path)" }
}

# The adopted workspace only lists specific packages and may contain commented examples.
$project = Join-Path $work 'Adopted notes'
$null = New-Item -ItemType Directory -Path $project
Copy-Item -LiteralPath "$root/examples/minimal/main.blood","$root/examples/minimal/package.blood","$root/package.lock" -Destination $project
Add-Content -LiteralPath "$project/package.blood" -Value '// Dep { name: "dracula.sqlite", allow_ffi: true }'
Set-Content -LiteralPath "$project/workspace.blood" -Value 'Workspace { members: [".", "pkg/dracula"], toolchain: "0.0.26" }'
Set-Content -LiteralPath "$project/blood-lint.json" -Value '{"affine":[]}'
$original = (Get-FileHash -LiteralPath "$project/blood-lint.json").Hash
& $cli adopt $project
& $cli add sqlite --project $project
& $cli add tray --project $project
& $cli sync $project
Assert-SQLiteProject $project "$project/package.blood"
if ((Get-FileHash -LiteralPath "$project/blood-lint.json").Hash -ne $original) { throw 'Overwrote consumer lint settings.' }
$members = [IO.File]::ReadAllText("$project/workspace.blood")
if ([regex]::Matches($members, '"pkg/dracula_sqlite"').Count -ne 1 -or $members.Contains('"pkg/*"')) {
    throw 'Expected one explicit SQLite workspace member.'
}

# The template needs distinct ASCII data directories even when both slugs are empty.
$seen = @{}
foreach ($name in '筆記','備忘錄') {
    $project = Join-Path $work $name
    & $cli new $project --template sqlite --offline
    $source = [IO.File]::ReadAllText("$project/app/main.blood")
    if ($source -cnotmatch 'const DATA_DIR: str = "([a-zA-Z][a-zA-Z0-9._-]{0,99})"' -or $seen[$Matches[1]]) {
        throw 'Invalid or reused SQLite template data directory.'
    }
    $seen[$Matches[1]] = $true
}
Write-Host 'SQLite adoption, legacy locks, local edits and Unicode template names passed.'
