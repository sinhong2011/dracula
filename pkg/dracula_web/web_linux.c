// One GTK window per explicit Blood headless runner. A Blood host is a
// generation token, never a GtkWidget pointer. All access is on the UI thread.
#if !__has_include(<webkit/webkit.h>) || !__has_include(<gtk/gtk.h>)
#include "web_stub.c"
#else
#include <gtk/gtk.h>
#include <webkit/webkit.h>
#include <stdint.h>
#include <math.h>
#include <string.h>
#include "gtk_shell.h"

// Optional ELF dependencies follow the Blood UI package convention. Native
// applications without dracula.web do not link a browser.
#define DEP(name, lib) static const char name[] \
    __attribute__((used, section(".blood.deplibs"), aligned(1))) = lib
DEP(d_gtk, "gtk-4");
DEP(d_webkit, "webkitgtk-6.0");
DEP(d_jsc, "javascriptcoregtk-6.0");
DEP(d_object, "gobject-2.0");
DEP(d_glib, "glib-2.0");
DEP(d_gio, "gio-2.0");
#undef DEP

// Keep the browser viewport at its original size when a Blood scroller
// clips a slot. A GtkFixed would expand to the child's natural size.
typedef struct {
    GtkWidget parent;
    GtkAllocation inner;
} DClip;
typedef GtkWidgetClass DClipClass;
G_DEFINE_FINAL_TYPE(DClip, d_clip, GTK_TYPE_WIDGET)

static void clip_allocate(GtkWidget *widget, int w, int h, int baseline) {
    (void)w; (void)h; (void)baseline;
    GtkWidget *child = gtk_widget_get_first_child(widget);
    if (child) gtk_widget_size_allocate(child, &((DClip *)widget)->inner, -1);
}

static void clip_dispose(GObject *object) {
    GtkWidget *child = gtk_widget_get_first_child(GTK_WIDGET(object));
    if (child) gtk_widget_unparent(child);
    G_OBJECT_CLASS(d_clip_parent_class)->dispose(object);
}

static void d_clip_class_init(DClipClass *klass) {
    G_OBJECT_CLASS(klass)->dispose = clip_dispose;
    GTK_WIDGET_CLASS(klass)->size_allocate = clip_allocate;
}

static void d_clip_init(DClip *clip) {
    GtkWidget *widget = GTK_WIDGET(clip);
    gtk_widget_set_overflow(widget, GTK_OVERFLOW_HIDDEN);
    gtk_widget_set_halign(widget, GTK_ALIGN_START);
    gtk_widget_set_valign(widget, GTK_ALIGN_START);
    gtk_widget_set_direction(widget, GTK_TEXT_DIR_LTR);
}

enum { MAX_MESSAGE = 65536, NORMAL = 32, RESERVED = 32, MAX_DOCUMENT = 1048576 };
typedef struct {
    uint32_t slot, status;
    gboolean trusted, initial, hidden;
    GBytes *document;
    DClip *clip;
    WebKitWebView *web;
    GQueue inbox;
} DPane;

typedef struct {
    uint64_t host, frame;
    DWindow *shell;
    GList *panes;
} DDesktop;

static GList *desktops;
static GThread *ui_thread;
static uint32_t scale;
static WebKitUserContentFilter *offline;
static uint32_t rules_status;
static gboolean rules_started;

static DDesktop *lookup(uint64_t host) {
    if (!host || g_thread_self() != ui_thread) return NULL;
    for (GList *it = desktops; it; it = it->next) {
        DDesktop *desk = it->data;
        if (desk->host == host) return desk;
    }
    return NULL;
}

static DPane *pane_at(DDesktop *desk, uint32_t slot) {
    for (GList *it = desk ? desk->panes : NULL; it; it = it->next) {
        DPane *pane = it->data;
        if (pane->slot == slot) return pane;
    }
    return NULL;
}

static void rules_ready(GObject *store, GAsyncResult *result, gpointer data) {
    (void)data;
    offline = webkit_user_content_filter_store_save_finish(WEBKIT_USER_CONTENT_FILTER_STORE(store),
                                                            result, NULL);
    rules_status = offline ? 2 : 0;
}

