import { htmlReply } from '../live/blood/html.js'
import { start } from '../live/blood/host.js'

const $ = s => document.querySelector(s)
const locales = ['en', 'zh-Hant', 'zh-Hans']
const locale = new URLSearchParams(location.search).get('lang') || navigator.language
const lang = locales.includes(locale) ? locale : /^zh/i.test(locale) ? (/CN|Hans/i.test(locale) ? 'zh-Hans' : 'zh-Hant') : 'en'
const t = (...choices) => choices[locales.indexOf(lang)]
const title = t('Visual replies', '對話中的生成式介面', '对话中的生成式界面')
document.documentElement.lang = lang
document.title = title + ' · Dracula'
$('h1').textContent = title
$('#intro').textContent = t('Edit a reply or paste your own. Everything renders locally in this tab.', '修改範例或貼上模型回覆。所有內容都在這個分頁內渲染。', '修改示例或粘贴模型回复。所有内容都在这个标签页内渲染。')
$('#input-label').textContent = t('Model output', '模型輸出', '模型输出')
$('#reset').textContent = t('Reset sample', '重設範例', '重置示例')
$('#apply').textContent = t('Render reply', '顯示回覆', '显示回复')
$('#shortcut').textContent = (/Mac/.test(navigator.platform) ? '⌘' : 'Ctrl') + ' + Enter'
$('#prompt').textContent = t('How much did we get done this week?', '這週完成了多少工作？', '本周完成了多少工作？')
$('#gallery').textContent = t('Components', '元件', '组件')
$('#gallery').href += '?lang=' + lang
$('#guide').textContent = t('Guide ↗', '指南 ↗', '指南 ↗')
$('#theme').ariaLabel = t('Dark theme', '深色模式', '深色模式')
$('#locale a[href="?lang=' + lang + '"]').setAttribute('aria-current', 'page')
const days = t(['Mon','Tue','Wed','Thu','Fri'], ['週一','週二','週三','週四','週五'], ['周一','周二','周三','周四','周五'])
const tasks = t('Tasks completed', '已完成任務', '已完成任务')
const compare = t('Compare weeks', '比較兩週', '比较两周')
const summary = t('48 tasks completed this week', '這週完成 48 項任務', '本周完成 48 项任务')
const note = t('Up 20% from last week', '比上週多 20%', '比上周多 20%')
const examples = {
  html: `<style>
body { margin: 20px }
header, li { display: flex; align-items: center; gap: var(--spacing-related) }
strong { font-size: 28px; letter-spacing: -.04em }
small { margin-left: auto; color: var(--success) }
ul { padding: 0; margin: 14px 0 }
li { margin: 7px 0; font-size: 13px }
span { width: 32px; color: var(--muted-foreground) }
i { flex: 1; background: var(--fill-active); border-radius: var(--radius-sm) }
b { display: block; height: 14px; border-radius: inherit; background: var(--chart-2) }
em { width: 22px; text-align: right; font: 13px var(--font-mono) }
details { color: var(--muted-foreground); font-size: 13px }
</style>
<header><strong>48</strong>${tasks}<small>↑ 20%</small></header>
<ul>
${[8,11,7,13,9].map((n,i)=>`  <li><span>${days[i]}</span><i><b style="width:${Math.round(n/13*100)}%"></b></i><em>${n}</em></li>`).join('\n')}
</ul>
<details><summary>${compare}</summary>${t('40 last week, 48 this week.', '上週 40 項，這週 48 項。', '上周 40 项，本周 48 项。')}</details>`,
  openui: `root = Card([title, progress, detail, compare])
title = TextContent("${summary}", "large-heavy")
progress = Progress(0.8)
detail = TextContent("${note}")
compare = Button("${compare}", @ToAssistant("Compare weeks"))`,
  chatkit: JSON.stringify({type:'Card', children:[
    {type:'Title',value:summary},
    {type:'Badge',label:'+20%'},
    {type:'Text',value:note},
    {type:'Button', label:compare, onClickAction:{type:'tasks.compare',payload:{weeks:2}}}
  ]}, null, 2)
}
const draft = { ...examples }
const source = $('#source')
const frame = $('#visual')
const surface = $('#surface')
const error = $('#error')
let dark = matchMedia('(prefers-color-scheme: dark)').matches
let native, revision = 0
let mode = Object.hasOwn(examples, location.hash.slice(1)) ? location.hash.slice(1) : 'html'
const loadNative = () => fetch('replies.wasm').then(r => {
  if (!r.ok) throw Error('WASM unavailable')
  return start({bytes:r.arrayBuffer()})
})

async function render() {
  const id = ++revision
  const html = mode === 'html'
  const text = source.value
  draft[mode] = text
  document.documentElement.classList.toggle('dark', dark)
  $('#theme').ariaPressed = String(dark)
  frame.hidden = !html
  frame.replaceChildren()
  surface.hidden = html
  error.hidden = true
  $('#note').textContent = html
    ? t('Isolated HTML with inline CSS. Scripts and remote resources are disabled.', '隔離預覽支援 HTML 與內嵌 CSS，已停用腳本和外部資源。', '隔离预览支持 HTML 和内嵌 CSS，已停用脚本和外部资源。')
    : t('Native Dracula controls in WebAssembly. Click a button to inspect its action.', '由 Dracula 的 WebAssembly 版本繪製原生元件。點擊按鈕可查看回傳的動作。', '由 Dracula 的 WebAssembly 版本绘制原生组件。点击按钮可查看返回的操作。')
  try {
    if (html) {
      const preview = await htmlReply(text, title, dark)
      if (id === revision) frame.replaceChildren(preview)
    } else {
      const app = await (native ??= loadNative())
      if (id !== revision) return
      if (!app.setReply(mode, text, dark)) throw RangeError('Invalid component input')
    }
  } catch (e) {
    if (id !== revision) return
    surface.hidden = true
    $('#example-output').textContent = ''
    if (!(e instanceof RangeError)) native = null
    error.textContent = e instanceof RangeError
      ? t('Check the syntax, supported components and size limit in the guide.', '無法顯示。請依指南檢查語法、支援元件和大小限制。', '无法显示。请按照指南检查语法、支持的组件和大小限制。')
      : t('Could not load the renderer. Try again.', '無法載入預覽，請重試。', '无法载入预览，请重试。')
    error.hidden = false
  }
}

function select(next) {
  mode = next
  for (const b of document.querySelectorAll('[data-mode]')) b.ariaPressed = String(b.dataset.mode === mode)
  source.value = draft[mode]
  source.scrollTop = 0
  render()
}
for (const b of document.querySelectorAll('[data-mode]')) b.onclick = () => {
  draft[mode] = source.value
  history.replaceState(null, '', '#' + b.dataset.mode)
  select(b.dataset.mode)
}
$('#theme').onclick = () => { dark = !dark; render() }
$('#reset').onclick = () => { draft[mode] = examples[mode]; select(mode) }
$('#apply').onclick = render
source.onkeydown = e => {
  if ((e.metaKey || e.ctrlKey) && e.key === 'Enter') { e.preventDefault(); render() }
}
select(mode)
