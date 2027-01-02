# Background HTTP and WebSocket jobs

Use [dracula.net](../pkg/dracula_net/net.blood) to stream HTTP response bytes or exchange WebSocket messages without blocking the Blood UI loop. Windows uses asynchronous WinHTTP and macOS 10.15 or later uses NSURLSession. Linux builds accept the package and return `.None` when starting a job.

## Add the service

Run `dracula add net` in a managed app. For a workspace dependency, add `Dep { name: "dracula.net", allow_ffi: true }` to the app manifest. Provide `dracula.net.Host` around code that starts, polls or closes a job.

```blood
fn download(url: str) -> Option<dracula.net.Job> needs { dracula.net.Host } {
    dracula.net.fetch(url, .Get, b"", dracula.net.Options {
        timeout_ms: 15000
        headers: ["Accept: application/json"]
    })
}
```

Choose the destination and credentials in trusted application code. Keep this service out of generated HTML and untrusted page bindings. The API accepts absolute HTTP, HTTPS, WS and WSS URLs with ASCII hosts and percent-encoded paths. Use HTTPS and WSS for private data. The system handles TLS validation. The HTTP client does not follow redirects. A redirect or HTTP error still produces a status event.

## Drive the job

Start a request once, store its job in the window model and poll on the owner thread. Limit the number of events handled per frame. Schedule another tick on `.Pending`. Dispose of the job when the window closes or when it reaches a terminal event. The [loopback example](../tools/net_probe.blood) uses a sleep between polls because it runs outside a UI.

| Operation | Behavior |
| --- | --- |
| `fetch(url)` | Starts a GET. Pass a method, bytes and options for POST, PUT, PATCH or DELETE. GET and HEAD have no request body. |
| `websocket(url)` | Starts the WebSocket handshake. Wait for `.Open` before sending. |
| `job.send_text(text)`, `job.send_binary(bytes)` | Return true when accepted. Only one send may be in flight. If busy, retry on a later tick. |
| `job.poll()` | Returns `.Pending`, an event or a terminal result. HTTP emits `.Status(code)` followed by `.Bytes(data)`. WebSockets emit `.Open`, `.Text(text)` and `.Binary(data)` with complete messages. |
| `job.cancel()`, `job.close()` | Release the slot, discard unread events and abort the underlying transfer. Both are idempotent and future polls return `.Cancelled`. Cancellation is an abort, without a graceful WebSocket close handshake. |

HTTP chunks can split UTF-8 characters or application records. Feed raw bytes into your decoder, for example the [OpenAI SSE decoder](../pkg/dracula/openai_stream.blood). A graceful end produces `.Done`. Treat `.Failed(code)` as terminal and close the job. Code 1 signals a transport failure, 2 a local queue or allocation limit, and 3 an invalid text frame. The OS may report some malformed or oversized frames as transport failures.

A start returns `.None` for unavailable transports, rejected arguments or exhausted slots. A URL accepted for processing can still fail asynchronously. The default timeout is 30 seconds. The allowed range is 1–300,000 milliseconds and the OS interprets it per request or operation. Use an application deadline and call `cancel()` for a whole-job time limit.

## Resource limits

- A process has 32 concurrent slots. A cancelled Windows worker can take a short time to release its resources.
- Each receive queue holds up to 256 events and 4 MiB of payload. A WebSocket message or individual HTTP chunk can be at most 1 MiB. Request bodies can be up to 4 MiB.
- URLs have an 8 KiB limit. The API rejects embedded credentials, fragments and control characters.
- Pass at most 64 header lines, up to 16 KiB total. Header names use ASCII letters, digits and hyphens. Header values use printable ASCII. The transport manages connection, upgrade, host, framing and proxy headers.

## Test on a development machine

With Blood 0.0.30, a native build environment and Python 3 available, run `python tools/net_smoke.py` from a source checkout. The test builds an isolated Blood client against this package, opens an ephemeral loopback server, verifies POST metadata and bytes, and exchanges fragmented text and binary WebSocket messages. The server confirms both the in-progress response and the open socket disconnect before the client exits. No external service is required.