static uint32_t prepare_rules(void) {
    if (rules_started) return rules_status;
    rules_started = TRUE;
    // Only fixed filter rules enter the cache. Do not parse any HTML before
    // the filter is installed. Fail closed on compilation or storage errors.
    static const char rules[] =
        "[{\"trigger\":{\"url-filter\":\".*\"},\"action\":{\"type\":\"block\"}},"
        "{\"trigger\":{\"url-filter\":\"^about:blank$\"},\"action\":{\"type\":\"ignore-previous-rules\"}},"
        "{\"trigger\":{\"url-filter\":\"^data:image/\"},\"action\":{\"type\":\"ignore-previous-rules\"}}]";
    char *dir = g_build_filename(g_get_user_cache_dir(), "dracula", "webkit-filters", NULL);
    WebKitUserContentFilterStore *store = webkit_user_content_filter_store_new(dir);
    g_free(dir);
    if (!store) return 0;
    GBytes *source = g_bytes_new_static(rules, sizeof rules - 1);
    rules_status = 1;
    webkit_user_content_filter_store_save(store, "offline-v1", source, NULL, rules_ready, NULL);
    g_bytes_unref(source);
    g_object_unref(store);
    return rules_status;
}

static void message(WebKitUserContentManager *manager, JSCValue *value, DPane *p) {
    static const char cancel[] = "{\"v\":1,\"kind\":\"cancel\",";
    if (!p->trusted || !p->status || !jsc_value_is_string(value) ||
        manager != webkit_web_view_get_user_content_manager(p->web) ||
        p->inbox.length >= NORMAL + RESERVED) return;
    gboolean reserve = p->inbox.length >= NORMAL;
    GBytes *bytes = jsc_value_to_string_as_bytes(value);
    if (!bytes) return;
    gsize n;
    const char *data = g_bytes_get_data(bytes, &n);
    if (!n || n > (reserve ? 256u : MAX_MESSAGE) || !g_utf8_validate(data, n, NULL) ||
        (reserve && (n < sizeof cancel - 1 || memcmp(data, cancel, sizeof cancel - 1)))) {
        g_bytes_unref(bytes);
        return;
    }
    g_queue_push_tail(&p->inbox, bytes);
}

static gboolean policy(WebKitWebView *web, WebKitPolicyDecision *decision,
                       WebKitPolicyDecisionType type, DPane *p) {
    gboolean allow = FALSE;
    if (web == p->web && p->initial) {
        if (type == WEBKIT_POLICY_DECISION_TYPE_NAVIGATION_ACTION) {
            WebKitNavigationAction *action = webkit_navigation_policy_decision_get_navigation_action(
                WEBKIT_NAVIGATION_POLICY_DECISION(decision));
            const char *uri = webkit_uri_request_get_uri(webkit_navigation_action_get_request(action));
            allow = webkit_navigation_action_get_navigation_type(action) == WEBKIT_NAVIGATION_TYPE_OTHER &&
                !webkit_navigation_action_is_redirect(action) && !g_strcmp0(uri, "about:blank");
        } else if (type == WEBKIT_POLICY_DECISION_TYPE_RESPONSE) {
            WebKitResponsePolicyDecision *response = WEBKIT_RESPONSE_POLICY_DECISION(decision);
            const char *uri = webkit_uri_response_get_uri(webkit_response_policy_decision_get_response(response));
            allow = webkit_response_policy_decision_is_main_frame_main_resource(response) &&
                webkit_response_policy_decision_is_mime_type_supported(response) && !g_strcmp0(uri, "about:blank");
        }
    }
    if (allow) webkit_policy_decision_use(decision);
    else webkit_policy_decision_ignore(decision);
    return TRUE;
}

static void load_changed(WebKitWebView *web, WebKitLoadEvent event, DPane *p) {
    if (!p->status || web != p->web) return;
    if (event == WEBKIT_LOAD_COMMITTED) p->initial = FALSE;
    if (event == WEBKIT_LOAD_FINISHED && !p->initial) {
        p->status = 2;
        gtk_widget_set_visible(GTK_WIDGET(p->clip), !p->hidden);
    }
}

static void discard_inbox(DPane *p) {
    g_queue_clear_full(&p->inbox, (GDestroyNotify)g_bytes_unref);
}

static void failed(DPane *p) {
    p->initial = FALSE;
    p->status = 0;
    discard_inbox(p);
    gtk_widget_set_visible(GTK_WIDGET(p->clip), FALSE);
}

static gboolean load_failed(WebKitWebView *web, WebKitLoadEvent event, const char *uri,
                            GError *error, DPane *p) {
    (void)web; (void)event; (void)uri; (void)error;
    if (p->status == 1) failed(p);
    return TRUE;
}

static void terminated(WebKitWebView *web, WebKitWebProcessTerminationReason reason, DPane *p) {
    (void)web; (void)reason;
    failed(p);
}

