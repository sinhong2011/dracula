import { htmlReply } from '../live/blood/html.js'
import { start } from '../live/blood/host.js'
import { chunks, renderBlocks, exitReply, resetExit } from './thread.js'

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
$('#open-stream span').textContent = t('Open file', '開啟檔案', '打开文件')
$('#reset').textContent = t('Reset sample', '重設範例', '重置示例')
$('#apply').textContent = t('Render reply', '顯示回覆', '显示回复')
$('#shortcut').textContent = (/Mac/.test(navigator.platform) ? '⌘' : 'Ctrl') + ' + Enter'
$('#prompt').textContent = t('How much did we get done this week?', '這週完成了多少工作？', '本周完成了多少工作？')
$('#gallery').textContent = t('Components', '元件', '组件')
$('#gallery').href += '?lang=' + lang
$('#guide').textContent = t('Guide ↗', '指南 ↗', '指南 ↗')
$('#theme').ariaLabel = t('Dark theme', '深色模式', '深色模式')
$('[data-mode=mixed]').textContent = t('Mixed', '混合', '混合')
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
strong { font: var(--type-title) }
small { margin-left: auto; color: var(--success) }
ul { padding: 0; margin: 14px 0 }
li { margin: 7px 0; min-height: var(--type-body-line-height); font: var(--type-label) }
span { width: 32px; color: var(--ink-secondary) }
i { flex: 1; background: var(--fill-active); border-radius: 10px }
b { display: block; height: 8px; border-radius: inherit; background: var(--chart-2) }
li:not(.peak) b { opacity: .68 }
.peak { font-weight: var(--type-heading-weight); color: var(--ink-primary) }
.peak span, .peak em { color: inherit; font-weight: inherit }
em { width: 22px; text-align: right; font: var(--type-code) }
details { color: var(--ink-secondary); font: var(--type-label) }
</style>
<header><strong>48</strong>${tasks}<small>↑ 20%</small></header>
<ul>
${[8,11,7,13,9].map((n,i)=>`  <li${n === 13 ? ' class="peak"' : ''}><span>${days[i]}</span><i><b data-dracula-motion="bar" style="width:${Math.round(n/13*100)}%"></b></i><em>${n}</em></li>`).join('\n')}
</ul>
<details><summary>${compare}</summary>${t('40 last week, 48 this week.', '上週 40 項，這週 48 項。', '上周 40 项，本周 48 项。')}</details>`,
  openui: `root = Card([title, progress, detail, compare])
