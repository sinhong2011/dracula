# Desktop installers and signing

Use the CLI from `main` in a trusted application workspace. Run the commands below in PowerShell 7 on the target platform. Replace the sample identifiers and endpoints with your own.

| Command | Windows | macOS |
| --- | --- | --- |
| `dracula package` | ZIP with an unsigned executable | ZIP with a locally signed (ad hoc) app |
| `dracula package --sign` | Authenticode signature and timestamp on the app executable | Developer ID Application signature, hardened runtime and secure timestamp |
| `dracula package --installer --sign` | Also signs the setup executable and its uninstaller | Also builds and signs the disk image |
| `dracula package --installer --sign --notarize` | Unsupported | Also submits the app and the disk image to Apple and staples the tickets |

Set `DRACULA_BUNDLE_ID` to a stable, unique reverse-DNS identifier before distribution. Keep it the same across upgrades. Credentials stay in the operating system's certificate store or keychain. Setting the variables alone leaves the default signing mode unchanged.

For example, Notes 1.2.3 with `--installer` produces `dist/Notes-1.2.3-windows-x64-setup.exe` or `dist/Notes-1.2.3-macos-arm64.dmg`, alongside the platform ZIP. Each artifact has a matching `.sha256` file.

## Build an installer

From a framework checkout, start with the [services example](services.md). On Windows, install [NSIS 3](https://nsis.sourceforge.io/Download) on the build machine. Put `makensis.exe` on PATH, use its standard Program Files location or set `DRACULA_MAKENSIS` to its full path. macOS uses built-in tools to make a compressed, read-only disk image.

```powershell
./dracula.ps1 new ../FileMonitor --template services
Set-Location ../FileMonitor
$env:DRACULA_BUNDLE_ID = 'com.example.filemonitor'
./dracula.ps1 package --installer
Get-ChildItem ./dist
```

For an older managed workspace, use the current kit's `dracula package --installer --project ../FileMonitor`. Updating vendored packages leaves the project's older build scripts in place.

- **Windows** installs for the current user under `%LOCALAPPDATA%\Programs\<identifier>`, creates a Start menu shortcut and registers an uninstaller. Keep both the app name and the identifier stable. The installer rejects downgrades, occupied unmanaged destinations and read-only or redirected managed files. Close the app before upgrading. A failed file replacement attempts to put back the previous files. If `.dracula-previous` remains after an interruption, inspect its contents and recover the previous installation before retrying. Uninstall removes only the managed files. Web apps still require the [WebView2 Runtime](https://developer.microsoft.com/en-us/microsoft-edge/webview2/).
- **macOS** users open the DMG and drag the app onto the Applications shortcut. A local ad hoc signature is for testing. For public distribution use Developer ID and notarization. A signed macOS build distributes the complete app in the ZIP and optional DMG. It leaves any existing standalone development executable untouched.

Set the numeric version in `app/package.blood` (or the root manifest in an adopted app). Windows installers support three components from 0 through 65535. Use an app name starting with a letter or digit, up to 80 characters. A non-ASCII-only name needs an explicit bundle ID when the generated slug contains no ASCII letters or digits. Avoid deriving a production identifier from a directory name that may change.

Package builds use a separate compiler output. The CLI stages and checks all requested artifacts before replacing the previous files. To avoid distributing a stale installer, select only the paths printed by the successful command. A SHA-256 sidecar detects accidental corruption when compared with a known digest. It does not authenticate an update source.

## Windows

Install the Windows SDK Signing Tools. The certificate and its private key must be available to the current user in the Personal store. Supply the thumbprint without spaces and the HTTPS RFC 3161 endpoint provided by your timestamp authority.

```powershell
$env:DRACULA_BUNDLE_ID = 'com.example.notes'
$env:DRACULA_WINDOWS_CERT_SHA1 = '<40 hexadecimal characters>'
$env:DRACULA_WINDOWS_TIMESTAMP_URL = 'https://timestamp.example.invalid/rfc3161'
dracula package --sign
```

The SHA-1 thumbprint selects a certificate. [SignTool](https://learn.microsoft.com/en-us/windows/win32/seccrypto/signtool) uses SHA-256 for both file and timestamp digests. Dracula checks each output it signs with `verify /pa /tw`. A warning or error, including a missing timestamp, stops packaging. The ZIP contains the signed application. The ZIP itself has a separate checksum.

## macOS

Choose the full [Developer ID Application identity](https://developer.apple.com/documentation/xcode/creating-distribution-signed-code-for-the-mac/) from `security find-identity -v -p codesigning`. The signing identity and private key must be accessible to the build process.

```powershell
$env:DRACULA_BUNDLE_ID = 'com.example.notes'
$env:DRACULA_MAC_SIGN_IDENTITY = 'Developer ID Application: Example Inc (TEAMID1234)'
dracula package --sign
```

**Notarization uploads your software to Apple.** For distribution outside the App Store, first save credentials in a [notarytool keychain profile](https://developer.apple.com/documentation/Security/customizing-the-notarization-workflow). Run `xcrun notarytool store-credentials dracula-notary` and complete the prompts. Use that profile name for subsequent builds.

```powershell
$env:DRACULA_NOTARY_PROFILE = 'dracula-notary'
dracula package --sign --notarize --installer
```

Dracula submits a temporary ZIP containing the app. It waits for acceptance, staples the ticket to the app and validates it before packaging. The optional [disk image](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution) gets its own signature, submission and validated ticket. Omit `--installer` for the portable ZIP only. For a rejected submission, use the reported ID to retrieve Apple’s diagnostics.

```powershell
xcrun notarytool log 'replace-with-submission-id' --keychain-profile $env:DRACULA_NOTARY_PROFILE
```

## Verify locally

From the framework checkout, run `./tools/signing_tests.ps1 -Native`. Windows checks a signed SDK executable and rejects an invalid file. macOS compiles and signs a temporary app ad hoc, then detects a modified resource. Run `./tools/installer_win_tests.ps1 -Native` with 7-Zip and NSIS to sign a test installer and its embedded uninstaller with a temporary, untrusted certificate. The test uses a private folder and an INI file in place of the Start menu and registry. On macOS, `./tools/installer_mac_tests.ps1` mounts a test image read-only and ejects it. On either desktop, `./tools/services_smoke.ps1 -Installer` launches the real monitor from the extracted installer payload or the copied app and verifies communication with the WebView.

These tests simulate production credentials, timestamp service calls and notary submissions. A distribution build with your own identity and a launch test on a separate machine are still needed to validate the complete release workflow.
