#ifndef DRACULA_HOST_H
#define DRACULA_HOST_H
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif

typedef struct DraculaModule DraculaModule;
typedef struct DraculaView DraculaView;

// Use the UI thread for every operation. The application owns the module
// and each view. Pass a trusted absolute UTF-8 path to the local library.
// Windows retains the DLL mapping until process exit. Close every view and
// the module to release rendering resources and unregister thread state.
DraculaModule *dracula_open(const char *absolute_path);
int dracula_close(DraculaModule *module); // refuses while views still exist

// Parent and native child handles are HWND on Windows, NSView* on macOS,
// and a GtkBox* parent with a borrowed GtkWidget* child on GTK 4.
// The parent may remove the child first. Always release the view once.
DraculaView *dracula_attach(DraculaModule *module, void *parent, const char *launch);
void *dracula_native(const DraculaView *view);
void dracula_detach(DraculaView *view);

// JSON strings are UTF-8. Return the byte count excluding the terminating
// NUL, zero for an empty event queue, or -1 for failure. Supply 4097 bytes.
#define DRACULA_BUFFER 4097
int dracula_call(DraculaView *view, const char *request, char *out, size_t capacity);
int dracula_take(DraculaView *view, char *out, size_t capacity);
uint64_t dracula_frames(const DraculaView *view);
#ifdef __cplusplus
}
#endif
#endif
