#Requires -Version 7.0
# Local-only checks. -Native also runs the host SDK against public fixtures.
param([switch]$Native)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/signing.ps1"
function Assert-SigningFailure([scriptblock]$Action, [string]$Pattern) {
    try { & $Action } catch {
        if ($_.Exception.Message -notmatch $Pattern) { throw }
        return
    }
    throw "Expected a failure matching $Pattern."
}

$keys = 'DRACULA_WINDOWS_CERT_SHA1','DRACULA_WINDOWS_TIMESTAMP_URL','DRACULA_MAC_SIGN_IDENTITY','DRACULA_NOTARY_PROFILE'
$original = @{}
$base = [IO.Path]::GetTempPath()
$work = Join-Path $base "dracula-signing-$([guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory -Path $work
try {
    foreach ($key in $keys) {
        $original[$key] = [Environment]::GetEnvironmentVariable($key)
        [Environment]::SetEnvironmentVariable($key, $null)
    }
    Assert-DraculaSigning
    Assert-SigningFailure { Assert-DraculaSigning -Notarize } 'requires --sign on macOS'
    Assert-SigningFailure {
        Invoke-DraculaSigningCommand (Get-Process -Id $PID).Path @('-NoProfile','-Command','exit 2')
    } 'exit 2'

    if ($IsWindows) {
        $target = Join-Path $work 'Test setup.exe'
        [IO.File]::WriteAllText($target, 'fixture')
        if ($Native) {
            $sdk = Get-DraculaSignTool
            Invoke-DraculaSigningCommand $sdk @('verify','/pa','/tw',$sdk)
            Assert-SigningFailure { Invoke-DraculaSigningCommand $sdk @('verify','/pa','/tw','/q',$target) *> $null } 'exit 1'
        }
    } elseif ($IsMacOS) {
        $target = Join-Path $work 'Native Test.app'
        $dmg = Join-Path $work 'Native Test.dmg'
        $null = New-Item -ItemType Directory -Path "$target/Contents/MacOS","$target/Contents/Resources"
        [IO.File]::WriteAllText($dmg, 'fixture')
        if ($Native) {
            [IO.File]::WriteAllText("$work/test.c", 'int main(void) { return 0; }')
            Invoke-DraculaSigningCommand /usr/bin/xcrun @('clang', "$work/test.c", '-o', "$target/Contents/MacOS/test")
            [IO.File]::WriteAllText("$target/Contents/Info.plist", @'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>test</string>
<key>CFBundleIdentifier</key><string>test.dracula.sign</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
'@)
            [IO.File]::WriteAllText("$target/Contents/Resources/test.txt", 'original')
            Invoke-DraculaSign -Path $target
            [IO.File]::WriteAllText("$target/Contents/Resources/test.txt", 'modified')
            Assert-SigningFailure { Invoke-DraculaSigningCommand /usr/bin/codesign @('--verify','--strict',$target) 2>$null } 'exit 1'
        }
    } else { throw 'Signing tests require Windows or macOS.' }

    # Replace the command boundary before any positive credential tests.
    $calls = [Collections.Generic.List[string]]::new()
    $reply = '{"id":"sample","status":"Accepted"}'
    function Invoke-DraculaSigningCommand {
        param([string]$Executable, [string[]]$Arguments)
        $calls.Add("$Executable " + ($Arguments -join '|'))
        if ($Arguments[0] -eq 'notarytool') { return $reply }
    }
    if ($IsWindows) {
        function Get-DraculaSignTool { 'signtool.exe' }
        Assert-SigningFailure { Assert-DraculaSigning -Sign -Notarize } 'requires --sign on macOS'
        Assert-SigningFailure { Assert-DraculaSigning -Sign } 'DRACULA_WINDOWS_CERT_SHA1'
        $env:DRACULA_WINDOWS_CERT_SHA1 = 'not a thumbprint'
        Assert-SigningFailure { Assert-DraculaSigning -Sign } 'DRACULA_WINDOWS_CERT_SHA1'
        $env:DRACULA_WINDOWS_CERT_SHA1 = 'a' * 40
        foreach ($bad in '', 'http://example.invalid', 'https://user:pass@example.invalid', 'https://example.invalid/#fragment') {
            $env:DRACULA_WINDOWS_TIMESTAMP_URL = $bad
            Assert-SigningFailure { Assert-DraculaSigning -Sign } 'DRACULA_WINDOWS_TIMESTAMP_URL'
        }
        $env:DRACULA_WINDOWS_TIMESTAMP_URL = 'https://example.invalid/rfc3161'
        Invoke-DraculaSign -Path $target
        if ($calls.Count) { throw 'Implicit signing.' }
        Invoke-DraculaSign -Path $target -Sign
        if ($calls.Count -ne 2 -or
            $calls[0] -cne "signtool.exe sign|/sha1|$env:DRACULA_WINDOWS_CERT_SHA1|/fd|SHA256|/tr|$env:DRACULA_WINDOWS_TIMESTAMP_URL|/td|SHA256|$target" -or
            $calls[1] -cne "signtool.exe verify|/pa|/tw|$target") { throw 'Expected signed and timestamped executable with verification.' }
    } else {
        Assert-SigningFailure { Assert-DraculaSigning -Sign } 'DRACULA_MAC_SIGN_IDENTITY'
        $env:DRACULA_MAC_SIGN_IDENTITY = '-'
        Assert-SigningFailure { Assert-DraculaSigning -Sign } 'DRACULA_MAC_SIGN_IDENTITY'
        $env:DRACULA_MAC_SIGN_IDENTITY = 'Developer ID Application: Example Inc (TESTTEAM12)'
        Assert-SigningFailure { Assert-DraculaSigning -Sign -Notarize } 'DRACULA_NOTARY_PROFILE'
        $env:DRACULA_NOTARY_PROFILE = 'Local Test'
        Invoke-DraculaSign -Path $target
        Invoke-DraculaSign -Path $dmg
        if ($calls.Count -ne 2 -or $calls[0] -cne "/usr/bin/codesign --force|--sign|-|$target") { throw 'Expected ad hoc signing only.' }
        $calls.Clear()
        Invoke-DraculaSign -Path $target -Sign
        Invoke-DraculaNotary -Path $target -Stage $work 6>$null
        if ($calls.Count -ne 6 -or
            $calls[0] -cne "/usr/bin/codesign --force|--sign|$env:DRACULA_MAC_SIGN_IDENTITY|--timestamp|--options|runtime|$target" -or
            $calls[1] -cne "/usr/bin/codesign --verify|--strict|$target" -or
            !$calls[2].StartsWith("/usr/bin/ditto -c|-k|--sequesterRsrc|--keepParent|$target|") -or
            !$calls[3].EndsWith('.zip|--keychain-profile|Local Test|--wait|--output-format|json') -or
            $calls[4] -cne "/usr/bin/xcrun stapler|staple|$target" -or
            $calls[5] -cne "/usr/bin/xcrun stapler|validate|$target") { throw 'Expected a signed app and validated ticket.' }
        $calls.Clear()
        Invoke-DraculaSign -Path $dmg -Sign -Identifier app.dracula.example.dmg
        Invoke-DraculaNotary -Path $dmg -Stage $work 6>$null
        if ($calls.Count -ne 5 -or !$calls[0].EndsWith("--timestamp|--identifier|app.dracula.example.dmg|$dmg") -or
            !$calls[2].StartsWith("/usr/bin/xcrun notarytool|submit|$dmg|") -or
            $calls[4] -cne "/usr/bin/xcrun stapler|validate|$dmg") { throw 'Expected a signed image and validated ticket.' }
        foreach ($reply in '{"id":"sample","status":"Invalid"}','{"status":"Accepted"}','{"id":"sample","status":"In Progress"}') {
            $calls.Clear()
            Assert-SigningFailure { Invoke-DraculaNotary -Path $dmg -Stage $work } 'Apple notarization failed'
            if ($calls.Count -ne 1) { throw 'Attempted to staple an unconfirmed submission.' }
        }
    }
    Write-Host "Signing checks passed (native SDK checks enabled = $Native). Distribution credentials and Apple submissions were simulated."
} finally {
    foreach ($key in $original.Keys) { [Environment]::SetEnvironmentVariable($key, $original[$key]) }
    $dir = Get-Item -LiteralPath $work -Force
    if (!$dir.LinkType -and $dir.Parent.FullName -eq $base.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $dir.Name -match '^dracula-signing-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
