#Requires -Version 7.0
# Publish only a finished archive and any requested installer. Never collect dist/.
param(
    [Parameter(Mandatory)][string]$Binary, [Parameter(Mandatory)][string]$Workspace,
    [string]$Entry, [switch]$WebView, [switch]$Installer, [switch]$Sign, [switch]$Notarize, [switch]$Updates, [switch]$ExportBinary
)
$ErrorActionPreference = 'Stop'
if ($IsLinux) {
    if ([Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture -ne 'X64') { throw 'Linux packaging requires x86_64.' }
    if ($Updates -or $WebView) { throw 'Linux packages currently support native-only applications without the updater.' }
} elseif (!$IsWindows -and !$IsMacOS) { throw 'Packaging supports Windows, macOS and Linux x64 hosts.' }
. "$PSScriptRoot/signing.ps1"
Assert-DraculaSigning -Sign:$Sign -Notarize:$Notarize
$inputFile = Get-Item -LiteralPath $Binary -Force
if ($inputFile.LinkType -or $inputFile.PSIsContainer -or !$inputFile.Length) { throw 'Expected a regular release executable.' }
$name = if ($IsWindows) { $inputFile.BaseName } else { $inputFile.Name }
if ($name -match '[\x00-\x1f/\\]' -or $name -in '','.','..') { throw 'Invalid package name.' }
$manifest = if (Test-Path -LiteralPath "$Workspace/app/package.blood") { "$Workspace/app/package.blood" }
    elseif (Test-Path -LiteralPath "$Workspace/package.blood") { "$Workspace/package.blood" }
    else { "$Workspace/examples/$Entry/package.blood" }
$source = [regex]::Replace([IO.File]::ReadAllText($manifest), '"(?:\\.|[^"\\])*"|//[^\r\n]*', {
    param($match)
    if (!$match.Value.StartsWith('//')) { $match.Value }
})
$versions = [regex]::Matches($source, '\bversion:\s*"([0-9]+\.[0-9]+\.[0-9]+)"')
if ($versions.Count -ne 1) { throw 'Expected a numeric x.y.z version in package.blood.' }
$version = $versions[0].Groups[1].Value
$arch = [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString().ToLowerInvariant()
$os = if ($IsMacOS) { 'macos' } elseif ($IsLinux) { 'linux' } else { 'windows' }
$stem = "$name-$version-$os-$arch"
$slug = $name.ToLowerInvariant() -replace '[^a-z0-9-]+','-'
if ($IsLinux) {
    $slug = $slug.Trim('-')
    if (!$slug -and !$env:DRACULA_BUNDLE_ID) { throw 'Set DRACULA_BUNDLE_ID to an ASCII reverse-DNS identifier for this application.' }
}
$identifier = if ($env:DRACULA_BUNDLE_ID) { $env:DRACULA_BUNDLE_ID } else { "app.dracula.$slug" }
if ($Updates) {
    . "$PSScriptRoot/updates.ps1"
    $settings = Get-DraculaUpdateSettings -Workspace $Workspace -Name $name -Version $version -Platform "$os-$arch" -WebView:$WebView -Sign:$Sign
    $identifier = $settings.Identifier
}
if (($IsMacOS -or $Installer) -and $identifier -cnotmatch '\A[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+\z') {
    throw 'Use a reverse-DNS DRACULA_BUNDLE_ID.'
}
if (($Installer -or $Sign) -and !$Updates -and !$env:DRACULA_BUNDLE_ID -and $slug -notmatch '[a-z0-9]') {
    throw 'Set DRACULA_BUNDLE_ID to a unique reverse-DNS identifier for this application.'
}
$notice = "$Workspace/pkg/dracula/LICENSE"
if (!(Test-Path -LiteralPath $notice -PathType Leaf)) { $notice = "$PSScriptRoot/../LICENSE" }
if (!(Test-Path -LiteralPath $notice -PathType Leaf)) { throw 'Missing Dracula license. Run dracula update before packaging.' }
$dist = Get-Item -LiteralPath "$Workspace/dist" -Force
if ($dist.LinkType -or !$dist.PSIsContainer) { throw 'Expected a regular dist directory for packaging.' }
$stage = Join-Path $dist.FullName "package-$([guid]::NewGuid().ToString('N'))"
$payload = Join-Path $stage 'payload'
$archive = if ($IsLinux) { "$stage/$stem.tar.gz" } else { "$stage/$stem.zip" }
$artifacts = @($archive)
if ($Installer) {
    $setup = if ($IsWindows) { "$stage/$stem-setup.exe" } elseif ($IsLinux) { "$stage/$stem.deb" } else { "$stage/$stem.dmg" }
    $artifacts += $setup
}

# A failing signature, notary submission or installer must leave earlier output intact.
# Serialize the final moves, keep backups and undo a partial replacement on I/O failure.
function Publish-DraculaFiles([string[]]$Files, [string]$Folder, [string]$Backup) {
    $lock = [IO.FileStream]::new("$Folder/.dracula-package.lock", [IO.FileMode]::CreateNew,
        [IO.FileAccess]::Write, [IO.FileShare]::None, 1, [IO.FileOptions]::DeleteOnClose)
    $installed = @()
    $saved = @()
    try {
        foreach ($file in $Files) {
            $target = Join-Path $Folder ([IO.Path]::GetFileName($file))
            if (Test-Path -LiteralPath $target) {
                $item = Get-Item -LiteralPath $target -Force
                if ($item.LinkType -or $item.PSIsContainer) { throw "Expected a regular file at $target" }
                $previous = Join-Path $Backup $item.Name
                [IO.File]::Move($target, $previous)
                $saved += @{ Source = $previous; Target = $target }
            }
            [IO.File]::Move($file, $target)
            $installed += @{ Target = $target; Source = $file }
        }
    } catch {
        foreach ($item in $installed) { [IO.File]::Move($item.Target, $item.Source) }
        foreach ($item in $saved) { [IO.File]::Move($item.Source, $item.Target) }
        throw
    } finally { $lock.Dispose() }
}

$null = New-Item -ItemType Directory -Path $stage
$backup = Join-Path $stage 'previous'
$published = $false
try {
    $null = New-Item -ItemType Directory -Path $payload,$backup
    Copy-Item -LiteralPath $notice -Destination "$payload/Dracula-LICENSE.txt"
    if ($Updates) {
        $sdk = Invoke-DraculaGo @('env','GOROOT')
        $goNotice = [IO.File]::ReadAllText((Join-Path $sdk 'LICENSE'))
        [IO.File]::AppendAllText("$payload/Dracula-LICENSE.txt", "`n`nGo runtime and standard library`n`n$goNotice")
    }
    if ($IsWindows) {
        $exe = "$payload/$name.exe"
        Copy-Item -LiteralPath $Binary -Destination $exe
        if ($WebView) { & "$PSScriptRoot/webview2.ps1" -Destination $payload }
        if ($Sign) { Invoke-DraculaSign -Path $exe -Sign }
        if ($Updates) {
            $helper = "$payload/DraculaUpdater.exe"
            New-DraculaUpdater $settings $helper
            if ($Sign) { Invoke-DraculaSign -Path $helper -Sign }
        }
        [IO.Compression.ZipFile]::CreateFromDirectory($payload, $archive)
        if ($Installer) {
            . "$PSScriptRoot/installer-win.ps1"
            New-DraculaSetup -Payload $payload -Name $name -Identifier $identifier -Version $version -Destination $setup -Sign:$Sign
            if ($Sign) { Invoke-DraculaSign -Path $setup -Sign }
        }
    } elseif ($IsLinux) {
        . "$PSScriptRoot/linux.ps1"
        . "$PSScriptRoot/installer-linux.ps1"
        $id = $identifier.ToLowerInvariant()
        Assert-DraculaLinuxMetadata $id $name
        $null = [IO.Directory]::CreateDirectory("$payload/bin")
        [IO.File]::Copy($Binary, "$payload/bin/$id")
        Copy-DraculaLinuxRenderer "$payload/bin/$id" "$payload/lib" $payload '$ORIGIN/../lib'
        if ($Installer) {
            New-DraculaDeb -Payload $payload -Package $id -Name $name -Version $version -Destination $setup
        }
        New-DraculaDesktopEntry -Package $id -Name $name -Destination "$payload/$id.desktop" -Exec $id
        $script = [IO.File]::ReadAllText("$PSScriptRoot/linux-install.sh").Replace('@PACKAGE@',$id)
        [IO.File]::WriteAllText("$payload/install.sh", $script)
        & chmod 0755 "$payload/bin/$id" "$payload/install.sh"
        if ($LASTEXITCODE) { throw 'Could not set Linux executable permissions.' }
        [IO.Directory]::Move($payload, "$stage/$id")
        & tar --owner=0 --group=0 --numeric-owner -czf $archive -C $stage $id
        if ($LASTEXITCODE) { throw 'Could not archive the Linux app.' }
    } else {
        $app = "$payload/$name.app"
        $null = New-Item -ItemType Directory -Path "$app/Contents/MacOS","$app/Contents/Resources"
        Copy-Item -LiteralPath $Binary -Destination "$app/Contents/MacOS/$name"
        Copy-Item -LiteralPath "$payload/Dracula-LICENSE.txt" -Destination "$app/Contents/Resources/Dracula-LICENSE.txt"
        $label = [Security.SecurityElement]::Escape($name)
    @"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>$label</string>
<key>CFBundleName</key><string>$label</string>
<key>CFBundleIdentifier</key><string>$identifier</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>$version</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
"@ | Set-Content -LiteralPath "$app/Contents/Info.plist" -Encoding utf8NoBOM
        if ($Updates) {
            $null = New-Item -ItemType Directory -Path "$app/Contents/Helpers"
            $helper = "$app/Contents/Helpers/DraculaUpdater"
            New-DraculaUpdater $settings $helper
            Invoke-DraculaSign -Path $helper -Sign:$Sign -Identifier "$identifier.updater"
        }
        Invoke-DraculaSign -Path $app -Sign:$Sign
        if ($Notarize) { Invoke-DraculaNotary -Path $app -Stage $stage }
        # Preserve stapled tickets and executable permissions in the portable archive.
        & /usr/bin/ditto -c -k --sequesterRsrc $payload $archive
        if ($LASTEXITCODE) { throw 'Could not archive the app bundle.' }
        if ($Installer) {
            . "$PSScriptRoot/installer-mac.ps1"
            New-DraculaDiskImage -Payload $payload -Name $name -Destination $setup
            if ($Sign) { Invoke-DraculaSign -Path $setup -Identifier "$identifier.dmg" -Sign }
            if ($Notarize) { Invoke-DraculaNotary -Path $setup -Stage $stage }
        }
    }
    if ($Updates) {
        $metadata = "$stage/latest-$os-$arch.json"
        New-DraculaUpdateManifest $settings $archive $metadata
        $artifacts += $metadata
    }
    $files = @()
    foreach ($artifact in $artifacts) {
        $item = Get-Item -LiteralPath $artifact
        if ($item.LinkType -or $item.PSIsContainer -or !$item.Length) { throw "Invalid artifact $artifact" }
        $hash = (Get-FileHash -LiteralPath $artifact -Algorithm SHA256).Hash.ToLowerInvariant()
        [IO.File]::WriteAllText("$artifact.sha256", "$hash  $($item.Name)" + [Environment]::NewLine)
        $files += $artifact,"$artifact.sha256"
    }
    if ($ExportBinary -and !($IsMacOS -and $Sign)) {
        # A Developer ID signature belongs to the complete app bundle. Do not
        # export its executable as a separate signed product.
        $loose = Join-Path $stage 'executable'
        $null = New-Item -ItemType Directory -Path $loose
        $built = if ($IsWindows) { $exe } else { $Binary }
        Copy-Item -LiteralPath $built -Destination $loose
        $files += Join-Path $loose $inputFile.Name
    }
    Publish-DraculaFiles -Files $files -Folder $dist.FullName -Backup $backup
    $published = $true
    foreach ($artifact in $artifacts) {
        $target = Join-Path $dist.FullName ([IO.Path]::GetFileName($artifact))
        Write-Host "Packaged $target"
        Write-Host "SHA256 $(([IO.File]::ReadAllText("$target.sha256")).Substring(0,64))"
    }
} finally {
    $dir = Get-Item -LiteralPath $stage -Force
    if (!$published -and (Test-Path -LiteralPath $backup) -and (Get-ChildItem -LiteralPath $backup -Force)) {
        Write-Warning "Restore the previous files saved at $backup."
    } elseif (!$dir.LinkType -and $dir.Parent.FullName -eq $dist.FullName -and $dir.Name -match '^package-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
