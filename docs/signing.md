# Desktop installers and signing

Put the [native CLI](blood-0.0.30.md) from `main` on PATH and work in a trusted application workspace on the target platform. Replace the sample identifiers and endpoints with your own.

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

Set `DRACULA_BUNDLE_ID` in your shell first. In Command Prompt use `set "DRACULA_BUNDLE_ID=com.example.filemonitor"`. In a macOS shell use `export DRACULA_BUNDLE_ID=com.example.filemonitor`.

```sh
dracula new ../FileMonitor --template services
cd ../FileMonitor
dracula package --installer
```

For an older managed workspace, use the current kit's `dracula package --installer --project ../FileMonitor`. Updating vendored packages leaves the project's older build scripts in place.

- **Windows** installs for the current user under `%LOCALAPPDATA%\Programs\<identifier>`, creates a Start menu shortcut and registers an uninstaller. Keep both the app name and the identifier stable. The installer rejects downgrades, occupied unmanaged destinations and read-only or redirected managed files. Close the app before upgrading. A failed file replacement attempts to put back the previous files. If `.dracula-previous` remains after an interruption, inspect its contents and recover the previous installation before retrying. Uninstall removes only the managed files. Web apps still require the [WebView2 Runtime](https://developer.microsoft.com/en-us/microsoft-edge/webview2/).
- **macOS** users open the DMG and drag the app onto the Applications shortcut. A local ad hoc signature is for testing. For public distribution use Developer ID and notarization. A signed macOS build distributes the complete app in the ZIP and optional DMG. It leaves any existing standalone development executable untouched.

Set the numeric version in `app/package.blood` (or the root manifest in an adopted app). Windows installers support three components from 0 through 65535. Use an app name starting with a letter or digit, up to 80 characters. A non-ASCII-only name needs an explicit bundle ID when the generated slug contains no ASCII letters or digits. Avoid deriving a production identifier from a directory name that may change.

Package builds use a separate compiler output. The CLI stages and checks all requested artifacts before replacing the previous files. To avoid distributing a stale installer, select only the paths printed by the successful command. A SHA-256 sidecar detects accidental corruption when compared with a known digest. It does not authenticate an update source.

## Windows

Install the Windows SDK Signing Tools. The certificate and its private key must be available to the current user in the Personal store. Supply the thumbprint without spaces and the HTTPS RFC 3161 endpoint provided by your timestamp authority.

```cmd
set "DRACULA_BUNDLE_ID=com.example.notes"
set "DRACULA_WINDOWS_CERT_SHA1=<40 hexadecimal characters>"
set "DRACULA_WINDOWS_TIMESTAMP_URL=https://timestamp.example.invalid/rfc3161"
dracula package --sign
```

The SHA-1 thumbprint selects a certificate. [SignTool](https://learn.microsoft.com/en-us/windows/win32/seccrypto/signtool) uses SHA-256 for both file and timestamp digests. Dracula checks each output it signs with `verify /pa /tw`. A warning or error, including a missing timestamp, stops packaging. The ZIP contains the signed application. The ZIP itself has a separate checksum.

## macOS

Choose the full [Developer ID Application identity](https://developer.apple.com/documentation/xcode/creating-distribution-signed-code-for-the-mac/) from `security find-identity -v -p codesigning`. The signing identity and private key must be accessible to the build process.

```sh
export DRACULA_BUNDLE_ID='com.example.notes'
export DRACULA_MAC_SIGN_IDENTITY='Developer ID Application: Example Inc (TEAMID1234)'
dracula package --sign
```

**Notarization uploads your software to Apple.** For distribution outside the App Store, first save credentials in a [notarytool keychain profile](https://developer.apple.com/documentation/Security/customizing-the-notarization-workflow). Run `xcrun notarytool store-credentials dracula-notary` and complete the prompts. Use that profile name for subsequent builds.

```sh
export DRACULA_NOTARY_PROFILE='dracula-notary'
dracula package --sign --notarize --installer
```

Dracula submits a temporary ZIP containing the app. It waits for acceptance, staples the ticket to the app and validates it before packaging. The optional [disk image](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution) gets its own signature, submission and validated ticket. Omit `--installer` for the portable ZIP only. For a rejected submission, look up the submission ID in your history and retrieve Apple’s diagnostics.

```sh
xcrun notarytool history --keychain-profile "$DRACULA_NOTARY_PROFILE"
xcrun notarytool log 'replace-with-submission-id' --keychain-profile "$DRACULA_NOTARY_PROFILE"
```

## Verify locally

From a checkout with the CLI built and dependencies fetched, run the [package smoke test](../tools/package_smoke.blood). In a Windows developer prompt, use the following command.

```cmd
blood run tools/package_smoke.blood -- "%CD%\dracula.exe" --updates --web
```

On macOS, run the same test with the local binary.

```sh
blood run tools/package_smoke.blood -- "$PWD/dracula" --updates --web
```

The test generates a temporary update key and checks the portable archive, installer, digests and preservation of prior outputs after a failed build. Windows requires NSIS and checks the extracted installer payload when `7z.exe` is on PATH. macOS verifies the disk image and checks the ad hoc signature in the extracted ZIP. The test never runs an installer, uses a distribution identity or submits software to Apple.

Before release, test a distribution build with your own identity on a separate machine. See [Linux packaging](linux.md#package-and-install) for Debian installers.