title = TextContent("${t('48 of 60 tasks · 80%', '已完成 48 / 60 項 · 80%', '已完成 48 / 60 项 · 80%')}", "large-heavy")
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
const daily = t('Show daily totals', '查看每日數字', '查看每日数据')
const fence = (kind, body) => ['```' + kind, body, '```'].join('\n')
const followup = t('You completed 40 tasks last week and 48 this week.', '上週完成 40 項，這週完成 48 項。', '上周完成 40 项，本周完成 48 项。')
const comparison = fence('chatkit', JSON.stringify({type:'Card',children:[
  {type:'Title',value:note}, {type:'Text',value:followup},
  {type:'Button',label:daily,onClickAction:{type:'tasks.daily'}}
]}))
const highlights = t(
  ['Thursday ', 'was the busiest day, ', 'with 13 tasks.'],
  ['週四完成了 ', '13 項，', '是這週最多的一天。'],
  ['周四完成了 ', '13 项，', '是本周最多的一天。']
)
const visuals = [
  fence('html', examples.html.split('<details>')[0].trimEnd()),
  fence('openui', `root = Button("${compare}", @ToAssistant("Compare weeks"))`)
].join('\n\n')
examples.mixed = highlights.join('') + '\n\n' + visuals
// A small recording in the same format as a server response. Keep it in
// sync with the localized mixed example without storing a second chart.
const deltas = [...highlights, '\n\n', ...visuals.split(/(?<=\n)/)]
const events = deltas.map((delta, i) => ({
  type: 'response.output_text.delta', delta, sequence_number: i, output_index: 0,
  content_index: 0, item_id: 'msg_demo'
}))
events.push({ type: 'response.completed', sequence_number: events.length, response: { status: 'completed' } })
examples.sse = events.map(event => 'data: ' + JSON.stringify(event) + '\n\n').join('')
const draft = { ...examples }
const source = $('#source')
const frame = $('#visual')
const surface = $('#surface')
const error = $('#error')
let dark = matchMedia('(prefers-color-scheme: dark)').matches
let native, binary, current
const conversation = $('#conversation')
const stream = $('#stream')
const reading = $('#reading')
const progress = $('#progress')
const percentage = $('#percentage')
const stageLabel = $('#stage')
const copyPrompt = $('#copy-prompt')
const recording = $('#recording')
$('#open-stream').onclick = () => recording.click()
recording.onchange = async () => {
  const [file] = recording.files
  recording.value = ''
  if (!file) return
  const owner = current
  const previous = source.value
  let text
  try {
    if (!file.size || file.size > 8 * 1048576) throw RangeError()
    text = new TextDecoder('utf-8', { fatal: true }).decode(await file.arrayBuffer())
  } catch {
    if (current !== owner) return
    error.textContent = t('Choose a UTF-8 SSE file up to 8 MiB.', '請選擇 8 MiB 以內的 UTF-8 SSE 檔案。', '请选择 8 MiB 以内的 UTF-8 SSE 文件。')
    error.hidden = false
    return
  }
  if (current !== owner || previous !== source.value) return
  source.value = text
  source.scrollTop = 0
  render({ replay: true })
}
const copyLabel = t('Copy AI prompt', '複製提示詞', '复制提示词')
copyPrompt.textContent = copyLabel
let promptReset
copyPrompt.onclick = async () => {
  const instructions = $('#instructions')
  clearTimeout(promptReset)
  try {
    if (!instructions.value) {
      const response = await fetch('prompt.txt')
      if (!response.ok) throw Error('Missing prompt')
      instructions.value = await response.text()
    }
    await navigator.clipboard.writeText(instructions.value)
    copyPrompt.textContent = t('Copied', '已複製', '已复制')
    instructions.hidden = true
  } catch {
    if (mode !== 'mixed') return
    if (instructions.value) {
      instructions.hidden = !instructions.hidden
      if (!instructions.hidden) instructions.select()
    } else copyPrompt.textContent = t('Try again', '請重試', '请重试')
  }
  promptReset = setTimeout(() => { copyPrompt.textContent = copyLabel }, 1900)
}
const readBytes = () => binary ??= fetch('replies.wasm').then(r => {
  if (!r.ok) throw Error('WASM unavailable')
  return r.arrayBuffer()
}).catch(error => { binary = null; throw error })
let mode = Object.hasOwn(examples, location.hash.slice(1)) ? location.hash.slice(1) : 'mixed'

function setProgress(pct) {
  progress.setAttribute('aria-valuenow', pct)
  progress.style.setProperty('--filled', pct + '%')
  percentage.textContent = pct + '%'
}

function playback(active) {
  reading.hidden = !active
  stream.hidden = mode !== 'mixed' && mode !== 'sse'
  stream.textContent = active ? t('Stop', '停止', '停止')
    : mode === 'sse' ? t('Replay events', '重播事件', '重播事件')
    : t('Play stream', '模擬串流', '模拟流式输出')
  stream.setAttribute('aria-pressed', String(active))
  if (active) {
    setProgress(0)
    showStage(null)
  }
}

function showStage(kind) {
  const label = kind === 'html' ? t('Preparing visual…', '正在準備圖文…', '正在准备图文…')
    : kind ? t('Preparing controls…', '正在準備元件…', '正在准备组件…')
    : t('Receiving reply…', '正在接收回覆…', '正在接收回复…')
  if (stageLabel.textContent !== label) stageLabel.textContent = label
}

