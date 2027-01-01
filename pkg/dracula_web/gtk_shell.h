// One GTK toplevel for a Blood headless Runner. Its opaque host token is
// only passed through the public WindowHost ABI. No XID or wl_surface is
// borrowed from Blood. All operations run on the GTK thread.
#ifndef DRACULA_GTK_SHELL_H
#define DRACULA_GTK_SHELL_H

extern uint64_t blood_ui_post_event(uint64_t host, uint64_t kind, uint64_t mods, int64_t a, int64_t b);
extern void blood_ui_set_logical_size(uint64_t host, uint32_t w, uint32_t h);
extern uint64_t blood_ui_read_pixels(uint64_t host, uint8_t *dst, uint64_t cap);

enum { DW_INPUT_LIMIT = 4096, DW_MAX_AXIS = 8192, DW_MAX_PIXELS = 16777216 };

typedef struct {
    uint32_t kind, mods;
    int a, b;
} DInput;

typedef struct {
    uint64_t host;
    GtkWindow *window;
    GtkWidget *overlay, *picture;
    GtkIMContext *ime;
    GtkEventController *keys, *focus, *motion, *click, *wheel;
    int w, h, scale, min_w, min_h;
    GQueue pending;
    guint tick;
    uint32_t button, key_mods;
    gboolean space_down;
    gboolean closed;
} DWindow;

// Match ui/window/core.blood and ui_host_abi.h in Blood 0.0.30.
enum {
    DW_TICK = 1, DW_RESIZE, DW_MOVE, DW_DOWN, DW_UP, DW_SCROLL, DW_KEY,
    DW_TEXT, DW_QUIT = 10, DW_BLUR = 12, DW_FOCUS, DW_MODS, DW_KEY_UP = 18
};
enum { DW_WHEEL_PRECISE = 1u << 22, DW_WHEEL_NOTCH = 1u << 23 };

static int dw_pt(double n) {
    // Blood pointer positions and deltas are signed sixteenths of a point.
    if (!isfinite(n)) return 0;
    n = CLAMP(n, -1048576.0, 1048576.0);
    return (int)(n * 16.0 + (n < 0 ? -0.5 : 0.5));
}

static uint32_t dw_mods(GdkModifierType state) {
    return ((state & GDK_CONTROL_MASK) ? 1u : 0u) | ((state & GDK_SHIFT_MASK) ? 2u : 0u) |
           ((state & GDK_ALT_MASK) ? 4u : 0u) | ((state & (GDK_META_MASK | GDK_SUPER_MASK)) ? 8u : 0u);
}

// Blood can temporarily refuse posts when its inbox fills. Keep newer
// events behind the refused one and retry only after a runner turn.
static void dw_drain(DWindow *d) {
    while (d->pending.length) {
        DInput *p = g_queue_peek_head(&d->pending);
        if (!blood_ui_post_event(d->host, p->kind, p->mods, p->a, p->b)) break;
        g_free(g_queue_pop_head(&d->pending));
    }
}

static gboolean dw_post(DWindow *d, uint32_t kind, uint32_t mods, int a, int b) {
    if (d->closed) return FALSE;
    if (!d->pending.length && blood_ui_post_event(d->host, kind, mods, a, b)) return TRUE;
    DInput *last = g_queue_peek_tail(&d->pending);
    if (last && last->kind == kind && (kind == DW_MOVE || kind == DW_TICK)) {
        *last = (DInput){kind, mods, a, b};
        return TRUE;
    }
    // A press already accepted by Blood must always have room for release
    // or cancellation, even after a burst of keys or pointer events.
    if (d->pending.length >= DW_INPUT_LIMIT && kind != DW_UP && kind != DW_BLUR) return FALSE;
    if (d->pending.length > DW_INPUT_LIMIT) return FALSE;
    DInput *p = g_new(DInput, 1);
    *p = (DInput){kind, mods, a, b};
    g_queue_push_tail(&d->pending, p);
    return TRUE;
}

static gboolean dw_close(GtkWindow *window, DWindow *d) {
    if (!d->closed) {
        // The host latches quit independently even if its inbox is full.
        blood_ui_post_event(d->host, DW_QUIT, 0, 0, 0);
        d->closed = TRUE;
        gtk_widget_set_visible(GTK_WIDGET(window), FALSE);
    }
    // The runner owns teardown, even when the request arrives in WebKit.
    return TRUE;
}