static gboolean deny(WebKitWebView *web, WebKitPermissionRequest *request, gpointer data) {
    (void)web; (void)data;
    webkit_permission_request_deny(request);
    return TRUE;
}

static gboolean no_file(WebKitWebView *web, WebKitFileChooserRequest *request, gpointer data) {
    (void)web; (void)data;
    webkit_file_chooser_request_cancel(request);
    return TRUE;
}

static void no_download(WebKitNetworkSession *session, WebKitDownload *download, gpointer data) {
    (void)session; (void)data;
    webkit_download_cancel(download);
}

static gboolean no_dialog(WebKitWebView *web, WebKitScriptDialog *dialog, gpointer data) {
    (void)web; (void)dialog; (void)data;
    return TRUE;
}

static gboolean no_menu(WebKitWebView *web, WebKitContextMenu *menu, WebKitHitTestResult *hit, gpointer data) {
    (void)web; (void)menu; (void)hit; (void)data;
    return TRUE;
}

static void drop_pane(DDesktop *desk, DPane *p) {
    desk->panes = g_list_remove(desk->panes, p);
    WebKitUserContentManager *manager = webkit_web_view_get_user_content_manager(p->web);
    g_signal_handlers_disconnect_by_data(manager, p);
    if (p->trusted) webkit_user_content_manager_unregister_script_message_handler(manager, "dracula", NULL);
    g_signal_handlers_disconnect_by_data(p->web, p);
    webkit_web_view_stop_loading(p->web);
    gtk_overlay_remove_overlay(GTK_OVERLAY(desk->shell->overlay), GTK_WIDGET(p->clip));
    g_bytes_unref(p->document);
    discard_inbox(p);
    g_free(p);
}

static DPane *make_pane(DDesktop *desk, uint32_t slot, gboolean trusted,
                        const uint8_t *html, uint64_t length) {
    WebKitUserContentManager *manager = webkit_user_content_manager_new();
    webkit_user_content_manager_add_filter(manager, offline);
    if (trusted && !webkit_user_content_manager_register_script_message_handler(manager, "dracula", NULL)) {
        g_object_unref(manager);
        return NULL;
    }
    WebKitSettings *settings = webkit_settings_new();
    webkit_settings_set_enable_javascript(settings, trusted);
    webkit_settings_set_enable_javascript_markup(settings, trusted);
    webkit_settings_set_javascript_can_open_windows_automatically(settings, FALSE);
    webkit_settings_set_javascript_can_access_clipboard(settings, FALSE);
    webkit_settings_set_enable_html5_local_storage(settings, FALSE);
    webkit_settings_set_enable_page_cache(settings, FALSE);
    webkit_settings_set_enable_developer_extras(settings, FALSE);
    webkit_settings_set_enable_media(settings, FALSE);
    webkit_settings_set_enable_webrtc(settings, FALSE);
    webkit_settings_set_enable_webgl(settings, FALSE);
    webkit_settings_set_allow_file_access_from_file_urls(settings, FALSE);
    webkit_settings_set_allow_universal_access_from_file_urls(settings, FALSE);
    WebKitNetworkSession *session = webkit_network_session_new_ephemeral();
    g_signal_connect(session, "download-started", G_CALLBACK(no_download), NULL);
    WebKitWebView *web = g_object_new(WEBKIT_TYPE_WEB_VIEW, "network-session", session,
        "user-content-manager", manager, "settings", settings, NULL);
    g_object_unref(settings);
    g_object_unref(session);
    DPane *p = g_new0(DPane, 1);
    p->web = web;
    p->slot = slot;
    p->trusted = trusted;
    p->initial = TRUE;
    p->status = 1;
    p->document = g_bytes_new(html, length);
    p->clip = g_object_new(d_clip_get_type(), NULL);
    gtk_widget_set_visible(GTK_WIDGET(p->clip), FALSE);
    gtk_widget_set_parent(GTK_WIDGET(web), GTK_WIDGET(p->clip));
    gtk_overlay_add_overlay(GTK_OVERLAY(desk->shell->overlay), GTK_WIDGET(p->clip));
    desk->panes = g_list_prepend(desk->panes, p);
    if (trusted) g_signal_connect(manager, "script-message-received::dracula", G_CALLBACK(message), p);
    g_object_unref(manager);
    g_signal_connect(web, "decide-policy", G_CALLBACK(policy), p);
    g_signal_connect(web, "load-changed", G_CALLBACK(load_changed), p);
    g_signal_connect(web, "load-failed", G_CALLBACK(load_failed), p);
    g_signal_connect(web, "web-process-terminated", G_CALLBACK(terminated), p);
    g_signal_connect(web, "permission-request", G_CALLBACK(deny), p);
    g_signal_connect(web, "run-file-chooser", G_CALLBACK(no_file), p);
    g_signal_connect(web, "context-menu", G_CALLBACK(no_menu), p);
    g_signal_connect(web, "script-dialog", G_CALLBACK(no_dialog), p);
    char *document = g_strndup((const char *)html, length);
    webkit_web_view_load_html(web, document, NULL);
    g_free(document);
    return p;
}

