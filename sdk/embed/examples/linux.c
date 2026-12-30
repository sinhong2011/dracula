// GTK 4.12+. Run with a trusted absolute path to libdracula_view.so.
// For a headless test use xvfb-run -a ./counter "$PWD/libdracula_view.so" --test
#include <gtk/gtk.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "dracula.h"

typedef struct {
    GMainLoop *loop;
    GtkWindow *window;
    GtkWidget *root, *total, *swap, *reset, *toggle, *boxes[2];
    DraculaModule *module;
    DraculaView *views[2];
    gboolean left_dark;
} Host;

static const char get[] = "{\"op\":\"get\"}";
static const char dark[] = "{\"op\":\"theme\",\"dark\":true}";
static const char light[] = "{\"op\":\"theme\",\"dark\":false}";

// The demo's replies contain only fixed keys, numbers and a boolean.
static long number(const char *json, const char *field) {
    const char *s = strstr(json, field);
    return s ? strtol(s + strlen(field), NULL, 10) : -1;
}

static long request(DraculaView *view, const char *command) {
    char out[DRACULA_BUFFER];
    if (dracula_call(view, command, out, sizeof out) <= 0) return -1;
    return number(out, "\"count\":");
}

static void refresh(Host *host) {
    long left = request(host->views[0], get);
    long right = host->views[1] ? request(host->views[1], get) : 0;
    char text[96];
    if (left < 0 || right < 0) {
        gtk_label_set_text(GTK_LABEL(host->total), "Counter unavailable");
        return;
    }
    snprintf(text, sizeof text, "<span size='large' weight='bold'>Total  %ld</span>", left + right);
    gtk_label_set_markup(GTK_LABEL(host->total), text);
}

static gboolean poll_events(gpointer data) {
    Host *host = data;
    gboolean changed = FALSE;
    char event[DRACULA_BUFFER];
    for (int i = 0; i < 2; i++) {
        while (dracula_take(host->views[i], event, sizeof event) > 0) changed = TRUE;
    }
    if (changed) refresh(host);
    return G_SOURCE_CONTINUE;
}

static void swap(GtkButton *button, Host *host) {
    (void)button;
    host->left_dark = !host->left_dark;
    request(host->views[0], host->left_dark ? dark : light);
    if (host->views[1]) request(host->views[1], host->left_dark ? light : dark);
}

static void reset(GtkButton *button, Host *host) {
    (void)button;
    for (int i = 0; i < 2; i++) {
        if (host->views[i]) request(host->views[i], "{\"op\":\"set\",\"count\":0}");
    }
    refresh(host);
}

static void toggle(GtkButton *button, Host *host) {
    if (host->views[1]) {
        dracula_detach(host->views[1]);
        host->views[1] = NULL;
    } else {
        host->views[1] = dracula_attach(host->module, host->boxes[1],
            "{\"count\":8,\"dark\":true,\"locale\":\"zh-Hant\"}");
        if (host->left_dark && host->views[1]) request(host->views[1], light);
    }
    gtk_widget_set_visible(host->boxes[1], host->views[1] != NULL);
    gtk_button_set_label(button, host->views[1] ? "Remove right" : "Add right");
    refresh(host);
}

static gboolean close_request(GtkWindow *window, Host *host) {
    (void)window;
    g_main_loop_quit(host->loop);
    return TRUE;
}

static gboolean build(Host *host) {
    host->window = GTK_WINDOW(gtk_window_new());
    gtk_window_set_title(host->window, "Dracula in GTK");
    gtk_window_set_default_size(host->window, 736, 302);
    g_signal_connect(host->window, "close-request", G_CALLBACK(close_request), host);
    GtkWidget *panel = gtk_box_new(GTK_ORIENTATION_VERTICAL, 0);
    gtk_widget_add_css_class(panel, "background");
    gtk_window_set_child(host->window, panel);
    host->root = gtk_box_new(GTK_ORIENTATION_VERTICAL, 14);
    gtk_widget_set_margin_top(host->root, 14);
    gtk_widget_set_margin_bottom(host->root, 18);
    gtk_widget_set_margin_start(host->root, 18);
    gtk_widget_set_margin_end(host->root, 18);
    gtk_box_append(GTK_BOX(panel), host->root);
    GtkWidget *toolbar = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 8);
    gtk_box_append(GTK_BOX(host->root), toolbar);
    host->total = gtk_label_new(NULL);
    gtk_widget_set_hexpand(host->total, TRUE);
    gtk_label_set_xalign(GTK_LABEL(host->total), 0);
    host->swap = gtk_button_new_with_label("Swap themes");
    host->reset = gtk_button_new_with_label("Reset counters");
    host->toggle = gtk_button_new_with_label("Remove right");
    gtk_box_append(GTK_BOX(toolbar), host->total);
    gtk_box_append(GTK_BOX(toolbar), host->swap);
    gtk_box_append(GTK_BOX(toolbar), host->reset);
    gtk_box_append(GTK_BOX(toolbar), host->toggle);
    g_signal_connect(host->swap, "clicked", G_CALLBACK(swap), host);
    g_signal_connect(host->reset, "clicked", G_CALLBACK(reset), host);
    g_signal_connect(host->toggle, "clicked", G_CALLBACK(toggle), host);

    GtkWidget *row = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 12);
    gtk_box_set_homogeneous(GTK_BOX(row), TRUE);
    gtk_box_append(GTK_BOX(host->root), row);
    for (int i = 0; i < 2; i++) {
        host->boxes[i] = gtk_box_new(GTK_ORIENTATION_VERTICAL, 0);
        gtk_widget_set_size_request(host->boxes[i], 260, 172);
        gtk_box_append(GTK_BOX(row), host->boxes[i]);
    }
    host->views[0] = dracula_attach(host->module, host->boxes[0],
        "{\"count\":2,\"dark\":false,\"locale\":\"en\"}");
    host->views[1] = dracula_attach(host->module, host->boxes[1],
        "{\"count\":8,\"dark\":true,\"locale\":\"zh-Hant\"}");
    if (!host->views[0] || !host->views[1]) return FALSE;
    refresh(host);
    return TRUE;
}

