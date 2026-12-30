#Requires -Version 7.0
# Only framework source files are managed here. App code and Blood dependencies
# belong to the consumer. Compare all tracked files before writing the first one.
param(
    [Parameter(Mandatory)][string]$Target,
    [switch]$Initialize, [switch]$Tray, [switch]$Web, [switch]$Watch, [switch]$SQLite, [switch]$Updates,
    [switch]$EnableTray, [switch]$EnableWeb, [switch]$EnableWatch, [switch]$EnableSQLite, [switch]$EnableUpdates
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$lock = Join-Path $Target 'dracula.lock'
$previous = @{}
$newPackages = @()
# Git can change line endings between a Windows checkout and another machine.
# Hash canonical UTF-8 so that those changes don't look like local edits.
function Get-SourceDigest([string]$Path) {
    $text = [IO.File]::ReadAllText($Path).Replace("`r`n","`n")
    $bytes = [Text.Encoding]::UTF8.GetBytes($text)
    $hash = [Security.Cryptography.SHA256]::Create()
    try { [BitConverter]::ToString($hash.ComputeHash($bytes)).Replace('-', '') }
    finally { $hash.Dispose() }
}
if ($Initialize) {
    if (Test-Path -LiteralPath $lock) { throw "Existing dracula.lock. Use sync instead." }
    if (!(Test-Path -LiteralPath "$Target/pkg")) { $null = New-Item -ItemType Directory -Path "$Target/pkg" }
    if ((Get-Item -LiteralPath "$Target/pkg").LinkType) { throw 'Linked pkg folder.' }
} else {
    $hasApp = (Test-Path -LiteralPath "$Target/app/package.blood") -or (Test-Path -LiteralPath "$Target/package.blood")
    if (!$hasApp -or !(Test-Path -LiteralPath "$Target/workspace.blood") -or !(Test-Path -LiteralPath $lock)) {
        throw "Not a Dracula project: $Target"
    }
    $snapshot = Get-Content -LiteralPath $lock -Raw | ConvertFrom-Json -AsHashtable
    if ($snapshot.format -ne 1 -or !$snapshot.files.Count) { throw 'Invalid dracula.lock' }
    $previous = $snapshot.files
    # Earlier format 1 locks omit optional packages introduced later.
    $Tray = $snapshot.tray -or $EnableTray
    $Web = $snapshot.web -or $EnableWeb
    $Watch = $snapshot.watch -or $EnableWatch
    $SQLite = $snapshot.sqlite -or $EnableSQLite
    $Updates = $snapshot.updates -or $EnableUpdates
    if ($EnableUpdates -and !$snapshot.updates) { $newPackages += 'dracula_updates' }
    if ($EnableTray -and !$snapshot.tray) { $newPackages += 'dracula_tray' }
    if ($EnableWeb -and !$snapshot.web) { $newPackages += 'dracula_web' }
    if ($EnableWatch -and !$snapshot.watch) { $newPackages += 'dracula_watch' }
    if ($EnableSQLite -and !$snapshot.sqlite) { $newPackages += 'dracula_sqlite' }
}
$packages = @('dracula')
if ($Tray) { $packages += 'dracula_tray' }
if ($Web) { $packages += 'dracula_web' }
if ($Watch) { $packages += 'dracula_watch' }
if ($SQLite) { $packages += 'dracula_sqlite' }
if ($Updates) { $packages += 'dracula_updates' }
if ($Initialize) { $newPackages = $packages }
foreach ($pkg in $newPackages) {
    if (Test-Path -LiteralPath "$Target/pkg/$pkg") {
        if ($Initialize) { throw "Existing package: $pkg" }
        throw "Existing unmanaged $($pkg -replace '^dracula_', '') package. Review before adding."
    }
}
$files = [ordered]@{}
$changes = [ordered]@{}
foreach ($pkg in $packages) {
    $dir = "pkg/$pkg"
    foreach ($path in "$Target/pkg","$Target/$dir") {
        if ($pkg -in $newPackages -and $path -eq "$Target/$dir") { continue }
        if ((Get-Item -LiteralPath $path).LinkType) { throw "Linked folder: $path" }
    }
    $sources = @(Get-ChildItem -LiteralPath "$root/$dir" -File | Where-Object Extension -In '.blood','.c','.h','.m')
    # Ship the framework notice inside the package, leaving the app's LICENSE alone.
    $sources += Get-Item -LiteralPath "$root/LICENSE"
    foreach ($file in $sources) {
        $key = "$dir/$($file.Name)"
        $files[$key] = Get-SourceDigest $file.FullName
        $dest = Join-Path $Target $key
        if (Test-Path -LiteralPath $dest) {
            $item = Get-Item -LiteralPath $dest
            if ($item.LinkType -or $item.PSIsContainer) { throw "Expected a regular file: $dest" }
            $hash = Get-SourceDigest $dest
            if ($hash -eq $files[$key]) { continue }
            if ($hash -ne $previous[$key]) { throw "Local changes in $key. Merge manually before syncing." }
        } elseif ($previous.Contains($key)) {
            throw "Locally removed file: $key"
        }
        $changes[$key] = $file.FullName
    }
}
foreach ($key in $previous.Keys) {
    if (!$files.Contains($key)) { throw "Upstream removed $key. Review the upgrade manually." }
}
if (!$Initialize -and (Get-Item -LiteralPath $lock).LinkType) { throw "Linked file: $lock" }
foreach ($pkg in $newPackages) {
    $null = New-Item -ItemType Directory -Path "$Target/pkg/$pkg"
}
foreach ($key in $changes.Keys) {
    Copy-Item -LiteralPath $changes[$key] -Destination "$Target/$key"
}
[ordered]@{ format = 1; tray = [bool]$Tray; web = [bool]$Web; watch = [bool]$Watch; sqlite = [bool]$SQLite; updates = [bool]$Updates; files = $files } |
    ConvertTo-Json | Set-Content -LiteralPath $lock
if (!$Initialize) {
    # Sync never rewrites consumer dependencies. A newly direct package can
    # require a ref pin even if a transitive dependency used the same commit.
    if ($changes.Contains('pkg/dracula/package.blood')) {
        Write-Warning 'Dracula dependencies changed. Run blood pkg lock in the app and review package.lock before frozen checks.'
    }
    $test = if (Test-Path -LiteralPath "$Target/dracula.ps1") { './dracula.ps1 test' } else { 'blood test --engine native --frozen' }
    Write-Host "Synced $($changes.Count) framework file(s). Run $test in the app."
}
