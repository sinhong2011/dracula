// Link with dracula_host.c instead of a platform adapter. The test runs the
// real Blood library but drives rendering and parent removal synchronously.
#include "dracula_internal.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#else
#include <time.h>
#endif

#define CHECK(expr) do { \
    if (!(expr)) { \
        fprintf(stderr, "embed core failed at line %d: %s\n", __LINE__, #expr); \
        return 1; \
    } \
} while (0)

typedef struct {
    DraculaView *child;
    unsigned invalidations, removals;
} Parent;

int dracula_platform_attach(DraculaView *view, void *parent) {
    Parent *p = parent;
    if (p->child) return 0;
    p->child = view;
    dracula_mounted(view, p);
    return 1;
}

static void remove_child(Parent *p) {
    dracula_unmounted(p->child);
    p->child = NULL;
    ++p->removals;
}

void dracula_platform_detach(DraculaView *view) {
    remove_child(dracula_native(view));
}

void dracula_platform_invalidate(DraculaView *view) {
    Parent *p = dracula_native(view);
    ++p->invalidations;
}

static int has_content(DraculaFrame frame) {
    size_t pixels = (size_t)frame.width * frame.height;
    for (size_t i = 1; i < pixels; i++)
        if (memcmp(frame.pixels, frame.pixels + 4 * i, 3)) return 1;
    return 0;
}

static int check_scale(DraculaView *view, float scale) {
    uint64_t before = dracula_frames(view);
    DraculaFrame frame = dracula_render(view, 320, 192, scale);
    CHECK(frame.pixels && dracula_frames(view) == before + 1);
    printf("embed core %.2fx: %u x %u\n", scale, frame.width, frame.height);
    CHECK(frame.width == (uint32_t)(320 * scale));
    CHECK(frame.height == (uint32_t)(192 * scale));
    CHECK(has_content(frame));

    // Give any initial transitions a bounded time to settle.
    for (int i = 0; i < 120 && dracula_active(view); i++) {
#ifdef _WIN32
        Sleep(16);
#else
        nanosleep(&(struct timespec){0, 16000000}, NULL);
#endif
        frame = dracula_render(view, 320, 192, scale);
        CHECK(frame.pixels);
    }
    CHECK(!dracula_active(view));
    uint64_t idle = dracula_frames(view);
    DraculaFrame reused = dracula_render(view, 320, 192, scale);
    CHECK(reused.pixels == frame.pixels && reused.width == frame.width && reused.height == frame.height);
    CHECK(dracula_frames(view) == idle);
    return 0;
}

static long number(const char *json, const char *field) {
    const char *p = strstr(json, field);
    return p ? strtol(p + strlen(field), NULL, 10) : -1;
}

// The top third of the counter contains its title. If both languages fall
// back to identical missing-glyph boxes, the two regions compare equal.
static int check_language(DraculaView *view) {
    char out[DRACULA_BUFFER];
    DraculaFrame frame = dracula_render(view, 320, 192, 2);
    CHECK(frame.pixels && frame.width == 640 && frame.height == 384);
    size_t bytes = (size_t)frame.width * frame.height / 3 * 4;
    uint8_t *traditional = malloc(bytes);
    CHECK(traditional);
    memcpy(traditional, frame.pixels, bytes);
    CHECK(dracula_call(view, "{\"op\":\"locale\",\"locale\":\"zh-Hans\"}", out, sizeof out) > 0);
    frame = dracula_render(view, 320, 192, 2);
    CHECK(frame.pixels && memcmp(traditional, frame.pixels, bytes));
    CHECK(dracula_call(view, "{\"op\":\"locale\",\"locale\":\"zh-Hant\"}", out, sizeof out) > 0);
    CHECK(dracula_render(view, 320, 192, 1).pixels);
    frame = dracula_render(view, 320, 192, 2);
    CHECK(frame.pixels && !memcmp(traditional, frame.pixels, bytes));
    free(traditional);
    CHECK(dracula_take(view, out, sizeof out) == 0);
    puts("Chinese title changed and restored across a backing-scale change.");
    return 0;
}

