#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <wincred.h>
#include <roapi.h>
#include <windows.security.authorization.appcapabilityaccess.h>
#include "system.h"

static uint32_t credential_error(void) {
    switch (GetLastError()) {
        case ERROR_NOT_FOUND: return MISSING;
        case ERROR_NO_SUCH_LOGON_SESSION:
        case ERROR_ACCESS_DENIED: return LOCKED;
        case ERROR_NOT_SUPPORTED: return UNAVAILABLE;
        default: return STORAGE_ERROR;
    }
}

uint32_t dracula_system_credential(uint32_t op, const uint8_t *service, size_t sn,
    const uint8_t *account, size_t an, const uint8_t *value, size_t n,
    uint8_t *out, size_t capacity) {
    if (!valid_key(service, sn) || !valid_key(account, an)) return INVALID_KEY;
    char key[4 * KEY_BYTES + 10] = "Dracula/";
    encode_key(key + 8, service, sn);
    key[8 + 2 * sn] = '/';
    encode_key(key + 9 + 2 * sn, account, an);
    WCHAR target[sizeof key];
    if (!MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, key, -1, target, sizeof key)) return INVALID_KEY;
    if (op == REMOVE_SECRET)
        return CredDeleteW(target, CRED_TYPE_GENERIC, 0) ? SAVED : credential_error();
    if (op == SET_SECRET) {
        if (!value || !n || n > VALUE_BYTES) return INVALID_KEY;
        CREDENTIALW item = {0};
        item.Type = CRED_TYPE_GENERIC;
        item.TargetName = target;
        item.CredentialBlobSize = (DWORD)n;
        item.CredentialBlob = (BYTE *)value;
        item.Persist = CRED_PERSIST_LOCAL_MACHINE;
        return CredWriteW(&item, 0) ? SAVED : credential_error();
    }
    if (op != GET_SECRET || !out) return INVALID_KEY;
    PCREDENTIALW item = NULL;
    if (!CredReadW(target, CRED_TYPE_GENERIC, 0, &item)) return credential_error();
    size_t size = item->CredentialBlobSize;
    uint32_t status = STORAGE_ERROR;
    if (size && size <= VALUE_BYTES && size <= capacity && item->CredentialBlob) {
        memcpy(out, item->CredentialBlob, size);
        status = SECRET_BASE + (uint32_t)size;
    }
    if (item->CredentialBlob) SecureZeroMemory(item->CredentialBlob, size);
    CredFree(item);
    return status;
}

typedef __x_ABI_CWindows_CSecurity_CAuthorization_CAppCapabilityAccess_CIAppCapabilityStatics Factory;
typedef __x_ABI_CWindows_CSecurity_CAuthorization_CAppCapabilityAccess_CIAppCapability Capability;
typedef enum __x_ABI_CWindows_CSecurity_CAuthorization_CAppCapabilityAccess_CAppCapabilityAccessStatus Access;

// Desktop apps cannot grant themselves consent. Leave opening privacy settings to the caller.
uint32_t dracula_system_permission(uint32_t kind, uint32_t prompt) {
    if (kind > MICROPHONE) return UNSUPPORTED;
    static const GUID iid = {0x7c353e2a, 0x46ee, 0x44e5, {0xaf,0x3d,0x6a,0xd3,0xfc,0x49,0xbd,0x22}};
    const WCHAR *name = kind == CAMERA ? L"Webcam" : L"Microphone";
    const WCHAR *className = RuntimeClass_Windows_Security_Authorization_AppCapabilityAccess_AppCapability;
    HRESULT init = RoInitialize(RO_INIT_SINGLETHREADED);
    if (FAILED(init) && init != RPC_E_CHANGED_MODE) return UNSUPPORTED;
    HSTRING cls = NULL, key = NULL;
    Factory *factory = NULL;
    Capability *cap = NULL;
    Access access;
    uint32_t result = UNSUPPORTED;
    if (SUCCEEDED(WindowsCreateString(className, (UINT32)wcslen(className), &cls)) &&
        SUCCEEDED(WindowsCreateString(name, (UINT32)wcslen(name), &key)) &&
        SUCCEEDED(RoGetActivationFactory(cls, &iid, (void **)&factory)) && factory &&
        SUCCEEDED(factory->lpVtbl->Create(factory, key, &cap)) && cap &&
        SUCCEEDED(cap->lpVtbl->CheckAccess(cap, &access))) {
        switch (access) {
            case AppCapabilityAccessStatus_Allowed: result = GRANTED; break;
            case AppCapabilityAccessStatus_DeniedBySystem: result = RESTRICTED; break;
            case AppCapabilityAccessStatus_DeniedByUser: result = DENIED; break;
            case AppCapabilityAccessStatus_UserPromptRequired: result = prompt ? OPEN_SETTINGS : UNDECIDED; break;
            case AppCapabilityAccessStatus_NotDeclaredByApp: result = NEEDS_USAGE; break;
        }
    }
    if (cap) cap->lpVtbl->Release(cap);
    if (factory) factory->lpVtbl->Release(factory);
    WindowsDeleteString(key);
    WindowsDeleteString(cls);
    if (SUCCEEDED(init)) RoUninitialize();
    return result;
}
