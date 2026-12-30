// The native application owns the event loop and loads a trusted local
// library. Each child retains its own Blood handle and backing buffer.
#if defined(__linux__) && !defined(_POSIX_C_SOURCE)
#define _POSIX_C_SOURCE 200809L
#endif
#include "dracula_internal.h"
#include <math.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
typedef HMODULE Library;
typedef DWORD Owner;
static Owner current(void) { return GetCurrentThreadId(); }
static int same(Owner a) { return a == current(); }
static uint64_t now_ns(void) {
    LARGE_INTEGER time, frequency;
    QueryPerformanceFrequency(&frequency);
    QueryPerformanceCounter(&time);
    return (uint64_t)((double)time.QuadPart * (1e9 / (double)frequency.QuadPart));
}
static Library library_open(const char *path) {
    if (!path || !*path || path[1] != ':' || (path[2] != '\\' && path[2] != '/')) return NULL;
    int len = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, path, -1, NULL, 0);
    if (len < 4 || len > 32768) return NULL;
    WCHAR *wide = malloc(len * sizeof(WCHAR));
    if (!wide) return NULL;
    Library lib = NULL;
    if (MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, path, -1, wide, len))
        lib = LoadLibraryExW(wide, NULL, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
    free(wide);
    return lib;
}
#define LOOKUP(lib, name) GetProcAddress(lib, name)
#define UNLOAD(lib) FreeLibrary(lib)
#else
#include <dlfcn.h>
#include <pthread.h>
#include <time.h>
typedef void *Library;
typedef pthread_t Owner;
static Owner current(void) { return pthread_self(); }
static int same(Owner a) { return pthread_equal(a, current()); }
#ifdef __APPLE__
static uint64_t now_ns(void) { return clock_gettime_nsec_np(CLOCK_MONOTONIC); }
static Library library_open(const char *path) {
    if (!path || path[0] != '/' || !pthread_main_np()) return NULL;
    return dlopen(path, RTLD_NOW | RTLD_LOCAL | RTLD_FIRST);
}
#elif defined(__linux__)
static uint64_t now_ns(void) {
    struct timespec ts;
    if (clock_gettime(CLOCK_MONOTONIC, &ts)) return 0;
    return (uint64_t)ts.tv_sec * 1000000000ull + (uint64_t)ts.tv_nsec;
}
static Library library_open(const char *path) {
    if (!path || path[0] != '/') return NULL;
    return dlopen(path, RTLD_NOW | RTLD_LOCAL);
}
#endif
#define LOOKUP(lib, name) dlsym(lib, name)
#define UNLOAD(lib) dlclose(lib)
#endif

struct DraculaModule {
    Library library;
    Owner owner;
    size_t views;
    int32_t (*enter)(void);
    void (*leave)(void);
    int32_t (*trap)(void);
    uint32_t (*abi)(void);
    uint64_t (*open)(const uint8_t *, size_t);
    uint32_t (*close)(uint64_t);
    uint32_t (*active)(uint64_t);
    uint32_t (*input)(uint64_t, uint32_t, float, float, float, float, uint32_t, uint32_t, const uint8_t *, size_t);
    uint64_t (*frame)(uint64_t, uint32_t, uint32_t, uint32_t, uint64_t);
    uint64_t (*pixels)(uint64_t, uint8_t *, size_t);
    int32_t (*call)(uint64_t, const uint8_t *, size_t, uint8_t *, size_t);
    int32_t (*take)(uint64_t, uint8_t *, size_t);
};

struct DraculaView {
    DraculaModule *module;
    void *native;
    uint64_t id, frames;
    uint8_t *buffer;
    size_t capacity;
    uint32_t width, height, scale;
    DraculaFrame image;
    int dirty;
};

DraculaModule *dracula_open(const char *absolute_path) {
    Library lib = library_open(absolute_path);
    if (!lib) return NULL;
    DraculaModule *m = calloc(1, sizeof *m);
    if (!m) goto fail;
    m->library = lib;
    m->owner = current();
#define BIND(member, symbol) do { \
    m->member = (__typeof__(m->member))LOOKUP(lib, symbol); \
    if (!m->member) goto fail; \
} while (0)
    BIND(enter, "blood_thread_enter");
    BIND(leave, "blood_thread_leave");
    BIND(trap, "blood_last_trap_code");
    BIND(abi, "dracula_embed_abi");
    BIND(open, "dracula_embed_open");
    BIND(close, "dracula_embed_close");
    BIND(input, "dracula_embed_input");
    BIND(frame, "dracula_embed_frame");
    BIND(pixels, "dracula_embed_pixels");
    BIND(call, "dracula_embed_call");
    BIND(take, "dracula_embed_take");
    BIND(active, "dracula_embed_active");
#undef BIND
    if (m->enter() != 0) goto fail;
    if (m->abi() == 1 && !m->trap()) {
#ifdef _WIN32
        // Windows may call back into the renderer during process teardown.
        // Keep its code mapped until exit, even after the final view closes.
        HMODULE pinned;
        if (GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_PIN,
                               (LPCWSTR)m->library, &pinned)) return m;
#else
        return m;
#endif
    }
    m->leave();
fail:
    UNLOAD(lib);
    free(m);
    return NULL;
}