function isComparison(event) {
  if (event.format === 'openui') return event.action === 'ToAssistant' && event.payload === 'Compare weeks'
  if (event.action !== 'tasks.compare') return false
  try { return JSON.parse(event.payload)?.weeks === 2 } catch { return false }
}

// Keep new lines visible unless the reader scrolls back into the reply.
function trackEnd(message) {
  let pinned = true
  function scrolled() {
    pinned = conversation.scrollHeight - conversation.scrollTop - conversation.clientHeight < 16
  }
  function reveal() {
    if (pinned && message.isConnected) conversation.scrollTop = conversation.scrollHeight
  }
  const resize = new ResizeObserver(reveal)
  resize.observe(message)
  conversation.addEventListener('scroll', scrolled)
  return () => {
    resize.disconnect()
    conversation.removeEventListener('scroll', scrolled)
    reveal()
  }
}

async function showMixed(text, replay, signal, openai) {
  const bytes = await readBytes()
  signal.throwIfAborted()
  const response = document.createElement('div')
  response.className = 'message'
  conversation.replaceChildren(response)
  let follow
  const options = { bytes, dark, lang, title, signal, onAction }
  async function onAction(event) {
    if (signal.aborted) return
    if (follow) {
      const previous = follow
      await exitReply(previous, true)
      if (signal.aborted || follow !== previous) return
      previous.remove()
    }
    follow = document.createElement('div')
    follow.className = 'message follow'
    conversation.append(follow)
    if (!isComparison(event)) {
      const output = document.createElement('pre')
      output.setAttribute('role', 'status')
      output.textContent = JSON.stringify(event, null, 2)
      follow.append(output)
      follow.scrollIntoView({block:'nearest'})
      return
    }
    const prompt = document.createElement('div')
    prompt.className = 'question'
    prompt.textContent = compare
    const answer = document.createElement('div')
    const turn = follow
    turn.append(prompt, $('.thread > .author').cloneNode(true), answer)
    const back = async ({ format, action }) => {
      if (format !== 'chatkit' || action !== 'tasks.daily' || turn.inert || !turn.isConnected) return
      await exitReply(turn, true)
      if (signal.aborted || turn !== follow) return
      turn.remove()
      follow = null
      response.querySelector('.native-card')?.focus({ preventScroll: true })
      response.scrollIntoView({block:'nearest'})
    }
    renderBlocks(answer, chunks(comparison, false, signal), { ...options, onAction: back }).then(() => {
      if (turn.isConnected && !turn.inert && !signal.aborted) turn.scrollIntoView({block:'nearest'})
    }).catch(() => {
      if (!signal.aborted) turn.textContent = followup
    })
  }
  const stopTracking = replay && trackEnd(response)
  try {
    await renderBlocks(response, chunks(text, replay, signal, setProgress, openai), {
      ...options, openai, sequence: !replay, onStage: replay ? showStage : null
    })
  } finally {
    if (stopTracking) stopTracking()
  }
}

