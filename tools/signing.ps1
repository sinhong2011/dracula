#Requires -Version 7.0
# Dot-source from package.ps1. Only explicitly requested distribution builds
# may use the current user's signing identity or submit to the Apple notary.

function Get-DraculaSignTool {
    # Avoid selecting a tool from a consumer's working directory.
    $sdk = Get-ItemPropertyValue -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows Kits\Installed Roots' -Name KitsRoot10 -ErrorAction SilentlyContinue
    if (!$sdk) { $sdk = Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Windows Kits/10' }
    $arch = [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString().ToLowerInvariant()
    $versions = Get-ChildItem -LiteralPath "$sdk/bin" -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^\d+(\.\d+){3}$' } | Sort-Object { [version]$_.Name } -Descending
    foreach ($version in $versions) {
        $exe = Join-Path $version.FullName "$arch/signtool.exe"
        if (Test-Path -LiteralPath $exe -PathType Leaf) { return $exe }
    }
    throw 'Install the Windows SDK Signing Tools to use --sign.'
}

function Assert-DraculaSigning {
    param([switch]$Sign, [switch]$Notarize)
    if ($Notarize -and (!$IsMacOS -or !$Sign)) { throw '--notarize requires --sign on macOS.' }
    if (!$Sign) { return }
    if ($IsWindows) {
        if ($env:DRACULA_WINDOWS_CERT_SHA1 -notmatch '\A[0-9a-f]{40}\z') {
            throw 'Set DRACULA_WINDOWS_CERT_SHA1 to the 40-character certificate thumbprint in CurrentUser\My.'
        }
        $url = $env:DRACULA_WINDOWS_TIMESTAMP_URL
        $parsed = $null
        if (![Uri]::TryCreate($url, [UriKind]::Absolute, [ref]$parsed) -or $parsed.Scheme -ne 'https' -or
            !$parsed.Host -or $parsed.UserInfo -or $parsed.Fragment -or !$parsed.IsWellFormedOriginalString()) {
            throw 'Set DRACULA_WINDOWS_TIMESTAMP_URL to an HTTPS RFC 3161 endpoint without credentials or a fragment.'
        }
        $null = Get-DraculaSignTool
    } elseif ($IsMacOS) {
        if ($env:DRACULA_MAC_SIGN_IDENTITY -cnotmatch '\ADeveloper ID Application: [^\s\p{Cc}][^\p{Cc}]*\z') {
            throw 'Set DRACULA_MAC_SIGN_IDENTITY to the full Developer ID Application identity in the keychain.'
        }
        if ($Notarize -and $env:DRACULA_NOTARY_PROFILE -notmatch '\A[^\s\p{Cc}-][^\p{Cc}]*\z') {
            throw 'Set DRACULA_NOTARY_PROFILE to the name of a stored notarytool keychain profile.'
        }
    } else { throw 'Distribution signing supports Windows and macOS.' }
}

function Invoke-DraculaSigningCommand {
    param([string]$Executable, [string[]]$Arguments)
    $PSNativeCommandUseErrorActionPreference = $false
    & $Executable @Arguments
    # SignTool uses exit code 2 for warnings, including a missing timestamp.
    if ($LASTEXITCODE -ne 0) {
        throw "$(Split-Path $Executable -Leaf) $($Arguments[0]) failed (exit $LASTEXITCODE)."
    }
}

function Invoke-DraculaSign {
    param([Parameter(Mandatory)][string]$Path, [switch]$Sign, [string]$Identifier)
    Assert-DraculaSigning -Sign:$Sign
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    if ($item.LinkType) { throw 'Refusing to sign a linked output.' }
    if ($IsWindows) {
        if (!$Sign) { return }
        if ($item.PSIsContainer -or $item.Extension -ne '.exe') { throw 'Expected an executable for Authenticode signing.' }
        $tool = Get-DraculaSignTool
        Invoke-DraculaSigningCommand $tool @('sign', '/sha1', $env:DRACULA_WINDOWS_CERT_SHA1, '/fd', 'SHA256',
            '/tr', $env:DRACULA_WINDOWS_TIMESTAMP_URL, '/td', 'SHA256', $item.FullName) | Out-Host
        Invoke-DraculaSigningCommand $tool @('verify', '/pa', '/tw', $item.FullName) | Out-Host
    } elseif ($IsMacOS) {
        if (($item.PSIsContainer -and $item.Extension -eq '.app') -or
            (!$item.PSIsContainer -and $item.Name -ceq 'DraculaUpdater')) {
            $options = if ($Sign) {
                @('--sign', $env:DRACULA_MAC_SIGN_IDENTITY, '--timestamp', '--options', 'runtime')
            } else { @('--sign', '-') }
            if ($Identifier) {
                if ($Identifier -cnotmatch '\A[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+\z') { throw 'Expected a reverse-DNS helper identifier.' }
                $options += @('--identifier', $Identifier)
            }
        } elseif (!$item.PSIsContainer -and $item.Extension -eq '.dmg') {
            if (!$Sign) { return }
            $options = @('--sign', $env:DRACULA_MAC_SIGN_IDENTITY, '--timestamp')
            if ($Identifier) {
                if ($Identifier -cnotmatch '\A[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+\z') { throw 'Expected a reverse-DNS disk image identifier.' }
                $options += @('--identifier', $Identifier)
            }
        } else { throw 'Expected a macOS app bundle or disk image.' }
        Invoke-DraculaSigningCommand /usr/bin/codesign (@('--force') + $options + $item.FullName) | Out-Host
        Invoke-DraculaSigningCommand /usr/bin/codesign @('--verify', '--strict', $item.FullName) | Out-Host
    } else { throw 'Signing supports Windows and macOS.' }
}

function Invoke-DraculaNotary {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Stage)
    Assert-DraculaSigning -Sign -Notarize
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    if ($item.LinkType) { throw 'Refusing to notarize a linked output.' }
    if ($item.PSIsContainer -and $item.Extension -eq '.app') {
        $folder = Get-Item -LiteralPath $Stage -Force -ErrorAction Stop
        if ($folder.LinkType -or !$folder.PSIsContainer) { throw 'Expected a private staging directory.' }
        $upload = Join-Path $folder.FullName "notary-$([guid]::NewGuid().ToString('N')).zip"
        Invoke-DraculaSigningCommand /usr/bin/ditto @('-c', '-k', '--sequesterRsrc', '--keepParent', $item.FullName, $upload) | Out-Host
    } elseif (!$item.PSIsContainer -and $item.Extension -eq '.dmg') {
        $upload = $item.FullName
    } else { throw 'Expected a macOS app bundle or disk image.' }
    $json = Invoke-DraculaSigningCommand /usr/bin/xcrun @('notarytool', 'submit', $upload,
        '--keychain-profile', $env:DRACULA_NOTARY_PROFILE, '--wait', '--output-format', 'json')
    $reply = ConvertFrom-Json -InputObject ($json -join [Environment]::NewLine) -ErrorAction Stop
    if ($reply.status -isnot [string] -or $reply.status -cne 'Accepted' -or
        $reply.id -isnot [string] -or [string]::IsNullOrWhiteSpace($reply.id)) {
        throw "Apple notarization failed. Check the notarytool log for submission $($reply.id) ($($reply.status))."
    }
    Write-Host "Apple accepted submission $($reply.id)."
    Invoke-DraculaSigningCommand /usr/bin/xcrun @('stapler', 'staple', $item.FullName) | Out-Host
    Invoke-DraculaSigningCommand /usr/bin/xcrun @('stapler', 'validate', $item.FullName) | Out-Host
}