static void dw_motion(GtkEventControllerMotion *motion, double x, double y, DWindow *d) {
    GdkModifierType state = gtk_event_controller_get_current_event_state(GTK_EVENT_CONTROLLER(motion));
    dw_post(d, DW_MOVE, dw_mods(state), dw_pt(x), dw_pt(y));
}

static void dw_leave(GtkEventControllerMotion *motion, DWindow *d) {
    dw_motion(motion, -1, -1, d);
}

static uint32_t dw_button_mods(GtkGestureClick *click, guint button) {
    GdkModifierType state = gtk_event_controller_get_current_event_state(GTK_EVENT_CONTROLLER(click));
    uint32_t which = button == GDK_BUTTON_SECONDARY ? 1u : button == GDK_BUTTON_MIDDLE ? 2u : 0u;
    return dw_mods(state) | (which << 16);
}

static void dw_pressed(GtkGestureClick *click, int n, double x, double y, DWindow *d) {
    (void)n;
    guint button = gtk_gesture_single_get_current_button(GTK_GESTURE_SINGLE(click));
    if (d->closed || d->button || !button || button > 3) return;
    gtk_widget_grab_focus(d->picture);
    GdkRectangle rect = {dw_pt(x) / 16, dw_pt(y) / 16, 1, 18};
    gtk_im_context_set_cursor_location(d->ime, &rect);
    if (dw_post(d, DW_DOWN, dw_button_mods(click, button), dw_pt(x), dw_pt(y))) d->button = button;
}

static void dw_released(GtkGestureClick *click, int n, double x, double y, DWindow *d) {
    (void)n;
    if (!d->button || d->button != gtk_gesture_single_get_current_button(GTK_GESTURE_SINGLE(click))) return;
    dw_post(d, DW_UP, dw_button_mods(click, d->button), dw_pt(x), dw_pt(y));
    d->button = 0;
}

static void dw_cancelled(GtkGesture *gesture, GdkEventSequence *sequence, DWindow *d) {
    (void)gesture; (void)sequence;
    if (!d->button) return;
    d->button = 0;
    dw_post(d, DW_BLUR, 0, 0, 0);
    if (gtk_widget_has_focus(d->picture)) dw_post(d, DW_FOCUS, 0, 0, 0);
}

static gboolean dw_scroll(GtkEventControllerScroll *wheel, double dx, double dy, DWindow *d) {
    GdkModifierType state = gtk_event_controller_get_current_event_state(GTK_EVENT_CONTROLLER(wheel));
    // GTK reports viewport motion. Blood's Linux hosts use content motion
    // at 120 logical points per notch and point deltas for smooth scrolling.
    gboolean notch = gtk_event_controller_scroll_get_unit(wheel) == GDK_SCROLL_UNIT_WHEEL;
    double unit = notch ? -120.0 : -1.0;
    uint32_t mods = dw_mods(state) | (notch ? DW_WHEEL_NOTCH : DW_WHEEL_PRECISE);
    return dw_post(d, DW_SCROLL, mods, dw_pt(dx * unit), dw_pt(dy * unit));
}

static void dw_focus_in(GtkEventControllerFocus *focus, DWindow *d) {
    (void)focus;
    if (d->closed) return;
    gtk_im_context_focus_in(d->ime);
    dw_post(d, DW_FOCUS, 0, 0, 0);
}

static void dw_focus_out(GtkEventControllerFocus *focus, DWindow *d) {
    (void)focus;
    if (d->closed) return;
    d->button = 0;
    gtk_im_context_reset(d->ime);
    gtk_im_context_focus_out(d->ime);
    dw_post(d, DW_BLUR, 0, 0, 0);
}

static void dw_commit(GtkIMContext *ime, const char *text, DWindow *d) {
    (void)ime;
    if (d->closed || !text || !g_utf8_validate(text, -1, NULL)) return;
    // Reserve capacity for the entire commit before sending its first
    // scalar. Report overload rather than inserting a truncated word.
    if (d->pending.length + (gsize)g_utf8_strlen(text, -1) > DW_INPUT_LIMIT) {
        gtk_widget_error_bell(d->picture);
        return;
    }
    // GTK commits an ordinary Space as text. Blood uses its named key for
    // activation, but an IME can also consume Space to select a candidate.
    if (d->space_down && !strcmp(text, " ")) {
        dw_post(d, DW_KEY, d->key_mods, 32, 0);
        return;
    }
    for (const char *p = text; *p; p = g_utf8_next_char(p)) {
        gunichar ch = g_utf8_get_char(p);
        // Like Blood's Linux keyboard path, exclude its reserved key codes.
        if (ch < 32 || ch == 127 || (ch >= 0xf700 && ch <= 0xf8ff)) continue;
        if (!dw_post(d, DW_TEXT, d->key_mods, 0, (int)ch)) break;
    }
}

