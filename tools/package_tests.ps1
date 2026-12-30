#Requires -Version 7.0
# Build the same portable package repeatedly without a compiler, credentials or a network.
$ErrorActionPreference = 'Stop'
$base = [IO.Path]::GetTempPath()
$work = Join-Path $base "dracula-package-test-$([guid]::NewGuid().ToString('N'))"
$oldId = $env:DRACULA_BUNDLE_ID
$oldWindows = $env:DRACULA_WINDOWS_CERT_SHA1
$oldMac = $env:DRACULA_MAC_SIGN_IDENTITY
$null = New-Item -ItemType Directory -Path $work
function Assert-PackageFailure([scriptblock]$Action, [string]$Message) {
    try { & $Action } catch {
        if ($_.Exception.Message -notmatch $Message) { throw }
        return
    }
    throw "Expected an error matching $Message"
}
try {
    $env:DRACULA_BUNDLE_ID = 'org.example.Distribution'
    $env:DRACULA_WINDOWS_CERT_SHA1 = $null
    $env:DRACULA_MAC_SIGN_IDENTITY = $null
    $cli = Join-Path $PSScriptRoot '../dracula.ps1'
    $package = Join-Path $PSScriptRoot 'package.ps1'
    foreach ($flag in '--sign','--installer','--notarize','--updates') {
        Assert-PackageFailure { & $cli build $flag } 'with package'
    }
    Assert-PackageFailure { & $cli package --notarize } 'with package --sign'
    $dist = Join-Path $work 'dist'
    $null = New-Item -ItemType Directory -Path $dist,"$work/app","$work/pkg/dracula"
    $manifest = "$work/app/package.blood"
    $license = "$work/pkg/dracula/LICENSE"
    Set-Content -LiteralPath $license -Value 'first license'
    Set-Content -LiteralPath "$dist/unrelated.txt" -Value 'Never distribute this'
    $name = 'Package Demo'
    $arch = [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString().ToLowerInvariant()
    if ($IsMacOS) {
        $binary = "$dist/$name"
        Copy-Item -LiteralPath /usr/bin/true -Destination $binary
        $os = 'macos'
    } elseif ($IsWindows) {
        $binary = "$dist/$name.exe"
        Copy-Item -LiteralPath "$env:SystemRoot/System32/where.exe" -Destination $binary
        $os = 'windows'
    } else { throw 'Packaging tests require a Windows or macOS host.' }
    $zip = "$dist/$name-1.2.3-$os-$arch.zip"
    $argsForPackage = @{ Workspace = $work; Binary = $binary }
    Set-Content -LiteralPath $manifest -Value 'version: "1.2.3-pre"'
    Assert-PackageFailure { & $package @argsForPackage } 'numeric x.y.z'
    Set-Content -LiteralPath $manifest -Value '// version: "0.0.0"','version: "1.2.3"'
    Assert-PackageFailure { & $package @argsForPackage -Sign } 'DRACULA_(WINDOWS_CERT_SHA1|MAC_SIGN_IDENTITY)'
    Assert-PackageFailure { & $package @argsForPackage -Updates } 'Configure dracula.updates.json'
    & $package @argsForPackage
    $original = (Get-FileHash -LiteralPath $zip).Hash
    $archive = [IO.Compression.ZipFile]::OpenRead($zip)
    try {
        $paths = $archive.Entries.FullName
        if ('Dracula-LICENSE.txt' -notin $paths -or $paths -match 'unrelated.txt|Applications/') {
            throw 'Unexpected ZIP contents.'
        }
        if ($IsWindows -and "$name.exe" -notin $paths) { throw 'No executable.' }
        if ($IsMacOS -and "$name.app/Contents/MacOS/$name" -notin $paths) { throw 'No app.' }
    } finally { $archive.Dispose() }

    # Force a late failure after replacing the ZIP. Restore the old archive, leave the
    # conflicting directory alone, then replace both outputs on a successful retry.
    [IO.File]::Move("$zip.sha256", "$work/first.sha256")
    $conflict = New-Item -ItemType Directory -Path "$zip.sha256"
    Set-Content -LiteralPath $license -Value 'second license'
    Assert-PackageFailure { & $package @argsForPackage } 'regular file'
    if ((Get-FileHash -LiteralPath $zip).Hash -ne $original -or
        !(Test-Path -LiteralPath $conflict.FullName -PathType Container)) { throw 'Previous package lost.' }
    [IO.Directory]::Move($conflict.FullName, "$work/conflict")
    [IO.File]::Move("$work/first.sha256", "$zip.sha256")
    & $package @argsForPackage
    $digest = (Get-FileHash -LiteralPath $zip).Hash.ToLowerInvariant()
    if ($digest -eq $original -or [IO.File]::ReadAllText("$zip.sha256").Trim() -cne "$digest  $([IO.Path]::GetFileName($zip))") {
        throw 'Incomplete replacement.'
    }
    if ((Get-ChildItem -LiteralPath $dist -Force -Directory) -or (Test-Path -LiteralPath "$dist/.dracula-package.lock")) {
        throw 'Staging files leaked.'
    }
    Write-Host 'Verified package flags, version, scoped payload, missing identity, rollback and repeat packaging.'
} finally {
    $env:DRACULA_BUNDLE_ID = $oldId
    $env:DRACULA_WINDOWS_CERT_SHA1 = $oldWindows
    $env:DRACULA_MAC_SIGN_IDENTITY = $oldMac
    $dir = Get-Item -LiteralPath $work -Force
    if (!$dir.LinkType -and $dir.Parent.FullName -eq $base.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $dir.Name -match '^dracula-package-test-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
