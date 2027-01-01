import { items, groups, locales, release, bloodVersion } from './catalog.js'
import { bindMenu } from '../menu.js'
import { bindTooltips } from '../tooltip.js'
import { icon, text } from './ui.js'
import { EV, ROLE } from '../live/blood/abi.js'
import { openWindow } from '../live/blood/window.js'
import { renderer } from '../live/blood/render.js'
import { start } from '../live/blood/host.js'

const $ = selector => document.querySelector(selector)
const all = selector => [...document.querySelectorAll(selector)]
const groupOf = item => Object.keys(groups).find(key => groups[key].includes(item.id))
// The order of WASM selectors is stable, even as categories gain new examples.
const displayOrder = Object.values(groups).flat().map(id => items.findIndex(item => item.id === id))
const guideBase = () => '../guide/' + (lang ? locales[lang].toLowerCase() + '/' : '')
const commands = {
  new: 'dracula new MyApp --template minimal\ncd MyApp\ndracula dev',
  git: 'blood pkg add github:sinhong2011/dracula@' + release + ' --path=pkg/dracula --allow-ffi\nblood check --frozen'
}
const mobile = matchMedia('(max-width: 940px)')
const scheme = matchMedia('(prefers-color-scheme: dark)')
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)')
const embedded = document.documentElement.hasAttribute('data-embed')
// frameElement is null outside a same-origin preview. Standalone links keep
// the gallery's own theme and never need access to a different origin.
const frame = embedded ? window.frameElement : null
const docsRoot = frame?.ownerDocument.documentElement
function read(key) {
  try { return localStorage.getItem('dracula-' + key) } catch { return null }
}
function save(key, value) {
  try { localStorage.setItem('dracula-' + key, value) } catch { /* Storage can be disabled. */ }
}
const preferred = new URL(location.href).searchParams.get('lang') || docsRoot?.lang || read('lang')
let lang = Math.max(0, locales.indexOf(preferred))
function darkTheme() {
  if (docsRoot) return docsRoot.classList.contains('dark')
  const pref = read('theme')
  return pref === 'dark' || (pref !== 'light' && scheme.matches)
}
let dark = darkTheme()
let category = 'all', current = -1, method = 'new'
const t = key => text[key][lang].replace('{count}', items.length)
const name = i => items[i].name[lang]
function node(tag, value) {
  const el = document.createElement(tag)
  if (value !== undefined) el.textContent = value
  return el
}
function labelControl(el, value) {
  el.setAttribute('aria-label', value)
}
function pressed(container, active) {
  for (const b of all(container + ' button')) b.setAttribute('aria-pressed', b === active)
}

for (const el of all('[data-icon]')) el.prepend(icon(el.dataset.icon))
const cards = embedded ? [] : items.map(({id}) => {
  const a = node('a')
  a.href = '#' + id
  const thumb = node('div')
  thumb.className = 'thumb'
  const canvas = node('canvas')
  canvas.setAttribute('aria-hidden', 'true')
  thumb.append(canvas)
  a.append(thumb, node('strong'), node('small'))
  return a
})
if (!embedded) $('#grid').append(...displayOrder.map(i => cards[i]))

function navigation() {
  const links = $('#groups')
  const filters = $('#filters')
  links.replaceChildren()
  filters.replaceChildren()
  const overview = node('a')
  overview.id = 'all'
  overview.href = '#'
  overview.append(icon('all'), t('components'))
  links.append(overview)
  for (const [key, ids] of Object.entries({ all: items.map(item => item.id), ...groups })) {
    const filter = node('button', t(key))
    filter.append(node('small', ids.length))
    filter.dataset.filter = key
    filter.onclick = () => { category = key; filterItems() }
    filters.append(filter)
    if (key === 'all') continue

    const details = node('details')
    details.open = true
    const summary = node('summary')
    const count = node('span', ids.length)
    count.className = 'count'
    summary.append(icon(key), t(key), count, icon('caret'))
    details.append(summary)
    for (const id of ids) {
      const i = items.findIndex(item => item.id === id)
      const a = node('a', name(i))
      a.href = '#' + id
      a.dataset.item = i
      details.append(a)
      cards[i].querySelector('strong').textContent = name(i)
      cards[i].querySelector('small').textContent = items[i].summary[lang]
    }
    links.append(details)
  }
  filterItems()
}