static int dw_named_key(guint key) {
    if (key >= GDK_KEY_F1 && key <= GDK_KEY_F12) return 0xf704 + (int)(key - GDK_KEY_F1);
    switch (key) {
        case GDK_KEY_Tab: case GDK_KEY_KP_Tab: case GDK_KEY_ISO_Left_Tab: return 9;
        case GDK_KEY_Return: case GDK_KEY_KP_Enter: return 13;
        case GDK_KEY_Escape: return 27;
        case GDK_KEY_space: case GDK_KEY_KP_Space: return 32;
        case GDK_KEY_BackSpace: return 127;
        case GDK_KEY_Up: case GDK_KEY_KP_Up: return 0xf700;
        case GDK_KEY_Down: case GDK_KEY_KP_Down: return 0xf701;
        case GDK_KEY_Left: case GDK_KEY_KP_Left: return 0xf702;
        case GDK_KEY_Right: case GDK_KEY_KP_Right: return 0xf703;
        case GDK_KEY_Delete: case GDK_KEY_KP_Delete: return 0xf728;
        case GDK_KEY_Home: case GDK_KEY_KP_Home: return 0xf729;
        case GDK_KEY_End: case GDK_KEY_KP_End: return 0xf72b;
        case GDK_KEY_Page_Up: case GDK_KEY_KP_Page_Up: return 0xf72c;
        case GDK_KEY_Page_Down: case GDK_KEY_KP_Page_Down: return 0xf72d;
        default: return 0;
    }
}

static gboolean dw_key_down(GtkEventControllerKey *keys, guint key, guint code,
                            GdkModifierType state, DWindow *d) {
    (void)code;
    if (d->closed) return FALSE;
    uint32_t mods = dw_mods(state);
    int named = dw_named_key(key);
    if (named == 9 && (mods & 1u)) return FALSE; // Ctrl+Tab leaves the Blood view.
    if (mods == 1u && gdk_keyval_to_lower(key) == GDK_KEY_q) return dw_close(d->window, d);
    GdkEvent *event = gtk_event_controller_get_current_event(GTK_EVENT_CONTROLLER(keys));
    if (event && !(mods & 9u)) {
        d->key_mods = mods;
        d->space_down = named == 32;
        gboolean handled = gtk_im_context_filter_keypress(d->ime, event);
        d->key_mods = 0;
        d->space_down = FALSE;
        if (handled) return TRUE;
    }
    if (named) return dw_post(d, DW_KEY, mods, named, 0);
    int ch = (int)gdk_keyval_to_unicode((mods & 9u) ? gdk_keyval_to_lower(key) : key);
    if (ch < 32) return FALSE;
    return (mods & 9u) ? dw_post(d, DW_KEY, mods, ch, 0) : dw_post(d, DW_TEXT, mods, 0, ch);
}

static void dw_key_up(GtkEventControllerKey *keys, guint key, guint code,
                      GdkModifierType state, DWindow *d) {
    (void)code;
    if (d->closed) return;
    GdkEvent *event = gtk_event_controller_get_current_event(GTK_EVENT_CONTROLLER(keys));
    if (event) gtk_im_context_filter_keypress(d->ime, event);
    int ch = dw_named_key(key);
    if (!ch) ch = (int)gdk_keyval_to_unicode(gdk_keyval_to_lower(key));
    if (ch) dw_post(d, DW_KEY_UP, dw_mods(state), ch, 0);
}

static gboolean dw_tick(GtkWidget *widget, GdkFrameClock *clock, gpointer data) {
    (void)widget; (void)clock;
    DWindow *d = data;
    d->tick = 0;
    dw_post(d, DW_TICK, 0, 0, 0);
    return G_SOURCE_REMOVE;
}

// Match the exact logical extent of the current frame. In particular, a
// large monitor can exceed the texture budget. Stretching that frame to the
// full allocation would move buttons away from their hit regions and slots.
static gboolean dw_position(GtkOverlay *overlay, GtkWidget *child, GtkAllocation *rect, DWindow *d) {
    (void)overlay;
    if (child != d->picture) return FALSE;
    GdkPaintable *frame = gtk_picture_get_paintable(GTK_PICTURE(child));
    int w = frame ? gdk_paintable_get_intrinsic_width(frame) / d->scale : d->w;
    int h = frame ? gdk_paintable_get_intrinsic_height(frame) / d->scale : d->h;
    *rect = (GtkAllocation){0, 0, w, h};
    return TRUE;
}

