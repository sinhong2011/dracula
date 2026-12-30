// Only the development entry asks for these bytes. The CLI redirects stdin
// to a private pipe for that one child. Never read the user's terminal.
#include <stdint.h>
#ifdef _WIN32
#include <windows.h>
#else
#include <unistd.h>
#include <sys/stat.h>
#include <sys/ioctl.h>
#endif

uint64_t dracula_web_dev_read(uint8_t *out, uint64_t capacity) {
#ifdef _WIN32
    HANDLE pipe = GetStdHandle(STD_INPUT_HANDLE);
    DWORD available = 0, got = 0;
    if (GetFileType(pipe) != FILE_TYPE_PIPE ||
        !PeekNamedPipe(pipe, NULL, 0, NULL, &available, NULL) || !available) return 0;
    if (!capacity) return available;
    DWORD want = capacity < available ? (DWORD)capacity : available;
    return ReadFile(pipe, out, want, &got, NULL) ? got : 0;
#else
    struct stat statbuf;
    int available = 0;
    if (fstat(STDIN_FILENO, &statbuf) || !S_ISFIFO(statbuf.st_mode) ||
        ioctl(STDIN_FILENO, FIONREAD, &available) || available <= 0) return 0;
    if (!capacity) return (uint64_t)available;
    size_t want = capacity < (uint64_t)available ? (size_t)capacity : (size_t)available;
    ssize_t n = read(STDIN_FILENO, out, want);
    return n > 0 ? (uint64_t)n : 0;
#endif
}

// Forward only fixed acknowledgements. Page content stays out of the CLI log.
uint32_t dracula_web_dev_report(uint32_t state) {
    static const char *const messages[] = {
        "WebUI ready.\n", "WebUI updated.\n", "WebUI update failed. Check the web source.\n"
    };
    if (state > 2) return 0;
    const char *msg = messages[state];
    uint32_t count = 0;
    while (msg[count]) ++count;
#ifdef _WIN32
    DWORD sent = 0;
    return WriteFile(GetStdHandle(STD_ERROR_HANDLE), msg, count, &sent, NULL) && sent == count;
#else
    return write(STDERR_FILENO, msg, count) == (ssize_t)count;
#endif
}
