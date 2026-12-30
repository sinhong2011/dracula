// Blood owns the STA, message pump and HWND. Only application-owned local
// documents receive a string channel. Reply previews never enable scripting.
#include <stdint.h>
#if defined(_WIN32) && __has_include(<WebView2.h>)
#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0A00
#endif
#ifndef COBJMACROS
#define COBJMACROS
#endif
#include <windows.h>
#include <shlobj.h>
#include <WebView2.h>
#include <wincrypt.h>
#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

extern void *blood_win_hwnd_for_host(uint64_t);
extern void blood_win_wake_ui(void);

// Keep one FIFO so a cancel cannot overtake its open. Only the compact
// runtime envelope can use the reserve. Blood still validates each frame.
enum { MESSAGE_LIMIT = 65536, INBOX_LIMIT = 32, INBOX_CAPACITY = INBOX_LIMIT + 32, CANCEL_LIMIT = 256 };
static const char cancel_prefix[] = "{\"v\":1,\"kind\":\"cancel\",";
typedef struct Message {
    uint8_t *bytes;
    uint32_t len;
} Message;

typedef struct Panel {
    struct Panel *next;
    uint64_t id, host, navigation;
    uint32_t slot, state;
    HWND parent, child;
    RECT bounds, clip;
    BOOL shown, wanted, pending, dirty, app;
    Message inbox[INBOX_CAPACITY];
    uint32_t head, count;
    uint8_t *html;
    WCHAR *expected;
    int len;
    ICoreWebView2Environment *env;
    ICoreWebView2Controller *controller;
    ICoreWebView2_18 *view;
} Panel;

// Handlers keep an identity, never a pointer. Asynchronous completions after
// close or replacement cannot touch a new panel using the same host/slot.
static _Thread_local Panel *panels;
static _Thread_local uint64_t next_id;

static Panel *lookup(uint64_t id) {
    for (Panel *p = panels; p; p = p->next) if (p->id == id) return p;
    return NULL;
}

