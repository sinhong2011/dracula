# Signed tools for a running app

The [writing desk](../examples/extensions/main.blood) keeps a draft open while you install, replace or remove a word counter. The counter ships separately as a signed `.dext` file. The host owns the editor and the API. A tool can outlive a host release if the host keeps that API compatible.

**Only sign code you trust as much as your application.** A tool shares the page's JavaScript environment, DOM and accessible native methods. The declared capabilities limit the functions passed through `api`. They do not isolate the script from the rest of the page. Keep AI content in the [script-disabled preview](genui.md).

## Try the writing desk

Put the [native CLI](blood-0.0.30.md) on PATH on Windows x64 or Apple silicon and install the [desktop prerequisites](bridge.md#run-the-example). The sample includes a signed package and needs no private key.

```sh
dracula new ../WritingDesk --template extensions
cd ../WritingDesk
dracula run
```

1. Edit the draft. The word count and character count follow your input.
2. Choose **Remove**, type a few words, then choose **Use bundled**. The tool reads the current draft. The example keeps text in memory only.
3. Remove the tool and reopen the app. It stays removed. **Use bundled** installs the original again unless a higher build has already run.
4. **Load words.dext** reads `demo/words.dext` under the process working directory. Run from the project directory when testing a separate file. The compiled app includes its first version and can launch without this directory.

## Sign your own tool

Use a new host ID, tool ID and key for each independent sample. The template copies share the same demonstration IDs and per-user storage until you change them. The example public key only verifies the supplied demo. Its private key was discarded.

The [manifest](../examples/extensions/demo/words.json) names the host, extension, minimum compatible API, build number, capabilities and a local JavaScript file. Change the two IDs in both `demo/words.json` and the native `policy()` in `app/main.blood`. Keep the private key in an account-private location outside the project. Restrict the folder ACL on Windows.

The Blood authoring commands use OpenSSL for P-256 keys and signatures. On macOS they use `/usr/bin/openssl`. On Windows put OpenSSL on PATH or use Git for Windows in its default location. The running app uses native verification APIs.

Generate the key once. In Windows Command Prompt use the following commands.

```cmd
set "DRACULA_EXTENSION_KEY_FILE=%USERPROFILE%\writing-tools.pk8"
dracula extensions keygen "%DRACULA_EXTENSION_KEY_FILE%"
```

On macOS, use the following commands.

```sh
export DRACULA_EXTENSION_KEY_FILE="$HOME/writing-tools.pk8"
dracula extensions keygen "$DRACULA_EXTENSION_KEY_FILE"
```

Replace `PUBLIC_KEY_HEX` below with the printed public key, then package and verify the tool.

```sh
dracula extensions pack demo/words.json demo/words.dext
dracula extensions verify demo/words.dext PUBLIC_KEY_HEX
dracula extensions embed demo/words.dext PUBLIC_KEY_HEX app/words.blood
```

Set `PUBLIC_KEY` in `app/main.blood` to the printed public key. Commit the public key, manifest, script and generated `app/words.blood`. The host checks the package against its compiled policy even when the tool was embedded successfully. Key generation refuses to overwrite a file. Keep the original private key for later builds.

Run the host once with `dracula run`. Leave it open. In another terminal in the project directory, edit the output text in `demo/words.js`, increment `build` in `demo/words.json` and set `DRACULA_EXTENSION_KEY_FILE` to the original key path again.

```sh
dracula extensions pack demo/words.json demo/words.dext
```

Choose **Load words.dext** in the running host. A new build can be signed without any change to the host binary. Try a higher build that throws during activation. The previous counter should continue updating. To change the default for *new* installations, rerun `extensions embed` before packaging the host. Use an explicit install action to upgrade an existing installation.

## Write the entry script

The entry is the body of an async function with three arguments. See the [TypeScript definitions](../examples/extensions/demo/host.d.ts) and [word counter source](../examples/extensions/demo/words.js). Place new UI under the supplied detached `root`. Use `signal` for cancellation and return an optional cleanup function. This script needs the two capabilities in the demo manifest.

```js
const result = document.createElement('output')
root.append(result)
function refresh() {
  result.textContent = Array.from(api['draft.read']()).length + ' characters'
}
refresh()
return api['draft.listen'](refresh)
```

The app tries the new module before retiring the old one. A failed or abandoned trial aborts its signal. Cleanup may be async. The runtime waits up to one second for it during replacement or removal. Avoid irreversible side effects in activation. Removing the DOM cannot undo arbitrary changes a script made elsewhere. A blocking loop can stall the entire WebView.

## Connect an existing Blood host

Use `dracula add web` and follow the [interactive WebView guide](bridge.md). The [example loop](../examples/extensions/main.blood) shows the complete integration.

- In native code, give each tool a `dracula.web.ExtensionPolicy` containing host ID, tool ID, API, pinned public keys and allowed capabilities. For a catalog, call `policy.installed()` for each known ID. This verifies metadata without executing the script.
- Provide `dracula.web.ExtensionHost` alongside the WebView services. Create one `dracula.web.Extensions.new()` per `AppView`. Choose `AppPage.extensions` and call `DraculaExtensions.start(element, api)` once from the trusted page.
- While visible, call `ext.poll(view, now_ns)` and send every `call.is_extension()` frame to `ext.accept(view, call)` before generated dispatch. On `.Ready`, call `ext.activate(view, policy, now_ns, EXTENSION_WORDS)`. Omit the last argument for a tool that ships separately. A missing record permits the first bundled install. An uninstall record suppresses it.
- Let a native action choose between `ext.install_file(view, policy, path, now_ns)`, `ext.install(view, policy, package_text, now_ns)` and `ext.uninstall(view, policy, now_ns)`. File reads require a regular local file without links. On macOS use physical paths or a relative filename under the working directory.
- Serialize requests for multiple tools. `.Started` means work is in flight. Wait for `.Installed`, `.Activated`, `.Removed` or a failure before starting another operation. `.Busy` leaves the pending request alone. A failed trial or 15-second trial timeout preserves the running tool. On `.Unavailable`, reopen the view and activate from disk to reconcile an interrupted handoff.

## Package and storage rules

| Field | Rule |
| --- | --- |
| Host and tool IDs | Lowercase DNS-style names of up to 96 characters with two or more labels. Each label has 1–63 letters, digits or internal hyphens. Both IDs must match native policy. |
| API | Two decimal components from 0 through 65535. A tool requiring 1.2 runs on 1.2 or 1.3, and fails on 1.1 or 2.0. Keep the actual method signatures compatible. |
| Build | An integer from 1 through 2147483647. Increment on every new package. While installed, an equal build must use identical package bytes. An explicit reinstall after removal may use the recorded build or a higher one. |
| Capabilities | Up to 16 distinct names. Each starts with a lowercase letter and contains up to 48 lowercase letters, digits, dots or hyphens. The host checks every request. |
| Entry | One relative `.js` file, UTF-8, no NUL. Bundle dependencies beforehand. The complete signed package must fit in 49,152 bytes. |

The [signer](../tools/update_blood/extensions.blood) signs the six LF-terminated header fields and the exact script bytes with ECDSA P-256 and SHA-256. The first line contains the lowercase hex [P1363 signature](https://learn.microsoft.com/en-us/dotnet/api/system.security.cryptography.dsasignatureformat). Preserve the bytes of `.dext` files during checkout and distribution. Native verification uses [Windows CNG](https://learn.microsoft.com/en-us/windows/win32/api/bcrypt/nf-bcrypt-bcryptverifysignature) or [Apple Security](https://developer.apple.com/documentation/security/seckeyverifysignature(_:_:_:_:_:)). Keep these keys separate from [application update keys](updates.md).

Each tool has a per-user record under `Dracula/Extensions/host-<host>/id-<id>` in LocalAppData or `~/Library/Application Support`. A successful trial replaces the record under a lock only if its previous bytes still match. On conflict the candidate is discarded. Removal deletes the script from the record and retains the highest accepted build. Someone with permission to delete or restore the local store can reset this history. The rollback check covers activation errors. It does not recover an earlier tool after a crash in already committed code.

See the [platform tests and remaining differences from NSH](framework-comparison.md#extension-verification).