uint32_t dracula_web_desktop_scale(void) {
    if (!ui_thread) {
        ui_thread = g_thread_self();
        if (gtk_init_check()) {
            scale = 1;
            GListModel *monitors = gdk_display_get_monitors(gdk_display_get_default());
            GdkMonitor *first = g_list_model_get_item(monitors, 0);
            if (first) {
                if (gdk_monitor_get_scale_factor(first) > 1) scale = 2;
                g_object_unref(first);
            }
        }
    }
    return ui_thread == g_thread_self() ? scale : 0;
}

void dracula_web_desktop_detach(uint64_t host) {
    DDesktop *desk = lookup(host);
    if (!desk) return;
    desktops = g_list_remove(desktops, desk);
    while (desk->panes) drop_pane(desk, desk->panes->data);
    d_window_free(desk->shell);
    g_free(desk);
}

static gboolean timeout(gpointer unused) {
    (void)unused;
    return G_SOURCE_REMOVE;
}

uint32_t dracula_web_desktop_present(uint64_t host, const uint8_t *title, uint64_t length,
        float w, float h, float min_w, float min_h, uint64_t frame, uint32_t wait_ms, uint32_t visible) {
    if (!host || !scale || ui_thread != g_thread_self() || length > 65536 ||
        (length && (!title || !g_utf8_validate((const char *)title, length, NULL)))) return 0;
    DDesktop *desk = lookup(host);
    if (desk && desk->shell->closed) return 2;
    if (!isfinite(w + h + min_w + min_h) || w < 10 || h < 10 || w > DW_MAX_AXIS || h > DW_MAX_AXIS) return 0;
    // Match Window.spec's bounds and Blood's rounding to whole logical points.
    int mw = (int)ceilf(CLAMP(min_w, 10, w)), mh = (int)ceilf(CLAMP(min_h, 10, h));
    if (!desk) {
        char *name = length ? g_strndup((const char *)title, length) : g_strdup("");
        DWindow *window = d_window_new(host, name, (int)ceilf(w), (int)ceilf(h), mw, mh);
        g_free(name);
        if (!window) return 0;
        desk = g_new0(DDesktop, 1);
        desk->host = host;
        desk->shell = window;
        desktops = g_list_prepend(desktops, desk);
    } else {
        if (!dw_set_minimum(desk->shell, mw, mh)) return 0;
        const char *current = gtk_window_get_title(desk->shell->window);
        if (!current || strlen(current) != length || (length && memcmp(title, current, length))) {
            char *name = length ? g_strndup((const char *)title, length) : g_strdup("");
            gtk_window_set_title(desk->shell->window, name);
            g_free(name);
        }
    }
    gboolean changed = visible && frame && desk->frame != frame;
    if (!d_window_present(desk->shell, changed, visible != 0)) return 0;
    if (changed) desk->frame = frame;
    // A single bounded wait keeps both event loops responsive. Never invoke
    // Blood from WebKit's IPC callbacks, including during destruction.
    if (!changed && wait_ms && !g_main_context_pending(NULL)) {
        GSource *timer = g_timeout_source_new(MIN(wait_ms, 16));
        g_source_set_callback(timer, timeout, NULL, NULL);
        g_source_attach(timer, NULL);
        g_main_context_iteration(NULL, TRUE);
        g_source_destroy(timer);
        g_source_unref(timer);
    }
    for (int i = 0; i < 16 && g_main_context_iteration(NULL, FALSE); ++i) {}
    // Keep a requested close distinct from a renderer failure.
    return desk->shell->closed ? 2 : 1;
}

void dracula_web_close(uint64_t host, uint32_t slot) {
    DDesktop *desk = lookup(host);
    DPane *p = pane_at(desk, slot);
    if (p) drop_pane(desk, p);
}