async function render({ replay = false, stop = false } = {}) {
  current?.abort()
  current = new AbortController()
  const {signal} = current
  const openai = mode === 'sse'
  const mixed = mode === 'mixed' || openai
  const html = mode === 'html'
  const text = source.value
  draft[mode] = text
  const outgoing = [conversation, frame, surface].find(el => !el.hidden && el.firstElementChild)
  const reserve = mixed && !stop && outgoing === conversation ? conversation.getBoundingClientRect().height : 0
  playback(replay)
  error.hidden = true
  if (outgoing) {
    await exitReply(outgoing, stop)
    if (signal.aborted) return
    resetExit(outgoing)
  }
  document.documentElement.classList.toggle('dark', dark)
  $('#theme').ariaPressed = String(dark)
  frame.hidden = !html
  frame.replaceChildren()
  surface.hidden = html || mixed
  // Keep the stop control and reading status in place during a replay.
  conversation.style.minHeight = reserve ? reserve + 'px' : ''
  conversation.hidden = !mixed
  conversation.replaceChildren()
  document.body.classList.toggle('mixed', mixed)
  if (stop) {
    $('#note').textContent = t('Playback stopped. Your draft is unchanged.', '已停止串流，編輯內容已保留。', '已停止流式播放，编辑内容已保留。')
    return
  }
  $('#note').textContent = openai
    ? t('Paste or open a Responses or Chat Completions SSE recording. Up to 8 MiB, processed locally.', '貼上或開啟 Responses 或 Chat Completions 的 SSE 紀錄。上限 8 MiB，僅在本機處理。', '粘贴或打开 Responses 或 Chat Completions 的 SSE 记录。上限 8 MiB，仅在本地处理。')
    : mixed
    ? t('Try “Compare weeks” for a local follow-up. No request is sent to an AI service.', '點「比較兩週」可接著查看結果。這是本機示範，不會傳送資料給 AI 服務。', '点击“比较两周”可继续查看结果。此示例在本地运行，不会向 AI 服务发送数据。')
    : html
    ? t('Isolated HTML with inline CSS. Scripts and remote resources are disabled.', '隔離預覽支援 HTML 與內嵌 CSS，已停用腳本和外部資源。', '隔离预览支持 HTML 和内嵌 CSS，已停用脚本和外部资源。')
    : t('Native Dracula controls in WebAssembly. Click a button to inspect its action.', '由 Dracula 的 WebAssembly 版本繪製原生元件。點擊按鈕可查看回傳的動作。', '由 Dracula 的 WebAssembly 版本绘制原生组件。点击按钮可查看返回的操作。')
  try {
    if (mixed) {
      await showMixed(text, replay, signal, openai)
    } else if (html) {
      const preview = await htmlReply(text, title, dark)
      if (!signal.aborted) frame.replaceChildren(preview)
    } else {
      const app = await (native ??= readBytes().then(bytes => start({
        bytes, onReplyHeight: height => {
          surface.style.height = Math.max(64, Math.min(306, Math.ceil(height) + 2)) + 'px'
        }
      })))
      if (signal.aborted) return
      if (!app.setReply(mode, text, dark)) throw RangeError('Invalid component input')
    }
  } catch (e) {
    if (signal.aborted) return
    surface.hidden = true
    $('#example-output').textContent = ''
    if (!mixed && !(e instanceof RangeError)) native = null
    error.textContent = openai && e instanceof RangeError
      ? t('Check the SSE events and reply blocks. End with response.completed or a stop event followed by [DONE].', '請檢查 SSE 事件與回覆區塊。結尾需要 response.completed，或 stop 後接 [DONE]。', '请检查 SSE 事件与回复区块。结尾需要 response.completed，或 stop 后接 [DONE]。')
      : e instanceof RangeError
      ? t('Check the syntax, supported components and size limit in the guide.', '無法顯示。請依指南檢查語法、支援元件和大小限制。', '无法显示。请按照指南检查语法、支持的组件和大小限制。')
      : t('Could not load the renderer. Try again.', '無法載入預覽，請重試。', '无法载入预览，请重试。')
    error.hidden = false
  } finally {
    if (!signal.aborted) {
      conversation.style.minHeight = ''
      playback(false)
    }
  }
}

function select(next) {
  mode = next
  $('#open-stream').hidden = mode !== 'sse'
  $('#input-label').textContent = mode === 'sse'
    ? t('SSE events', 'SSE 事件', 'SSE 事件') : t('Model output', '模型輸出', '模型输出')
  copyPrompt.hidden = mode !== 'mixed'
  $('#instructions').hidden = true
  for (const link of document.querySelectorAll('#locale a')) link.hash = mode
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
$('#apply').onclick = () => render()
stream.onclick = () => {
  if (reading.hidden) {
    render({ replay: true })
    if (matchMedia('(max-width:810px)').matches) reading.scrollIntoView({block:'nearest'})
  } else {
    render({ stop: true })
  }
}
source.onkeydown = e => {
  if ((e.metaKey || e.ctrlKey) && e.key === 'Enter') { e.preventDefault(); render() }
}
select(mode)