static void dw_request_size(DWindow *d, int w, int h) {
    if (w < 10 || h < 10 || d->pending.length) return;
    int axis = DW_MAX_AXIS / d->scale;
    int area = DW_MAX_PIXELS / (d->scale * d->scale);
    w = CLAMP(w, d->min_w, axis);
    h = CLAMP(h, d->min_h, axis);
    if (w * h > area) {
        // Keep the shorter side if it fits. A square viewport uses the
        // same allowance on each axis. Respect Blood's minimum dimensions.
        w = CLAMP(MAX(area / h, MIN(w, 4096 / d->scale)), d->min_w, area / d->min_h);
        h = MIN(h, area / w);
    }
    if (d->w == w && d->h == h) return;
    // Reallocate only once the matching resize event has been accepted.
    // On backpressure the next turn retries with the latest allocation.
    if (!blood_ui_post_event(d->host, DW_RESIZE, 0, w * 16, h * 16)) return;
    blood_ui_set_logical_size(d->host, w, h);
    d->w = w;
    d->h = h;
}

static gboolean dw_set_minimum(DWindow *d, int w, int h) {
    if (w == d->min_w && h == d->min_h) return TRUE;
    if (w < 10 || h < 10 || w > DW_MAX_AXIS / d->scale || h > DW_MAX_AXIS / d->scale ||
        w * h > DW_MAX_PIXELS / (d->scale * d->scale)) return FALSE;
    d->min_w = w;
    d->min_h = h;
    gtk_widget_set_size_request(d->overlay, w, h);
    return TRUE;
}

static DWindow *d_window_new(uint64_t host, const char *title, int w, int h, int min_w, int min_h) {
    if (!host || !title || w < 10 || h < 10 || min_w < 0 || min_h < 0 || !g_utf8_validate(title, -1, NULL))
        return NULL;
    uint64_t size = blood_ui_read_pixels(host, NULL, 0);
    if (!size) return NULL; // A visible Blood shell is never a valid backing target.
    DWindow *d = g_new0(DWindow, 1);
    d->host = host;
    d->w = w;
    d->h = h;
    d->scale = (size >> 32) >= (uint64_t)w * 2 ? 2 : 1;
    d->window = GTK_WINDOW(gtk_window_new());
    gtk_window_set_title(d->window, title);
    gtk_window_set_default_size(d->window, w, h);
    d->overlay = gtk_overlay_new();
    gtk_window_set_child(d->window, d->overlay);
    if (!dw_set_minimum(d, min_w, min_h)) {
        gtk_window_destroy(d->window);
        g_free(d);
        return NULL;
    }
    // The texture reports physical dimensions. Keep its natural size out of
    // GTK's measurement so a 2x readback never doubles the window's size.
    gtk_overlay_set_child(GTK_OVERLAY(d->overlay), gtk_drawing_area_new());
    d->picture = gtk_picture_new();
    gtk_picture_set_content_fit(GTK_PICTURE(d->picture), GTK_CONTENT_FIT_FILL);
    gtk_picture_set_can_shrink(GTK_PICTURE(d->picture), TRUE);
    gtk_widget_set_focusable(d->picture, TRUE);
    gtk_overlay_add_overlay(GTK_OVERLAY(d->overlay), d->picture);
    gtk_overlay_set_clip_overlay(GTK_OVERLAY(d->overlay), d->picture, TRUE);
    g_signal_connect(d->overlay, "get-child-position", G_CALLBACK(dw_position), d);

    d->ime = gtk_im_multicontext_new();
    // Blood exposes no setter for its shell's marked-text buffer. Let GTK's
    // input method show composition and forward only committed Unicode.
    gtk_im_context_set_use_preedit(d->ime, FALSE);
    gtk_im_context_set_client_widget(d->ime, d->picture);
    g_signal_connect(d->ime, "commit", G_CALLBACK(dw_commit), d);
    d->keys = gtk_event_controller_key_new();
    g_signal_connect(d->keys, "key-pressed", G_CALLBACK(dw_key_down), d);
    g_signal_connect(d->keys, "key-released", G_CALLBACK(dw_key_up), d);
    gtk_widget_add_controller(d->picture, d->keys);
    d->focus = gtk_event_controller_focus_new();
    g_signal_connect(d->focus, "enter", G_CALLBACK(dw_focus_in), d);
    g_signal_connect(d->focus, "leave", G_CALLBACK(dw_focus_out), d);
    gtk_widget_add_controller(d->picture, d->focus);
    d->motion = gtk_event_controller_motion_new();
    g_signal_connect(d->motion, "motion", G_CALLBACK(dw_motion), d);
    g_signal_connect(d->motion, "leave", G_CALLBACK(dw_leave), d);
    gtk_widget_add_controller(d->picture, d->motion);
    d->click = GTK_EVENT_CONTROLLER(gtk_gesture_click_new());
    gtk_gesture_single_set_button(GTK_GESTURE_SINGLE(d->click), 0);
    g_signal_connect(d->click, "pressed", G_CALLBACK(dw_pressed), d);
    g_signal_connect(d->click, "released", G_CALLBACK(dw_released), d);
    g_signal_connect(d->click, "cancel", G_CALLBACK(dw_cancelled), d);
    gtk_widget_add_controller(d->picture, d->click);
    d->wheel = gtk_event_controller_scroll_new(GTK_EVENT_CONTROLLER_SCROLL_BOTH_AXES);
    g_signal_connect(d->wheel, "scroll", G_CALLBACK(dw_scroll), d);
    gtk_widget_add_controller(d->picture, d->wheel);
    g_signal_connect(d->window, "close-request", G_CALLBACK(dw_close), d);
    return d;
}