static int run(const char *path) {
    CHECK(!dracula_open("relative-library"));
    DraculaModule *module = dracula_open(path);
    CHECK(module);
    Parent first = {0}, second = {0};
    char large[DRACULA_BUFFER + 1];
    memset(large, 'x', sizeof large - 1);
    large[sizeof large - 1] = 0;
    CHECK(!dracula_attach(module, NULL, "{}"));
    CHECK(!dracula_attach(module, &first, large));
    CHECK(!dracula_attach(module, &first, "{"));
    CHECK(!dracula_attach(module, &first, "{\"count\":-1,\"dark\":false,\"locale\":\"en\"}"));
    CHECK(!first.child && !first.removals);

    DraculaView *a = dracula_attach(module, &first, "{\"count\":2,\"dark\":false,\"locale\":\"en\"}");
    DraculaView *b = dracula_attach(module, &second, "{\"count\":8,\"dark\":true,\"locale\":\"zh-Hant\"}");
    CHECK(a && b && a != b && dracula_active(a) && dracula_active(b));
    CHECK(!dracula_attach(module, &first, "{}")); // Failed platform mount must roll back.
    CHECK(dracula_native(a) == &first && first.child == a);
    CHECK(dracula_native(b) == &second && second.child == b);
    CHECK(!dracula_close(module));
    CHECK(!dracula_render(a, NAN, 192, 1).pixels);
    CHECK(!dracula_render(a, 320, 8193, 1).pixels);
    CHECK(!dracula_render(a, 320, 192, 0).pixels);
    CHECK(!dracula_frames(a));
    CHECK(!check_scale(a, 1));
    CHECK(!check_scale(a, 1.25f));
    CHECK(!check_scale(a, 2));
    CHECK(!dracula_frames(b));
    DraculaFrame other = dracula_render(b, 320, 192, 2);
    CHECK(other.pixels && other.pixels != dracula_render(a, 320, 192, 2).pixels);
    CHECK(has_content(other));

    char out[DRACULA_BUFFER];
    const char *get = "{\"op\":\"get\"}";
    const char *bad[] = {
        NULL, large, "\xff", "{", "{\"op\":\"unknown\"}", "{\"op\":\"get\"}{}",
        "{\"op\":\"set\",\"count\":-1}", "{\"op\":\"set\",\"count\":1000000}",
        "{\"op\":\"set\",\"count\":\"x\"}"
    };
    for (size_t i = 0; i < sizeof bad / sizeof *bad; i++)
        CHECK(dracula_call(a, bad[i], out, sizeof out) == -1);
    CHECK(dracula_call(a, get, out, sizeof out - 1) == -1);
    CHECK(!dracula_input(a, 999, 0, 0, 0, 0, 0, 0, NULL));
    CHECK(!dracula_input(a, D_TEXT, 0, 0, 0, 0, 0, 0, large));
    CHECK(!dracula_input(a, D_TEXT, 0, 0, 0, 0, 0, 0, "\xff"));
    CHECK(!dracula_input(a, D_PREEDIT, 1, 1, 0, 0, 0, 0, "\xe4\xb8\xad"));
    CHECK(!dracula_active(a) && !first.invalidations);
    CHECK(dracula_call(a, get, out, sizeof out) > 0);
    CHECK(number(out, "\"count\":") == 2);
    long x = number(out, "\"x\":"), y = number(out, "\"y\":");
    CHECK(x > 0 && x < 320 && y > 0 && y < 192);
    CHECK(dracula_take(a, out, sizeof out) == 0);

    // Pointer events stay in logical points at 2x backing scale.
    uint64_t rendered = dracula_frames(a);
    CHECK(dracula_render(a, 320, 192, 2).pixels);
    CHECK(dracula_frames(a) == rendered && !first.invalidations);
    CHECK(dracula_input(a, D_DOWN, (float)x, (float)y, 0, 0, 0, 0, NULL));
    CHECK(dracula_input(a, D_UP, (float)x, (float)y, 0, 0, 0, 0, NULL));
    CHECK(first.invalidations == 2 && dracula_active(a));
    CHECK(dracula_take(a, out, sizeof out - 1) == -1);
    int n = dracula_take(a, out, sizeof out);
    CHECK(n > 0 && n == (int)strlen(out));
    CHECK(strstr(out, "\"event\":\"changed\"") && number(out, "\"count\":") == 3);
    CHECK(dracula_take(a, out, sizeof out) == 0 && !out[0]);
    CHECK(!second.invalidations && dracula_frames(b) == 1);
    CHECK(dracula_take(b, out, sizeof out) == 0);

    // Parent removes the child first. The caller still owns a retired handle.
    remove_child(&first);
    CHECK(!dracula_native(a) && !dracula_active(a));
    CHECK(dracula_call(a, get, out, sizeof out) == -1);
    CHECK(dracula_take(a, out, sizeof out) == -1);
    CHECK(!dracula_input(a, D_DOWN, 0, 0, 0, 0, 0, 0, NULL));
    CHECK(!dracula_render(a, 320, 192, 2).pixels);
    CHECK(dracula_call(b, get, out, sizeof out) > 0);
    CHECK(number(out, "\"count\":") == 8 && strstr(out, "\"dark\":true"));
    char both[DRACULA_BUFFER] = "{\"op\":\"set\",\"count\":17}";
    n = dracula_call(b, both, both, sizeof both);
    CHECK(n > 0 && n == (int)strlen(both) && number(both, "\"count\":") == 17);
    CHECK(second.invalidations == 1 && dracula_active(b));
    CHECK(dracula_take(b, out, sizeof out) == 0);
    CHECK(dracula_render(b, 320, 192, 2).pixels && dracula_frames(b) == 2);
    CHECK(!check_language(b));
    dracula_detach(b);
    CHECK(!second.child && second.removals == 1);
    CHECK(!dracula_close(module));
    dracula_detach(a);
    CHECK(first.removals == 1);
    CHECK(dracula_close(module));
    puts("embed core passed");
    return 0;
}

#ifdef _WIN32
int main(void) {
    int argc = 0;
    WCHAR **argv = CommandLineToArgvW(GetCommandLineW(), &argc);
    if (!argv) return 2;
    int n = argc == 2 ? WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, argv[1], -1, NULL, 0, NULL, NULL) : 0;
    char *path = n > 0 ? malloc((size_t)n) : NULL;
    int ok = path && WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, argv[1], -1, path, n, NULL, NULL);
    LocalFree(argv);
    int status = ok ? run(path) : 2;
    free(path);
    return status;
}
#else
int main(int argc, char **argv) {
    return argc == 2 ? run(argv[1]) : 2;
}
#endif
