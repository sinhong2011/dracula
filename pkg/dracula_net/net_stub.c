// Unsupported platforms decline the request without opening a socket.
#include <stdint.h>
#include <stddef.h>
#include <stdbool.h>
uint64_t dracula_net_begin(const char *url,size_t n,uint32_t method,const char *headers,size_t hn,
                           const uint8_t *body,size_t bn,uint32_t timeout) {
    (void)url; (void)n; (void)method; (void)headers; (void)hn;
    (void)body; (void)bn; (void)timeout;
    return 0;
}
uint32_t dracula_net_peek(uint64_t key,uint64_t *info,size_t count) {
    (void)key; (void)info; (void)count;
    return 8;
}
bool dracula_net_pop(uint64_t key,uint8_t *dst,size_t n) {
    (void)key; (void)dst; (void)n;
    return false;
}
bool dracula_net_send(uint64_t key,bool binary,const uint8_t *data,size_t n) {
    (void)key; (void)binary; (void)data; (void)n;
    return false;
}
void dracula_net_close(uint64_t key) { (void)key; }
