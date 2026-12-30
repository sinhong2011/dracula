import { formatTrap } from './trap.js'

const MAX_BYTES = 1 << 20
const MAX_SSE_BYTES = 8 << 20
const MAX_BLOCKS = 64
const kinds = [null, 'text', 'html', 'openui', 'chatkit']
const utf8 = new TextDecoder('utf-8', { fatal: true, ignoreBOM: true })

// Accept message bytes after transport decoding. Blood owns all fence,
// Unicode and widget validation. No block text is inserted into the DOM.
export async function openReplyStream(bytes) {
  return openStream(bytes, false)
}

// A separate entry point prevents old WASM builds from treating an event
// stream as raw prose. The transport and reply parser both run in Blood.
export async function openOpenAIStream(bytes) {
  return openStream(bytes, true)
}

async function openStream(bytes, openai) {
  const { instance } = await WebAssembly.instantiate(bytes, {})
  let wasm = instance.exports
  if (openai && (!wasm.reply_stream_openai || !wasm.reply_stream_completed || !wasm.reply_stream_pending)) {
    throw Error('This WASM build does not support OpenAI event streams')
  }
  wasm.__wasm_call_ctors?.()
  const handle = openai ? wasm.reply_stream_openai() : wasm.reply_stream_open()
  if (!handle) throw Error('Could not open a Blood reply stream')
  let ptr = 0, capacity = 0, tailBytes = 0, finished = false
  const cache = []

  function reserve(length) {
    if (length <= capacity && ptr) return
    let size = 1024
    while (size < length) size *= 2
    const next = wasm.blood_alloc(size, 16) >>> 0
    if (!next || next + size > wasm.memory.buffer.byteLength) throw RangeError('Reply buffer unavailable')
    if (ptr) wasm.blood_free(ptr, capacity)
    ptr = next
    capacity = size
  }

  function call(fn) {
    try {
      return fn()
    } catch (error) {
      if (!(error instanceof WebAssembly.RuntimeError)) throw error
      const trap = formatTrap(wasm, error)
      wasm = null
      cache.length = 0
      throw trap
    }
  }

  function snapshot() {
    const count = wasm.reply_stream_count(handle) >>> 0
    if (count > MAX_BLOCKS) throw RangeError('Invalid reply block count')
    if (!count) {
      cache.length = 0
      tailBytes = 0
      return []
    }
    // Only the final prose block may grow. Reuse sealed blocks and decode
    // just its new suffix, even when the same push also completes a widget.
    const start = cache.length - (cache.at(-1)?.kind === 'text' ? 1 : 0)
    for (let i = start; i < count; ++i) {
      const previous = cache[i]
      const offset = previous ? tailBytes : 0
      const info = wasm.reply_stream_read(handle, i, offset, ptr, capacity) >>> 0
      const kind = kinds[info >>> 24]
      const total = info & 0xffffff
      if (!kind || total < offset || total > MAX_BYTES || (previous && kind !== previous.kind)) {
        throw RangeError('Invalid reply block metadata')
      }
      const size = total - offset
      if (!size && previous) continue
      if (size > capacity) {
        reserve(size)
        if ((wasm.reply_stream_read(handle, i, offset, ptr, capacity) >>> 0) !== info) {
          throw Error('Reply changed during read')
        }
      }
      // Reacquire the buffer after each Wasm call, which may grow memory.
      const suffix = utf8.decode(new Uint8Array(wasm.memory.buffer, ptr, size))
      cache[i] = Object.freeze({ kind, text: (previous?.text ?? '') + suffix })
      tailBytes = total
    }
    return cache.slice()
  }

  return {
    push(chunk) {
      if (!wasm) return false
      if (!(chunk instanceof Uint8Array)) throw TypeError('Expected reply bytes as Uint8Array')
      return call(() => {
        if (chunk.byteLength > (openai ? MAX_SSE_BYTES : MAX_BYTES)) {
          wasm.reply_stream_cancel(handle)
          return false
        }
        reserve(chunk.byteLength)
        new Uint8Array(wasm.memory.buffer, ptr, chunk.byteLength).set(chunk)
        return Boolean(wasm.reply_stream_push(handle, ptr, chunk.byteLength))
      })
    },
    finish() {
      finished = !!wasm && call(() => Boolean(wasm.reply_stream_finish(handle)))
      return finished
    },
    // A terminal event closes the transport. The reply still needs finish()
    // to validate its last UTF-8 sequence and closing fence before activation.
    completed() {
      if (!wasm) return false
      return wasm.reply_stream_completed ? call(() => Boolean(wasm.reply_stream_completed(handle))) : finished
    },
    blocks() { return wasm ? call(snapshot) : [] },
    pendingKind() {
      if (!wasm?.reply_stream_pending) return null
      return call(() => kinds[wasm.reply_stream_pending(handle)] ?? null)
    },
    cancel() { if (wasm) call(() => wasm.reply_stream_cancel(handle)) },
    close() {
      if (!wasm) return
      call(() => {
        wasm.reply_stream_close(handle)
        if (ptr) wasm.blood_free(ptr, capacity)
      })
      wasm = null
      cache.length = 0
    },
  }
}

// Input can be an async iterable of decoded reply bytes or OpenAI SSE bytes.
// Only the final snapshot is safe to activate. No parser survives that yield.
export async function* readReply(bytes, input, { signal, openai = false } = {}) {
  signal?.throwIfAborted()
  const stream = await openStream(bytes, openai)
  let final
  function dispose() {
    try {
      if (!final) stream.cancel()
    } finally { stream.close() }
  }
  try {
    signal?.throwIfAborted()
    signal?.addEventListener('abort', dispose, { once: true })
    for await (const chunk of input) {
      signal?.throwIfAborted()
      if (!stream.push(chunk)) throw RangeError('Invalid reply stream')
      if (openai && stream.completed()) break
      yield { blocks: stream.blocks(), pendingKind: stream.pendingKind(), complete: false }
      signal?.throwIfAborted()
    }
    signal?.throwIfAborted()
    if (!stream.finish()) throw RangeError('Incomplete reply stream')
    final = { blocks: stream.blocks(), pendingKind: null, complete: true }
  } finally {
    signal?.removeEventListener('abort', dispose)
    dispose()
  }
  yield final
}

// The caller owns fetch and its credentials. Cancel even a stalled read on
// abort, and stop consuming the socket as soon as Blood sees the terminal event.
export async function* readOpenAIResponse(bytes, response, { signal } = {}) {
  const body = response?.body
  let reader, released = false
  function release() {
    if (released) return
    released = true
    signal?.removeEventListener('abort', release)
    // A cancelled transport may reject or never settle. Drop the lock now.
    const source = reader ?? (!body?.locked ? body : null)
    source?.cancel?.(signal?.reason).catch(() => {})
    reader?.releaseLock()
  }
  async function* chunks() {
    try {
      while (true) {
        const { done, value } = await reader.read()
        signal?.throwIfAborted()
        if (done) return
        yield value
      }
    } finally { release() }
  }
  try {
    signal?.throwIfAborted()
    if (!response?.ok) throw Error('OpenAI request failed (HTTP ' + response?.status + ')')
    const mime = response.headers.get('content-type')?.split(';', 1)[0].trim().toLowerCase()
    if (mime !== 'text/event-stream' || !body) throw TypeError('Expected a text/event-stream response body')
    reader = body.getReader()
    signal?.addEventListener('abort', release, { once: true })
    yield* readReply(bytes, chunks(), { signal, openai: true })
  } finally { release() }
}
