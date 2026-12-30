#Requires -Version 7.0

# These values are also filenames and unquoted fields in two file formats.
function Assert-DraculaLinuxMetadata([string]$Package, [string]$Name) {
    $label = '[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?'
    if ($Package.Length -gt 127 -or $Package -cnotmatch "\A$label(?:\.$label)+\z") {
        throw 'Expected a lowercase ASCII reverse-DNS package identifier up to 127 characters.'
    }
    if ($Name -cnotmatch '\A[\p{L}\p{N}][\p{L}\p{M}\p{N} ._+()&''-]{0,79}\z' -or $Name.EndsWith(' ')) {
        throw 'Expected a plain application name up to 80 characters starting with a letter or digit.'
    }
}

function Get-DraculaLinuxDirectory([string]$Path) {
    $directory = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    if (!$directory.PSIsContainer -or $directory.LinkType -or $directory.PSProvider.Name -ne 'FileSystem') {
        throw "Expected a regular directory at $Path."
    }
    $directory
}

function New-DraculaDesktopEntry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Package,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Destination,
        [Parameter(Mandatory)][string]$Exec
    )
    $ErrorActionPreference = 'Stop'
    Assert-DraculaLinuxMetadata $Package $Name
    # Exec is a single known program. No shell, arguments or desktop field codes.
    if (!$Exec.Equals("/usr/bin/$Package") -and !$Exec.Equals($Package)) {
        throw 'Expected the package executable name or its absolute path in /usr/bin.'
    }
    if (![IO.Path]::IsPathFullyQualified($Destination) -or [IO.Path]::GetExtension($Destination) -cne '.desktop') {
        throw 'Expected an absolute .desktop destination.'
    }
    $null = Get-DraculaLinuxDirectory ([IO.Path]::GetDirectoryName($Destination))
    $bytes = [Text.Encoding]::UTF8.GetBytes((@(
        '[Desktop Entry]', 'Type=Application', "Name=$Name", "Exec=$Exec",
        'Terminal=false', 'Categories=Utility;', ''
    ) -join [char]10))
    $stream = [IO.File]::Open($Destination, 'CreateNew', 'Write', 'None')
    try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
}