static uint32_t place(uint64_t host, uint32_t slot, gboolean trusted, const uint8_t *html,
        uint64_t length, float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    DDesktop *desk = lookup(host);
    if (!desk || desk->shell->closed) return 0;
    DPane *p = pane_at(desk, slot);
    if (p && p->trusted != trusted) { drop_pane(desk, p); p = NULL; }
    if (w <= 0 || h <= 0 || cw <= 0 || ch <= 0) {
        if (p) { p->hidden = TRUE; gtk_widget_set_visible(GTK_WIDGET(p->clip), FALSE); }
        return p ? p->status : 0;
    }
    if (!html || !length || length > MAX_DOCUMENT || !g_utf8_validate((const char *)html, length, NULL) ||
        !isfinite(x + y + w + h + cx + cy + cw + ch) || fabsf(x) > 65536 || fabsf(y) > 65536 ||
        w > 16384 || h > 16384 || fabsf(cx) > 65536 || fabsf(cy) > 65536 || cw > 16384 || ch > 16384) {
        if (p) drop_pane(desk, p);
        return 0;
    }
    if (p && (g_bytes_get_size(p->document) != length ||
              memcmp(g_bytes_get_data(p->document, NULL), html, length))) {
        drop_pane(desk, p);
        p = NULL;
    }
    if (!p) {
        if (prepare_rules() != 2) return rules_status;
        p = make_pane(desk, slot, trusted, html, length);
        if (!p) return 0;
    }
    // Round the visible edges inward. A clipped slot must never cover a
    // neighbouring native control, even at a fractional scroll offset.
    int left = ceilf(MAX(MAX(cx, x), 0)), top = ceilf(MAX(MAX(cy, y), 0));
    int right = floorf(MIN(cx + cw, x + w)), bottom = floorf(MIN(cy + ch, y + h));
    GtkWidget *clip = GTK_WIDGET(p->clip);
    p->hidden = right <= left || bottom <= top;
    if (!p->hidden) {
        GtkAllocation inner = { (int)floorf(x) - left, (int)floorf(y) - top, (int)ceilf(w), (int)ceilf(h) };
        if (memcmp(&p->clip->inner, &inner, sizeof inner)) {
            p->clip->inner = inner;
            gtk_widget_queue_allocate(clip);
        }
        gtk_widget_set_margin_start(clip, left);
        gtk_widget_set_margin_top(clip, top);
        gtk_widget_set_size_request(clip, right - left, bottom - top);
    }
    gtk_widget_set_visible(clip, !p->hidden && p->status == 2);
    return p->status;
}

uint32_t dracula_web_sync(uint64_t host, uint32_t slot, const uint8_t *html, uint64_t length,
        float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    return place(host, slot, FALSE, html, length, x, y, w, h, cx, cy, cw, ch);
}

uint32_t dracula_web_app_sync(uint64_t host, uint32_t slot, const uint8_t *html, uint64_t length,
        float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    return place(host, slot, TRUE, html, length, x, y, w, h, cx, cy, cw, ch);
}

uint64_t dracula_web_app_take(uint64_t host, uint32_t slot, uint8_t *out, uint64_t cap) {
    DPane *p = pane_at(lookup(host), slot);
    if (!p || !p->trusted || p->status != 2 || g_queue_is_empty(&p->inbox)) return 0;
    GBytes *bytes = g_queue_peek_head(&p->inbox);
    gsize length;
    const void *text = g_bytes_get_data(bytes, &length);
    if (!cap) return length;
    if (!out || cap < length) return 0;
    memcpy(out, text, length);
    g_bytes_unref(g_queue_pop_head(&p->inbox));
    return length;
}

uint32_t dracula_web_app_send(uint64_t host, uint32_t slot, const uint8_t *text, uint64_t length) {
    DPane *p = pane_at(lookup(host), slot);
    if (!p || !p->trusted || p->status != 2 || !text || !length || length > MAX_MESSAGE ||
        !g_utf8_validate((const char *)text, length, NULL)) return 0;
    // Pass the payload by value. It is never part of a JavaScript expression.
    GVariantBuilder args;
    g_variant_builder_init(&args, G_VARIANT_TYPE_VARDICT);
    char *raw = g_strndup((const char *)text, length);
    g_variant_builder_add(&args, "{sv}", "message", g_variant_new_take_string(raw));
    GVariant *params = g_variant_ref_sink(g_variant_builder_end(&args));
    webkit_web_view_call_async_javascript_function(p->web, "window.__draculaReceive(message)", -1,
                                                  params, NULL, NULL, NULL, NULL, NULL);
    g_variant_unref(params);
    return 1;
}
#endif