static void d_window_free(DWindow *d) {
    if (!d) return;
    d->closed = TRUE;
    if (d->tick) gtk_widget_remove_tick_callback(d->picture, d->tick);
    g_signal_handlers_disconnect_by_data(d->window, d);
    g_signal_handlers_disconnect_by_data(d->overlay, d);
    g_signal_handlers_disconnect_by_data(d->keys, d);
    g_signal_handlers_disconnect_by_data(d->focus, d);
    g_signal_handlers_disconnect_by_data(d->motion, d);
    g_signal_handlers_disconnect_by_data(d->click, d);
    g_signal_handlers_disconnect_by_data(d->wheel, d);
    g_signal_handlers_disconnect_by_data(d->ime, d);
    gtk_im_context_set_client_widget(d->ime, NULL);
    g_object_unref(d->ime);
    gtk_window_destroy(d->window);
    g_queue_clear_full(&d->pending, g_free);
    g_free(d);
}

static int d_window_present(DWindow *d, int changed, gboolean visible) {
    if (!d || d->closed) return 0;
    dw_drain(d);
    if (!visible) {
        gtk_widget_set_visible(GTK_WIDGET(d->window), FALSE);
        return 1;
    }
    if (changed || !gtk_picture_get_paintable(GTK_PICTURE(d->picture))) {
        uint64_t size = blood_ui_read_pixels(d->host, NULL, 0);
        uint32_t width = size >> 32, height = (uint32_t)size;
        if (!width || !height) return 0;
        if (width > DW_MAX_AXIS || height > DW_MAX_AXIS || (uint64_t)width * height > DW_MAX_PIXELS) {
            // The initial Blood window can itself exceed the readback cap.
            dw_request_size(d, d->w, d->h);
            return 1;
        }
        gsize stride = (gsize)width * 4, len = stride * height;
        uint8_t *pixels = g_try_malloc(len);
        if (!pixels || blood_ui_read_pixels(d->host, pixels, len) != len) {
            g_free(pixels);
            return 0;
        }
        // GTK may keep old textures alive across the next frame or a resize.
        GBytes *bytes = g_bytes_new_take(pixels, len);
        GdkTexture *texture = gdk_memory_texture_new(width, height,
            GDK_MEMORY_B8G8R8A8_PREMULTIPLIED, bytes, stride);
        gtk_picture_set_paintable(GTK_PICTURE(d->picture), GDK_PAINTABLE(texture));
        g_object_unref(texture);
        g_bytes_unref(bytes);
        // Headless Blood has no display link. Ask for a single tick after a
        // new frame so animations continue without polling pixels at idle.
        if (!d->tick) d->tick = gtk_widget_add_tick_callback(d->picture, dw_tick, d, NULL);
    }
    // Never map an initially hidden toplevel or repeatedly raise it at idle.
    if (!gtk_widget_get_visible(GTK_WIDGET(d->window))) gtk_window_present(d->window);
    dw_request_size(d, gtk_widget_get_width(d->overlay), gtk_widget_get_height(d->overlay));
    return 1;
}
#endif
