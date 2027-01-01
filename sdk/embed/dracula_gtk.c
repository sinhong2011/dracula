// GTK 4.12+. The application's GtkBox owns the child widget. The child
// schedules its own frames on the host's clock only while Blood is active.
#include <gtk/gtk.h>
#include <string.h>
#include "dracula_internal.h"

typedef struct {
    GtkWidget parent;
    DraculaView *view;
    GtkIMContext *ime;
    GdkTexture *image;
    uint64_t frame;
    guint tick;
    float x, y;
    gboolean pressed, composing;
} DraculaGtkView;

typedef GtkWidgetClass DraculaGtkViewClass;
G_DEFINE_FINAL_TYPE(DraculaGtkView, dracula_gtk_view, GTK_TYPE_WIDGET)

static void retire(DraculaGtkView *self) {
    if (!self->view) return;
    DraculaView *view = self->view;
    self->view = NULL;
    if (self->tick) {
        gtk_widget_remove_tick_callback(GTK_WIDGET(self), self->tick);
        self->tick = 0;
    }
    gtk_im_context_set_client_widget(self->ime, NULL);
    g_clear_object(&self->image);
    dracula_unmounted(view);
}

static void parent_changed(DraculaGtkView *self, GParamSpec *spec, gpointer data) {
    (void)spec; (void)data;
    // The application may still hold another GObject reference after removal.
    if (!gtk_widget_get_parent(GTK_WIDGET(self))) retire(self);
}

static void dispose(GObject *object) {
    DraculaGtkView *self = (DraculaGtkView *)object;
    retire(self);
    g_clear_object(&self->ime);
    G_OBJECT_CLASS(dracula_gtk_view_parent_class)->dispose(object);
}

static gboolean advance(GtkWidget *widget, GdkFrameClock *clock, gpointer data) {
    (void)clock; (void)data;
    DraculaGtkView *self = (DraculaGtkView *)widget;
    self->tick = 0;
    if (self->view) gtk_widget_queue_draw(widget);
    return G_SOURCE_REMOVE;
}

static void snapshot(GtkWidget *widget, GtkSnapshot *snapshot) {
    DraculaGtkView *self = (DraculaGtkView *)widget;
    if (!self->view) return;
    int w = gtk_widget_get_width(widget), h = gtk_widget_get_height(widget);
    GtkNative *native = gtk_widget_get_native(widget);
    GdkSurface *surface = native ? gtk_native_get_surface(native) : NULL;
    float scale = surface ? gdk_surface_get_scale(surface) : gtk_widget_get_scale_factor(widget);
    DraculaFrame frame = dracula_render(self->view, w, h, scale);
    if (!frame.pixels) return;
    if (!self->image || self->frame != dracula_frames(self->view)) {
        // GTK may retain this texture after the next draw, resize or detach.
        // Make an immutable copy only when the renderer advances.
        gsize stride = 4 * (gsize)frame.width;
        GBytes *bytes = g_bytes_new(frame.pixels, stride * frame.height);
        g_clear_object(&self->image);
        self->image = gdk_memory_texture_new(frame.width, frame.height,
            GDK_MEMORY_B8G8R8A8_PREMULTIPLIED, bytes, stride);
        g_bytes_unref(bytes);
        self->frame = dracula_frames(self->view);
    }
    gtk_snapshot_append_texture(snapshot, self->image, &GRAPHENE_RECT_INIT(0, 0, w, h));
    if (!self->tick && dracula_active(self->view))
        self->tick = gtk_widget_add_tick_callback(widget, advance, NULL, NULL);
}

static void dracula_gtk_view_class_init(DraculaGtkViewClass *klass) {
    G_OBJECT_CLASS(klass)->dispose = dispose;
    GTK_WIDGET_CLASS(klass)->snapshot = snapshot;
    gtk_widget_class_set_css_name(GTK_WIDGET_CLASS(klass), "dracula-view");
}

static void motion(GtkEventControllerMotion *controller, double x, double y, DraculaGtkView *self) {
    (void)controller;
    self->x = x;
    self->y = y;
    dracula_input(self->view, D_MOVE, x, y, 0, 0, 0, 0, NULL);
}

static void leave(GtkEventControllerMotion *controller, DraculaGtkView *self) {
    motion(controller, -1, -1, self);
}

static void pressed(GtkGestureClick *gesture, int count, double x, double y, DraculaGtkView *self) {
    (void)gesture; (void)count;
    if (!self->view) return;
    gtk_widget_grab_focus(GTK_WIDGET(self));
    if (!self->view) return;
    self->x = x;
    self->y = y;
    GdkRectangle rect = {(int)x, (int)y, 1, 18};
    gtk_im_context_set_cursor_location(self->ime, &rect);
    self->pressed = dracula_input(self->view, D_DOWN, x, y, 0, 0, 0, 0, NULL);
}

