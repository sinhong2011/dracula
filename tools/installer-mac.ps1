#Requires -Version 7.0

# Work on a copy so the Applications link never leaks into the portable ZIP.
function New-DraculaDiskImage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Payload,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Destination
    )
    $ErrorActionPreference = 'Stop'
    # On older hosts diskutil does not recognize the image subcommand.
    $PSNativeCommandUseErrorActionPreference = $false
    if (!$IsMacOS) { throw 'Creating a disk image requires macOS.' }
    if ($Name -match '^-|[/\\:\x00-\x1f]' -or $Name -in '.','..' -or !$Name.Trim()) {
        throw 'Expected a plain app name for the disk image.'
    }
    if (![IO.Path]::IsPathFullyQualified($Destination) -or [IO.Path]::GetExtension($Destination) -ne '.dmg') {
        throw 'Expected an absolute .dmg destination.'
    }
    $parent = Get-Item -LiteralPath ([IO.Path]::GetDirectoryName($Destination)) -Force
    $source = Get-Item -LiteralPath $Payload -Force
    if (!$parent.PSIsContainer -or $parent.LinkType -or !$source.PSIsContainer -or $source.LinkType -or
        $parent.FullName -eq $source.FullName -or $parent.FullName.StartsWith("$($source.FullName)/", [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Use separate staging directories for the payload and disk image.'
    }
    if (Get-Item -LiteralPath $Destination -Force -ErrorAction SilentlyContinue) { throw 'Disk image already exists.' }
    $app = Get-Item -LiteralPath (Join-Path $source.FullName "$Name.app") -Force
    $license = Get-Item -LiteralPath (Join-Path $source.FullName 'Dracula-LICENSE.txt') -Force
    if (!$app.PSIsContainer -or $app.LinkType -or $license.PSIsContainer -or $license.LinkType) {
        throw 'Expected an app bundle and a regular Dracula license.'
    }
    $work = New-Item -ItemType Directory -Path (Join-Path $parent.FullName "dmg-$([guid]::NewGuid().ToString('N'))")
    $root = Join-Path $work.FullName 'root'
    $image = Join-Path $work.FullName 'installer.dmg'
    try {
        $null = New-Item -ItemType Directory -Path $root
        # ditto preserves the signed bundle's metadata, including stapled tickets.
        & /usr/bin/ditto $app.FullName "$root/$Name.app"
        if ($LASTEXITCODE) { throw 'Could not copy the app into the disk image.' }
        Copy-Item -LiteralPath $license.FullName -Destination $root
        & /bin/ln -s /Applications "$root/Applications"
        if ($LASTEXITCODE) { throw 'Could not create the Applications link.' }

        # macOS 27 deprecates hdiutil create. Probe the replacement before use.
        $help = & /usr/sbin/diskutil image create from --help 2>&1
        if (!$LASTEXITCODE -and $help -match '--volumeName') {
            & /usr/sbin/diskutil image create from --format UDZO --volumeName $Name $root $image | Out-Null
        } else {
            & /usr/bin/hdiutil create -quiet -fs HFS+ -format UDZO -volname $Name -srcfolder $root $image
        }
        if ($LASTEXITCODE) { throw 'Could not create the compressed disk image.' }
        & /usr/bin/hdiutil verify -quiet $image
        if ($LASTEXITCODE) { throw 'Disk image verification failed.' }
        [IO.File]::Move($image, $Destination)
    } finally {
        $dir = Get-Item -LiteralPath $work.FullName -Force
        if (!$dir.LinkType -and $dir.Parent.FullName -eq $parent.FullName -and $dir.Name -match '^dmg-[a-f0-9]{32}$') {
            Remove-Item -LiteralPath $dir.FullName -Recurse -Force
        }
    }
}
