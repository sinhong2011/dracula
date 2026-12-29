#Requires -Version 7.0
# Install the Windows toolkit for the current user. With -Archive, place its
# matching .sha256 beside the ZIP file. -NoPath leaves the user PATH untouched.
[CmdletBinding()]
param(
    [ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version = '0.5.0',
    [string]$Prefix = "$env:LOCALAPPDATA\Programs\Dracula",
    [string]$Archive,
    [switch]$NoPath
)
$ErrorActionPreference = 'Stop'
if (!$IsWindows -or [Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64') {
    throw 'This installer targets Windows x64. Use install.sh for Apple silicon.'
}
if ([string]::IsNullOrWhiteSpace($Prefix) -or $Prefix.Contains(';')) {
    throw 'Choose a dedicated installation directory without semicolons.'
}
$Prefix = [IO.Path]::TrimEndingDirectorySeparator($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Prefix))
$parent = [IO.Path]::GetDirectoryName($Prefix)
if (!$parent -or $Prefix -eq $HOME -or $Prefix -eq $PWD.Path) { throw "Choose a dedicated directory instead of $Prefix." }
$keepPrevious = $false
if (Test-Path -LiteralPath $Prefix) {
    $existing = Get-Item -LiteralPath $Prefix -Force
    if (!$existing.PSIsContainer -or $existing.LinkType) { throw "Expected a regular directory at $Prefix." }
    if (Get-ChildItem -LiteralPath $Prefix -Force | Select-Object -First 1) {
        if (!(Test-Path -LiteralPath "$Prefix\.dracula-install" -PathType Leaf) -or
            !(Test-Path -LiteralPath "$Prefix\bin\dracula.exe" -PathType Leaf)) {
            throw "Refusing to replace an unrelated directory at $Prefix. Choose an empty -Prefix."
        }
        $keepPrevious = $true
    }
}
$null = [IO.Directory]::CreateDirectory($parent)
$parent = (Get-Item -LiteralPath $parent -Force).FullName
$id = [guid]::NewGuid().ToString('N')
$stage = Join-Path $parent ".dracula-install-$id"
$null = New-Item -ItemType Directory -Path $stage
try {
    if ($Archive) {
        $Archive = (Resolve-Path -LiteralPath $Archive).ProviderPath
    } else {
        $name = "dracula-$Version-windows-x64.zip"
        $url = "https://github.com/sinhong2011/dracula/releases/download/v$Version/$name"
        $Archive = Join-Path $stage $name
        Invoke-WebRequest -Uri "$url.sha256" -OutFile "$Archive.sha256"
        Invoke-WebRequest -Uri $url -OutFile $Archive
    }
    $digest = (Get-Content -Raw -LiteralPath "$Archive.sha256").Trim()
    if ($digest -notmatch '^([a-f0-9]{64})(?:[ \t]+.+)?$' -or
        $Matches[1] -ne (Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash) {
        throw 'SHA-256 verification failed. The toolkit was not installed.'
    }
    $zip = [IO.Compression.ZipFile]::OpenRead($Archive)
    try {
        foreach ($entry in $zip.Entries) {
            if (!$entry.FullName.StartsWith('dracula/', [StringComparison]::Ordinal) -or
                $entry.FullName -match '[:\\]|/\.{1,2}(/|$)|[. ](/|$)' -or
                (($entry.ExternalAttributes -shr 16) -band 0xf000) -eq 0xa000) {
                throw "Unexpected ZIP entry: $($entry.FullName)"
            }
        }
    } finally { $zip.Dispose() }
    [IO.Compression.ZipFile]::ExtractToDirectory($Archive, $stage)
    $kit = Join-Path $stage 'dracula'
    foreach ($file in 'bin/dracula.exe','dracula.ps1','CLI-HELP.txt','LICENSE','workspace.blood','tools/blood.ps1','pkg/dracula/package.blood') {
        if (!(Test-Path -LiteralPath "$kit/$file" -PathType Leaf)) { throw "Incomplete distribution. Missing $file." }
    }
    if ((Get-Content -Raw -LiteralPath "$kit/VERSION").Trim() -cne $Version) { throw "Expected Dracula $Version." }
    [IO.File]::WriteAllText("$kit/.dracula-install", $Version)
    $backup = "$Prefix.previous-$id"
    if ($keepPrevious) {
        [IO.Directory]::Move($Prefix, $backup)
    } elseif ([IO.Directory]::Exists($Prefix)) {
        [IO.Directory]::Delete($Prefix, $false) # Empty directories only.
    }
    try {
        [IO.Directory]::Move($kit, $Prefix)
    } catch {
        if ($keepPrevious) { [IO.Directory]::Move($backup, $Prefix) }
        throw
    }
    if ($keepPrevious) { Write-Host "Previous installation retained at $backup" }
} finally {
    $temp = Get-Item -LiteralPath $stage -Force
    if (!$temp.LinkType -and $temp.Parent.FullName -eq $parent -and $temp.Name -eq ".dracula-install-$id") {
        Remove-Item -LiteralPath $temp.FullName -Recurse -Force
    }
}
$bin = Join-Path $Prefix 'bin'
Write-Host "Installed Dracula $Version in $Prefix."
if (!$NoPath) {
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if (($userPath -split ';') -notcontains $bin) {
        $nextPath = if ($userPath) { $userPath.TrimEnd(';') + ';' + $bin } else { $bin }
        [Environment]::SetEnvironmentVariable('Path', $nextPath, 'User')
    }
    Write-Host 'Open a new terminal and run dracula doctor.'
} else {
    Write-Host "Run & '$bin\dracula.exe' doctor"
}
