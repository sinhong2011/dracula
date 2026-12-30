// This script belongs only to a bundled, trusted AppPage.
(() => {
  'use strict'
  const style = document.getElementById('dracula-style')
  const script = document.getElementById('dracula-script')
  let root = document.getElementById('dracula-root')
  const shell = root.cloneNode(false)
  let html = root.innerHTML, js = script.textContent, dispose

  // Compile before touching the running application. Inline script nodes
  // work under the app's CSP without enabling string evaluation.
  function compile(source) {
    const node = document.createElement('script')
    node.textContent = 'document.currentScript.mount = function(root, dracula, signal) {\n' + source + '\n}'
    try {
      document.head.append(node)
      if (typeof node.mount !== 'function') throw new SyntaxError('Could not compile the bundled script')
      return node.mount
    } finally { node.remove() }
  }

  function mount(start, element) {
    const controller = new AbortController()
    const { signal } = controller
    function invoke(host, type, name, input, options) {
      const caller = options?.signal
      const send = combined => host[type](name, input, { ...options, signal: combined })
      if (!caller || caller === signal || signal.aborted) return send(signal)
      if (caller.aborted) return send(caller)
      if (AbortSignal.any) return send(AbortSignal.any([signal, caller]))

      // Older WebKit lacks AbortSignal.any. Also detach after completion,
      // since a caller may share one signal across many short requests.
      const pair = new AbortController()
      const abort = event => pair.abort(event.target.reason)
      const release = () => {
        signal.removeEventListener('abort', abort)
        caller.removeEventListener('abort', abort)
      }
      caller.addEventListener('abort', abort, { once: true })
      signal.addEventListener('abort', abort, { once: true })
      try {
        const result = send(pair.signal)
        ;(type === 'stream' ? result.result : result).then(release, release)
        return result
      } catch (error) {
        release()
        throw error
      }
    }
    function subscribe(host, name, fn) {
      if (signal.aborted) return () => {}
      if (typeof fn !== 'function') throw new TypeError('Expected an event handler')
      const off = host.on(name, data => fn(data))
      signal.addEventListener('abort', off, { once: true })
      return () => { signal.removeEventListener('abort', off); off() }
    }
    const api = Object.freeze({
      call: (...args) => invoke(window.dracula, 'call', ...args),
      stream: (...args) => invoke(window.dracula, 'stream', ...args),
      on: (...args) => subscribe(window.dracula, ...args),
      plugin(name) {
        const client = window.dracula.plugin(name)
        return Object.freeze({
          call: (...args) => invoke(client, 'call', ...args),
          on: (...args) => subscribe(client, ...args)
        })
      }
    })
    let cleanup
    try { cleanup = start(element, api, signal) }
    catch (error) { controller.abort(); throw error }
    return () => {
      if (signal.aborted) return
      controller.abort()
      if (typeof cleanup === 'function') {
        try { cleanup() } catch (error) { console.error(error) }
      }
    }
  }

  const keyed = element => [element, ...element.querySelectorAll('[id],[data-key],[data-dracula-key]')]
  const key = el => [el.localName, el.type, el.dataset?.draculaKey || el.dataset?.key || el.id].join(':')
  function remember() {
    const fields = new Map()
    for (const el of keyed(root)) {
      const state = { x: el.scrollLeft, y: el.scrollTop, focus: el === document.activeElement }
      if (el.matches('select')) state.options = new Set([...el.selectedOptions].map(option => option.value))
      else if (el.matches('input[type=checkbox], input[type=radio]')) state.checked = el.checked
      else if (el.matches('input, textarea') && !['file','password','hidden'].includes(el.type)) {
        state.value = el.value
        if (el.selectionStart != null) state.selection = [el.selectionStart, el.selectionEnd, el.selectionDirection]
      }
      fields.set(key(el), state)
    }
    const x = window.scrollX, y = window.scrollY
    return () => {
      for (const el of keyed(root)) {
        const state = fields.get(key(el))
        if (!state) continue
        if (state.options) {
          for (const option of el.options) option.selected = state.options.has(option.value)
        }
        if ('checked' in state) el.checked = state.checked
        if ('value' in state) el.value = state.value
        if (state.focus) el.focus({ preventScroll: true })
        if (state.selection) el.setSelectionRange(...state.selection)
        el.scrollLeft = state.x
        el.scrollTop = state.y
      }
      window.scrollTo(x, y)
    }
  }

  function apply(next) {
    if (!next || ['html', 'css', 'js'].some(field => typeof next[field] !== 'string')) {
      throw new TypeError('Expected a complete web snapshot')
    }
    const fresh = shell.cloneNode(false)
    fresh.innerHTML = next.html
    // HTML serialization normalizes quotes and whitespace on the first load.
    const markup = fresh.innerHTML
    if (dispose && markup === html && next.js === js) {
      if (style.textContent !== next.css) style.textContent = next.css
      return true
    }
    const start = compile(next.js)
    const restore = remember()
    const old = root, css = style.textContent
    old.replaceWith(fresh)
    root = fresh
    style.textContent = next.css
    let release
    try {
      restore()
      release = mount(start, root)
      restore()
    } catch (error) {
      release?.()
      fresh.replaceWith(old)
      root = old
      style.textContent = css
      restore()
      throw error
    }
    dispose?.()
    dispose = release
    html = markup
    js = next.js
    script.textContent = js
    return true
  }

  window.addEventListener('pagehide', () => dispose?.(), { once: true })
  try { dispose = mount(compile(js), root) }
  finally {
    if (typeof window.__draculaLive === 'function') window.__draculaLive(apply)
  }
})()
