import { htmlReply } from '../live/blood/html.js'
import { readReply, readOpenAIResponse } from '../live/blood/stream.js'

const reduced = matchMedia('(prefers-reduced-motion: reduce)')
const words = typeof Intl.Segmenter === 'function' && new Intl.Segmenter(undefined, { granularity: 'word' })
const pause = ms => new Promise(resolve => setTimeout(resolve, ms))

// A rapid second navigation can join the active exit. The caller that still
// owns the turn removes or reuses the node once its last frame is painted.
function departing(node) {
  const exit = node?.getAnimations().find(a => a.animationName === 'reply-out')
  return exit?.finished.catch(() => {}) // e.g. motion preference changed
}

export function exitReply(node, collapse = false) {
  node.inert = true
  if (!node.dataset.exit) {
    if (collapse) node.style.setProperty('--exit-height', node.getBoundingClientRect().height + 'px')
    node.style.setProperty('--exit-opacity', getComputedStyle(node).opacity)
    node.dataset.exit = collapse ? 'fold' : 'fade'
  }
  return departing(node)
}

export function resetExit(node) {
  delete node.dataset.exit
  node.style.removeProperty('--exit-height')
  node.style.removeProperty('--exit-opacity')
  node.inert = false
}

// Start with small UTF-8 bursts for prose. Bound playback time even for
// large embedded documents. Real callers pass their own async byte source.
export async function* chunks(source, replay, signal, progress, openai = false) {
  // Copying an SSE transcript out of a console can trim its final blank
  // line. Only restore that delimiter in the editor, never on the wire.
  if (openai && source && !source.endsWith('\n\n')) source += source.endsWith('\n') ? '\n' : '\n\n'
  const data = new TextEncoder().encode(source)
  if (!data.length || data.length > (openai ? 8 : 1) * 1048576) throw RangeError('Invalid reply size')
  if (!replay) { yield data; return }
  const lead = Math.min(6, Math.ceil(data.length / 36))
  const body = Math.ceil(data.length / 15)
  const tail = Math.ceil(data.length / 110)
  let offset = 0
  while (offset < data.length) {
    await pause(62)
    signal.throwIfAborted()
    const size = openai ? Math.ceil(data.length / 36)
      : offset < 12 * lead ? lead : data.length - offset <= 2 * body ? tail : body
    const end = Math.min(data.length, offset + size)
    progress(Math.floor(end * 100 / data.length))
    yield data.subarray(offset, end)
    offset = end
  }
}

// Only animate the new suffix. Fold finished runs back into one text node
// in source order, including when motion is disabled during a stream.
function settle(event) {
  const run = event.target
  const node = run.parentNode
  run.className = 'settled'
  while (node?.firstElementChild?.className === 'settled') {
    node.firstChild.appendData(node.firstElementChild.textContent)
    node.firstElementChild.remove()
  }
}

function appendText(node, suffix, burst) {
  if (!suffix) return
  if (!node.firstChild) node.append(document.createTextNode(''))
  if (reduced.matches) {
    // A preference change can precede delivery of animationcancel.
    if (node.childElementCount) node.replaceChildren(document.createTextNode(node.textContent))
    node.firstChild.appendData(suffix)
    return
  }
  const parts = words && suffix.length <= 512
    ? Array.from(words.segment(suffix), part => part.segment)
    : [suffix]
  const stride = Math.ceil(parts.length / (burst ? 12 : 4))
  for (let i = 0; i < parts.length; i += stride) {
    const text = parts.slice(i, i + stride).join('')
    if (node.childElementCount >= 32) {
      node.lastElementChild.firstChild.appendData(text)
      continue
    }
    const run = document.createElement('span')
    run.textContent = text
    run.style.animationDelay = i / stride * (burst ? 18 : 9) + 'ms'
    run.addEventListener('animationend', settle)
    run.addEventListener('animationcancel', settle)
    node.append(run)
  }
}

function mount(node, block, options) {
  const { bytes, signal, lang, dark, onAction } = options
  const card = document.createElement('iframe')
  card.className = 'native-card'
  card.title = block.kind === 'openui' ? 'OpenUI Lang' : 'ChatKit'
  card.src = new URL('card.html', import.meta.url)
  let abort
  return new Promise((resolve, reject) => {
    abort = () => reject(signal.reason)
    signal.addEventListener('abort', abort, { once: true })
    card.onload = async () => {
      try {
        signal.throwIfAborted()
        await card.contentWindow.mountCard({
          bytes, lang, dark, kind: block.kind, text: block.text,
          onAction: action => {
            if (!signal.aborted && card.isConnected && !node.closest('[inert]')) onAction(action)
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
    node.append(card)
  }).finally(() => signal.removeEventListener('abort', abort))
}

// One slot per block, from the opening fence through the final preview.
// Never pass an unfinished payload to either renderer.
export async function renderBlocks(container, input, options) {
  const { bytes, signal, title, dark, sequence, onStage, openai } = options
  const snapshots = input instanceof Response
    ? readOpenAIResponse(bytes, input, { signal })
    : readReply(bytes, input, { signal, openai })
  const elements = []
  let embeds = 0, cursor = 0, shown = 0

  function slot(i, kind) {
    if (elements[i]) return elements[i]
    const node = document.createElement(kind === 'text' ? 'p' : 'div')
    node.className = 'block ' + kind
    if (kind !== 'text') {
      if (++embeds > 8) throw RangeError('Too many embedded previews')
      node.classList.add('pending')
    }
    elements.push(node)
    container.append(node)
    return node
  }

  async function update(blocks, pending) {
    for (let i = cursor; i < blocks.length; ++i) {
      const block = blocks[i]
      // Space out the first few blocks of a single instant response.
      // A streaming source supplies its own cadence.
      if (sequence && i > 0 && i < 4 && !elements[i] && !reduced.matches) {
        await pause(blocks[i - 1].kind === 'html' ? 220 : 135)
      }
      signal.throwIfAborted()
      const node = slot(i, block.kind)
      if (block.kind === 'text') {
        const content = block.text.trim()
        appendText(node, content.slice(shown), sequence)
        shown = content.length
        if (i === blocks.length - 1) break
      } else {
        if (block.kind === 'html') {
          const frame = await htmlReply(block.text, title, dark, options.lang)
          signal.throwIfAborted()
          node.append(frame)
        } else {
          await mount(node, block, options)
          signal.throwIfAborted()
        }
        node.classList.remove('pending')
      }
      shown = 0
      cursor = i + 1
    }
    if (pending) slot(blocks.length, pending)
    onStage?.(pending)
  }
  try {
    container.inert = true
    container.setAttribute('aria-busy', 'true')
    for await (const { blocks, pendingKind, complete } of snapshots) {
      signal.throwIfAborted()
      if (complete && !blocks.some(block => block.text.trim())) throw RangeError('Empty message')
      await update(blocks, pendingKind)
    }
    signal.throwIfAborted()
    container.inert = false
  } catch (err) {
    // Stop reading immediately, but let an inert outgoing preview finish.
    if (signal.aborted) await departing(container.closest('[data-exit]'))
    container.replaceChildren()
    throw err
  } finally {
    container.removeAttribute('aria-busy')
  }
}