int dracula_close(DraculaModule *m) {
    if (!m || !same(m->owner) || m->views) return 0;
    m->leave();
    UNLOAD(m->library);
    free(m);
    return 1;
}

static int owner(const DraculaView *v) { return v && same(v->module->owner); }
static int live(const DraculaView *v) { return owner(v) && v->native && v->id; }

DraculaView *dracula_attach(DraculaModule *m, void *parent, const char *launch) {
    if (!m || !same(m->owner) || !parent || !launch || strlen(launch) >= DRACULA_BUFFER) return NULL;
    DraculaView *v = calloc(1, sizeof *v);
    if (!v) return NULL;
    v->module = m;
    v->dirty = 1;
    v->id = m->open((const uint8_t *)launch, strlen(launch));
    if (m->trap() || !v->id) { free(v); return NULL; }
    ++m->views;
    if (dracula_platform_attach(v, parent) && live(v)) return v;
    dracula_detach(v);
    return NULL;
}

void dracula_mounted(DraculaView *v, void *native) { v->native = native; }
void *dracula_native(const DraculaView *v) { return live(v) ? v->native : NULL; }
uint64_t dracula_frames(const DraculaView *v) { return owner(v) ? v->frames : 0; }

void dracula_unmounted(DraculaView *v) {
    if (!owner(v)) return;
    v->native = NULL;
    if (v->id) {
        uint64_t id = v->id;
        v->id = 0;
        v->module->close(id);
    }
    free(v->buffer);
    v->buffer = NULL;
    v->image = (DraculaFrame){0};
}

void dracula_detach(DraculaView *v) {
    if (!owner(v)) return;
    if (v->native) dracula_platform_detach(v);
    dracula_unmounted(v);
    --v->module->views;
    free(v);
}

static void invalidate(DraculaView *v) {
    v->dirty = 1;
    dracula_platform_invalidate(v);
}

int dracula_input(DraculaView *v, uint32_t kind, float x, float y, float dx, float dy,
                  uint32_t key, uint32_t mods, const char *text) {
    if (!live(v)) return 0;
    if (!text) text = "";
    size_t n = strlen(text);
    if (n >= DRACULA_BUFFER) return 0;
    if (!v->module->input(v->id, kind, x, y, dx, dy, key, mods, (const uint8_t *)text, n)) return 0;
    invalidate(v);
    return 1;
}

int dracula_call(DraculaView *v, const char *request, char *out, size_t cap) {
    if (!live(v) || !request || !out || cap < DRACULA_BUFFER || strlen(request) >= DRACULA_BUFFER) return -1;
    // A caller can use the same string as both input and output. Keep
    // separate memory for the export's exclusive writable span.
    uint8_t result[DRACULA_BUFFER];
    int n = v->module->call(v->id, (const uint8_t *)request, strlen(request), result, sizeof result - 1);
    if (v->module->trap() || n <= 0 || n >= DRACULA_BUFFER) return -1;
    memcpy(out, result, (size_t)n);
    out[n] = 0;
    // A read-only query on an idle scene needs no paint or pixel readback.
    if (!v->dirty && v->module->active(v->id)) invalidate(v);
    return n;
}

int dracula_take(DraculaView *v, char *out, size_t cap) {
    if (!live(v) || !out || cap < DRACULA_BUFFER) return -1;
    int n = v->module->take(v->id, (uint8_t *)out, DRACULA_BUFFER - 1);
    if (v->module->trap() || n < 0 || n >= DRACULA_BUFFER) return -1;
    out[n] = 0;
    return n;
}

int dracula_active(const DraculaView *v) {
    return live(v) && (v->dirty || v->module->active(v->id));
}

DraculaFrame dracula_render(DraculaView *v, float width, float height, float scale) {
    DraculaFrame empty = {0};
    if (!live(v) || !(width > 0 && width <= 8192 && height > 0 && height <= 8192 && scale > 0)) return empty;
    uint32_t w = width < 10 ? 10 : (uint32_t)(width + 0.5f);
    uint32_t h = height < 10 ? 10 : (uint32_t)(height + 0.5f);
    uint32_t dpi = (uint32_t)(fminf(3.2f, fmaxf(0.75f, scale)) * 1000 + 0.5f);
    if (w == v->width && h == v->height && dpi == v->scale && !dracula_active(v)) return v->image;
    uint64_t size = v->module->frame(v->id, w, h, dpi, now_ns());
    uint32_t pw = (uint32_t)(size >> 32), ph = (uint32_t)size;
    v->dirty = 0;
    if (!pw || !ph || pw > 8192 || ph > 8192 || pw * ph > 16777216) return empty;
    size_t bytes = (size_t)pw * ph * 4;
    if (bytes > v->capacity) {
        uint8_t *buffer = realloc(v->buffer, bytes);
        if (!buffer) return empty;
        v->buffer = buffer;
        v->capacity = bytes;
    }
    v->image = empty;
    if (v->module->pixels(v->id, v->buffer, bytes) != bytes) return empty;
    v->width = w;
    v->height = h;
    v->scale = dpi;
    v->image = (DraculaFrame){v->buffer, pw, ph};
    ++v->frames;
    return v->image;
}