function filterItems() {
  const q = $('#query').value.toLowerCase().trim()
  const matches = items.map(item =>
    [...item.name, item.fn, item.id, ...(item.aliases ?? [])].some(s => s.toLowerCase().includes(q)))
  for (const a of all('[data-item]')) a.hidden = !matches[a.dataset.item]
  for (const d of all('#groups details')) {
    d.hidden = !d.querySelector('a:not([hidden])')
    if (q) d.open = true
  }
  cards.forEach((a, i) => {
    a.hidden = !matches[i] || (category !== 'all' && groupOf(items[i]) !== category)
  })
  pressed('#filters', $('button[data-filter="' + category + '"]'))
  $('#side .empty').hidden = matches.some(Boolean)
  $('#overview .empty').hidden = cards.some(a => !a.hidden)
}

let drawerOpener
function drawer(open, opener) {
  const show = mobile.matches && open
  if (show && $('#scrim').hidden) drawerOpener = opener || $('#nav-toggle')
  $('#scrim').hidden = !show
  $('#side').classList.toggle('open', show)
  $('#side').inert = mobile.matches && !show
  $('#nav-toggle').setAttribute('aria-expanded', show)
  $('main').inert = show
  $('.top .brand').inert = $('.tools').inert = show
  if (show && !opener) {
    const link = $('#groups [aria-current]:not([hidden])') || $('#all')
    if (link.parentElement.tagName === 'DETAILS') link.parentElement.open = true
    link.focus({ preventScroll: true })
    link.scrollIntoView({ block: 'nearest' })
  } else if (!show && drawerOpener) {
    drawerOpener.focus({ preventScroll: true })
    drawerOpener = null
  }
}
function focusPage() {
  $(current < 0 ? '#overview h1' : '#heading').focus({ preventScroll: true })
}
function search() {
  drawer(true, document.activeElement === document.body ? $('#search') : document.activeElement)
  $('#query').focus()
  $('#query').select()
}
$('#query').oninput = filterItems
$('#query').onkeydown = e => {
  if (e.key !== 'Enter' || e.isComposing) return
  e.preventDefault()
  $('#groups details a:not([hidden])')?.click()
}
$('#search').onclick = search
$('#nav-toggle').onclick = () => drawer($('#scrim').hidden)
$('#scrim').onclick = () => drawer(false)
$('#groups').onclick = e => {
  const link = e.target.closest('a')
  if (!link) return
  $('#query').value = ''
  category = 'all'
  filterItems()
  drawer(false)
  if (link.hasAttribute('aria-current')) focusPage()
}
mobile.onchange = () => drawer(false)
document.addEventListener('keydown', e => {
  if (embedded || e.defaultPrevented || e.isComposing) return
  if (e.key === 'Escape' && !$('#scrim').hidden) {
    drawer(false)
  }
  if (((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') ||
      (e.key === '/' && !e.target.closest('input, textarea, #surface'))) {
    e.preventDefault()
    search()
  }
})

// Cache the module bytes. Render all index images with one short-lived,
// reduced-motion window. The detail viewer owns its own live input state.
let bytes
function loadModule() {
  return bytes ??= fetch(new URL('./components.wasm', import.meta.url)).then(response => {
    if (!response.ok) throw Error('WASM request failed (' + response.status + ')')
    return response.arrayBuffer()
  })
}
let thumbKey = ''
async function thumbnails() {
  const key = lang + '/' + dark
  if (thumbKey === key) return
  const w = 370, h = 235, scale = 2
  const win = await openWindow(await loadModule(), w, h, true)
  try {
    const wrapper = node('div')
    const base = node('canvas'), ink = node('canvas')
    base.width = ink.width = w * scale
    base.height = ink.height = h * scale
    wrapper.append(base)
    const [, draw] = await renderer(base)
    for (const [i, card] of cards.entries()) {
      win.selectExample(i, lang, dark)
      // Blood can fade in newly mounted controls even with reduced motion.
      const initial = win.step(i * 500)
      if (items[i].id === 'tooltip') {
        // Capture the actual hover state of the Blood button for the index.
        const [x, y, width, height] = initial.controls[0].rect
        win.step(i * 500 + 16, EV.move, 0, Math.round((x + width / 2) * 16), Math.round((y + height / 2) * 16))
      } else if (items[i].id === 'loading-button') {
        // Show the middle row working in the thumbnail, isolated from the live preview.
        const [x, y, width, height] = initial.controls[1].rect
        const cx = Math.round((x + width / 2) * 16), cy = Math.round((y + height / 2) * 16)
        win.step(i * 500 + 16, EV.down, 0, cx, cy)
        win.step(i * 500 + 32, EV.up, 0, cx, cy)
      }
      const frame = win.step(i * 500 + 400)
      draw(frame, w, h, scale, { baseInk: ink.getContext('2d') })
      const canvas = card.querySelector('canvas')
      canvas.width = w * scale
      canvas.height = h * scale
      const ctx = canvas.getContext('2d')
      ctx.drawImage(wrapper.firstChild, 0, 0)
      ctx.drawImage(ink, 0, 0)
      // In the viewer the input is native HTML over Blood's field background.
      for (const { role, name, rect: [x,y,width,height] } of frame.controls) {
        if (role !== ROLE.textField) continue
        ctx.scale(scale, scale)
        ctx.fillStyle = getComputedStyle(card).getPropertyValue('--text')
        ctx.font = '13px ' + getComputedStyle(card).fontFamily
        ctx.textBaseline = 'middle'
        const pad = ['search-field', 'advanced-grid'].includes(items[i].id) ? 2 : 10
        ctx.fillText(name, x + pad, y + height / 2, width - pad * 2)
      }
    }
    thumbKey = lang + '/' + dark
  } finally { win.close() }
}

let live
const savedPlayback = read('playback')
let playback = ['slow', 'off'].includes(savedPlayback) ? savedPlayback : 'auto'
// The spinner can run indefinitely. Stop requesting animation frames when its
// canvas is hidden (including Code and the gallery index), without resetting it.
let visible = true, suspended = false
function syncVisibility() {
  const hiddenSpinner = !visible && $('#surface').dataset.component === 'spinner'
  if (suspended === hiddenSpinner) return
  suspended = hiddenSpinner
  live?.then(host => host.setPlayback(suspended ? 'off' : playback), () => {})
}
new IntersectionObserver(entries => {
  visible = entries.at(-1).isIntersecting
  syncVisibility()
}).observe($('#surface'))

function playbackControls() {
  const mode = reducedMotion.matches && playback === 'slow' ? 'auto' : playback
  pressed('#playback', $('[data-speed="' + mode + '"]'))
  $('[data-speed=slow]').disabled = reducedMotion.matches
  document.documentElement.dataset.playback = mode
}

for (const b of all('[data-speed]')) b.onclick = async () => {
  playback = b.dataset.speed
  save('playback', playback)
  playbackControls()
  if (live && !suspended) (await live).setPlayback(playback)
}
reducedMotion.addEventListener('change', playbackControls)
playbackControls()

async function preview() {
  try {
    const data = await loadModule()
    if (current < 0) return
    // The example may change while its surface stays outside the viewport.
    syncVisibility()
    if (!live) {
      live = start({bytes: data, example: [current, lang, dark], playback: suspended ? 'off' : playback})
      await live
    } else {
      const host = await live
      if (current >= 0) host.selectExample(current, lang, dark)
    }
  } catch (err) {
    console.error(err)
    $('#error').hidden = false
    $('#error').textContent = t('unavailable')
    live = null
  } finally {
    $('#load').hidden = true
  }
}
function mode(value) {
  pressed('#modes', $('[data-mode="' + value + '"]'))
  $('#playback').hidden = $('#sizes').hidden = $('#frame').hidden = value !== 'preview'
  $('#code-view').hidden = value !== 'code'
  if (value === 'preview') fitSizes()
}
function fitSizes() {
  const width = $('#preview').clientWidth
  if (!width) return
  const options = all('[data-size]')
  for (const b of options.slice(1)) {
    b.hidden = (embedded && width <= 510) || parseInt(b.dataset.size, 10) >= width
    if (b.hidden && b.getAttribute('aria-pressed') === 'true') options[0].click()
  }
  $('#sizes').hidden = $('#frame').hidden || options.at(-1).hidden
}
new ResizeObserver(fitSizes).observe($('#preview'))
for (const b of all('[data-mode]')) b.onclick = () => mode(b.dataset.mode)
for (const b of all('[data-size]')) b.onclick = () => {
  pressed('#sizes', b)
  $('.stage').style.width = 'min(100%, ' + b.dataset.size + ')'
}

function install() {
  const fromSource = items[current].mainOnly
  $('#methods').hidden = fromSource
  $('#install-note').hidden = !fromSource
  const setup = $('#setup')
  if (fromSource) {
    $('#install-label').textContent = 'Git · main'
    const win = /Windows/.test(navigator.userAgent)
    const exe = win ? '..\\dracula.exe' : '../dracula'
    $('#commands').textContent = [
      'git clone https://github.com/sinhong2011/dracula.git',
      'cd dracula',
      'cd cli',
      'blood build dracula_cli.main --release --frozen -o ' + exe,
      exe + ' gallery'
    ].join('\n')
    setup.replaceChildren(icon('external'), t('prerequisites'))
    setup.href = guideBase() + 'installation/'
    return
  }
  pressed('#methods', $('[data-method="' + method + '"]'))
  $('#install-label').textContent = method === 'new' ? 'Dracula CLI' : 'Blood · Git'
  $('#commands').textContent = commands[method]
  setup.replaceChildren(icon('external'), t(method === 'new' ? 'prerequisites' : 'permissions'))
  setup.href = guideBase() + (method === 'new' ? 'installation/' : 'package/')
}
for (const b of all('[data-method]')) b.onclick = () => {
  method = b.dataset.method
  install()
}

function highlight(code) {
  const contents = document.createDocumentFragment()
  const pattern = /(\/\/[^\n]*|"(?:\\.|[^"\\])*"|\b(?:let|mut|move|match|if|else|true|false|fn|dracula)\b|\.[A-Z]\w*)/g
  for (const [i, token] of code.split(pattern).entries()) {
    if (i % 2 === 0) contents.append(token)
    else {
      const span = node('span', token)
      span.className = token.startsWith('//') ? 'comment' : token[0] === '"' ? 'string' : 'keyword'
      contents.append(span)
    }
  }
  return contents
}
function detail() {
  const item = items[current]
  $('#surface').dataset.component = item.id
  const role = {
    'radio-group': 'radiogroup', rating: 'radiogroup', 'swatch-picker': 'radiogroup',
    tabs: 'tablist', listbox: 'listbox', 'data-grid': 'grid',
  }[item.id]
  $('#surface').setAttribute('role', role || 'group')
  const output = $('#example-output')
  output.textContent = ''
  output.setAttribute('role', item.id === 'tabs' ? 'tabpanel' : 'status')
  output.removeAttribute('aria-labelledby')
  $('#heading').textContent = name(current)
  $('#code-view code').replaceChildren(highlight(item.code))
  if (embedded) {
    mode('preview')
    preview()
    return
  }
  $('#group').textContent = t(groupOf(item))
  $('#summary').textContent = item.summary[lang]
  $('#hint').textContent = item.hint[lang]
  $('#snippet').replaceChildren(highlight(item.code))
  $('#function').textContent = item.fn
  $('#source').href = item.source
  const directory = lang === 0 ? '' : locales[lang] + '/'
  $('#markdown').href = '../reference/' + directory + item.id + '.md'
  $('#markdown').hreflang = locales[lang]
  $('tbody').replaceChildren(...item.params.map(p => {
    const tr = node('tr')
    for (const label of [p.name, p.type]) {
      const td = node('td')
      td.append(node('code', label))
      tr.append(td)
    }
    tr.append(node('td', p.description[lang]))
    return tr
  }))
  for (const [link, nav, delta, key] of [['#prev', '#before', -1, 'previous'], ['#next', '#after', 1, 'next']]) {
    const n = displayOrder[displayOrder.indexOf(current) + delta]
    const label = items[n] ? name(n) : t('components')
    $(link).href = $(nav).href = '#' + (items[n]?.id ?? '')
    $(nav).replaceChildren(icon($(nav).dataset.icon), label)
    labelControl($(link), t(key) + ' · ' + label)
  }
  for (const a of all('#outline a')) {
    a.dataset.section ??= a.hash.slice(1)
    a.href = '#' + item.id + '/' + a.dataset.section
  }
  install()
  preview()
}

function markdown() {
  const item = items[current]
  const fence = '```'
  return [
    '# Dracula · ' + name(current), item.summary[lang], lang ? item.preview.replace('#', '?lang=' + locales[lang] + '#') : item.preview,
    'Blood ' + bloodVersion + ' · ' + (item.mainOnly ? t('sourceOnly') : release),
    '[Markdown](' + item.markdownByLocale[locales[lang]] + ')',
    '## ' + t('install'), $('#setup').textContent + ' · ' + $('#setup').href,
    fence + 'sh\n' + $('#commands').textContent + '\n' + fence,
    '## ' + t('usage'), item.hint[lang], fence + 'blood\n' + item.code + '\n' + fence,
    t('excerpt'), ...all('#usage a').map(a => a.textContent + ' · ' + a.href),
    '## ' + item.fn,
    fence + 'blood\n' + item.signature + '\n' + fence,
    item.params.map(p => '- `' + p.name + '` (`' + p.type + '`) ' + p.description[lang]).join('\n'),
    $('#source').href
  ].join('\n\n')
}

let noticeTimer
function notify(message) {
  clearTimeout(noticeTimer)
  $('#notification').textContent = message
  noticeTimer = setTimeout(() => { $('#notification').textContent = '' }, 2400)
}
for (const b of all('[data-copy]')) b.onclick = async () => {
  const key = b.dataset.copy
  const value = key === 'page' ? markdown() : key === 'install' ? $('#commands').textContent : items[current].code
  try {
    await navigator.clipboard.writeText(value)
    notify(t('copied'))
  } catch {
    const field = node('textarea')
    field.value = value
    document.body.append(field)
    field.select()
    try { notify(t(document.execCommand('copy') ? 'copied' : 'failed')) }
    finally { field.remove(); b.focus() }
  }
}

function outline() {
  if (current < 0) return
  const links = all('#outline a')
  const active = links.filter(a => document.getElementById(a.dataset.section).getBoundingClientRect().top <= 110).pop()
  const atEnd = window.innerHeight + window.scrollY >= document.documentElement.scrollHeight - 2
  for (const a of links) {
    if (a === (atEnd ? links.at(-1) : active || links[0])) a.setAttribute('aria-current', 'location')
    else a.removeAttribute('aria-current')
  }
}
function route(translate = false) {
  const [id, section] = location.hash.slice(1).split('/')
  const index = items.findIndex(item => item.id === id)
  const changed = current !== index
  current = index
  document.title = (current < 0 ? t('components') : name(current)) + ' · Dracula'
  if (embedded) {
    $('#detail').hidden = false
    $('#open-preview').href = './?lang=' + locales[lang] + (current < 0 ? '' : '#' + id)
    $('#error').hidden = current >= 0
    if (current < 0) {
      $('#load').hidden = true
      $('#error').textContent = t('unavailable')
    } else if (changed || translate) detail()
    return
  }
  const guide = guideBase()
  for (const anchor of all('a[data-t="showcase"]')) anchor.href = guide + 'showcase/'
  for (const anchor of all('a[data-t="docs"]')) {
    anchor.href = guide + (current < 0 ? '' : 'components/' + id + '/')
  }
  $('.tools .primary').href = guide + 'installation/'
  $('#overview').hidden = current >= 0
  $('#detail').hidden = $('#outline').hidden = current < 0
  $('#groups [aria-current]')?.removeAttribute('aria-current')
  const link = current < 0 ? $('#all') : $('[data-item="' + current + '"]')
  if (changed && link.hidden) {
    $('#query').value = ''
    filterItems()
  }
  link.setAttribute('aria-current', 'page')
  if (link.parentElement.tagName === 'DETAILS') link.parentElement.open = true
  if (current < 0) {
    thumbnails().catch(err => {
      console.error(err)
      notify(t('unavailable'))
      for (const thumb of all('.thumb')) thumb.hidden = true
    })
  } else if (changed || translate) {
    if (changed) mode('preview')
    detail()
  }
  if (!translate) {
    if (changed) focusPage()
    const target = all('#detail section').find(el => el.id === section)
    if (target) target.scrollIntoView()
    else window.scrollTo(0, 0)
  }
  if (current >= 0 && !mobile.matches) {
    const side = $('#side')
    const rect = link.getBoundingClientRect()
    if (rect.bottom > innerHeight || rect.top < side.getBoundingClientRect().top) {
      side.scrollTop += rect.top - innerHeight / 2
    }
  }
  outline()
}
function theme() {
  document.documentElement.dataset.theme = dark ? 'dark' : 'light'
  $('#theme').replaceChildren(icon(dark ? 'sun' : 'moon'))
  labelControl($('#theme'), t(dark ? 'light' : 'dark'))
}
function translate() {
  document.documentElement.lang = locales[lang]
  for (const option of all('#locales button')) {
    const selected = option.lang === locales[lang]
    option.setAttribute('aria-checked', selected)
    if (selected) {
      $('#lang span').textContent = option.dataset.short
      labelControl($('#lang'), t('language') + ' · ' + option.textContent)
    }
  }
  for (const el of all('[data-t]')) el.textContent = t(el.dataset.t)
  for (const el of all('[data-label]')) labelControl(el, t(el.dataset.label))
  $('#query').placeholder = t('filter')
  const index = lang ? 'llms.' + locales[lang] + '.txt' : 'llms.txt'
  $('#llms-index').href = '../' + index
  $('#llms-index span').textContent = index
  theme()
  if (embedded) {
    labelControl($('#open-preview'), ['Open in gallery', '在元件庫開啟', '在组件库中打开'][lang])
    labelControl($('#reset-preview'), ['Reset preview', '重設預覽', '重置预览'][lang])
  } else navigation()
  route(true)
}
function changeTheme(next) {
  if (dark === next) return
  dark = next
  theme()
  if (current < 0) route(true)
  else preview()
}
$('#theme').onclick = () => {
  changeTheme(!dark)
  save('theme', dark ? 'dark' : 'light')
}
function syncTheme() {
  changeTheme(darkTheme())
}
if (embedded) {
  $('#reset-preview').onclick = async () => {
    // Restart just the Blood window, keeping the selected width and playback.
    const stop = await live?.catch(() => null)
    if (!stop || !$('#error').hidden) return location.reload()
    stop()
    live = null
    detail()
  }
  if (frame) {
    // Keep dynamic theme changes in place without resetting the active example.
    const observer = new MutationObserver(syncTheme)
    const follow = () => observer.observe(docsRoot, { attributes: true, attributeFilter: ['class'] })
    follow()
    window.addEventListener('pagehide', () => observer.disconnect())
    window.addEventListener('pageshow', follow)
    new ResizeObserver(() => {
      const height = $('#preview').offsetHeight
      if (height) frame.style.height = height + 'px'
    }).observe($('#preview'))
  }
}
scheme.addEventListener('change', syncTheme)
window.addEventListener('storage', syncTheme)
window.addEventListener('pageshow', e => { if (e.persisted) syncTheme() })
bindMenu($('#language'), option => {
  lang = locales.indexOf(option.lang)
  save('lang', locales[lang])
  const url = new URL(location.href)
  url.searchParams.set('lang', locales[lang])
  history.replaceState(null, '', url)
  translate()
})
window.addEventListener('hashchange', () => route())
$('#outline').onclick = e => {
  if (e.target.closest('a')?.hash === location.hash) route()
}
if (!embedded) window.addEventListener('scroll', outline, { passive: true })
translate()
bindTooltips('.icon, #lang, #sizes button, #modes button, #playback button')
if (location.hash.includes('/')) route()