#define HANDLER(Name, Type, Sender, Args, Guid) \
    typedef struct { Type com; LONG refs; uint64_t id; } Name##Handler; \
    static HRESULT Name(Panel *p, Sender sender, Args args); \
    static ULONG STDMETHODCALLTYPE Name##Retain(Type *self) { \
        return InterlockedIncrement(&((Name##Handler *)self)->refs); \
    } \
    static ULONG STDMETHODCALLTYPE Name##Release(Type *self) { \
        LONG n = InterlockedDecrement(&((Name##Handler *)self)->refs); \
        if (!n) free(self); \
        return n; \
    } \
    static HRESULT STDMETHODCALLTYPE Name##Query(Type *self, REFIID iid, void **out) { \
        if (!out) return E_POINTER; \
        *out = NULL; \
        GUID own; \
        if (!IsEqualIID(iid, &IID_IUnknown) && \
            (FAILED(CLSIDFromString(L"{" Guid L"}", &own)) || !IsEqualIID(iid, &own))) return E_NOINTERFACE; \
        *out = self; \
        Name##Retain(self); \
        return S_OK; \
    } \
    static HRESULT STDMETHODCALLTYPE Name##Invoke(Type *self, Sender sender, Args args) { \
        return Name(lookup(((Name##Handler *)self)->id), sender, args); \
    } \
    static Type *Name##New(Panel *p) { \
        static Type##Vtbl vtbl = { Name##Query, Name##Retain, Name##Release, Name##Invoke }; \
        Name##Handler *h = calloc(1, sizeof(*h)); \
        if (!h) return NULL; \
        h->com.lpVtbl = &vtbl; h->id = p->id; h->refs = 1; \
        return &h->com; \
    } \
    static HRESULT Name(Panel *p, Sender sender, Args args)

#define EVENT(Name, Guid) HANDLER(Name, ICoreWebView2##Name##EventHandler, \
    ICoreWebView2 *, ICoreWebView2##Name##EventArgs *, Guid)

static void hide(Panel *p) {
    if (!p->shown) return;
    p->shown = FALSE;
    if (p->controller) ICoreWebView2Controller_put_IsVisible(p->controller, FALSE);
    if (GetParent(p->child) == p->parent) ShowWindow(p->child, SW_HIDE);
}

static void fail(Panel *p) {
    p->state = 0;
    hide(p);
    blood_win_wake_ui();
}

static BOOL present(Panel *p) {
    if (!p->wanted || p->state != 2) return TRUE;
    if (!IsWindow(p->child) || GetParent(p->child) != p->parent) return FALSE;
    RECT r = p->bounds, clip = p->clip;
    OffsetRect(&clip, -r.left, -r.top);
    HRGN mask = CreateRectRgnIndirect(&clip);
    if (!mask) return FALSE;
    // Windows owns the region after success. Keep the document's full width
    // even when the native transcript clips its top or bottom while scrolling.
    if (!SetWindowRgn(p->child, mask, TRUE)) { DeleteObject(mask); return FALSE; }
    RECT inner = {0, 0, r.right - r.left, r.bottom - r.top};
    if (!SetWindowPos(p->child, HWND_TOP, r.left, r.top, inner.right, inner.bottom,
                      SWP_NOACTIVATE | SWP_NOOWNERZORDER) ||
        FAILED(ICoreWebView2Controller_put_Bounds(p->controller, inner)) ||
        FAILED(ICoreWebView2Controller_put_IsVisible(p->controller, TRUE))) return FALSE;
    ICoreWebView2Controller_NotifyParentWindowPositionChanged(p->controller);
    ShowWindow(p->child, SW_SHOWNOACTIVATE);
    p->shown = TRUE;
    return TRUE;
}

static BOOL navigate(Panel *p) {
    if (!p->view || p->pending || !p->dirty) return TRUE;
    // Retain the exact document being loaded even while streaming updates
    // replace p->html. WebView2 reports it as a data URI at navigation start.
    DWORD flags = CRYPT_STRING_BASE64 | CRYPT_STRING_NOCRLF, count = 0;
    if (!CryptBinaryToStringW(p->html, p->len, flags, NULL, &count)) return FALSE;
    p->expected = calloc(count, sizeof(WCHAR));
    if (!p->expected || !CryptBinaryToStringW(p->html, p->len, flags, p->expected, &count)) return FALSE;
    WCHAR *source = calloc((size_t)p->len + 1, sizeof(*source));
    if (!source) return FALSE;
    p->pending = TRUE;
    p->dirty = FALSE;
    p->navigation = 0;
    BOOL ok = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
        (const char *)p->html, p->len, source, p->len) > 0 &&
        SUCCEEDED(ICoreWebView2_18_NavigateToString(p->view, source));
    free(source);
    return ok;
}

// Only the host's exact HTML (or the committed about:blank URL) is allowed.
// Resource filtering is additional to the content policy prefixed by Blood.
EVENT(NavigationStarting, L"9adbe429-f36d-432b-9ddc-f8881fbd76e3") {
    (void)sender;
    LPWSTR uri = NULL;
    const WCHAR prefix[] = L"data:text/html;charset=utf-8;base64,";
    BOOL allow = p && p->pending && !p->navigation &&
        SUCCEEDED(ICoreWebView2NavigationStartingEventArgs_get_Uri(args, &uri)) &&
        uri && (!wcscmp(uri, L"about:blank") ||
            (!wcsncmp(uri, prefix, ARRAYSIZE(prefix)-1) && p->expected &&
             !wcscmp(uri + ARRAYSIZE(prefix)-1, p->expected))) &&
        SUCCEEDED(ICoreWebView2NavigationStartingEventArgs_get_NavigationId(args, &p->navigation));
    CoTaskMemFree(uri);
    if (allow) { free(p->expected); p->expected = NULL; }
    else if (p && p->pending && !p->navigation) fail(p);
    return allow ? S_OK : ICoreWebView2NavigationStartingEventArgs_put_Cancel(args, TRUE);
}

EVENT(NavigationCompleted, L"d33a35bf-1c49-4f98-93ab-006e0533fe1c") {
    (void)sender;
    UINT64 id;
    BOOL ok;
    if (!p || !p->pending || !p->state ||
        FAILED(ICoreWebView2NavigationCompletedEventArgs_get_NavigationId(args, &id)) ||
        id != p->navigation) return S_OK;
    p->pending = FALSE;
    if (p->dirty) {
        if (!navigate(p)) fail(p);
    } else if (FAILED(ICoreWebView2NavigationCompletedEventArgs_get_IsSuccess(args, &ok)) || !ok) {
        fail(p);
    } else {
        p->state = 2;
        if (!present(p)) fail(p);
        blood_win_wake_ui();
    }
    return S_OK;
}

EVENT(WebResourceRequested, L"ab00b74c-15f1-4646-80e8-e76341d25d71") {
    (void)sender;
    if (!p) return E_ABORT;
    ICoreWebView2WebResourceResponse *response = NULL;
    HRESULT hr = ICoreWebView2Environment_CreateWebResourceResponse(
        p->env, NULL, 403, L"Forbidden", L"", &response);
    if (SUCCEEDED(hr)) {
        hr = ICoreWebView2WebResourceRequestedEventArgs_put_Response(args, response);
        ICoreWebView2WebResourceResponse_Release(response);
    }
    return hr;
}

HANDLER(FrameNavigationStarting, ICoreWebView2NavigationStartingEventHandler,
        ICoreWebView2 *, ICoreWebView2NavigationStartingEventArgs *, L"9adbe429-f36d-432b-9ddc-f8881fbd76e3") {
    (void)p; (void)sender;
    return ICoreWebView2NavigationStartingEventArgs_put_Cancel(args, TRUE);
}

EVENT(NewWindowRequested, L"d4c185fe-c81c-4989-97af-2d3fa7ab5651") {
    (void)p; (void)sender;
    return ICoreWebView2NewWindowRequestedEventArgs_put_Handled(args, TRUE);
}

EVENT(PermissionRequested, L"15e1c6a3-c72a-4df3-91d7-d097fbec6bfd") {
    (void)p; (void)sender;
    return ICoreWebView2PermissionRequestedEventArgs_put_State(args, COREWEBVIEW2_PERMISSION_STATE_DENY);
}

EVENT(DownloadStarting, L"efedc989-c396-41ca-83f7-07f845a55724") {
    (void)p; (void)sender;
    return ICoreWebView2DownloadStartingEventArgs_put_Cancel(args, TRUE);
}

EVENT(LaunchingExternalUriScheme, L"74f712e0-8165-43a9-a13f-0cce597e75df") {
    (void)p; (void)sender;
    return ICoreWebView2LaunchingExternalUriSchemeEventArgs_put_Cancel(args, TRUE);
}

EVENT(ProcessFailed, L"79e0aea4-990b-42d9-aa1d-0fcc2e5bc7f1") {
    (void)sender; (void)args;
    if (p) fail(p);
    return S_OK;
}

// The SDK's decoded LPWSTR cannot distinguish an embedded NUL from its
// terminator. Check the original JSON string as well, skipping escaped
// backslashes so a literal "\u0000" in the message round-trips unchanged.
static BOOL valid_string(const WCHAR *json) {
    if (!json || *json != L'"') return FALSE;
    size_t limit = MESSAGE_LIMIT * 6 + 2;
    for (size_t i = 1; i < limit && json[i]; ++i) {
        if (json[i] == L'"') return json[i+1] == 0;
        if (json[i] == L'\\') {
            if (!json[++i] || wcsncmp(json+i, L"u0000", 5) == 0) return FALSE;
        }
    }
    return FALSE;
}

// ICoreWebView2 receives top-level posts. No frame handler is registered.
// Allow startup scripts to post before NavigationCompleted, but only expose
// the inbox to Blood after the exact host-issued navigation succeeds.
EVENT(WebMessageReceived, L"57213f19-00e6-49fa-8e07-898ea01ecbd2") {
    (void)sender;
    if (!p || !p->app || !p->navigation || !p->state || p->count >= INBOX_CAPACITY) return S_OK;
    LPWSTR source = NULL, json = NULL, text = NULL;
    if (SUCCEEDED(ICoreWebView2WebMessageReceivedEventArgs_get_Source(args, &source)) &&
        source && !wcscmp(source, L"about:blank") &&
        SUCCEEDED(ICoreWebView2WebMessageReceivedEventArgs_get_WebMessageAsJson(args, &json)) &&
        valid_string(json) &&
        SUCCEEDED(ICoreWebView2WebMessageReceivedEventArgs_TryGetWebMessageAsString(args, &text)) && text) {
        BOOL reserved = p->count >= INBOX_LIMIT;
        int limit = reserved ? CANCEL_LIMIT : MESSAGE_LIMIT;
        int n = (int)wcsnlen(text, limit + 1);
        int len = n > 0 && n <= limit ? WideCharToMultiByte(CP_UTF8,
            WC_ERR_INVALID_CHARS, text, n, NULL, 0, NULL, NULL) : 0;
        if (len > 0 && len <= limit) {
            uint8_t *bytes = malloc((size_t)len);
            if (bytes && WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS,
                    text, n, (char *)bytes, len, NULL, NULL) == len &&
                    (!reserved || ((size_t)len >= sizeof(cancel_prefix)-1 &&
                        !memcmp(bytes, cancel_prefix, sizeof(cancel_prefix)-1)))) {
                p->inbox[(p->head + p->count) % INBOX_CAPACITY] = (Message){bytes, (uint32_t)len};
                ++p->count;
                blood_win_wake_ui();
            } else free(bytes);
        }
    }
    CoTaskMemFree(text);
    CoTaskMemFree(json);
    CoTaskMemFree(source);
    return S_OK;
}

static BOOL configure(Panel *p) {
    GUID iid;
    ICoreWebView2 *core = NULL;
    if (FAILED(ICoreWebView2Controller_get_CoreWebView2(p->controller, &core))) return FALSE;
    BOOL ok = SUCCEEDED(CLSIDFromString(L"{7a626017-28be-49b2-b865-3ba2b3522d90}", &iid)) &&
              SUCCEEDED(ICoreWebView2_QueryInterface(core, &iid, (void **)&p->view));
    ICoreWebView2_Release(core);
    if (!ok) return FALSE;

    ICoreWebView2Settings *base = NULL;
    ICoreWebView2Settings4 *settings = NULL;
    if (FAILED(ICoreWebView2_18_get_Settings(p->view, &base))) return FALSE;
    ok = SUCCEEDED(CLSIDFromString(L"{cb56846c-4168-4d53-b04f-03b6d6796ff2}", &iid)) &&
         SUCCEEDED(ICoreWebView2Settings_QueryInterface(base, &iid, (void **)&settings));
    ICoreWebView2Settings_Release(base);
    if (!ok) return FALSE;
    ok = SUCCEEDED(ICoreWebView2Settings4_put_IsScriptEnabled(settings, p->app)) &&
         SUCCEEDED(ICoreWebView2Settings4_put_IsWebMessageEnabled(settings, p->app)) &&
         SUCCEEDED(ICoreWebView2Settings4_put_AreHostObjectsAllowed(settings, FALSE)) &&
         SUCCEEDED(ICoreWebView2Settings4_put_AreDefaultScriptDialogsEnabled(settings, FALSE)) &&
         SUCCEEDED(ICoreWebView2Settings4_put_AreBrowserAcceleratorKeysEnabled(settings, FALSE)) &&
         SUCCEEDED(ICoreWebView2Settings4_put_AreDefaultContextMenusEnabled(settings, FALSE)) &&
         SUCCEEDED(ICoreWebView2Settings4_put_AreDevToolsEnabled(settings, FALSE)) &&
         SUCCEEDED(ICoreWebView2Settings4_put_IsStatusBarEnabled(settings, FALSE)) &&
         SUCCEEDED(ICoreWebView2Settings4_put_IsPasswordAutosaveEnabled(settings, FALSE)) &&
         SUCCEEDED(ICoreWebView2Settings4_put_IsGeneralAutofillEnabled(settings, FALSE)) &&
         SUCCEEDED(ICoreWebView2Settings4_put_IsZoomControlEnabled(settings, FALSE));
    ICoreWebView2Settings4_Release(settings);
    if (!ok) return FALSE;
    ICoreWebView2Controller4 *controller = NULL;
    if (FAILED(CLSIDFromString(L"{97d418d5-a426-4e49-a151-e1a10f327d9e}", &iid)) ||
        FAILED(ICoreWebView2Controller_QueryInterface(p->controller, &iid, (void **)&controller))) return FALSE;
    ok = SUCCEEDED(ICoreWebView2Controller4_put_AllowExternalDrop(controller, FALSE));
    ICoreWebView2Controller4_Release(controller);
    if (!ok) return FALSE;

    EventRegistrationToken token;
#define WATCH(event, type) do { \
        ICoreWebView2##type##EventHandler *h = event##New(p); \
        if (!h) return FALSE; \
        HRESULT result = p->view->lpVtbl->add_##event(p->view, h, &token); \
        h->lpVtbl->Release(h); \
        if (FAILED(result)) return FALSE; \
    } while (0)
#define SUBSCRIBE(event) WATCH(event, event)
    SUBSCRIBE(NavigationStarting);
    SUBSCRIBE(NavigationCompleted);
    WATCH(FrameNavigationStarting, NavigationStarting);
    SUBSCRIBE(NewWindowRequested);
    SUBSCRIBE(PermissionRequested);
    SUBSCRIBE(DownloadStarting);
    SUBSCRIBE(LaunchingExternalUriScheme);
    SUBSCRIBE(WebResourceRequested);
    SUBSCRIBE(ProcessFailed);
    if (p->app) SUBSCRIBE(WebMessageReceived);
#undef SUBSCRIBE
#undef WATCH
    const WCHAR *blocked[] = {L"http://*", L"https://*", L"file://*"};
    for (size_t i = 0; i < ARRAYSIZE(blocked); i++) {
        if (FAILED(ICoreWebView2_18_AddWebResourceRequestedFilter(
            p->view, blocked[i], COREWEBVIEW2_WEB_RESOURCE_CONTEXT_ALL))) return FALSE;
    }
    return TRUE;
}

HANDLER(ControllerReady, ICoreWebView2CreateCoreWebView2ControllerCompletedHandler,
        HRESULT, ICoreWebView2Controller *, L"6c4819f3-c9b7-4260-8127-c9f5bde7f68c") {
    if (!p) {
        if (args) ICoreWebView2Controller_Close(args);
        return S_OK;
    }
    if (FAILED(sender) || !args) { fail(p); return S_OK; }
    p->controller = args;
    ICoreWebView2Controller_AddRef(args);
    if (!configure(p) || !navigate(p)) fail(p);
    return S_OK;
}

HANDLER(EnvironmentReady, ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler,
        HRESULT, ICoreWebView2Environment *, L"4e8a3389-c9d8-4bd2-b6b5-124fee6cc14d") {
    if (!p) return S_OK;
    if (FAILED(sender) || !args || !IsWindow(p->child)) { fail(p); return S_OK; }
    p->env = args;
    ICoreWebView2Environment_AddRef(args);
    ICoreWebView2CreateCoreWebView2ControllerCompletedHandler *h = ControllerReadyNew(p);
    if (!h || FAILED(ICoreWebView2Environment_CreateCoreWebView2Controller(args, p->child, h))) fail(p);
    if (h) ControllerReadyRelease(h);
    return S_OK;
}

// Chromium can try speculative connections before a blocked resource reaches
// WebResourceRequested. Supply immutable options only to this preview's WebView
// environment. Never change the host's environment, proxy or system settings.
typedef ICoreWebView2EnvironmentOptions PreviewOptions;
static ULONG STDMETHODCALLTYPE keep_options(PreviewOptions *self) {
    (void)self; return 1; // static lifetime
}
static HRESULT STDMETHODCALLTYPE query_options(PreviewOptions *self, REFIID iid, void **out) {
    if (!out) return E_POINTER;
    *out = NULL;
    GUID own;
    if (!IsEqualIID(iid, &IID_IUnknown) &&
        (FAILED(CLSIDFromString(L"{2fde08a8-1e9a-4766-8c05-95a9ceb9d1c5}", &own)) ||
         !IsEqualIID(iid, &own))) return E_NOINTERFACE;
    *out = self;
    return S_OK;
}
static HRESULT STDMETHODCALLTYPE preview_flags(PreviewOptions *self, LPWSTR *out) {
    (void)self;
    static const WCHAR flags[] = L"--host-resolver-rules=\"MAP * ~NOTFOUND\" --disable-background-networking";
    *out = CoTaskMemAlloc(sizeof(flags));
    if (!*out) return E_OUTOFMEMORY;
    memcpy(*out, flags, sizeof(flags));
    return S_OK;
}
static HRESULT STDMETHODCALLTYPE default_option(PreviewOptions *self, LPWSTR *out) {
    (void)self; *out = NULL; return S_OK;
}
static HRESULT STDMETHODCALLTYPE sdk_target(PreviewOptions *self, LPWSTR *out) {
    (void)self;
    // CORE_WEBVIEW_TARGET_PRODUCT_VERSION from the SDK pinned in tools/webview2.ps1.
    static const WCHAR version[] = L"159.0.4402.50";
    *out = CoTaskMemAlloc(sizeof(version));
    if (!*out) return E_OUTOFMEMORY;
    memcpy(*out, version, sizeof(version));
    return S_OK;
}
static HRESULT STDMETHODCALLTYPE readonly_option(PreviewOptions *self, LPCWSTR value) {
    (void)self; (void)value; return E_ACCESSDENIED;
}
static HRESULT STDMETHODCALLTYPE no_signin(PreviewOptions *self, BOOL *out) {
    (void)self; *out = FALSE; return S_OK;
}
static HRESULT STDMETHODCALLTYPE readonly_signin(PreviewOptions *self, BOOL value) {
    (void)self; (void)value; return E_ACCESSDENIED;
}
static ICoreWebView2EnvironmentOptionsVtbl option_methods = {
    query_options, keep_options, keep_options, preview_flags, readonly_option,
    default_option, readonly_option, sdk_target, readonly_option, no_signin, readonly_signin
};
static PreviewOptions preview_options = {&option_methods};

static BOOL start(Panel *p) {
    static HMODULE loader;
    if (!loader) {
        WCHAR path[32768];
        DWORD n = GetModuleFileNameW(NULL, path, ARRAYSIZE(path));
        if (!n || n >= ARRAYSIZE(path)) return FALSE;
        WCHAR *file = wcsrchr(path, L'\\');
        if (!file || (size_t)(file-path) + 1 + ARRAYSIZE(L"WebView2Loader.dll") > ARRAYSIZE(path)) return FALSE;
        wcscpy_s(file+1, ARRAYSIZE(path)-(file+1-path), L"WebView2Loader.dll");
        loader = LoadLibraryExW(path, NULL, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
        if (!loader) return FALSE;
    }
    typedef HRESULT (STDAPICALLTYPE *CreateFn)(PCWSTR, PCWSTR, ICoreWebView2EnvironmentOptions *,
        ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler *);
    CreateFn create = (CreateFn)GetProcAddress(loader, "CreateCoreWebView2EnvironmentWithOptions");
    if (!create) return FALSE;
    WCHAR profile[32768];
    PWSTR local = NULL;
    if (FAILED(SHGetKnownFolderPath(&FOLDERID_LocalAppData, KF_FLAG_CREATE, NULL, &local))) return FALSE;
    int n = swprintf_s(profile, ARRAYSIZE(profile), L"%s\\Dracula\\%s", local,
                       p->app ? L"WebApp" : L"WebPreview");
    CoTaskMemFree(local);
    if (n <= 0) return FALSE;
    int status = SHCreateDirectoryExW(NULL, profile, NULL);
    if (status != ERROR_SUCCESS && status != ERROR_ALREADY_EXISTS) return FALSE;
    p->child = CreateWindowExW(WS_EX_NOPARENTNOTIFY, L"STATIC", L"",
        WS_CHILD | WS_CLIPCHILDREN | WS_CLIPSIBLINGS, 0, 0, 1, 1, p->parent, NULL, GetModuleHandleW(NULL), NULL);
    if (!p->child) return FALSE;
    ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler *h = EnvironmentReadyNew(p);
    if (!h) return FALSE;
    HRESULT hr = create(NULL, profile, &preview_options, h);
    EnvironmentReadyRelease(h);
    return SUCCEEDED(hr);
}

void dracula_web_close(uint64_t host, uint32_t slot) {
    Panel **at = &panels;
    while (*at) {
        Panel *p = *at;
        if (p->host != host || p->slot != slot) { at = &p->next; continue; }
        *at = p->next;
        if (p->controller) {
            ICoreWebView2Controller_Close(p->controller);
            ICoreWebView2Controller_Release(p->controller);
        }
        if (p->view) ICoreWebView2_18_Release(p->view);
        if (p->env) ICoreWebView2Environment_Release(p->env);
        if (p->child && GetParent(p->child) == p->parent) DestroyWindow(p->child);
        for (size_t i = 0; i < INBOX_CAPACITY; ++i) free(p->inbox[i].bytes);
        free(p->expected);
        free(p->html);
        free(p);
        return;
    }
}

static BOOL pixel_rect(float x, float y, float w, float h, double scale, RECT *r) {
    if (!(fabs(x) <= 1000000 && fabs(y) <= 1000000 && w > 0 && h > 0 && w <= 32768 && h <= 32768)) return FALSE;
    *r = (RECT){lround(x * scale), lround(y * scale), lround((x+w) * scale), lround((y+h) * scale)};
    return !IsRectEmpty(r);
}

static Panel *find_panel(uint64_t host, uint32_t slot) {
    Panel *p = panels;
    while (p && (p->host != host || p->slot != slot)) p = p->next;
    return p;
}

static uint32_t sync_panel(BOOL app, uint64_t host, uint32_t slot, const uint8_t *html, uint64_t len,
                           float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    Panel *p = find_panel(host, slot);
    HWND parent = blood_win_hwnd_for_host(host);
    if (p && (p->parent != parent || p->app != app)) { dracula_web_close(host, slot); p = NULL; }
    if (!parent || GetWindowThreadProcessId(parent, NULL) != GetCurrentThreadId()) return 0;
    RECT bounds, visible, clip;
    double scale = GetDpiForWindow(parent) / 96.0;
    if (!pixel_rect(x, y, w, h, scale, &bounds) || !pixel_rect(cx, cy, cw, ch, scale, &visible) ||
        !IntersectRect(&clip, &bounds, &visible)) {
        if (p) { p->wanted = FALSE; hide(p); }
        return p ? p->state : 0;
    }
    if (!html || !len || len > 1048576 || memchr(html, 0, (size_t)len)) {
        dracula_web_close(host, slot);
        return 0;
    }
    // Never reuse an app's script environment, event handlers or queued
    // messages for another document, even when its slot is unchanged.
    BOOL replace = !p || p->len != (int)len || memcmp(p->html, html, (size_t)len);
    if (p && app && replace) { dracula_web_close(host, slot); p = NULL; }
    BOOL fresh = !p;
    if (fresh) {
        p = calloc(1, sizeof(*p));
        if (!p) return 0;
        p->host = host; p->slot = slot; p->parent = parent;
        p->app = app;
        p->id = ++next_id;
        p->next = panels; panels = p;
        p->state = 1;
    }
    if (!p->state) return 0;
    BOOL changed = !p->shown || !EqualRect(&p->bounds, &bounds) || !EqualRect(&p->clip, &clip);
    p->bounds = bounds; p->clip = clip; p->wanted = TRUE;
    if (replace) {
        uint8_t *source = malloc((size_t)len);
        if (!source) { fail(p); return 0; }
        memcpy(source, html, (size_t)len);
        free(p->html);
        p->html = source;
        p->len = (int)len;
        p->dirty = TRUE;
        p->state = 1;
        hide(p);
    }
    if ((fresh && !start(p)) || !navigate(p) || (changed && !present(p))) fail(p);
    return p->state;
}

uint32_t dracula_web_sync(uint64_t host, uint32_t slot, const uint8_t *html, uint64_t len,
                         float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    return sync_panel(FALSE, host, slot, html, len, x, y, w, h, cx, cy, cw, ch);
}

uint32_t dracula_web_app_sync(uint64_t host, uint32_t slot, const uint8_t *html, uint64_t len,
                             float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    return sync_panel(TRUE, host, slot, html, len, x, y, w, h, cx, cy, cw, ch);
}

static Panel *app_ready(uint64_t host, uint32_t slot) {
    Panel *p = find_panel(host, slot);
    if (!p || !p->app || p->state != 2 || p->parent != blood_win_hwnd_for_host(host) ||
        GetWindowThreadProcessId(p->parent, NULL) != GetCurrentThreadId()) return NULL;
    return p;
}

uint32_t dracula_web_app_send(uint64_t host, uint32_t slot, const uint8_t *bytes, uint64_t len) {
    Panel *p = app_ready(host, slot);
    if (!p || !bytes || !len || len > MESSAGE_LIMIT || memchr(bytes, 0, (size_t)len)) return 0;
    LPWSTR source = NULL;
    BOOL local = SUCCEEDED(ICoreWebView2_18_get_Source(p->view, &source)) &&
                 source && !wcscmp(source, L"about:blank");
    CoTaskMemFree(source);
    if (!local) return 0;
    WCHAR *text = calloc((size_t)len + 1, sizeof(*text));
    if (!text) return 0;
    BOOL ok = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, (const char *)bytes,
                                  (int)len, text, (int)len) > 0 &&
              SUCCEEDED(ICoreWebView2_18_PostWebMessageAsString(p->view, text));
    free(text);
    return ok ? 1 : 0;
}

uint64_t dracula_web_app_take(uint64_t host, uint32_t slot, uint8_t *out, uint64_t cap) {
    Panel *p = app_ready(host, slot);
    if (!p || !p->count) return 0;
    Message *m = &p->inbox[p->head];
    uint32_t n = m->len;
    if (out && cap >= n) {
        memcpy(out, m->bytes, n);
        free(m->bytes);
        *m = (Message){0};
        p->head = (p->head + 1) % INBOX_CAPACITY;
        --p->count;
    }
    return n;
}

#else
// A plain Blood build does not require the optional Windows SDK.
uint32_t dracula_web_sync(uint64_t host, uint32_t slot, const uint8_t *html, uint64_t len,
                         float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    (void)host; (void)slot; (void)html; (void)len;
    (void)x; (void)y; (void)w; (void)h; (void)cx; (void)cy; (void)cw; (void)ch;
    return 0;
}
void dracula_web_close(uint64_t host, uint32_t slot) { (void)host; (void)slot; }
uint32_t dracula_web_app_sync(uint64_t host, uint32_t slot, const uint8_t *html, uint64_t len,
                             float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    return dracula_web_sync(host, slot, html, len, x, y, w, h, cx, cy, cw, ch);
}
uint32_t dracula_web_app_send(uint64_t host, uint32_t slot, const uint8_t *bytes, uint64_t len) {
    (void)host; (void)slot; (void)bytes; (void)len;
    return 0;
}
uint64_t dracula_web_app_take(uint64_t host, uint32_t slot, uint8_t *out, uint64_t cap) {
    (void)host; (void)slot; (void)out; (void)cap;
    return 0;
}
#endif
