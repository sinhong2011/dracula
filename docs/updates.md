# Signed application updates

Use the [native update window](update-client.md) to check a feed in the background, show an available version and ask before installing. The app keeps handling input while a companion executable downloads and verifies the new version. On the next launch, the first successful window frame confirms that the update worked.

Signed updates are available in v0.7.0 for Windows x64 and Apple silicon. You can [preview the update window](update-client.md#preview-without-a-feed) with the [Blood 0.0.30 CLI](blood-0.0.30.md) alone. The CLI builds the [signer](../tools/update_blood/author.blood) and [update helper](../tools/update_blood/runtime.blood) in Blood. Downloads use the system `curl` executable. The separate `dracula update` command synchronizes managed framework sources during development.

## Try it without publishing

On an interactive desktop, start from a checkout with a [built CLI](blood-0.0.30.md), system `curl` and Python 3.10 or newer. The Windows installer test also needs [NSIS 3](signing.md#build-an-installer). Python is only used by the [test driver](../tools/updates_smoke.py).

```cmd
dracula.exe fetch
python tools\updates_smoke.py "%CD%\dracula.exe"
```

On macOS, use the following commands.

```sh
./dracula fetch
python3 tools/updates_smoke.py "$PWD/dracula"
```

The test generates a temporary key and serves only the test releases on a loopback port. It builds a disposable copy of the example that automatically accepts offers. The actual template waits for **Install and restart**. Across six versions the test saves a skip and a reminder, relaunches, checks manually, clears the preference and lets a short reminder expire while the window stays open. It rejects modified notes, history and archives, installs a healthy release, restores it after a failed startup and accepts the next working version. It never launches an installer or uploads a release.

For just the UI, [render three offline previews](update-client.md#preview-without-a-feed) without generating a key.

## Configure an app

Put the current `dracula` on PATH. Store the private key in a user-private folder outside the repository and any published directory. On Windows protect that folder with your account's ACL. Key generation refuses to overwrite an existing file.

Create the project, then generate a key once on your build machine. In Windows Command Prompt, use the following commands.

```cmd
dracula new ../Notebook --template updates
cd ..\Notebook
set "DRACULA_UPDATE_KEY_FILE=%USERPROFILE%\notebook-updates.key"
dracula updates keygen "%DRACULA_UPDATE_KEY_FILE%"
```

On macOS, use the following commands.

```sh
dracula new ../Notebook --template updates
cd ../Notebook
export DRACULA_UPDATE_KEY_FILE="$HOME/notebook-updates.key"
dracula updates keygen "$DRACULA_UPDATE_KEY_FILE"
```

Copy the printed public key into `dracula.updates.json` at the project root.

```json
{
  "id": "org.example.notebook",
  "channel": "stable",
  "feed": "https://updates.example.org/notebook/stable/latest-{platform}.json",
  "publicKey": "replace-with-the-printed-public-key"
}
```

Replace the sample ID and feed with your own and run `dracula package --updates`. Commit the public configuration. Keep the key backed up separately. Set `DRACULA_UPDATE_KEY_FILE` to the same absolute private key path for subsequent builds. Generate a key once per trust domain. Losing it means existing installations will need a separately distributed build to trust a new one.

| Field | Meaning |
| --- | --- |
| `id` | Stable reverse-DNS identifier. If `DRACULA_BUNDLE_ID` is also set the values must match. |
| `channel` | Signed channel name. Use different directories for stable and preview releases. |
| `feed` | Direct HTTPS URL. `{platform}` expands to `windows-x64` or `macos-arm64`. Redirects, queries, credentials and fragments are rejected. Local tests can use HTTP on literal `127.0.0.1` or `[::1]`. |
| `publicKey` | Padded Base64 Ed25519 public key from the CLI. The helper carries this key and its feed settings inside its executable. |
| `changelog` | Optional UTF-8 file relative to the project root. Its contents supply [signed release notes](#include-release-notes). The local path stays on the build machine. |

For an existing managed app, use `dracula add updates --project ../MyApp` and [connect the native events](update-client.md#connect-the-event-loop). Call `dracula.updates.ready()` on the first successful window frame in **every** version, including the first installation. Save unsaved work before installing. Use the current kit's CLI for older projects because source updates leave existing local build scripts unchanged.

## Include release notes

Add `"changelog": "CHANGELOG.md"` to `dracula.updates.json` and put the file beside that configuration. Match the version in the app manifest. For a project at 1.2.3, a minimal file might look like this.

```markdown
## Unreleased

Still in development.

## [1.2.3] - 2026-12-01

Search now remembers your last filter.
Fixed a crash when moving a window between screens.

## 1.2.2

You can now search inside folders.
```

Use a regular file of at most 1 MiB. The packager rejects absolute paths, empty path segments, `.`, `..` and links. It accepts a UTF-8 BOM and normalizes CRLF to LF. The [parser](../tools/update_blood/notes.blood) recognizes numeric level-two headings with optional brackets and an optional ISO date. Other level-two headings end a section. Future versions and drafts under `## Unreleased` stay out of the feed. Fenced examples and subheadings remain literal text.

Each included version needs a nonempty section of at most 8,192 UTF-8 bytes. A missing current section, duplicate versions or malformed numeric headings fail the build. Only the version and body enter the signed release data. The packager adds up to 20 earlier sections in descending version order, stopping before the complete JSON envelope would exceed 64 KiB. The helper shows only releases newer than the installed version, including any that the user skipped. The window treats notes as plain text. It does not run scripts, render Markdown or translate the publisher's copy.

**Upgrading existing installations.** Leave `changelog` out to keep the original feed format. Older helpers reject unknown fields. To support users who miss an intermediate upgrade, keep the old feed URL serving a migration build with the new helper and no notes. Configure that build's embedded feed URL to point to a separate directory for subsequent releases with notes. Keep each ZIP beside its own feed and refresh both feeds before expiry.

## Prepare the next release

1. Increase the numeric `x.y.z` version in `app/package.blood` or the adopted root manifest. Use three decimal integers in the range 0–65535. Keep the app name, ID, channel, key and Windows WebView dependency consistent.
2. Run `dracula package --updates --installer` on each platform. Add [platform signing and notarization](signing.md) for public distribution. The Windows signing step includes the helper. The Mac package signs the helper inside the bundle first. A signed installation will reject releases that drop platform signing.
3. Test the installer and ZIP on a separate machine. When ready to distribute, serve the versioned ZIP from the same directory as the JSON feed. Make the ZIP available first, then publish the new JSON last. Use the exact filenames in the manifest, including spaces and letter case. Keep old archives available while existing clients may be downloading them.

For Notebook 1.2.3 the Windows pair is `Notebook-1.2.3-windows-x64.zip` and `latest-windows-x64.json`. The Mac pair is `Notebook-1.2.3-macos-arm64.zip` and `latest-macos-arm64.json`. The setup executable and disk image are for initial installation. The `.sha256` files help check copies. The updater verifies the signed metadata and the digest inside it.

**The feed expires 30 days after packaging.** Rebuild and refresh it before expiry, even when the current release is unchanged. Serve the generated JSON bytes directly. Reformatting the file can invalidate verification. Keep system clocks synchronized. The CLI does not upload files.

## What happens during a restart

The [helper](../tools/update_blood/runtime.blood) checks the signed target and version again after confirmation. It accepts at most 64 KiB of metadata and a 1 GiB archive. It checks the byte count and SHA-256 digest before extracting a restricted set of files. Platform checks include macOS bundle metadata and signatures, and Authenticode for signed Windows releases. The update directory must be writable. No privilege elevation is attempted.

Once verification succeeds the helper asks the app to quit, waits up to 20 seconds and moves the installed files to a backup on the same volume. Windows keeps unrelated neighboring files. macOS replaces the entire app bundle. Store user data outside the bundle. The helper starts the new program and waits up to 25 seconds for a fresh acknowledgement on a dedicated pipe. If startup fails it attempts to restore and reopen the previous version. A per-user record under `Dracula/Updates` in the OS configuration directory blocks that release and earlier offers for the same installation and channel. A newer release can still install.

If the OS prevents full restoration, keep the `.dracula-update-*/previous` backup beside the installation, close the app and inspect the old and staged files before recovering. Automatic recovery from an interrupted power supply is not implemented. This version uses full archives and a single pinned key. Delta downloads and key rotation are still unavailable. The [skip and reminder settings](update-client.md#remember-a-decision) are separate from rollback protection. See [verification and remaining gaps](framework-comparison.md#application-update-verification).
