// A worker serializes calls to the asynchronous WinHTTP handles. Closing a
// Job signals the worker, which can abort even a pending receive. Buffers
// stay alive until WinHTTP reports the last HANDLE_CLOSING callback.
#define _WIN32_WINNT 0x0A00
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <winhttp.h>
#include "net.h"

typedef struct {
    uint64_t key;
    HANDLE wake,closed;
    DWORD timeout,method,body_len;
    WCHAR url[8200],headers[16385];
    unsigned char *body,*out;
    DWORD out_len;
    bool binary;
    DWORD flags,received;
    WINHTTP_WEB_SOCKET_BUFFER_TYPE type;
    unsigned char buffer[32768];
} Worker;
static unsigned active_workers;
enum { SENT=1, HEAD=2, READ=4, WRITE=8, ERROR_FLAG=16, TRANSMIT=32 };

static void CALLBACK notify(HINTERNET h,DWORD_PTR context,DWORD status,void *info,DWORD len) {
    (void)h;
    Worker *w=(Worker *)context;
    if (!w) return;
    if (status==WINHTTP_CALLBACK_STATUS_HANDLE_CLOSING) {
        SetEvent(w->closed);
        return;
    }
    LOCK();
    switch (status) {
        case WINHTTP_CALLBACK_STATUS_SENDREQUEST_COMPLETE: w->flags|=SENT; break;
        case WINHTTP_CALLBACK_STATUS_HEADERS_AVAILABLE: w->flags|=HEAD; break;
        case WINHTTP_CALLBACK_STATUS_READ_COMPLETE:
            if (w->method==6) {
                WINHTTP_WEB_SOCKET_STATUS *s=info;
                w->type=s->eBufferType;
                w->received=s->dwBytesTransferred;
            } else w->received=len;
            w->flags|=READ;
            break;
        case WINHTTP_CALLBACK_STATUS_WRITE_COMPLETE: w->flags|=WRITE; break;
        case WINHTTP_CALLBACK_STATUS_REQUEST_ERROR: w->flags|=ERROR_FLAG; break;
    }
    SetEvent(w->wake);
    UNLOCK();
}

static DWORD wait_event(Worker *w) {
    for (;;) {
        LOCK();
        DWORD flags=lookup(w->key) ? w->flags : ERROR_FLAG;
        w->flags=0;
        UNLOCK();
        if (flags) return flags;
        WaitForSingleObject(w->wake,INFINITE);
    }
}
static bool publish(Worker *w,uint32_t kind,uint32_t code,const void *data,size_t n) {
    LOCK();
    bool ok=emit(lookup(w->key),kind,code,data,n);
    UNLOCK();
    return ok;
}
static uint32_t download(Worker *w,HINTERNET request,DWORD status) {
    if (!publish(w,N_STATUS,status,NULL,0)) return N_TRANSPORT;
    for (;;) {
        if (!WinHttpReadData(request,w->buffer,sizeof(w->buffer),NULL) || wait_event(w)!=READ)
            return N_TRANSPORT;
        if (!w->received) return 0;
        if (!publish(w,N_BYTES,0,w->buffer,w->received)) return N_TRANSPORT;
    }
}

