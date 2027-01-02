#include "system.h"

uint32_t dracula_system_credential(uint32_t op, const uint8_t *service, size_t sn,
    const uint8_t *account, size_t an, const uint8_t *value, size_t n,
    uint8_t *out, size_t capacity) {
    (void)op; (void)service; (void)sn; (void)account; (void)an;
    (void)value; (void)n; (void)out; (void)capacity;
    return UNAVAILABLE;
}

uint32_t dracula_system_permission(uint32_t kind, uint32_t prompt) {
    (void)kind; (void)prompt;
    return UNSUPPORTED;
}