function New-DraculaDeb {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Payload,
        [Parameter(Mandatory)][string]$Package,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Version,
        [Parameter(Mandatory)][string]$Destination
    )
    $ErrorActionPreference = 'Stop'
    $PSNativeCommandUseErrorActionPreference = $false
    if (!$IsLinux -or [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString() -ne 'X64') {
        throw 'Creating a Debian package requires an x64 Linux host.'
    }
    Assert-DraculaLinuxMetadata $Package $Name
    if ($Version -cnotmatch '\A[0-9]{1,9}\.[0-9]{1,9}\.[0-9]{1,9}\z') { throw 'Expected a numeric x.y.z version.' }
    if (![IO.Path]::IsPathFullyQualified($Destination) -or [IO.Path]::GetExtension($Destination) -cne '.deb') {
        throw 'Expected an absolute .deb destination.'
    }
    if (Get-Item -LiteralPath $Destination -Force -ErrorAction SilentlyContinue) { throw 'Debian package already exists.' }
    $parent = Get-DraculaLinuxDirectory ([IO.Path]::GetDirectoryName($Destination))
    $source = Get-DraculaLinuxDirectory $Payload
    if ($parent.FullName.Equals($source.FullName) -or $parent.FullName.StartsWith("$($source.FullName)/", [StringComparison]::Ordinal)) {
        throw 'Use separate staging directories for the payload and Debian package.'
    }
    $null = Get-DraculaLinuxDirectory "$($source.FullName)/bin"
    $null = Get-DraculaLinuxDirectory "$($source.FullName)/lib"
    foreach ($tool in 'dpkg-deb','dpkg-shlibdeps','objdump') {
        if (!(Test-Path -LiteralPath "/usr/bin/$tool" -PathType Leaf)) { throw "Install dpkg, dpkg-dev and binutils. Missing $tool." }
    }

    $leaf = "deb-$([guid]::NewGuid().ToString('N'))"
    $work = (New-Item -ItemType Directory -Path (Join-Path $parent.FullName $leaf)).FullName
    $tree = "$work/root"
    $app = "$tree/usr/lib/$Package"
    $desktop = "$tree/usr/share/applications/$Package.desktop"
    $control = "$tree/DEBIAN/control"
    $archive = "$work/installer.deb"
    try {
        $null = New-Item -ItemType Directory -Path "$work/debian","$tree/DEBIAN","$app/bin","$app/lib","$tree/usr/bin","$tree/usr/share/applications"
        # Never include a caller's DEBIAN directory, scripts or unrelated files.
        $exe = "bin/$Package"
        $gpu = 'lib/libwgpu_native.so'
        $files = $exe,$gpu,'Dracula-LICENSE.txt','wgpu-LICENSE.txt'
        foreach ($path in $files) {
            $item = Get-Item -LiteralPath "$($source.FullName)/$path" -Force
            if ($item.PSIsContainer -or $item.LinkType -or !$item.Length -or $item.UnixMode -notlike '-*') {
                throw "Expected a non-empty regular file at $path."
            }
            [IO.File]::Copy($item.FullName, "$app/$path")
        }
        # Check the ELF class, byte order, file type and machine without loading the payload.
        foreach ($path in $exe,$gpu) {
            $stream = [IO.File]::OpenRead("$app/$path")
            $header = [byte[]]::new(20)
            try { $length = $stream.Read($header, 0, $header.Length) } finally { $stream.Dispose() }
            $kind = [BitConverter]::ToUInt16($header, 16)
            if ($length -ne 20 -or [BitConverter]::ToUInt32($header, 0) -ne 0x464c457f -or
                $header[4] -ne 2 -or $header[5] -ne 1 -or [BitConverter]::ToUInt16($header, 18) -ne 62 -or
                ($kind -ne 3 -and !($path -eq $exe -and $kind -eq 2))) {
                throw "Expected an x86-64 Linux ELF at $path."
            }
        }
        New-DraculaDesktopEntry -Package $Package -Name $Name -Destination $desktop -Exec "/usr/bin/$Package"
        & /usr/bin/ln -s "../lib/$Package/$exe" "$tree/usr/bin/$Package"
        if ($LASTEXITCODE) { throw 'Could not create the package launcher.' }

        # dpkg-shlibdeps reads debian/control and inspects both ELF objects. Use
        # relative names inside the isolated build tree even for non-ASCII paths.
        $maintainer = 'Dracula local build <builder@localhost>'
        $description = "Description: $Name"
        [IO.File]::WriteAllLines("$work/debian/control", [string[]]@(
            "Source: $Package", "Maintainer: $maintainer", '', "Package: $Package", 'Architecture: amd64', $description
        ))
        Push-Location -LiteralPath $work
        try {
            $prefix = "root/usr/lib/$Package"
            $result = & /usr/bin/dpkg-shlibdeps -O "-l$prefix/lib" "-e$prefix/$exe" "-e$prefix/$gpu" 2>&1
            if ($LASTEXITCODE) { throw "Failed to resolve shared library dependencies. $result" }
        } finally { Pop-Location }
        $deps = @($result | Where-Object { $_ -is [string] -and $_.StartsWith('shlibs:Depends=') })
        if ($deps.Count -ne 1 -or $deps[0] -cnotmatch '\Ashlibs:Depends=([a-z0-9][a-zA-Z0-9 .,+~():><=-]*)\z') {
            throw 'Expected one shared library dependency list from dpkg-shlibdeps.'
        }
        $depends = $Matches[1]
        # wgpu discovers the Vulkan loader at runtime, outside the ELF dependency list.
        if ($depends -notmatch '(^|, )libvulkan1( |,|$)') { $depends += ', libvulkan1' }
        [IO.File]::WriteAllLines($control, [string[]]@(
            "Package: $Package", "Version: $Version", 'Architecture: amd64', 'Section: utils', 'Priority: optional',
            "Maintainer: $maintainer", "Depends: $depends", 'Recommends: mesa-vulkan-drivers, fonts-dejavu-core',
            $description
        ))
        # Normalize all modes independently of the build user's umask. In
        # particular never preserve setuid or setgid bits from the payload.
        $dirs = @(Get-ChildItem -LiteralPath $tree -Directory -Recurse -Force | ForEach-Object FullName)
        & /usr/bin/chmod 0755 $tree @dirs "$app/$exe"
        if ($LASTEXITCODE) { throw 'Could not set Debian executable and directory permissions.' }
        & /usr/bin/chmod 0644 $control $desktop "$app/$gpu" "$app/Dracula-LICENSE.txt" "$app/wgpu-LICENSE.txt"
        if ($LASTEXITCODE) { throw 'Could not set Debian file permissions.' }
        & /usr/bin/dpkg-deb --root-owner-group --build $tree $archive | Out-Null
        if ($LASTEXITCODE) { throw 'Could not build the Debian package.' }
        $id = & /usr/bin/dpkg-deb --field $archive Package
        if ($LASTEXITCODE -or $id -cne $Package) { throw 'Debian package verification failed.' }
        [IO.File]::Move($archive, $Destination)
    } finally {
        $dir = Get-Item -LiteralPath $work -Force
        if (!$dir.LinkType -and $dir.Parent.FullName.Equals($parent.FullName) -and $dir.Name -ceq $leaf) {
            Remove-Item -LiteralPath $dir.FullName -Recurse -Force
        }
    }
}