static uint32_t websocket(Worker *w,HINTERNET socket) {
    if (!publish(w,N_OPEN,0,NULL,0)) return N_TRANSPORT;
    unsigned char *frame=malloc(MAX_FRAME);
    if (!frame) return N_LIMIT;
    size_t used=0;
    bool receiving=false;
    uint32_t result=N_TRANSPORT;
    for (;;) {
        if (!receiving && WinHttpWebSocketReceive(socket,w->buffer,sizeof(w->buffer),NULL,NULL)) break;
        receiving=true;
        DWORD flags=wait_event(w);
        if (flags & ERROR_FLAG) break;
        if (flags & TRANSMIT) {
            WINHTTP_WEB_SOCKET_BUFFER_TYPE type=w->binary ? WINHTTP_WEB_SOCKET_BINARY_MESSAGE_BUFFER_TYPE
                                                         : WINHTTP_WEB_SOCKET_UTF8_MESSAGE_BUFFER_TYPE;
            if (WinHttpWebSocketSend(socket,type,w->out,w->out_len)) break;
        }
        if (flags & WRITE) {
            LOCK();
            free(w->out); w->out=NULL;
            Job *j=lookup(w->key);
            if (j) j->sending=false;
            UNLOCK();
        }
        if (flags & READ) {
            receiving=false;
            if (w->type==WINHTTP_WEB_SOCKET_CLOSE_BUFFER_TYPE) {
                USHORT code=0;
                DWORD bytes=0;
                char reason[128];
                if (!WinHttpWebSocketQueryCloseStatus(socket,&code,reason,sizeof(reason),&bytes) &&
                    code==WINHTTP_WEB_SOCKET_SUCCESS_CLOSE_STATUS) result=0;
                break;
            }
            if (used+w->received>MAX_FRAME) { result=N_LIMIT; break; }
            memcpy(frame+used,w->buffer,w->received);
            used+=w->received;
            if (w->type==WINHTTP_WEB_SOCKET_BINARY_MESSAGE_BUFFER_TYPE ||
                w->type==WINHTTP_WEB_SOCKET_UTF8_MESSAGE_BUFFER_TYPE) {
                bool binary=w->type==WINHTTP_WEB_SOCKET_BINARY_MESSAGE_BUFFER_TYPE;
                if (!publish(w,binary ? N_BINARY : N_TEXT,0,frame,used)) break;
                used=0;
            }
        }
    }
    free(frame);
    return result;
}

static bool observe(HINTERNET h,Worker *w) {
    DWORD_PTR context=(DWORD_PTR)w;
    return WinHttpSetOption(h,WINHTTP_OPTION_CONTEXT_VALUE,&context,sizeof(context)) &&
        WinHttpSetStatusCallback(h,notify,WINHTTP_CALLBACK_FLAG_HANDLES |
            WINHTTP_CALLBACK_FLAG_ALL_COMPLETIONS,0)!=WINHTTP_INVALID_STATUS_CALLBACK;
}
static void release(HINTERNET handle,Worker *w) {
    WinHttpCloseHandle(handle);
    WaitForSingleObject(w->closed,INFINITE);
}

