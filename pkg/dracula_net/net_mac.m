#import <Foundation/Foundation.h>
#include "net.h"

static NSString *ascii(const char *s, size_t n) {
    return [[NSString alloc] initWithBytes:s length:n encoding:NSASCIIStringEncoding];
}
static void complete(uint64_t key, uint32_t error) {
    LOCK();
    finish(lookup(key),error);
    UNLOCK();
}
static bool publish(uint64_t key,uint32_t kind,uint32_t code,NSData *data) {
    LOCK();
    bool ok=emit(lookup(key),kind,code,data.bytes,data.length);
    UNLOCK();
    return ok;
}

API_AVAILABLE(macos(10.15))
@interface DraculaNetwork : NSObject <NSURLSessionDataDelegate, NSURLSessionWebSocketDelegate>
@property uint64_t key;
@end
@implementation DraculaNetwork
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
 willPerformHTTPRedirection:(NSHTTPURLResponse *)response newRequest:(NSURLRequest *)request
 completionHandler:(void (^)(NSURLRequest *))reply {
    reply(nil);
}
- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task
 didReceiveResponse:(NSURLResponse *)response completionHandler:(void (^)(NSURLSessionResponseDisposition))reply {
    NSHTTPURLResponse *http=(NSHTTPURLResponse *)response;
    reply(publish(self.key,N_STATUS,(uint32_t)http.statusCode,nil) ? NSURLSessionResponseAllow : NSURLSessionResponseCancel);
}
- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveData:(NSData *)data {
    if (!publish(self.key,N_BYTES,0,data)) [task cancel];
}
- (void)read:(NSURLSessionWebSocketTask *)socket {
    [socket receiveMessageWithCompletionHandler:^(NSURLSessionWebSocketMessage *msg,NSError *err) {
        if (err) {
            complete(self.key,socket.closeCode==NSURLSessionWebSocketCloseCodeNormalClosure ? 0 : N_TRANSPORT);
            [socket cancel];
            return;
        }
        bool text=msg.type==NSURLSessionWebSocketMessageTypeString;
        NSData *data=text ? [msg.string dataUsingEncoding:NSUTF8StringEncoding] : msg.data;
        if (publish(self.key,text ? N_TEXT : N_BINARY,0,data)) [self read:socket];
        else [socket cancel];
    }];
}
- (void)URLSession:(NSURLSession *)session webSocketTask:(NSURLSessionWebSocketTask *)socket
 didOpenWithProtocol:(NSString *)protocol {
    if (publish(self.key,N_OPEN,0,nil)) [self read:socket];
    else [socket cancel];
}
- (void)URLSession:(NSURLSession *)session webSocketTask:(NSURLSessionWebSocketTask *)socket
 didCloseWithCode:(NSURLSessionWebSocketCloseCode)code reason:(NSData *)reason {
    complete(self.key,code==NSURLSessionWebSocketCloseCodeNormalClosure ? 0 : N_TRANSPORT);
    [session finishTasksAndInvalidate];
}
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    complete(self.key,error ? N_TRANSPORT : 0);
    [session finishTasksAndInvalidate];
}
@end

static bool launch(Job *job,const char *url,size_t n,uint32_t method,const char *headers,size_t hn,
                   const uint8_t *body,size_t bn,uint32_t timeout) {
    if (@available(macOS 10.15,*)) {
        NSURL *target=[NSURL URLWithString:ascii(url,n)];
        if (!target.host.length || target.user || target.password) return false;
        NSMutableURLRequest *request=[NSMutableURLRequest requestWithURL:target];
        request.HTTPMethod=[NSString stringWithUTF8String:methods[method]];
        request.timeoutInterval=(double)timeout / 1000;
        if (bn) request.HTTPBody=[NSData dataWithBytes:body length:bn];
        for (NSString *line in [ascii(headers,hn) componentsSeparatedByString:@"\r\n"]) {
            if (!line.length) continue;
            NSUInteger sep=[line rangeOfString:@":"].location;
            [request addValue:[[line substringFromIndex:sep+1] stringByTrimmingCharactersInSet:
                NSCharacterSet.whitespaceCharacterSet] forHTTPHeaderField:[line substringToIndex:sep]];
        }
        NSURLSessionConfiguration *config=NSURLSessionConfiguration.ephemeralSessionConfiguration;
        config.HTTPShouldSetCookies=NO;
        config.URLCredentialStorage=nil;
        config.URLCache=nil;
        DraculaNetwork *delegate=[DraculaNetwork new];
        delegate.key=job->key;
        NSURLSession *session=[NSURLSession sessionWithConfiguration:config delegate:delegate delegateQueue:nil];
        NSURLSessionTask *task;
        if (method==6) {
            NSURLSessionWebSocketTask *ws=[session webSocketTaskWithRequest:request];
            ws.maximumMessageSize=MAX_FRAME;
            task=ws;
        } else task=[session dataTaskWithRequest:request];
        if (!task) { [session invalidateAndCancel]; return false; }
        job->native=(void *)CFBridgingRetain(task);
        [task resume];
        return true;
    }
    return false;
}
static void stop(Job *job) {
    NSURLSessionTask *task=CFBridgingRelease(job->native);
    [task cancel];
}
static bool transmit(Job *job,bool binary,const uint8_t *data,size_t n) {
    if (@available(macOS 10.15,*)) {
        uint64_t key=job->key;
        NSURLSessionWebSocketTask *task=(__bridge NSURLSessionWebSocketTask *)job->native;
        NSURLSessionWebSocketMessage *msg;
        if (binary) msg=[[NSURLSessionWebSocketMessage alloc] initWithData:[NSData dataWithBytes:data length:n]];
        else {
            NSString *s=[[NSString alloc] initWithBytes:data length:n encoding:NSUTF8StringEncoding];
            if (!s) return false;
            msg=[[NSURLSessionWebSocketMessage alloc] initWithString:s];
        }
        [task sendMessage:msg completionHandler:^(NSError *error) {
            LOCK();
            Job *current=lookup(key);
            if (current) current->sending=false;
            if (error) finish(current,N_TRANSPORT);
            UNLOCK();
            if (error) [task cancel];
        }];
        return true;
    }
    return false;
}