// Exercise controllers attached to the actual GTK child. No global input.
static GObject *controller(DraculaView *view, GType type) {
    GListModel *list = gtk_widget_observe_controllers(dracula_native(view));
    GObject *found = NULL;
    for (guint i = 0; i < g_list_model_get_n_items(list); i++) {
        GObject *object = g_list_model_get_item(list, i);
        if (G_TYPE_CHECK_INSTANCE_TYPE(object, type)) { found = object; break; }
        g_object_unref(object);
    }
    g_object_unref(list);
    return found;
}

static gboolean click(DraculaView *view, gboolean cancel) {
    GtkWidget *widget = dracula_native(view);
    char out[DRACULA_BUFFER];
    if (dracula_call(view, get, out, sizeof out) <= 0) return FALSE;
    double x = number(out, "\"x\":"), y = number(out, "\"y\":");
    if (x <= 0 || y <= 0 || x >= gtk_widget_get_width(widget) || y >= gtk_widget_get_height(widget))
        return FALSE;
    GObject *gesture = controller(view, GTK_TYPE_GESTURE_CLICK);
    if (!gesture) return FALSE;
    g_signal_emit_by_name(gesture, "pressed", 1, x, y);
    if (cancel) g_signal_emit_by_name(gesture, "cancel", NULL);
    g_signal_emit_by_name(gesture, "released", 1, x, y);
    g_object_unref(gesture);
    return gtk_widget_is_focus(widget);
}

static gboolean key(DraculaView *view, guint keyval) {
    GObject *keys = controller(view, GTK_TYPE_EVENT_CONTROLLER_KEY);
    if (!keys) return FALSE;
    gboolean handled = FALSE;
    g_signal_emit_by_name(keys, "key-pressed", keyval, 0u, 0u, &handled);
    g_object_unref(keys);
    return handled;
}

// GTK composes the retained scene, including the embedded texture. Require
// visible contrast, so empty draw nodes and uniform fallback pixels fail.
static gboolean snapshot(GtkWidget *widget, const char *path) {
    int w = gtk_widget_get_width(widget), h = gtk_widget_get_height(widget);
    if (w < 260 || h < 150) return FALSE;
    GdkPaintable *paintable = gtk_widget_paintable_new(widget);
    GtkSnapshot *snap = gtk_snapshot_new();
    gdk_paintable_snapshot(paintable, snap, w, h);
    GskRenderNode *node = gtk_snapshot_free_to_node(snap);
    g_object_unref(paintable);
    if (!node) return FALSE;
    cairo_surface_t *image = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, w, h);
    cairo_t *context = cairo_create(image);
    gsk_render_node_draw(node, context);
    gsk_render_node_unref(node);
    cairo_destroy(context);
    cairo_surface_flush(image);
    unsigned char *pixels = cairo_image_surface_get_data(image);
    int stride = cairo_image_surface_get_stride(image);
    int low = 765, high = 0;
    for (int y = 0; pixels && y < h; y += 3) {
        for (int x = 0; x < w; x += 3) {
            const unsigned char *p = pixels + stride * y + 4 * x;
            int brightness = p[0] + p[1] + p[2];
            low = MIN(low, brightness);
            high = MAX(high, brightness);
        }
    }
    gboolean ok = high - low > 128;
    if (ok && path) ok = cairo_surface_write_to_png(image, path) == CAIRO_STATUS_SUCCESS;
    cairo_surface_destroy(image);
    return ok;
}

static gboolean wait_frame(DraculaView *view, uint64_t before, int previous_width) {
    gint64 deadline = g_get_monotonic_time() + 5 * G_TIME_SPAN_SECOND;
    while (g_get_monotonic_time() < deadline && dracula_native(view)) {
        if (dracula_frames(view) > before && gtk_widget_get_width(dracula_native(view)) != previous_width)
            return TRUE;
        if (!g_main_context_iteration(NULL, FALSE)) g_usleep(1000);
    }
    return FALSE;
}

