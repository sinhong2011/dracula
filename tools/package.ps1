#Requires -Version 7.0
# Package a successful release build without collecting other files from dist/.
param([Parameter(Mandatory)][string]$Binary,[string]$Workspace,[string]$Entry,[switch]$WebView)
$ErrorActionPreference = 'Stop'
if (!$IsWindows -and !$IsMacOS) { throw 'Packaging supports Windows and macOS hosts.' }
if (!(Test-Path -LiteralPath $Binary -PathType Leaf)) { throw 'Missing release executable.' }
$name = Split-Path $Binary -Leaf
if ($IsWindows) { $name = [IO.Path]::GetFileNameWithoutExtension($name) }
$manifest = if (Test-Path "$Workspace/app/package.blood") { "$Workspace/app/package.blood" }
    elseif (Test-Path "$Workspace/package.blood") { "$Workspace/package.blood" }
    else { "$Workspace/examples/$Entry/package.blood" }
$version = [regex]::Match((Get-Content -LiteralPath $manifest -Raw), 'version:\s*"([0-9]+\.[0-9]+\.[0-9]+)').Groups[1].Value
if (!$version) { throw 'Expected a numeric x.y.z version in package.blood.' }
$arch = [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant()
$os = if ($IsMacOS) { 'macos' } else { 'windows' }
$out = Join-Path $Workspace "dist/$name-$version-$os-$arch.zip"
foreach ($file in $out,"$out.sha256") {
    if ((Test-Path -LiteralPath $file) -and ((Get-Item -LiteralPath $file -Force).LinkType -or (Test-Path -LiteralPath $file -PathType Container))) {
        throw "Expected a regular file at $file"
    }
}
$stage = Join-Path $Workspace "dist/package-$([guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory -Path "$stage/payload"
$payload = "$stage/payload"
$notice = "$Workspace/pkg/dracula/LICENSE"
if (!(Test-Path -LiteralPath $notice)) { $notice = "$PSScriptRoot/../LICENSE" }
if (!(Test-Path -LiteralPath $notice)) { throw 'Missing Dracula license. Run dracula update before packaging.' }
Copy-Item -LiteralPath $notice -Destination "$payload/Dracula-LICENSE.txt"
if ($IsWindows) {
    Copy-Item -LiteralPath $Binary -Destination $payload
    if ($WebView) { & "$PSScriptRoot/webview2.ps1" -Destination $payload }
    [IO.Compression.ZipFile]::CreateFromDirectory($payload, "$stage/bundle.zip")
} else {
    $app = "$payload/$name.app"
    $null = New-Item -ItemType Directory -Path "$app/Contents/MacOS","$app/Contents/Resources"
    Copy-Item -LiteralPath $Binary -Destination "$app/Contents/MacOS/$name"
    Copy-Item -LiteralPath $notice -Destination "$app/Contents/Resources/Dracula-LICENSE.txt"
    $label = [Security.SecurityElement]::Escape($name)
    $slug = $name.ToLowerInvariant() -replace '[^a-z0-9-]+','-'
    $identifier = if ($env:DRACULA_BUNDLE_ID) { $env:DRACULA_BUNDLE_ID } else { "app.dracula.$slug" }
    if ($identifier -notmatch '^[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+$') { throw 'Use a reverse-DNS DRACULA_BUNDLE_ID.' }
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
    & /usr/bin/codesign --force --sign - $app
    if ($LASTEXITCODE) { throw 'Ad hoc app signing failed.' }
    & /usr/bin/codesign --verify --strict $app
    if ($LASTEXITCODE) { throw 'App signature verification failed.' }
    & /usr/bin/ditto -c -k --norsrc $payload "$stage/bundle.zip"
    if ($LASTEXITCODE) { throw 'Could not archive the app bundle.' }
}
[IO.File]::Move("$stage/bundle.zip",$out,$true)
$hash = (Get-FileHash -LiteralPath $out -Algorithm SHA256).Hash.ToLowerInvariant()
"$hash  $(Split-Path $out -Leaf)" | Set-Content -LiteralPath "$out.sha256" -Encoding utf8NoBOM
# Only remove the uniquely generated staging tree after a verified archive exists.
$stagePath = (Get-Item -LiteralPath $stage).FullName
if ((Split-Path $stagePath -Parent) -eq (Get-Item -LiteralPath "$Workspace/dist").FullName -and
    (Split-Path $stagePath -Leaf) -match '^package-[a-f0-9]{32}$') {
    Remove-Item -LiteralPath $stagePath -Recurse -Force
}
Write-Host "Packaged $out"
Write-Host "SHA256 $hash"
