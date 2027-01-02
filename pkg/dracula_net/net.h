// Transport callbacks only publish owned bytes. A generation key prevents late
// events after cancellation from reaching another transfer in the same slot.
#include <stdint.h>
#include <stdbool.h>
#include <stdlib.h>
#include <string.h>
#ifdef _WIN32
static SRWLOCK net_mutex = SRWLOCK_INIT;
#define LOCK() AcquireSRWLockExclusive(&net_mutex)
#define UNLOCK() ReleaseSRWLockExclusive(&net_mutex)
#define equal_name(a,b,n) (!_strnicmp(a,b,n))
#else
#include <pthread.h>
#include <strings.h>
static pthread_mutex_t net_mutex = PTHREAD_MUTEX_INITIALIZER;
#define LOCK() pthread_mutex_lock(&net_mutex)
#define UNLOCK() pthread_mutex_unlock(&net_mutex)
#define equal_name(a,b,n) (!strncasecmp(a,b,n))
#endif

enum { N_STATUS=1, N_BYTES, N_OPEN, N_TEXT, N_BINARY, N_DONE, N_ERROR, N_CANCEL };
enum { N_TRANSPORT=1, N_LIMIT, N_BAD_TEXT };
enum { SLOTS=32, MAX_FRAME=1024*1024, MAX_BUFFER=4*MAX_FRAME };
typedef struct Message {
    struct Message *next;
    uint32_t kind, code;
    size_t size;
    unsigned char data[];
} Message;
typedef struct {
    uint64_t key;
    void *native;
    Message *head, *tail;
    size_t bytes, count;
    uint32_t end, error;
    bool ready, sending;
} Job;

static Job pool[SLOTS];
static uint64_t serial;
static Job *lookup(uint64_t key) {
    Job *j = &pool[key % SLOTS];
    return key && j->key == key ? j : NULL;
}
static Job *reserve(void) {
    for (unsigned i=0; i<SLOTS; ++i) if (!pool[i].key) {
        pool[i].key = (++serial * SLOTS) + i;
        return &pool[i];
    }
    return NULL;
}
static void finish(Job *j, uint32_t error) {
    if (j && !j->end) {
        j->end = error ? N_ERROR : N_DONE;
        j->error = error;
    }
}
static bool emit(Job *j, uint32_t kind, uint32_t code, const void *data, size_t n) {
    if (!j || j->end) return false;
    if (n > MAX_FRAME || j->bytes+n > MAX_BUFFER || j->count >= 256) {
        finish(j, N_LIMIT);
        return false;
    }
    Message *message = malloc(sizeof(*message)+n);
    if (!message) { finish(j, N_LIMIT); return false; }
    message->kind=kind; message->code=code; message->size=n; message->next=NULL;
    if (n) memcpy(message->data,data,n);
    if (j->tail) j->tail->next=message;
    else j->head=message;
    j->tail=message;
    j->count++;
    j->bytes+=n;
    if (kind==N_OPEN) j->ready=true;
    return true;
}
static void drop(Job *j) {
    Message *m=j->head;
    j->bytes-=m->size; --j->count;
    j->head=m->next;
    if (!j->head) j->tail=NULL;
    free(m);
}

uint32_t dracula_net_peek(uint64_t key, uint64_t *info, size_t count) {
    if (count!=2) return N_CANCEL;
    LOCK();
    Job *j=lookup(key);
    Message *m=j ? j->head : NULL;
    uint32_t kind=m ? m->kind : j ? j->end : N_CANCEL;
    info[0]=m ? m->code : j ? j->error : 0;
    info[1]=m ? m->size : 0;
    UNLOCK();
    return kind;
}
bool dracula_net_pop(uint64_t key, uint8_t *out, size_t n) {
    LOCK();
    Job *j=lookup(key);
    bool ok=j && j->head && j->head->size==n;
    if (ok) {
        if (n) memcpy(out,j->head->data,n);
        drop(j);
    }
    UNLOCK();
    return ok;
}

// Shared validation runs even when a caller invokes the Host service directly.
static const char *methods[]={"GET","POST","PUT","PATCH","DELETE","HEAD","GET"};
static bool valid(const char *url,size_t n,uint32_t method,const char *headers,size_t hn,
                  size_t bn,uint32_t timeout) {
    if (!n || n>8192 || method>6 || hn>16384 || bn>MAX_BUFFER || timeout<1 || timeout>300000)
        return false;
    if (bn && (method==0 || method>=5)) return false;
    const char *plain=method==6 ? "ws://" : "http://";
    const char *secure=method==6 ? "wss://" : "https://";
    size_t host=strlen(plain);
    if (n<=host || memcmp(url,plain,host)) {
        host=strlen(secure);
        if (n<=host || memcmp(url,secure,host)) return false;
    }
    if (url[host]=='/' || url[host]=='?') return false;
    bool in_host=true;
    for (size_t i=host;i<n;i++) {
        if (url[i]=='/' || url[i]=='?') in_host=false;
        if ((in_host && url[i]=='@') || url[i]=='\\' || url[i]=='#' ||
            (unsigned char)url[i]<=32 || (unsigned char)url[i]>=127) return false;
    }
    static const char *blocked[]={"Host","Content-Length","Transfer-Encoding","Connection",
        "Upgrade","Proxy-Authorization","Proxy-Connection","Sec-WebSocket-"};
    for (size_t i=0;i<hn;) {
        size_t start=i;
        while (i<hn && headers[i]!=':') {
            char c=headers[i++];
            if (!(c=='-' || (c>='0' && c<='9') || (c>='A' && c<='Z') || (c>='a' && c<='z')))
                return false;
        }
        if (i==start || i==hn) return false;
        for (size_t k=0;k<sizeof(blocked)/sizeof(*blocked);k++) {
            size_t len=strlen(blocked[k]);
            if ((len==i-start || (blocked[k][len-1]=='-' && i-start>=len)) &&
                equal_name(headers+start,blocked[k],len)) return false;
        }
        i++;
        while (i<hn && headers[i]!='\r') {
            unsigned char c=(unsigned char)headers[i++];
            if (c<32 || c>=127) return false;
        }
        if (i+2>hn || headers[i+1]!='\n') return false;
        i+=2;
    }
    return true;
}

static bool launch(Job *,const char *,size_t,uint32_t,const char *,size_t,const uint8_t *,size_t,uint32_t);
static void stop(Job *);
static bool transmit(Job *,bool,const uint8_t *,size_t);

uint64_t dracula_net_begin(const char *url,size_t n,uint32_t method,const char *headers,size_t hn,
                           const uint8_t *body,size_t bn,uint32_t timeout) {
    if (!valid(url,n,method,headers,hn,bn,timeout)) return 0;
    LOCK();
    Job *j=reserve();
    if (j && !launch(j,url,n,method,headers,hn,body,bn,timeout)) memset(j,0,sizeof(*j));
    uint64_t key=j ? j->key : 0;
    UNLOCK();
    return key;
}
bool dracula_net_send(uint64_t key,bool binary,const uint8_t *data,size_t n) {
    if (n>MAX_FRAME) return false;
    LOCK();
    Job *j=lookup(key);
    bool sent=j && j->ready && !j->sending && !j->end && transmit(j,binary,data,n);
    if (sent) j->sending=true;
    UNLOCK();
    return sent;
}
void dracula_net_close(uint64_t key) {
    LOCK();
    Job *j=lookup(key);
    if (j) {
        stop(j);
        while (j->head) drop(j);
        memset(j,0,sizeof(*j));
    }
    UNLOCK();
}