#define CHECK(expr) do { if (!(expr)) { \
    fprintf(stderr, "GTK check failed at %d: %s\n", __LINE__, #expr); return 1; \
} } while (0)

static int test(Host *host, const char *path) {
    DraculaView *left = host->views[0], *right = host->views[1];
    char out[DRACULA_BUFFER];
    CHECK(!dracula_close(host->module));
    CHECK(!dracula_attach(host->module, host->total, "{}"));
    CHECK(wait_frame(left, 0, 0) && wait_frame(right, 0, 0));
    CHECK(snapshot(dracula_native(left), NULL) && snapshot(dracula_native(right), NULL));
    if (path) CHECK(snapshot(gtk_window_get_child(host->window), path));
    CHECK(request(left, get) == 2 && request(right, get) == 8);
    CHECK(click(left, TRUE) && request(left, get) == 2 && !dracula_take(left, out, sizeof out));
    CHECK(click(left, FALSE));
    CHECK(dracula_take(left, out, sizeof out) > 0 && strstr(out, "\"event\":\"changed\""));
    CHECK(number(out, "\"count\":") == 3);
    CHECK(!dracula_take(left, out, sizeof out) && !dracula_take(right, out, sizeof out));
    refresh(host);
    CHECK(!strcmp(gtk_label_get_text(GTK_LABEL(host->total)), "Total  11"));
    CHECK(request(right, "{\"op\":\"set\",\"count\":17}") == 17);
    CHECK(request(left, get) == 3 && !dracula_take(right, out, sizeof out));
    g_signal_emit_by_name(host->swap, "clicked");
    CHECK(dracula_call(left, get, out, sizeof out) > 0 && strstr(out, "\"dark\":true"));
    CHECK(dracula_call(right, get, out, sizeof out) > 0 && strstr(out, "\"dark\":false"));
    int width = gtk_widget_get_width(dracula_native(right));
    uint64_t before = dracula_frames(right);
    // Shrink to stay within the work area even on a 1280px display at 2x.
    gtk_window_set_default_size(host->window, 600, 270);
    CHECK(wait_frame(right, before, width) && snapshot(dracula_native(right), NULL));
    before = dracula_frames(right);
    CHECK(click(right, FALSE));
    CHECK(dracula_take(right, out, sizeof out) > 0 && number(out, "\"count\":") == 18);
    CHECK(wait_frame(right, before, 0));
    CHECK(key(right, GDK_KEY_space));
    poll_events(host);
    CHECK(request(right, get) == 19);
    CHECK(!strcmp(gtk_label_get_text(GTK_LABEL(host->total)), "Total  22"));
    g_signal_emit_by_name(host->reset, "clicked");
    CHECK(request(left, get) == 0 && request(right, get) == 0);
    g_signal_emit_by_name(host->toggle, "clicked");
    CHECK(!host->views[1] && !gtk_widget_get_first_child(host->boxes[1]));
    g_signal_emit_by_name(host->toggle, "clicked");
    right = host->views[1];
    CHECK(right && wait_frame(right, 0, 0) && request(right, get) == 8);
    GtkWidget *child = g_object_ref(dracula_native(left));
    gtk_box_remove(GTK_BOX(host->boxes[0]), child);
    CHECK(!dracula_native(left) && request(left, get) < 0 && request(right, get) == 8);
    g_object_unref(child);
    gtk_window_destroy(host->window);
    host->window = NULL;
    CHECK(!dracula_native(right) && request(right, get) < 0);
    puts("GTK passed live pixels, independent views, mouse and keyboard, cancellation, host calls and events, resize, reattach and closing.");
    return 0;
}

int main(int argc, char **argv) {
    gboolean testing = argc >= 3 && !strcmp(argv[2], "--test");
    if (argc < 2 || argc > 4 || (argc > 2 && !testing)) {
        fprintf(stderr, "usage: %s /absolute/path/libdracula_view.so [--test [snapshot.png]]\n", argv[0]);
        return 2;
    }
    if (!gtk_init_check()) {
        fputs("GTK requires a display. For headless tests use xvfb-run -a.\n", stderr);
        return 2;
    }
    Host host = {0};
    host.module = dracula_open(argv[1]);
    if (!host.module) { fputs("Could not open the Blood library.\n", stderr); return 3; }
    host.loop = g_main_loop_new(NULL, FALSE);
    int status = 0;
    if (!build(&host)) status = 3;
    else {
        gtk_window_present(host.window);
        if (testing) status = test(&host, argc == 4 ? argv[3] : NULL);
        else {
            guint events = g_timeout_add(33, poll_events, &host);
            g_main_loop_run(host.loop);
            g_source_remove(events);
        }
    }
    dracula_detach(host.views[0]);
    dracula_detach(host.views[1]);
    if (host.window) gtk_window_destroy(host.window);
    g_main_loop_unref(host.loop);
    return dracula_close(host.module) ? status : 4;
}
