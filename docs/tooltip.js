// One floating label for the documentation toolbar. Keep it outside scrolling
// panels and read the current accessible name after each language change.
export function bindTooltips(selector) {
  const tip = document.createElement('div')
  tip.id = 'doc-tip'
  tip.setAttribute('role', 'tooltip')
  tip.hidden = true
  document.body.append(tip)

  let owner, timer, previousDescription
  function hide() {
    clearTimeout(timer)
    if (!owner) return
    if (!tip.hidden) {
      if (previousDescription) owner.setAttribute('aria-describedby', previousDescription)
      else owner.removeAttribute('aria-describedby')
    }
    tip.hidden = true
    owner = null
  }

  function show() {
    const label = owner?.getAttribute('aria-label')
    if (!label || !owner.getClientRects().length || owner.matches('[aria-expanded="true"], [data-feedback]')) {
      hide()
      return
    }
    tip.textContent = label
    if (owner.dataset.shortcut) {
      const shortcut = document.createElement('kbd')
      shortcut.textContent = owner.dataset.shortcut
      tip.append(shortcut)
    }
    previousDescription = owner.getAttribute('aria-describedby')
    owner.setAttribute('aria-describedby', [previousDescription, tip.id].filter(Boolean).join(' '))
    tip.hidden = false
    position()
  }

  function position() {
    const box = owner.getBoundingClientRect()
    if (box.bottom <= 0 || box.top >= innerHeight) return hide()
    const center = box.left + box.width / 2
    const width = tip.offsetWidth
    const height = tip.offsetHeight
    const left = Math.max(8, Math.min(center - width / 2, document.documentElement.clientWidth - width - 8))
    const above = box.top >= height + 16 + document.querySelector('header').offsetHeight
    const top = above ? box.top - height - 8 : box.bottom + 8
    tip.dataset.side = above ? 'top' : 'bottom'
    tip.style.left = Math.round(left) + 'px'
    tip.style.top = Math.round(Math.min(top, innerHeight - height - 8)) + 'px'
    tip.style.setProperty('--arrow', Math.max(10, Math.min(width - 10, center - left)) + 'px')
  }

  function enter(el, keyboard) {
    const switching = !tip.hidden
    hide()
    owner = el
    if (keyboard) show()
    else timer = setTimeout(show, switching ? 80 : 360)
  }
  function leave() {
    clearTimeout(timer)
    if (tip.hidden) hide()
    else timer = setTimeout(hide, 120)
  }
  for (const el of document.querySelectorAll(selector)) {
    el.addEventListener('pointerenter', event => {
      if (event.pointerType !== 'touch' && event.buttons === 0) enter(el, false)
    })
    el.addEventListener('pointerleave', () => {
      if (owner === el && !el.matches(':focus-visible')) leave()
    })
    el.addEventListener('focus', () => {
      if (el.matches(':focus-visible')) enter(el, true)
    })
    el.addEventListener('blur', () => { if (owner === el) hide() })
  }
  tip.addEventListener('pointerenter', () => clearTimeout(timer))
  tip.addEventListener('pointerleave', leave)
  document.addEventListener('keydown', event => {
    if (event.key === 'Escape' || event.key === 'Enter' || event.key === ' ') hide()
  }, true)
  document.addEventListener('pointerdown', hide, true)
  document.addEventListener('click', hide, true)
  // Tabbing to a control can scroll it into view after the focus event.
  document.addEventListener('scroll', () => {
    if (!tip.hidden && owner.matches(':focus-visible')) position()
    else hide()
  }, true)
  for (const event of ['blur', 'resize', 'hashchange', 'pagehide']) window.addEventListener(event, hide)
}
