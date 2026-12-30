import { formatTrap } from './trap.js'

const MAX_BYTES = 1 << 20
const MAX_BLOCKS = 64
const kinds = [null, 'text', 'html', 'openui', 'chatkit']
const utf8 = new TextDecoder('utf-8', { fatal: true, ignoreBOM: true })

// Accept message bytes after transport decoding. Blood owns all fence,
// Unicode and widget validation. No block text is inserted into the DOM.
export async function openReplyStream(bytes) {
  const { instance } = await WebAssembly.instantiate(bytes, {})
  let wasm = instance.exports
  wasm.__wasm_call_ctors?.()
  const handle = wasm.reply_stream_open()
  if (!handle) throw Error('Could not open a Blood reply stream')
  let ptr = 0, capacity = 0, tailBytes = 0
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
        if (chunk.byteLength > MAX_BYTES) {
          wasm.reply_stream_cancel(handle)
          return false
        }
        reserve(chunk.byteLength)
        new Uint8Array(wasm.memory.buffer, ptr, chunk.byteLength).set(chunk)
        return Boolean(wasm.reply_stream_push(handle, ptr, chunk.byteLength))
      })
    },
    finish() { return !!wasm && call(() => Boolean(wasm.reply_stream_finish(handle))) },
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
