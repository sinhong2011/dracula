#Requires -Version 7.0
# Check the production archive with 7-Zip. Only execute installers built with
# test paths and an INI substitute for HKCU. No app or real setup is launched.
[CmdletBinding()]
param([switch]$Native)
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Run the installer checks on Windows with NSIS 3 and 7-Zip.' }
. "$PSScriptRoot/installer-win.ps1"
$null = Get-DraculaMakensis
$extractor = (Get-Command 7z.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$leaf = "dracula-installer-$([guid]::NewGuid().ToString('N'))"
$base = Get-Item -LiteralPath ([IO.Path]::GetTempPath())
$work = (New-Item -ItemType Directory -Path "$($base.FullName)/$leaf").FullName
$payload = "$work/payload"
$name = 'Dracula 測試'
$id = "test.$leaf"
$destination = "$work/Installer 1.exe"
$target = "$work/$id"
$shortcut = "$work/$name.lnk"
$ini = "$work\settings.ini"
$web = 'WebView2Loader.dll','WebView2-LICENSE.txt','WebView2-NOTICE.txt'
function Assert-DraculaSetupRejected([string]$App, [string]$Id, [string]$Version) {
    try { New-DraculaSetup $payload $App $Id $Version $destination }
    catch { return }
    throw "Unexpected setup accepted for $App, $Id, $Version"
}
function Invoke-DraculaTestSetup([string]$Path, [switch]$Reject) {
    $process = Start-Process -FilePath $Path -ArgumentList '/S' -WorkingDirectory $work -WindowStyle Hidden -Wait -PassThru
    if (($process.ExitCode -ne 0) -ne [bool]$Reject) { throw "Unexpected setup result for $Path ($($process.ExitCode))." }
}
try {
    $null = New-Item -ItemType Directory -Path $payload
    Set-Content -LiteralPath "$payload/$name.exe" -Value 'first app'
    Set-Content -LiteralPath "$payload/Dracula-LICENSE.txt" -Value 'license'
    Set-Content -LiteralPath "$payload/DraculaUpdater.exe" -Value 'update helper'
    Set-Content -LiteralPath "$payload/private.txt" -Value 'ignore'
    foreach ($file in $web) { Set-Content -LiteralPath "$payload/$file" -Value $file }
    Assert-DraculaSetupRejected 'App $INSTDIR' $id '1.0.0'
    Assert-DraculaSetupRejected $name 'bad/name' '1.0.0'
    Assert-DraculaSetupRejected $name $id '1.65536.0'
    Assert-DraculaSetupRejected $name $id "1.0.0$([char]10)"
    New-DraculaSetup $payload $name $id '1.0.0' $destination
    Assert-DraculaSetupRejected $name $id '1.0.0'
    & $extractor x "-o$work/unpacked" $destination | Out-Null
    if ($LASTEXITCODE) { throw 'Could not unpack the NSIS archive.' }
    $files = Join-Path $work 'unpacked/$PLUGINSDIR/payload'
    foreach ($file in (@("$name.exe",'Dracula-LICENSE.txt','DraculaUpdater.exe') + $web)) {
        if ((Get-FileHash -LiteralPath "$files/$file").Hash -ne (Get-FileHash -LiteralPath "$payload/$file").Hash) {
            throw "Installer changed $file."
        }
    }
    if (Get-ChildItem -LiteralPath "$work/unpacked" -Recurse -File -Filter 'private.txt') { throw 'Unrelated file in setup.' }
    Write-Host 'Verified NSIS payload, isolation and invalid metadata handling.'

    # Compile separate test-only installers. Restrict the scratch path to a
    # literal NSIS string. Fail closed if the shell/registry mapping changes.
    if ($work -notmatch '\A[A-Za-z]:\\[\p{L}\p{M}\p{N}_ .~\\-]+\z') { throw 'Use a plain temporary directory path.' }
    $code = [IO.File]::ReadAllText("$PSScriptRoot/installer-win.ps1")
    $code = $code.Replace('$LOCALAPPDATA\Programs', $work).Replace('$SMPROGRAMS', $work)
    $code = $code.Replace('ReadRegStr $2 HKCU', "ReadINIStr `$2 ""$ini""")
    $code = $code.Replace('ReadRegStr $3 HKCU', "ReadINIStr `$3 ""$ini""")
    $code = $code.Replace('ReadRegStr $6 HKCU', "ReadINIStr `$6 ""$ini""")
    $code = $code.Replace('ReadRegStr $7 HKCU', "ReadINIStr `$7 ""$ini""")
    $code = $code.Replace('ReadRegStr $4 HKCU', "ReadINIStr `$4 ""$ini""")
    $code = $code.Replace('WriteRegStr HKCU', "WriteINIStr ""$ini""").Replace('WriteRegDWORD HKCU', "WriteINIStr ""$ini""")
    $code = $code.Replace('DeleteRegKey HKCU "${KEY}"', "Delete ""$ini""")
    $code = $code.Replace('EnumRegValue $5 HKCU "${KEY}" 0', 'StrCpy $5 ""')
    if ($code -match '\bHK[A-Z]+\b|\b(?:Read|Write|Delete)Reg|\$SMPROGRAMS|\$LOCALAPPDATA') { throw 'Incomplete test isolation.' }
    [IO.File]::WriteAllText("$work/sandbox.ps1", $code)
    . "$work/sandbox.ps1"
    $first = "$work/first.exe"
    $second = "$work/second.exe"
    # NSIS must pass the real uninstaller through the signing hook, and stop
    # when the signer fails. Simulate signing without touching the cert store.
    if ($Native) {
        . "$PSScriptRoot/signing.ps1"
        Get-DraculaSignTool | Set-Content -LiteralPath "$work/sdk.txt"
        # Short-lived, untrusted test certificate. Do not install a key or a trust root.
        $key = [Security.Cryptography.RSA]::Create(2048)
        try {
            $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new(
                'CN=Dracula local installer test', $key, [Security.Cryptography.HashAlgorithmName]::SHA256,
                [Security.Cryptography.RSASignaturePadding]::Pkcs1)
            $usage = [Security.Cryptography.OidCollection]::new()
            $null = $usage.Add([Security.Cryptography.Oid]::new('1.3.6.1.5.5.7.3.3'))
            $request.CertificateExtensions.Add([Security.Cryptography.X509Certificates.X509EnhancedKeyUsageExtension]::new($usage,$true))
            $now = [DateTimeOffset]::UtcNow
            $cert = $request.CreateSelfSigned($now.AddMinutes(-1), $now.AddMinutes(10))
            try {
                $cert.Thumbprint | Set-Content -LiteralPath "$work/expected.txt"
                [IO.File]::WriteAllBytes("$work/test.pfx", $cert.Export([Security.Cryptography.X509Certificates.X509ContentType]::Pfx))
            } finally { $cert.Dispose() }
        } finally { $key.Dispose() }
    }
    Set-Content -LiteralPath "$work/signing.ps1" -Value @'
function Invoke-DraculaSign([string]$Path, [switch]$Sign) {
    if (!$Sign) { throw 'Missing signing request.' }
    $parent = Split-Path -Parent $PSScriptRoot
    if (Test-Path -LiteralPath "$parent/reject") { exit 13 }
    if (Test-Path -LiteralPath "$parent/sdk.txt") {
        $sdk = Get-Content -LiteralPath "$parent/sdk.txt"
        & $sdk sign /q /f "$parent/test.pfx" /fd SHA256 $Path
        if ($LASTEXITCODE) { throw 'Test signing failed.' }
        $signed = [Security.Cryptography.X509Certificates.X509Certificate]::CreateFromSignedFile($Path)
        try {
            if ($signed.GetCertHashString() -ne (Get-Content -LiteralPath "$parent/expected.txt")) { throw 'Unexpected certificate.' }
        } finally { $signed.Dispose() }
    }
    (Get-FileHash -LiteralPath $Path).Hash | Set-Content -LiteralPath "$parent/signed.sha256"
}
'@
    $rejected = "$work/should-fail.exe"
    Set-Content -LiteralPath "$work/reject" -Value 'reject'
    try {
        New-DraculaSetup $payload $name $id '1.0.0' $rejected -Sign 2>$null
        throw 'Ignored signing failure.'
    } catch { if ($_.Exception.Message -notlike 'NSIS failed to compile*') { throw } }
    if (Test-Path -LiteralPath $rejected) { throw 'Leaked unsigned installer.' }
    Remove-Item -LiteralPath "$work/reject"
    New-DraculaSetup $payload $name $id '1.0.0' $first -Sign
    if ($Native) {
        $sdk = Get-Content -LiteralPath "$work/sdk.txt"
        & $sdk sign /q /f "$work/test.pfx" /fd SHA256 $first
        if ($LASTEXITCODE) { throw 'Could not sign the test installer.' }
        Remove-Item -LiteralPath "$work/test.pfx"
    }
    Set-Content -LiteralPath $ini -Value '' -Encoding unicode
    Invoke-DraculaTestSetup $first
    if ((Get-Content -LiteralPath "$work/signed.sha256") -ne (Get-FileHash -LiteralPath "$target/Uninstall.exe").Hash) {
        throw 'Installed uninstaller differs from the signing input.'
    }
    if ($Native) {
        foreach ($signedPath in $first,"$target/Uninstall.exe") {
            $signed = [Security.Cryptography.X509Certificates.X509Certificate]::CreateFromSignedFile($signedPath)
            try {
                if ($signed.GetCertHashString() -ne (Get-Content -LiteralPath "$work/expected.txt")) { throw 'Missing test signer.' }
            } finally { $signed.Dispose() }
        }
        Write-Host 'Verified test certificate on setup and installed uninstaller.'
    }
    if (!(Test-Path -LiteralPath $ini) -or !(Test-Path -LiteralPath $shortcut) -or
        !(Test-Path -LiteralPath "$target/WebView2Loader.dll")) { throw 'Missing installation metadata.' }
    Set-Content -LiteralPath "$target/user.txt" -Value 'keep'
    foreach ($file in $web) { Remove-Item -LiteralPath "$payload/$file" }
    Set-Content -LiteralPath "$payload/$name.exe" -Value 'second app'
    New-DraculaSetup $payload $name $id '1.1.0' $second
    $license = Get-Item -LiteralPath "$target/Dracula-LICENSE.txt"
    $license.IsReadOnly = $true
    try {
        Invoke-DraculaTestSetup $second -Reject
        # The uninstaller starts a temporary copy. Its launcher exits successfully
        # even if the worker rejects a modified installation. Check observable state.
        Invoke-DraculaTestSetup "$target/Uninstall.exe"
        if (!(Test-Path -LiteralPath $ini) -or !(Test-Path -LiteralPath "$target/Uninstall.exe") -or
            (Test-Path -LiteralPath "$target/.dracula-previous") -or (Get-Content -LiteralPath "$target/$name.exe") -ne 'first app') {
            throw 'Read-only file should leave the whole install untouched.'
        }
    } finally { $license.IsReadOnly = $false }
    [IO.File]::Move($license.FullName, "$work/saved-license.txt")
    $null = New-Item -ItemType Directory -Path $license.FullName
    Set-Content -LiteralPath "$($license.FullName)/keep.txt" -Value 'unmanaged'
    Invoke-DraculaTestSetup $second -Reject
    if ((Get-Content -LiteralPath "$($license.FullName)/keep.txt") -ne 'unmanaged') { throw 'Unexpected directory mutation.' }
    [IO.Directory]::Move($license.FullName, "$work/saved-directory")
    [IO.File]::Move("$work/saved-license.txt", $license.FullName)
    $lock = [IO.File]::Open("$target/Dracula-LICENSE.txt", 'Open', 'Read', 'None')
    try { Invoke-DraculaTestSetup $second -Reject } finally { $lock.Dispose() }
    if ((Get-Content -LiteralPath "$target/$name.exe") -ne 'first app') { throw 'Rollback did not restore the previous version.' }
    Invoke-DraculaTestSetup $second
    Invoke-DraculaTestSetup $first -Reject
    if (!(Test-Path -LiteralPath "$target/DraculaUpdater.exe")) { throw 'Missing update helper.' }
    # Simulate the signed updater advancing DisplayVersion. The existing
    # uninstaller still owns this installation across in-app updates.
    $settings = Get-Content -LiteralPath $ini -Encoding unicode -Raw
    if (!$settings.Contains('DisplayVersion=1.1.0')) { throw 'Missing installed version.' }
    Set-Content -LiteralPath $ini -Encoding unicode -Value $settings.Replace('DisplayVersion=1.1.0','DisplayVersion=1.2.0')
    if ((Get-Content -LiteralPath "$target/$name.exe") -ne 'second app' -or
        (Test-Path -LiteralPath "$target/WebView2Loader.dll")) { throw 'Failed to replace files on upgrade.' }
    Invoke-DraculaTestSetup "$target/Uninstall.exe"
    if ((Test-Path -LiteralPath $ini) -or (Test-Path -LiteralPath $shortcut) -or
        (Test-Path -LiteralPath "$target/$name.exe") -or (Get-Content -LiteralPath "$target/user.txt") -ne 'keep') {
        throw 'Uninstall must remove only the managed files.'
    }
    Invoke-DraculaTestSetup $first -Reject
    $remaining = @(Get-ChildItem -LiteralPath $target -Force)
    if ($remaining.Count -ne 1 -or $remaining[0].Name -ne 'user.txt') { throw 'The existing folder was changed.' }
    Write-Host 'Sandboxed installation, rollback, upgrade, downgrade refusal and uninstall passed.'
} finally {
    $dir = Get-Item -LiteralPath $work -Force
    if (!$dir.LinkType -and $dir.Name -ceq $leaf -and $dir.Parent.FullName -eq $base.FullName) {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
