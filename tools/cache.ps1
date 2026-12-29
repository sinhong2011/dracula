#Requires -Version 7.0
# Called from the selected workspace in the CLI's child PowerShell.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('stats','clean')][string]$Action,
    [Parameter(Mandatory)][string]$Compiler,
    [switch]$DryRun, [switch]$All, [switch]$Json
)
$ErrorActionPreference = 'Stop'
$workspace = if ($IsWindows) { [IO.Path]::GetFullPath((Get-Location).ProviderPath) } else { & /bin/pwd -P }
$comparison = if ($IsWindows) { [StringComparison]::OrdinalIgnoreCase } else { [StringComparison]::Ordinal }

function Get-DraculaCachePath([string]$Path) {
    if (![IO.Path]::IsPathFullyQualified($Path) -or $Path.Trim() -cne $Path -or
        $Path -match '(^|[\\/])\.{1,2}([\\/]|$)' -or ($IsWindows -and $Path -notmatch '^[a-z]:[\\/]')) {
        throw "Expected an absolute local cache path, got '$Path'."
    }
    $full = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($Path))
    $sep = [IO.Path]::DirectorySeparatorChar
    if ($full -eq [IO.Path]::GetPathRoot($full) -or $full -eq $HOME -or
        $full -eq [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetTempPath()) -or
        $full.Equals($workspace, $comparison) -or $full.StartsWith($workspace + $sep, $comparison) -or
        $workspace.StartsWith($full + $sep, $comparison)) {
        throw "Unsafe cache path '$full'."
    }
    return $full
}

function Get-DraculaCacheRoot {
    if ($env:BLOOD_CACHE_DIR) { return Get-DraculaCachePath $env:BLOOD_CACHE_DIR }
    if ($IsWindows -and $env:LOCALAPPDATA) { return Get-DraculaCachePath "$env:LOCALAPPDATA/blood/cache" }
    if (!$IsWindows -and $env:XDG_CACHE_HOME -and [IO.Path]::IsPathFullyQualified($env:XDG_CACHE_HOME)) {
        return Get-DraculaCachePath "$env:XDG_CACHE_HOME/blood"
    }
    $base = if ($IsWindows -and $env:USERPROFILE) { $env:USERPROFILE } else { $env:HOME }
    if (!$base) { throw 'No Blood cache location. Set BLOOD_CACHE_DIR.' }
    return Get-DraculaCachePath "$base/.cache/blood"
}

function Assert-DraculaPlainPath([string]$Path) {
    if ([IO.File]::Exists($Path) -or [IO.Directory]::Exists($Path)) {
        if ([IO.File]::GetAttributes($Path) -band [IO.FileAttributes]::ReparsePoint) {
            throw "Refusing linked cache entry '$Path'."
        }
    }
}

function Measure-DraculaCache([string]$Path) {
    $info = [ordered]@{ path = $Path; bytes = 0L; files = 0L }
    if ($Path -and [IO.Directory]::Exists($Path)) {
        Assert-DraculaPlainPath $Path
        $options = [IO.EnumerationOptions]::new()
        $options.RecurseSubdirectories = $true
        $options.AttributesToSkip = [IO.FileAttributes]::ReparsePoint
        $options.IgnoreInaccessible = $false
        foreach ($file in [IO.DirectoryInfo]::new($Path).EnumerateFiles('*', $options)) {
            $info.bytes += $file.Length
            $info.files++
        }
    }
    return $info
}

function Test-DraculaOwner([string]$Slot) {
    $origin = [IO.Path]::Combine($Slot, 'origin')
    Assert-DraculaPlainPath $Slot
    Assert-DraculaPlainPath $origin
    if (![IO.File]::Exists($origin)) { return $false }
    try { $record = [IO.File]::ReadAllText($origin) | ConvertFrom-Json -ErrorAction Stop }
    catch { return $false }
    return $record.version -eq 1 -and $record.kind -eq 0 -and $null -eq $record.slot -and
        $workspace.Equals([string]$record.physical_path, $comparison)
}

$root = Get-DraculaCacheRoot
$ws = [IO.Path]::Combine($root, 'v1', 'ws')
$objects = if (([string]$env:BLOOD_OBJ_CACHE).Trim() -cin '0','off','none') { $null }
    elseif (![string]::IsNullOrWhiteSpace($env:BLOOD_OBJ_CACHE)) { Get-DraculaCachePath $env:BLOOD_OBJ_CACHE }
    else { Join-Path $root 'objs' }
$packages = if ($env:BLOOD_PKG_CACHE) { Get-DraculaCachePath $env:BLOOD_PKG_CACHE }
    else { Join-Path $root 'v1/pkgs' }
foreach ($dir in $root, (Join-Path $root 'v1'), $ws) { Assert-DraculaPlainPath $dir }
if ($Action -eq 'clean' -and $env:BLOOD_DB) {
    throw 'Cache clean manages default workspace stores. Unset BLOOD_DB before cleaning.'
}
if ($Action -eq 'clean') {
    foreach ($override in $objects, $packages) {
        if ($override -and ($override.Equals($ws, $comparison) -or $override.StartsWith($ws + [IO.Path]::DirectorySeparatorChar, $comparison))) {
            throw 'A shared cache overlaps the workspace store directory. Cleanup cancelled.'
        }
    }
}

