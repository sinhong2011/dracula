# Credentials and desktop permissions

Use `dracula add system` in a managed project. The optional [Blood package](../pkg/dracula_system/system.blood) is `dracula.system`. When configuring dependencies directly, allow FFI for this package. Use `provide { dracula.system.Host }` inside `main`. Helpers declare the service with `needs`.

## Store a sign-in token

Choose a stable reverse-DNS service identifier owned by the application. Use a distinct account key per sign-in. The system store belongs to the current OS user. A service name separates entries but does not provide access control between local programs.

```blood
fn save_token(account: str, token: str) -> dracula.system.Status needs { dracula.system.Host } {
    let store = dracula.system.Credentials { service: "com.example.notes" }
    store.set(account, token)
}

fn load_token(account: str) -> dracula.system.Secret needs { dracula.system.Host } {
    let store = dracula.system.Credentials { service: "com.example.notes" }
    store.get(account)
}

fn sign_out(account: str) -> dracula.system.Status needs { dracula.system.Host } {
    let store = dracula.system.Credentials { service: "com.example.notes" }
    store.remove(account)
}
```

- `set` creates or replaces one item. `set` and `remove` return `.Ok` on success. A second removal returns `.Missing`.
- `get` returns `.Found(value)` or `.Error(status)`. Treat `.Missing` as signed out. Preserve the existing session when the store returns `.Locked`, `.Unavailable` or `.Failed`. Offer a retry after the user unlocks the store.
- Service and account keys accept 1–256 UTF-8 bytes each, and values accept 1–2,560 bytes. Empty fields, embedded NULs and oversized inputs return `.Invalid`. Keys are case-sensitive and are encoded by byte to prevent aliases on Windows.

Windows uses [Credential Manager](https://learn.microsoft.com/en-us/windows/win32/api/wincred/nf-wincred-credwritew) generic credentials with local-machine persistence for the current user. macOS uses [Keychain](https://developer.apple.com/documentation/security/adding-a-password-to-the-keychain) generic passwords. The system may ask the user to unlock or authorize access. SSH and automated build sessions may lack access to the login keychain. Linux returns `.Unavailable` for valid operations. No backend falls back to a plaintext file.

Credential operations are synchronous and can block. Run them outside the render loop. The returned value is an ordinary Blood string and can remain in memory. Keep it away from logs, UI state snapshots, assistant messages and WebView bridges. Expose a specific signed-in operation to a trusted page instead of a general key lookup.

## Check and request permissions

Call `permission(kind)` to check access silently. Only call `request(kind)` in response to an explicit action such as selecting **Record a note**. The result describes authorization, not device availability. Handle errors when starting capture too.

```blood
fn microphone(record_clicked: bool) -> dracula.system.Access needs { dracula.system.Host } {
    let state = dracula.system.permission(.Microphone)
    if record_clicked && state == .Undecided {
        return dracula.system.request(.Microphone)
    }
    state
}
```

| Permission | Windows desktop | macOS |
| --- | --- | --- |
| `.Camera` and `.Microphone` | Query [AppCapability](https://learn.microsoft.com/en-us/uwp/api/windows.security.authorization.appcapabilityaccess.appcapability.checkaccess). The user controls desktop access in Settings. | AVFoundation can request access asynchronously. |
| `.ScreenRecording` | `.Unsupported` | Core Graphics preflight and user-initiated request. |
| `.Accessibility` | `.Unsupported` | Check whether the process is trusted. A request can show the OS guidance for enabling access. |

Linux reports `.Unsupported` for all four. An unavailable Windows capability API also reports `.Unsupported`. No request silently changes a system setting.

### macOS app metadata

Provide the usage description for each capture feature your app needs when packaging.

```sh
dracula package --camera-usage "Scan documents" --microphone-usage "Record notes"
```

The CLI writes `NSCameraUsageDescription` and `NSMicrophoneUsageDescription` to the app's Info.plist. An undecided camera or microphone request without the corresponding usage text returns `.NeedsUsage` before calling the OS prompt. Rebuild and test the packaged app. Sandboxed or hardened apps also need the applicable [Apple capture entitlements](https://developer.apple.com/documentation/avfoundation/requesting-authorization-to-capture-and-save-media).

### Handle the result

- `.Granted` allows the app to proceed. `.Undecided` means no decision has been recorded.
- `.Pending` means the native prompt is in progress. Check `permission` again on a later event or when the app regains focus. Avoid blocking the UI thread.
- `.Denied`, `.Restricted` and `.OpenSettings` mean the app should offer an alternative. A restriction may be imposed by system policy. Screen recording and accessibility preflight cannot distinguish first use from a previous refusal. For these permissions a user can explicitly request access from `.OpenSettings`.
- `dracula.system.settings_url(kind)` returns an optional settings URL. Present a user-operated link and include manual navigation instructions in case the OS does not recognize the URL. On macOS choose **System Settings → Privacy & Security**. On Windows choose **Settings → Privacy & security → Camera** or **Microphone**.
- On Windows, `.NeedsUsage` indicates an undeclared capability. For packaged Windows apps check the manifest. Recheck authorization after returning from settings.

## Verify locally

Run `blood test dracula.system --engine native --dev` in the repository. The normal suite checks validation and status without opening a prompt. To exercise the real credential store, set `DRACULA_SYSTEM_TEST_TOKEN` to a fresh random identifier of at least 20 characters in the test process environment, then run the test on Windows or in a signed-in macOS desktop session. The test confines its synthetic secret to the generated service, checks isolation and replacement, and deletes it before returning.
