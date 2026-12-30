#Requires -Version 7.0
# Exercise a real drag-install image without installing or launching its app.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
if (!$IsMacOS) { throw 'The disk image test requires macOS.' }
. "$PSScriptRoot/installer-mac.ps1"
$base = [IO.Path]::GetTempPath()
$work = Join-Path $base "dracula-dmg-test-$([guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory -Path $work
$mounted = $false
try {
    $name = 'Monitor 測試'
    $payload = "$work/input files"
    $app = "$payload/$name.app"
    $image = "$work/$name.dmg"
    $mount = "$work/mount"
    $null = New-Item -ItemType Directory -Path "$app/Contents/MacOS"
    Set-Content -LiteralPath "$payload/Dracula-LICENSE.txt" -Value 'Demo license'
    Set-Content -LiteralPath "$payload/unrelated.txt" -Value 'Must stay out of the DMG'
    Copy-Item -LiteralPath /usr/bin/true -Destination "$app/Contents/MacOS/$name"
    @"
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>$name</string>
<key>CFBundleName</key><string>$name</string>
<key>CFBundleIdentifier</key><string>app.dracula.dmg-test</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1.0.0</string>
</dict></plist>
"@ | Set-Content -LiteralPath "$app/Contents/Info.plist" -Encoding utf8NoBOM
    & /usr/bin/codesign --force --sign - $app
    if ($LASTEXITCODE) { throw 'Could not create the test app.' }
    $exe = (Get-FileHash -LiteralPath "$app/Contents/MacOS/$name").Hash
    $license = (Get-FileHash -LiteralPath "$payload/Dracula-LICENSE.txt").Hash
    New-DraculaDiskImage -Payload $payload -Name $name -Destination $image
    if (Test-Path -LiteralPath "$payload/Applications") { throw 'Disk image modified the ZIP payload.' }
    & /usr/bin/ditto -c -k --sequesterRsrc $payload "$work/portable.zip"
    if ($LASTEXITCODE) { throw 'Failed to archive the portable payload.' }
    $zip = [IO.Compression.ZipFile]::OpenRead("$work/portable.zip")
    try {
        if ($zip.Entries.FullName -match '^Applications(/|$)' -or 'Dracula-LICENSE.txt' -notin $zip.Entries.FullName) {
            throw 'Unexpected portable ZIP contents.'
        }
    } finally { $zip.Dispose() }
    if ((Get-FileHash -LiteralPath "$app/Contents/MacOS/$name").Hash -ne $exe) { throw 'Original executable changed.' }
    if (Get-ChildItem -LiteralPath $work -Filter 'dmg-*') { throw 'Disk image staging directory left behind.' }
    foreach ($path in $image, "$payload/inside.dmg", 'relative.dmg') {
        try {
            New-DraculaDiskImage -Payload $payload -Name $name -Destination $path
            throw 'Invalid destination accepted.'
        } catch {
            if ($_.Exception.Message -notmatch 'already exists|separate staging|absolute .dmg') { throw }
        }
    }

    $help = & /usr/sbin/diskutil image attach --help 2>&1
    if (!$LASTEXITCODE -and $help -match '--mountPoint') {
        $format = & /usr/sbin/diskutil image info --plist $image | & /usr/bin/plutil -extract 'Image Format' raw -o - -
        if ($LASTEXITCODE -or $format -ne 'UDZO') { throw 'Expected zlib-compressed disk image.' }
        & /usr/sbin/diskutil image attach --readOnly --nobrowse --mountPoint $mount $image
    } else {
        $format = & /usr/bin/hdiutil imageinfo -format $image
        if ($LASTEXITCODE -or $format -ne 'UDZO') { throw 'Expected zlib-compressed disk image.' }
        & /usr/bin/hdiutil attach -readonly -nobrowse -mountpoint $mount $image
    }
    if ($LASTEXITCODE) { throw 'Could not mount the image.' }
    $mounted = $true
    $info = & /usr/sbin/diskutil info -plist $mount | & /usr/bin/plutil -convert json -o - - | ConvertFrom-Json
    if ($LASTEXITCODE -or $info.WritableVolume -ne $false -or $info.VolumeName -cne $name) {
        throw 'Expected a read-only volume with the app name.'
    }
    $link = & /usr/bin/readlink "$mount/Applications"
    if ($LASTEXITCODE -or $link -cne '/Applications') { throw 'Unexpected Applications link.' }
    if (Test-Path -LiteralPath "$mount/unrelated.txt") { throw 'Included unrelated file.' }
    if ((Get-FileHash -LiteralPath "$mount/Dracula-LICENSE.txt").Hash -ne $license -or
        (Get-FileHash -LiteralPath "$mount/$name.app/Contents/MacOS/$name").Hash -ne $exe) {
        throw 'Unexpected app or license contents.'
    }
    & /usr/bin/codesign --verify --strict "$mount/$name.app"
    if ($LASTEXITCODE) { throw 'The mounted app signature did not verify.' }
} finally {
    if ($mounted) {
        & /usr/sbin/diskutil eject $mount
        if ($LASTEXITCODE) { throw "Could not detach the test image at $mount. Keeping the fixture." }
    }
    $dir = Get-Item -LiteralPath $work -Force
    if (!$dir.LinkType -and $dir.Parent.FullName -eq $base.TrimEnd('/') -and $dir.Name -match '^dracula-dmg-test-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
Write-Host 'Verified the read-only volume, app signature, Applications link, license, isolated ZIP payload and ejection.'
