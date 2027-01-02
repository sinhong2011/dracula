/* Cross-process transport probe. Compile as Objective-C on macOS. */
#ifdef __APPLE__
#include "../pkg/dracula_activation/apple.m"
#else
#include "../pkg/dracula_activation/activation.c"
#endif
#ifndef _WIN32
#include <sys/wait.h>
#include <spawn.h>
extern char **environ;
#endif
#include <assert.h>

static const uint8_t launch[] = "L\0an argument\0\0\346\227\245\350\250\230.txt";
static const uint8_t url_frame[] = "U\0dracula-test://start?page=2";
static uint8_t maximum[LIMIT];
static void expect(const uint8_t *data, size_t len) {
    uint8_t out[LIMIT];
    assert(dracula_activation_pending() == len);
    assert(dracula_activation_read(out, len) == len);
    assert(!memcmp(data, out, len));
}

static void child(const char *exe, const char *id, const char *mode) {
#ifdef _WIN32
    (void)exe;
    WCHAR app[32768], args[512];
    assert(GetModuleFileNameW(NULL, app, 32768));
    swprintf(args, 512, L"probe %hs %hs", id, mode);
    STARTUPINFOW si = {0};
    si.cb = sizeof si;
    PROCESS_INFORMATION pi;
    assert(CreateProcessW(app, args, NULL, NULL, FALSE, 0, NULL, NULL, &si, &pi));
    assert(WaitForSingleObject(pi.hProcess, 10000) == WAIT_OBJECT_0);
    DWORD code;
    assert(GetExitCodeProcess(pi.hProcess, &code) && !code);
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
#else
    pid_t pid;
    char *args[] = {(char *)exe, (char *)id, (char *)mode, NULL};
    assert(!posix_spawn(&pid, exe, NULL, NULL, args, environ));
    int status;
    assert(waitpid(pid, &status, 0) == pid && WIFEXITED(status) && WEXITSTATUS(status) == 0);
#endif
}

#ifdef __APPLE__
/* Exercise the actual Apple Event manager on the main thread when the probe
   is packaged with URL and document declarations. No desktop app is launched. */
static void deliver(AEEventClass cls, AEEventID code, NSAppleEventDescriptor *item) {
    NSAppleEventDescriptor *event = [NSAppleEventDescriptor appleEventWithEventClass:cls
        eventID:code targetDescriptor:nil returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
    [event setParamDescriptor:item forKeyword:keyDirectObject];
    AppleEvent reply = {typeNull, NULL};
    [NSAppleEventManager.sharedAppleEventManager dispatchRawAppleEvent:event.aeDesc withRawReply:&reply handlerRefCon:(__bridge void *)events];
    (void)[[NSAppleEventDescriptor alloc] initWithAEDescNoCopy:&reply];
}
#endif

int main(int argc, char **argv) {
    memset(maximum, 'm', sizeof maximum);
    maximum[0] = 'L';
    maximum[1] = 0;
    if (argc == 3) {
        const char *mode = argv[2];
        const uint8_t *payload = !strcmp(mode, "max") ? maximum : url_frame;
        size_t n = payload == maximum ? LIMIT : sizeof url_frame - 1;
        int status = dracula_activation_start((const uint8_t *)argv[1], strlen(argv[1]), payload, n);
        if (!strcmp(mode, "crash")) _Exit(status == PRIMARY ? 0 : 1);
        return status == FORWARDED ? 0 : 2;
    }
#ifdef __APPLE__
    @autoreleasepool {
#endif
    char name[72];
#ifdef _WIN32
    int pid = (int)GetCurrentProcessId();
#else
    int pid = (int)getpid();
#endif
    snprintf(name, sizeof name, "org.dracula.test-%d", pid);
    child(argv[0], name, "crash");
    assert(dracula_activation_start((uint8_t *)name, strlen(name), launch, sizeof launch - 1) == PRIMARY);
    child(argv[0], name, "url_frame");
    child(argv[0], name, "max");
    expect(launch, sizeof launch - 1);
    expect(url_frame, sizeof url_frame - 1);
    expect(maximum, LIMIT);
    assert(!dracula_activation_pending());
#ifdef __APPLE__
    if (files && urls) {
        deliver(kInternetEventClass, kAEGetURL,
                [NSAppleEventDescriptor descriptorWithString:@"dracula-test://start?page=2"]);
        expect(url_frame, sizeof url_frame - 1);
        NSAppleEventDescriptor *list = [NSAppleEventDescriptor listDescriptor];
        [list insertDescriptor:[NSAppleEventDescriptor descriptorWithFileURL:[NSURL fileURLWithPath:@"/tmp/one note.txt"]] atIndex:1];
        deliver(kCoreEventClass, kAEOpenDocuments, list);
        const uint8_t file[] = "F\0/tmp/one note.txt";
        expect(file, sizeof file - 1);
        puts("AppKit URL and open-document events passed");
    }
#endif
    dracula_activation_stop();
    puts("Activation forwarding, bounded payload and crash recovery passed");
#ifdef __APPLE__
    }
#endif
    return 0;
}