static void released(GtkGestureClick *gesture, int count, double x, double y, DraculaGtkView *self) {
    (void)gesture; (void)count;
    if (!self->pressed) return;
    self->pressed = FALSE;
    dracula_input(self->view, D_UP, x, y, 0, 0, 0, 0, NULL);
}

static void cancelled(GtkGesture *gesture, GdkEventSequence *sequence, DraculaGtkView *self) {
    (void)gesture; (void)sequence;
    if (!self->pressed) return;
    self->pressed = FALSE;
    dracula_input(self->view, D_CANCEL, 0, 0, 0, 0, 0, 0, NULL);
}

static gboolean scroll(GtkEventControllerScroll *controller, double dx, double dy, DraculaGtkView *self) {
    gboolean wheel = gtk_event_controller_scroll_get_unit(controller) == GDK_SCROLL_UNIT_WHEEL;
    // Blood's Linux hosts use 120 logical points per notch. Surface deltas
    // already arrive in logical points, including fractional movement.
    double units = wheel ? 120.0 : 1.0;
    return dracula_input(self->view, D_WHEEL, self->x, self->y, dx * units, dy * units,
                         wheel ? D_WHEEL_NOTCH : D_WHEEL_PRECISE, 0, NULL);
}

static void focus_in(GtkEventControllerFocus *controller, DraculaGtkView *self) {
    (void)controller;
    if (self->view) gtk_im_context_focus_in(self->ime);
}

static void focus_out(GtkEventControllerFocus *controller, DraculaGtkView *self) {
    (void)controller;
    if (!self->view) return;
    self->pressed = FALSE;
    self->composing = FALSE;
    gtk_im_context_reset(self->ime);
    gtk_im_context_focus_out(self->ime);
    dracula_input(self->view, D_CANCEL, 0, 0, 0, 0, 0, 0, NULL);
}

static void preedit(GtkIMContext *ime, DraculaGtkView *self) {
    char *text = NULL;
    int cursor = 0;
    gtk_im_context_get_preedit_string(ime, &text, NULL, &cursor);
    self->composing = text && *text;
    // GTK counts characters. The embedded scene expects UTF-8 byte offsets.
    if (text && strlen(text) < DRACULA_BUFFER && g_utf8_validate(text, -1, NULL)) {
        glong index = CLAMP(cursor, 0, g_utf8_strlen(text, -1));
        float pos = (float)(g_utf8_offset_to_pointer(text, index) - text);
        dracula_input(self->view, D_PREEDIT, pos, pos, 0, 0, 0, 0, text);
    }
    g_free(text);
}

static void commit(GtkIMContext *ime, const char *text, DraculaGtkView *self) {
    (void)ime;
    self->composing = FALSE;
    dracula_input(self->view, D_TEXT, 0, 0, 0, 0, 0, 0, text);
}

static uint32_t named_key(guint key) {
    switch (key) {
        case GDK_KEY_Tab: case GDK_KEY_KP_Tab: case GDK_KEY_ISO_Left_Tab: return D_TAB;
        case GDK_KEY_Return: case GDK_KEY_KP_Enter: return D_ENTER;
        case GDK_KEY_Escape: return D_ESCAPE;
        case GDK_KEY_BackSpace: return D_BACKSPACE;
        case GDK_KEY_space: case GDK_KEY_KP_Space: return D_SPACE;
        case GDK_KEY_Delete: case GDK_KEY_KP_Delete: return D_DELETE;
        case GDK_KEY_Home: case GDK_KEY_KP_Home: return D_HOME;
        case GDK_KEY_End: case GDK_KEY_KP_End: return D_END;
        case GDK_KEY_Page_Up: case GDK_KEY_KP_Page_Up: return D_PAGEUP;
        case GDK_KEY_Page_Down: case GDK_KEY_KP_Page_Down: return D_PAGEDOWN;
        case GDK_KEY_Left: case GDK_KEY_KP_Left: return D_LEFT;
        case GDK_KEY_Right: case GDK_KEY_KP_Right: return D_RIGHT;
        case GDK_KEY_Up: case GDK_KEY_KP_Up: return D_UP_KEY;
        case GDK_KEY_Down: case GDK_KEY_KP_Down: return D_DOWN_KEY;
        default: return 0;
    }
}

