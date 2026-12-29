// Shared keyboard and focus behavior for choice menus and link menus.
// Keep links usable as a native disclosure before JavaScript has loaded.
export function bindMenu(root, onSelect) {
  const trigger = root.querySelector('summary')
  const panel = root.querySelector('[role="menu"]')
  const items = Array.from(panel.children)
  for (const item of items) item.tabIndex = -1

  function close(restore = false) {
    if (!root.open) return
    root.open = false
    trigger.setAttribute('aria-expanded', 'false')
    if (restore) trigger.focus({ preventScroll: true })
  }

  function open(item) {
    root.open = true
    trigger.setAttribute('aria-expanded', 'true')
    const target = item || panel.querySelector('[aria-checked="true"]') || items[0]
    target.focus({ preventScroll: true })
  }

  trigger.addEventListener('click', event => {
    event.preventDefault()
    if (root.open) close(true)
    else open()
  })
  panel.addEventListener('click', event => {
    const item = event.target.closest('[role^="menuitem"]')
    if (!item) return
    close(true)
    onSelect?.(item)
  })
  root.addEventListener('keydown', event => {
    if (event.altKey || event.ctrlKey || event.metaKey || event.isComposing) return
    const index = items.indexOf(event.target)
    if (!root.open && !['ArrowDown', 'ArrowUp'].includes(event.key)) return
    switch (event.key) {
      case 'ArrowDown': open(items[(index + 1) % items.length]); break
      case 'ArrowUp': open(index <= 0 ? items.at(-1) : items[index - 1]); break
      case 'Home': open(items[0]); break
      case 'End': open(items.at(-1)); break
      case 'Escape': close(true); break
      case 'Tab':
        close(true)
        return
      case ' ':
        if (index < 0 || items[index].tagName !== 'A') return
        items[index].click()
        break
      default: return
    }
    event.preventDefault()
    event.stopPropagation()
  })
  const dismiss = event => {
    if (!root.contains(event.target)) close()
  }
  document.addEventListener('pointerdown', dismiss, true)
  document.addEventListener('focusin', dismiss)
  window.addEventListener('blur', () => close())
  window.addEventListener('pagehide', () => close())
}
