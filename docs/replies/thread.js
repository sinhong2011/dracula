import { htmlReply } from '../live/blood/html.js'
import { openReplyStream } from '../live/blood/stream.js'

// Replay UTF-8 bytes, including splits inside a multibyte character.
// Real callers can pass an async iterable of Uint8Array to renderBlocks.
export async function* chunks(source, replay, signal, progress) {
  const data = new TextEncoder().encode(source)
  if (!data.length || data.length > 1048576) throw RangeError('Invalid reply size')
  const size = replay ? Math.ceil(data.length / 42) : data.length
  for (let offset = 0; offset < data.length; offset += size) {
    if (replay) await new Promise(resolve => setTimeout(resolve, 65))
    signal.throwIfAborted()
    const end = Math.min(data.length, offset + size)
    if (replay) progress(Math.floor(end * 100 / data.length))
    yield data.subarray(offset, end)
  }
}

function mount(node, block, options) {
  const { bytes, signal, lang, dark, onAction } = options
  const card = document.createElement('iframe')
  card.className = 'native-card'
  card.title = block.kind === 'openui' ? 'OpenUI Lang' : 'ChatKit'
  card.src = 'card.html'
  return new Promise((resolve, reject) => {
    const abort = () => reject(signal.reason)
    signal.addEventListener('abort', abort, { once: true })
    card.onload = async () => {
      try {
        signal.throwIfAborted()
        await card.contentWindow.mountCard({
          bytes, lang, dark, kind: block.kind, text: block.text,
          onAction: action => {
            if (!signal.aborted && !node.inert && card.isConnected) onAction(action)
          },
          onHeight: value => {
            if (!signal.aborted && Number.isFinite(value)) {
              card.style.height = Math.min(520, Math.max(40, Math.ceil(value))) + 'px'
            }
          }
        })
        resolve()
      } catch (err) { reject(err) }
    }
    card.onerror = () => reject(Error('Card unavailable'))
    node.replaceChildren(card)
  })
}

// Parse and validate once across all chunks. Only the last text block can
// grow. Leave previously mounted content in place as the reply arrives.
export async function renderBlocks(container, input, options) {
  const { bytes, signal, title, dark } = options
  const reader = await openReplyStream(bytes)
  const elements = []
  let embeds = 0
  async function update(blocks, complete) {
    for (const [i, block] of blocks.entries()) {
      signal.throwIfAborted()
      let node = elements[i]
      if (!node) {
        node = document.createElement(block.kind === 'text' ? 'p' : 'div')
        node.className = 'block ' + block.kind
        elements.push(node)
        if (block.kind !== 'text' && ++embeds > 8) throw RangeError('Too many embedded previews')
        if (block.kind === 'html') {
          const frame = await htmlReply(block.text, title, dark)
          signal.throwIfAborted()
          node.append(frame)
        }
        container.append(node)
      }
      if (block.kind === 'text') {
        const content = block.text.trim()
        if (node.textContent !== content) node.textContent = content
      } else if (complete && block.kind !== 'html') {
        await mount(node, block, options)
      }
    }
  }
  try {
    signal.throwIfAborted()
    container.inert = true
    container.setAttribute('aria-busy', 'true')
    for await (const chunk of input) {
      signal.throwIfAborted()
      if (!reader.push(chunk)) throw RangeError('Invalid block')
      await update(reader.blocks(), false)
    }
    signal.throwIfAborted()
    if (!reader.finish()) throw RangeError('Incomplete block')
    const blocks = reader.blocks()
    if (!blocks.some(block => block.text.trim())) throw RangeError('Empty message')
    await update(blocks, true)
    signal.throwIfAborted()
    container.inert = false
  } catch (err) {
    reader.cancel()
    container.replaceChildren()
    throw err
  } finally {
    container.removeAttribute('aria-busy')
    reader.close()
  }
}