static gboolean key_pressed(GtkEventControllerKey *controller, guint keyval, guint code,
                            GdkModifierType state, DraculaGtkView *self) {
    (void)code;
    if (!self->view) return FALSE;
    uint32_t mods = ((state & GDK_CONTROL_MASK) ? D_CTRL : 0) |
                    ((state & GDK_ALT_MASK) ? D_OPT : 0) |
                    ((state & GDK_SHIFT_MASK) ? D_SHIFT : 0) |
                    ((state & GDK_META_MASK) ? D_CMD : 0);
    uint32_t key = named_key(keyval);
    if (key == D_TAB && (mods & D_CTRL)) return FALSE; // Tab out to the GTK host.
    GdkEvent *event = gtk_event_controller_get_current_event(GTK_EVENT_CONTROLLER(controller));
    // Space activates a focused button. Allow the IME to use it first when
    // a composition is in progress, to select the next candidate.
    if (event && (!key || self->composing) && gtk_im_context_filter_keypress(self->ime, event))
        return TRUE;
    if (!key) {
        if (!(mods & (D_CTRL | D_OPT | D_CMD))) return FALSE;
        key = gdk_keyval_to_unicode(gdk_keyval_to_lower(keyval));
        if (key < 32) return FALSE;
    }
    return dracula_input(self->view, D_KEY, 0, 0, 0, 0, key, mods, NULL);
}

static void key_released(GtkEventControllerKey *controller, guint keyval, guint code,
                         GdkModifierType state, DraculaGtkView *self) {
    (void)keyval; (void)code; (void)state;
    GdkEvent *event = gtk_event_controller_get_current_event(GTK_EVENT_CONTROLLER(controller));
    if (self->view && event) gtk_im_context_filter_keypress(self->ime, event);
}

static void dracula_gtk_view_init(DraculaGtkView *self) {
    GtkWidget *widget = GTK_WIDGET(self);
    gtk_widget_set_focusable(widget, TRUE);
    gtk_widget_set_hexpand(widget, TRUE);
    gtk_widget_set_vexpand(widget, TRUE);
    g_signal_connect(widget, "notify::parent", G_CALLBACK(parent_changed), NULL);
    self->ime = gtk_im_multicontext_new();
    gtk_im_context_set_client_widget(self->ime, widget);
    g_signal_connect_object(self->ime, "preedit-changed", G_CALLBACK(preedit), self, 0);
    g_signal_connect_object(self->ime, "commit", G_CALLBACK(commit), self, 0);

    GtkEventController *keys = gtk_event_controller_key_new();
    g_signal_connect_object(keys, "key-pressed", G_CALLBACK(key_pressed), self, 0);
    g_signal_connect_object(keys, "key-released", G_CALLBACK(key_released), self, 0);
    gtk_widget_add_controller(widget, keys);

    GtkEventController *focus = gtk_event_controller_focus_new();
    g_signal_connect_object(focus, "enter", G_CALLBACK(focus_in), self, 0);
    g_signal_connect_object(focus, "leave", G_CALLBACK(focus_out), self, 0);
    gtk_widget_add_controller(widget, focus);

    GtkGesture *click = gtk_gesture_click_new();
    gtk_gesture_single_set_button(GTK_GESTURE_SINGLE(click), GDK_BUTTON_PRIMARY);
    g_signal_connect_object(click, "pressed", G_CALLBACK(pressed), self, 0);
    g_signal_connect_object(click, "released", G_CALLBACK(released), self, 0);
    g_signal_connect_object(click, "cancel", G_CALLBACK(cancelled), self, 0);
    gtk_widget_add_controller(widget, GTK_EVENT_CONTROLLER(click));

    GtkEventController *pointer = gtk_event_controller_motion_new();
    g_signal_connect_object(pointer, "motion", G_CALLBACK(motion), self, 0);
    g_signal_connect_object(pointer, "leave", G_CALLBACK(leave), self, 0);
    gtk_widget_add_controller(widget, pointer);

    GtkEventController *wheel = gtk_event_controller_scroll_new(GTK_EVENT_CONTROLLER_SCROLL_BOTH_AXES);
    g_signal_connect_object(wheel, "scroll", G_CALLBACK(scroll), self, 0);
    gtk_widget_add_controller(widget, wheel);
}

int dracula_platform_attach(DraculaView *view, void *parent) {
    if (!GTK_IS_BOX(parent)) return 0;
    DraculaGtkView *self = g_object_new(dracula_gtk_view_get_type(), NULL);
    self->view = view;
    dracula_mounted(view, self);
    gtk_box_append(GTK_BOX(parent), GTK_WIDGET(self));
    return 1;
}

void dracula_platform_detach(DraculaView *view) {
    DraculaGtkView *self = dracula_native(view);
    if (!self) return;
    GtkWidget *parent = gtk_widget_get_parent(GTK_WIDGET(self));
    retire(self);
    if (GTK_IS_BOX(parent)) gtk_box_remove(GTK_BOX(parent), GTK_WIDGET(self));
}

void dracula_platform_invalidate(DraculaView *view) {
    GtkWidget *widget = dracula_native(view);
    if (widget) gtk_widget_queue_draw(widget);
}