static uint32_t request(Worker *w) {
    URL_COMPONENTS u={0};
    WCHAR host[257],path[8200],verb[10];
    u.dwStructSize=sizeof(u);
    u.lpszHostName=host; u.dwHostNameLength=257;
    u.lpszUrlPath=path; u.dwUrlPathLength=8200;
    if (!WinHttpCrackUrl(w->url,0,0,&u) || !u.dwHostNameLength) return N_TRANSPORT;
    if (!MultiByteToWideChar(CP_UTF8,0,methods[w->method],-1,verb,10)) return N_TRANSPORT;
    HINTERNET session=WinHttpOpen(L"Dracula/0.7",WINHTTP_ACCESS_TYPE_DEFAULT_PROXY,
        WINHTTP_NO_PROXY_NAME,WINHTTP_NO_PROXY_BYPASS,WINHTTP_FLAG_ASYNC);
    if (!session) return N_TRANSPORT;
    HINTERNET connection=NULL, req=NULL;
    uint32_t result=N_TRANSPORT;
    bool observed=false;
    DWORD disabled=WINHTTP_DISABLE_REDIRECTS|WINHTTP_DISABLE_COOKIES|WINHTTP_DISABLE_AUTHENTICATION;
    DWORD status=0, size=sizeof(status);
    if (!WinHttpSetTimeouts(session,w->timeout,w->timeout,w->timeout,w->timeout)) goto done;
    connection=WinHttpConnect(session,host,u.nPort,0);
    if (!connection) goto done;
    req=WinHttpOpenRequest(connection,verb,path,NULL,NULL,NULL,
        u.nScheme==INTERNET_SCHEME_HTTPS ? WINHTTP_FLAG_SECURE : 0);
    if (!req || !WinHttpSetOption(req,WINHTTP_OPTION_DISABLE_FEATURE,&disabled,sizeof(disabled))) goto done;
    if (w->method==6 && !WinHttpSetOption(req,WINHTTP_OPTION_UPGRADE_TO_WEB_SOCKET,NULL,0)) goto done;
    observed=observe(req,w);
    if (!observed || !WinHttpSendRequest(req,w->headers,(DWORD)wcslen(w->headers),
        w->body,w->body_len,w->body_len,(DWORD_PTR)w) || wait_event(w)!=SENT) goto done;
    if (!WinHttpReceiveResponse(req,NULL) || wait_event(w)!=HEAD) goto done;
    if (!WinHttpQueryHeaders(req,WINHTTP_QUERY_STATUS_CODE|WINHTTP_QUERY_FLAG_NUMBER,
            WINHTTP_HEADER_NAME_BY_INDEX,&status,&size,NULL)) goto done;
    if (w->method!=6) result=download(w,req,status);
    else if (status==101) {
        HINTERNET socket=WinHttpWebSocketCompleteUpgrade(req,(DWORD_PTR)w);
        if (!socket) goto done;
        release(req,w); req=NULL;
        result=websocket(w,socket);
        release(socket,w);
    }
done:
    if (req && observed) release(req,w);
    else if (req) WinHttpCloseHandle(req);
    if (connection) WinHttpCloseHandle(connection);
    WinHttpCloseHandle(session);
    return result;
}
static void dispose(Worker *w) {
    if (w->wake) CloseHandle(w->wake);
    if (w->closed) CloseHandle(w->closed);
    free(w->body); free(w->out); free(w);
}
static DWORD WINAPI run(void *context) {
    Worker *w=context;
    uint32_t result=request(w);
    LOCK();
    Job *job=lookup(w->key);
    if (job) {
        finish(job,result);
        job->native=NULL;
    }
    active_workers--;
    UNLOCK();
    dispose(w);
    return 0;
}
static bool launch(Job *job,const char *url,size_t n,uint32_t method,const char *headers,size_t hn,
                   const uint8_t *body,size_t bn,uint32_t timeout) {
    if (active_workers>=SLOTS) return false;
    Worker *w=calloc(1,sizeof(*w));
    if (!w) return false;
    w->key=job->key;
    w->timeout=timeout;
    w->method=method;
    w->wake=CreateEventW(NULL,FALSE,FALSE,NULL);
    w->closed=CreateEventW(NULL,FALSE,FALSE,NULL);
    if (method==6) { wcscpy_s(w->url,8200,L"http"); url+=2; n-=2; }
    size_t offset=method==6 ? 4 : 0;
    for (size_t i=0;i<n;i++) w->url[offset+i]=(WCHAR)url[i];
    for (size_t i=0;i<hn;i++) w->headers[i]=(WCHAR)headers[i];
    if (bn) {
        w->body=malloc(bn);
        if (!w->body) { dispose(w); return false; }
        memcpy(w->body,body,bn); w->body_len=(DWORD)bn;
    }
    HANDLE thread=w->wake && w->closed ? CreateThread(NULL,0,run,w,0,NULL) : NULL;
    if (!thread) { dispose(w); return false; }
    CloseHandle(thread);
    job->native=w;
    active_workers++;
    return true;
}
static void stop(Job *job) {
    Worker *w=job->native;
    if (w) SetEvent(w->wake);
}
static bool transmit(Job *job,bool binary,const uint8_t *data,size_t n) {
    Worker *w=job->native;
    if (!w || w->out) return false;
    w->out=malloc(n ? n : 1);
    if (!w->out) return false;
    if (n) memcpy(w->out,data,n);
    w->out_len=(DWORD)n; w->binary=binary;
    w->flags|=TRANSMIT;
    SetEvent(w->wake);
    return true;
}