# Only Blood's default project store for the pinned 0.0.26 format. Named slots,
# other format versions and explicit --db trees never qualify for project clean.
$stores = @(
    if ([IO.Directory]::Exists($ws)) {
        foreach ($slot in [IO.DirectoryInfo]::new($ws).EnumerateDirectories()) {
            if ($slot.Name -cnotmatch '^[0-9a-f]{32}$' -or !(Test-DraculaOwner $slot.FullName)) { continue }
            $store = Join-Path $slot.FullName 'f43'
            Assert-DraculaPlainPath $store
            if ([IO.Directory]::Exists($store)) { $store }
        }
    }
)
if ($stores.Count -gt 1) { throw 'Multiple Blood stores claim this workspace. Check their origin records.' }
$current = Measure-DraculaCache $stores[0]
$current.stores = $stores.Count

if ($Action -eq 'stats') {
    if ($DryRun -or $All) { throw '-DryRun and -All only apply to cache clean.' }
    $stats = [ordered]@{
        root = $root
        workspace = $workspace
        database_override = $env:BLOOD_DB
        current = $current
        workspaces = Measure-DraculaCache $ws
        objects = Measure-DraculaCache $objects
        packages = Measure-DraculaCache $packages
        toolchain = Measure-DraculaCache (Join-Path $root 'toolchain')
    }
    if ($Json) { $stats | ConvertTo-Json -Depth 4; return }
    Write-Output "Blood cache  $root"
    Write-Output "Workspace    $workspace"
    if ($env:BLOOD_DB) { Write-Output "Default stores only. BLOOD_DB override excluded: $env:BLOOD_DB" }
    foreach ($key in 'current','workspaces','objects','packages','toolchain') {
        $group = $stats[$key]
        $label = if ($group.path) { $group.path } elseif ($key -eq 'objects') { 'disabled' } else { 'no store' }
        Write-Output ('{0,-12} {1,10:N2} MiB  {2,8} files  {3}' -f $key, ($group.bytes / 1MB), $group.files, $label)
    }
    Write-Output 'Workspaces includes the current store.'
    return
}

if ($All) {
    # Blood also prunes downloaded packages on explicit passes. Point that
    # category at an absent, private path so subsequent --frozen builds work.
    $savedPackages = $env:BLOOD_PKG_CACHE
    try {
        $env:BLOOD_PKG_CACHE = Join-Path $root ('.dracula-unused-' + [guid]::NewGuid().ToString('N'))
        $flags = @('cache','prune','--max-gb','0','--json')
        if ($DryRun) { $flags += '--dry-run' }
        $raw = & $Compiler @flags
        if ($LASTEXITCODE) { throw "Blood cache prune failed. $raw" }
        $result = $raw | ConvertFrom-Json
        if (!$result.ok -or $result.skipped_busy) { throw 'Blood could not acquire the cache lock.' }
        $result | Add-Member -NotePropertyName scope -NotePropertyValue 'all'
    } finally { $env:BLOOD_PKG_CACHE = $savedPackages }
} else {
    $result = [ordered]@{
        ok = $true; scope = 'workspace'; dry_run = [bool]$DryRun
        freed_bytes = $current.bytes; removed_entries = $current.files; skipped_busy_stores = 0
    }
    if ($stores.Count -and !$DryRun) {
        $store = $stores[0]
        $slot = [IO.Directory]::GetParent($store)
        $locks = Join-Path $root 'v1/locks'
        $slotFile = Join-Path $locks ($slot.Name + '.lock')
        $leaseFile = Join-Path $store '.prune.lock'
        foreach ($item in $locks, $slotFile, $leaseFile) { Assert-DraculaPlainPath $item }
        # Follow Blood's slot -> store lock order. FileShare.None takes an
        # exclusive flock on Unix and excludes existing open handles on Windows.
        $lock = $lease = $null
        $retired = Join-Path $slot.FullName ('.dracula-clean-' + [guid]::NewGuid().ToString('N'))
        try {
            try {
                $lock = [IO.File]::Open($slotFile, 'Open', 'ReadWrite', 'None')
                $lease = [IO.File]::Open($leaseFile, 'Open', 'ReadWrite', 'None')
            } catch [IO.IOException] {
                throw "Workspace cache busy or unavailable. Unable to lock '$store'."
            }
            if (!(Test-DraculaOwner $slot.FullName) -or (Resolve-Path -LiteralPath $store).ProviderPath -cne $store) {
                throw 'Workspace store changed during cleanup.'
            }
            Assert-DraculaPlainPath $store
            if (Get-ChildItem -LiteralPath $store -Recurse -Force -Attributes ReparsePoint | Select-Object -First 1) {
                throw 'Refusing to remove a workspace store containing links.'
            }
            # NTFS refuses directory renames while a descendant handle is open.
            if ($IsWindows) { $lease.Dispose() }
            [IO.Directory]::Move($store, $retired)
        } finally {
            if ($lease) { $lease.Dispose() }
            if ($lock) { $lock.Dispose() }
        }
        foreach ($dir in $root, (Join-Path $root 'v1'), $ws, $slot.FullName, $retired) { Assert-DraculaPlainPath $dir }
        if ((Resolve-Path -LiteralPath $retired).ProviderPath -cne $retired) { throw 'Retired store path changed.' }
        Remove-Item -LiteralPath $retired -Force -Recurse
    }
}
if ($Json) { $result | ConvertTo-Json; return }
$verb = if ($DryRun) { 'Would remove' } else { 'Removed' }
Write-Output ('{0} {1} entries ({2:N2} MiB) from {3} cache.' -f $verb, $result.removed_entries, ($result.freed_bytes / 1MB), $result.scope)
if ($result.skipped_busy_stores) { Write-Warning "Skipped $($result.skipped_busy_stores) busy stores." }
