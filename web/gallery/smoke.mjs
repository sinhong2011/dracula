// Run the same WASM surface as the documentation. No browser or npm install needed.
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { A11Y_FLAG, EDIT_OP, EV, STRIDE } from '../../docs/live/blood/abi.js'
import { wheelInput } from '../../docs/live/blood/host.js'
import { openWindow } from '../../docs/live/blood/window.js'
import { items, groups, locales, release, bloodVersion } from '../../docs/gallery/catalog.js'

// UI_WHEEL_* in Blood 0.0.30. Exercise both axes, fractional points, Shift
// and the page fraction before handing the event to the Wasm scene.
const wheel = (deltaMode, deltaX, deltaY, shiftKey = false) =>
  wheelInput({ deltaMode, deltaX, deltaY, shiftKey }, 640, 320, true)
assert.deepEqual(wheel(0, -0.25, 1.5), { sx: 4, sy: -24, mods: 1 << 22 })
assert.deepEqual(wheel(1, 0, -2), { sx: 0, sy: 768, mods: 1 << 23 })
assert.deepEqual(wheel(2, 0, 1), { sx: 0, sy: -4480, mods: (1 << 23) | (1 << 24) })
assert.deepEqual(wheel(2, 0, 1, true), { sx: -8960, sy: 0, mods: (1 << 23) | (1 << 24) | 2 })
assert.equal(wheel(0, 0, 0), null)
assert.equal(wheel(1, NaN, 1, true), null)

assert.deepEqual(items.map(i => i.id), [
  'button', 'switch', 'segmented', 'slider', 'field', 'sparkline', 'bars', 'ring',
  'progress', 'notice', 'toast', 'dialog', 'navigation', 'pane', 'popup', 'control', 'menu',
  'tooltip', 'checkbox', 'radio-group', 'badge', 'avatar', 'breadcrumb', 'pagination',
  'stepper', 'rating', 'search-field', 'tag-group', 'accordion', 'tabs',
  'swatch-picker', 'kbd', 'stat-card', 'empty-state', 'skeleton', 'progress-tracker',
  'button-group', 'listbox', 'time-picker', 'avatar-group', 'banner', 'collapsible',
  'bar-chart', 'area-chart', 'donut-chart', 'heatmap', 'gauge', 'breakdown-chart',
  'data-grid', 'loading-button', 'spinner', 'advanced-grid',
  'chat-bubble', 'activity-log', 'task-list', 'approval-card', 'question-card', 'composer', 'command-bar',
  'week-strip', 'calendar', 'task-row', 'agenda-row', 'duration-picker', 'usage-ring',
], 'Catalog order must match the select_example ABI')

// Check the same plain-text routes an assistant follows with JavaScript off.
const site = 'https://sinhong2011.github.io/dracula/'
const docs = path => readFile(new URL('../../docs/' + path, import.meta.url), 'utf8')
const [index, guide, home, gallery] = await Promise.all(
  ['llms.txt', 'llms-full.txt', 'index.html', 'gallery/index.html'].map(docs))
for (const page of [home, gallery]) {
  assert.ok(page.includes('llms.txt') && page.includes('catalog.json'))
}
assert.deepEqual(locales, ['en', 'zh-Hant', 'zh-Hans'])
assert.deepEqual(Object.values(groups).flat().sort(), items.map(item => item.id).sort())
assert.ok(guide.includes('pub fn main()') && guide.includes('dracula doctor'))
for (const item of items) {
  const path = 'reference/' + item.id + '.md'
  assert.equal(item.markdown, site + path)
  assert.ok(index.includes('](' + item.markdown + ')'), path)
  const page = await docs(path)
  assert.ok(page.includes('Blood ' + bloodVersion))
  assert.ok(page.split('\n')[0].includes(item.mainOnly ? 'main only' : release), path)
  for (const text of [item.signature, item.code, item.source, item.preview, ...item.params.map(p => p.description[0])]) {
    assert.ok(page.includes(text) && guide.includes(text), path + ' must match the gallery')
  }
}
for (const [i, locale] of locales.entries()) {
  const entry = i ? 'llms.' + locale + '.txt' : 'llms.txt'
  const listing = await docs(entry)
  assert.ok(home.includes(entry) && gallery.includes(entry) && (!i || index.includes(entry)))
  for (const item of items) {
    const path = 'reference/' + (i ? locale + '/' : '') + item.id + '.md'
    assert.equal(item.markdownByLocale[locale], site + path)
    assert.ok(listing.includes('[' + item.name[i] + '](' + site + path + ')'), path)
    const page = await docs(path)
    for (const text of [item.name[i], item.summary[i], item.hint[i], item.code, item.signature,
      item.source, site + entry, ...item.params.map(p => p.description[i])]) {
      assert.ok(page.includes(text), path + ' must match its locale in the gallery')
    }
  }
}
console.log('Verified the documentation indexes, full guide and ' + items.length * locales.length + ' Markdown pages')

const bytes = await readFile(new URL('../../docs/gallery/components.wasm', import.meta.url))
const firstLabel = [
  ['Save', '儲存', '保存'], ['Save automatically', '自動儲存', '自动保存'],
  ['Day', '日', '日'], ['Level', '數值', '数值'], ['Type a message', '輸入訊息', '输入消息'],
  ['Day', '日', '日'], ['Day', '日', '日'], ['−10'], ['−10'],
  ['Updates are available', '有可用更新', '有可用更新'], ['Show toast', '顯示通知', '显示通知'],
  ['Open dialog', '開啟對話框', '打开对话框'], ...Array(4).fill(['Replay', '重播', '重播']),
  ['English'], ['Storage', '儲存空間', '存储空间'],
  ['Email updates', '電子郵件更新', '邮件更新'], ['Daily', '每日', '每日'],
  ['Next status', '下一個狀態', '下一个状态'], ['Next person', '下一位', '下一位'],
  ['Home', '首頁', '首页'], ['1'],
  ['Decrease', '減少', '减少'], ['1 star', '1 顆星', '1 颗星'],
  ['Search files', '搜尋檔案', '搜索文件'], ['Design', '設計', '设计'],
  ['Offline use', '離線使用', '离线使用'], ['Inbox', '收件匣', '收件箱'],
  ['Violet', '紫羅蘭', '紫罗兰'], ['Show macOS keys', 'macOS 快捷鍵', 'macOS 快捷键'],
  ['Last week', '上週', '上周'], ['Add file', '新增檔案', '添加文件'],
  ['Show profile', '顯示個人資料', '显示个人资料'], ['Next step', '下一步', '下一步'],
  ['Zoom out', '縮小', '缩小'], ['Small', '小', '小'], ['Increase hour', '增加小時', '增加小时'],
  ['Show all five', '顯示全部 5 人', '显示全部 5 人'], ['Dismiss', '關閉', '关闭'], ['File details', '檔案詳情', '文件详情'],
  ['Last week', '上週', '上周'], ['Last year', '去年', '去年'], ['Team files', '團隊檔案', '团队文件'],
  ['Switch project', '切換專案', '切换项目'], ['−10'], ['Yesterday', '昨天', '昨天'],
  ['Name', '姓名', '姓名'],
  ['Download Notes.pdf', '下載 Notes.pdf', '下载 Notes.pdf'], ['Pause', '暫停', '暂停'],
  ['Search', '搜尋', '搜索'],
  ['Hide reply', '隱藏回覆', '隐藏回复'], ['Read 2 files', '已讀取 2 個檔案', '已读取 2 个文件'],
  ['Next task', '下一項任務', '下一项任务'], ['Reject', '拒絕', '拒绝'],
  ['This device', '這部裝置', '此设备'], ['Write a reply', '撰寫回覆', '撰写回复'],
  ['Find a command', '尋找指令', '查找命令'],
  ['2026-10-12, complete 90%', '2026年10月12日, 已完成 90%', '2026年10月12日, 已完成 90%'],
  ['Next month', '下個月', '下个月'], ['Draft the intro', '撰寫前言', '撰写前言'],
  ['13:00, Design review, 30 min', '13:00, 設計審查, 30 分鐘', '13:00, 设计评审, 30 分钟'],
  ['15 min', '15 分鐘', '15 分钟'], ['Next sample', '下一筆樣本', '下一个样本'],
]
assert.equal(firstLabel.length, items.length)

for (const [width, height] of [[268, 245], [278, 245], [370, 235], [780, 360]]) {
  const ui = await openWindow(bytes, width, height, width === 370)
  try {
    let now = 0, frame
    function tick(ms = 250) {
      frame = ui.step(now += ms, EV.tick)
    }
    function select(index, lang = 0, dark = false) {
      ui.selectExample(index, lang, dark)
      tick(16)
      tick()
    }
    function has(text) {
      return frame.runs.some(r => r.text === text)
    }
    function control(name) {
      const item = frame.controls.find(c => c.name === name)
      assert.ok(item, 'Missing control ' + name)
      return item
    }
    function press(name, fraction = 0.5, elapsed = 250) {
      const [left, top, w, h] = control(name).rect
      click(left + w * fraction, top + h / 2, elapsed)
    }
    function click(px, py, elapsed = 250) {
      const x = Math.round(16 * px)
      const y = Math.round(16 * py)
      for (const event of [EV.move, EV.down, EV.up]) {
        frame = ui.step(now += 16, event, 0, x, y)
      }
      tick(elapsed)
    }
    function key(code, mods = 0) {
      frame = ui.step(now += 16, EV.key, mods, code)
      tick()
    }

    for (const [i, labels] of firstLabel.entries()) {
      for (const lang of [0, 1, 2]) {
        for (const dark of [false, true]) {
          select(i, lang, dark)
          const name = labels[lang] ?? labels[0]
          if (i === 9) assert.ok(has(name))
          else control(name)
          for (const c of frame.controls) {
            const [x, y, w, h] = c.rect
            assert.ok(x >= 0 && y >= 0 && w > 0 && h > 0 && x + w <= width && y + h <= height, c.name)
          }
          assert.ok(frame.count > 0 || frame.strokeCount > 0)
          for (let j = 0; j < frame.count; j++) {
            const rect = new Float32Array(frame.quads.buffer, frame.quads.byteOffset + STRIDE.quad * j, 4)
            assert.ok(rect[2] < width || rect[3] < height, 'Unexpected opaque stage on ' + name)
          }
        }
      }
    }
    assert.throws(() => ui.selectExample(items.length, 0, false))
    assert.throws(() => ui.selectExample(0, 3, false))

    select(0)
    for (const [label, message] of [['Save', 'Changes saved'], ['Cancel', 'Cancelled'], ['Delete', 'Item deleted']]) {
      press(label)
      assert.ok(has(message))
    }
    select(1)
    const before = control('Save automatically').flags
    press('Save automatically')
    select(1, 1, true)
    assert.notEqual(control('自動儲存').flags, before)
    select(2)
    press('Month')
    select(2, 2, true)
    assert.ok(control('月').flags & 1)
    select(3)
    press('Level', 0.72)
    const level = Number(control('Level').value)
    assert.ok(level > 65 && level < 80)
    key(63235) // Right arrow
    assert.equal(Number(control('Level').value), level + 1)
    select(4)
    press('Send')
    assert.ok(has('Enter a message first'))
    press('Type a message')
    assert.ok(ui.edit(now += 16, frame.focus, EDIT_OP.type, 0, 0, 'Hello 世界'))
    key(13) // Enter
    assert.ok(has('Hello 世界'))
    select(4, 2, true)
    assert.equal(control('输入消息').value, 'Hello 世界')
    press('输入消息')
    assert.ok(ui.edit(now += 16, frame.focus, EDIT_OP.type, 0, 0, '可用空间'.repeat(12)))
    key(13)
    assert.ok(frame.runs.some(r => r.text.endsWith('…') && r.text.length * 14 <= r.w))
    for (const i of [5, 6]) {
      select(i)
      assert.ok(frame.strokeCount >= (i === 5 ? 16 : 72))
      const old = frame.strokes.slice()
      press(i === 5 ? 'Day' : 'Week')
      assert.notDeepEqual(frame.strokes, old)
    }
    for (const i of [7, 8]) {
      select(i)
      if (i === 7) assert.equal(frame.strokeCount, 2)
      press('+10')
      assert.ok(has(level + 11 + '%'))
      press('−10')
      assert.ok(has(level + 1 + '%'))
    }
    // The arc should still be travelling when the accessible value changes.
    // WASM reuses its buffers on each frame, so copy before advancing time.
    select(7)
    ui.setMotion('full')
    tick(1000)
    const initialArc = Buffer.from(frame.strokes)
    press('+10', 0.5, 65)
    const movingArc = Buffer.from(frame.strokes)
    assert.ok(!movingArc.equals(initialArc) && has(level + 11 + '%'))
    const focus = control('+10').id
    ui.setMotion('instant')
    tick(1)
    const finalArc = Buffer.from(frame.strokes)
    assert.ok(!movingArc.equals(finalArc) && !initialArc.equals(finalArc))
    assert.ok(has(level + 11 + '%') && frame.focus === focus)
    tick(1000)
    assert.ok(finalArc.equals(frame.strokes))
    ui.setMotion('reduced')
    press('−10', 0.5, 1)
    assert.ok(initialArc.equals(frame.strokes) && has(level + 1 + '%'))
    assert.throws(() => ui.setMotion('invalid'), /Unknown motion/)
    ui.setMotion(width === 370 ? 'reduced' : 'full')
    select(9)
    assert.ok(has('All files are up to date') && has('Could not connect'))
    select(10)
    press('Show toast')
    tick(1500)
    press('Show toast')
    tick(700)
    assert.ok(has('Changes saved'), 'An older timer dismissed the current toast')
    tick(1800)
    assert.ok(!has('Changes saved'))
    select(11)
    press('Open dialog')
    assert.ok(frame.modal)
    assert.equal(frame.focus, control('Cancel').id)
    key(27) // Escape
    assert.ok(!frame.modal)
    assert.equal(frame.focus, control('Open dialog').id)
    press('Open dialog')
    select(11, 1, true)
    assert.ok(frame.modal)
    press('確認')
    assert.ok(!frame.modal && has('已確認'))
    for (const [i, from, to] of [[12, 'Inbox', 'Sent'], [13, 'Downloads', 'Uploads'], [14, 'Draft ready', 'Draft saved']]) {
      select(i)
      assert.ok(has(from))
      press('Replay')
      assert.ok(has(to))
    }
    select(15)
    const old = frame.quads.slice(0, STRIDE.quad)
    press('Replay')
    assert.notDeepEqual(frame.quads.slice(0, STRIDE.quad), old)
    select(16)
    assert.ok(control('English').overlay && frame.strokeCount === 4)
    press('繁體中文')
    assert.ok(!control('繁體中文').overlay)
    press('繁體中文')
    assert.equal(frame.focus, control('繁體中文').id)
    key(63233) // Down arrow
    assert.equal(frame.focus, control('简体中文').id)
    assert.ok(control('繁體中文').flags & 4)
    key(13)
    select(16, 1, true)
    assert.ok(!control('简体中文').overlay)
    const trigger = control('简体中文').id
    press('简体中文')
    key(27)
    assert.equal(frame.focus, trigger)
    press('简体中文')
    click(5, 5)
    assert.equal(frame.focus, trigger)
    assert.ok(!control('简体中文').overlay)
    select(17)
    const storage = control('Storage')
    const hint = '5 GB of 10 GB used'
    assert.equal(storage.value, hint)
    assert.ok(!has(hint))
    const [x, y, w, h] = storage.rect
    function move(px, py) {
      frame = ui.step(now += 16, EV.move, 0, Math.round(16 * px), Math.round(16 * py))
      tick()
    }
    move(x + w / 2, y + h / 2)
    assert.ok(has(hint) && frame.runs.find(r => r.text === hint).overlay)
    assert.deepEqual(control('Storage').rect, storage.rect)
    key(27)
    move(x + w / 2 + 1, y + h / 2)
    assert.ok(!has(hint), 'Escape must suppress hover until the pointer leaves')
    move(5, 5)
    move(x + w / 2, y + h / 2)
    assert.ok(has(hint))
    move(5, 5)
    assert.ok(!has(hint))
    key(9) // Tab
    assert.equal(frame.focus, storage.id)
    assert.ok(has(hint))
    key(27)
    assert.ok(!has(hint))
    press('Storage')
    select(17, 1, true)
    assert.ok(has('已使用 5 GB，共 10 GB'))
    click(5, 5)
    assert.ok(!has('已使用 5 GB，共 10 GB'))

    select(18)
    const checked = name => Boolean(control(name).flags & A11Y_FLAG.checked)
    assert.ok(checked('Email updates') && !checked('Push notifications'))
    press('Push notifications')
    assert.ok(checked('Push notifications') && checked('Email updates'))
    key(32) // Space
    assert.ok(!checked('Push notifications'))
    press('Email updates')
    select(18, 1, true)
    assert.ok(!checked('電子郵件更新') && !checked('推播通知'))

    select(19)
    assert.ok(checked('Weekly') && !checked('Daily') && !checked('Monthly'))
    press('Daily')
    assert.equal(frame.focus, control('Daily').id)
    assert.equal(frame.ring, false, 'clicking a radio must not request a keyboard ring')
    assert.ok(checked('Daily') && !checked('Weekly'))
    key(63233) // Down arrow
    assert.equal(frame.focus, control('Weekly').id)
    assert.ok(frame.ring, 'radio arrow navigation must show keyboard focus')
    assert.ok(checked('Weekly') && !checked('Daily'))
    key(63235) // Right arrow
    assert.equal(frame.focus, control('Monthly').id)
    select(19, 2, true)
    assert.ok(checked('每月') && !checked('每周'))

    select(20)
    assert.ok(has('Draft'))
    press('Next status')
    assert.ok(has('In review'))
    key(13)
    assert.ok(has('Published'))
    select(20, 1, true)
    assert.ok(has('已發佈'))
    press('下一個狀態')
    assert.ok(has('草稿'))

    select(21)
    assert.ok(has('AC') && has('Ada Chen'))
    press('Next person')
    assert.ok(has('KL') && has('Kai Lee'))
    key(13)
    assert.ok(has('SP') && has('Sam Park'))
    select(21, 2, true)
    press('下一位')
    assert.ok(has('AC') && has('Ada Chen'))

    select(22)
    const current = name => Boolean(control(name).flags & A11Y_FLAG.selected)
    assert.ok(current('Photos') && !current('Home'))
    press('Files')
    assert.ok(current('Files') && !has('Photos'))
    press('Home')
    assert.ok(current('Home') && !has('Files'))
    select(22, 1, true)
    press('重設')
    assert.ok(has('首頁') && has('檔案') && has('相片'))

    select(23)
    assert.ok(current('2') && has('Results 11–20 of 50'))
    press('Next page')
    assert.ok(current('3') && !current('2') && has('Results 21–30 of 50'))
    press('Previous page')
    assert.ok(current('2'))
    press('5')
    assert.ok(current('5') && (control('Next page').flags & A11Y_FLAG.disabled))
    press('1')
    assert.ok(current('1') && (control('Previous page').flags & A11Y_FLAG.disabled))
    select(23, 2, true)
    assert.ok(current('1'))
    press('下一页')
    assert.ok(current('2') && has('第 11–20 条，共 50 条'))

    select(24)
    assert.ok(has('Quantity') && has('3'))
    press('Decrease')
    key(13)
    assert.ok(has('1') && (control('Decrease').flags & A11Y_FLAG.disabled))
    for (let i = 0; i < 9; i++) press('Increase')
    assert.ok(has('9') && (control('Increase').flags & A11Y_FLAG.disabled))
    select(24, 1, true)
    press('減少')
    assert.ok(has('8') && has('數量'))

    select(25)
    assert.ok(checked('4 stars') && has('4 / 5'))
    press('2 stars')
    assert.equal(frame.focus, control('2 stars').id)
    assert.equal(frame.ring, false, 'clicking a star must not request a keyboard ring')
    assert.ok(checked('2 stars') && !checked('4 stars'))
    const twoStars = frame.strokeCount
    key(63235) // Right arrow
    assert.equal(frame.focus, control('3 stars').id)
    assert.ok(frame.ring, 'rating arrow navigation must show keyboard focus')
    assert.ok(checked('3 stars'))
    assert.ok(frame.strokeCount > twoStars, 'Keyboard rating must update the fill while the pointer stays on star two')
    select(25, 2, true)
    assert.ok(checked('3 颗星') && has('3 / 5'))

    select(26)
    assert.ok(has('Notes.txt') && has('Budget.csv') && has('Photo.png'))
    const search = control('Search files')
    press('Search files')
    assert.ok(ui.edit(now += 16, frame.focus, EDIT_OP.type, 0, 0, 'BUD'))
    tick()
    assert.ok(!has('Notes.txt') && has('Budget.csv') && !has('Photo.png'))
    assert.equal(control('Search files').rect[1], search.rect[1])
    key(13)
    assert.equal(control('Search files').value, 'Budget.csv')
    press('Clear search')
    assert.equal(frame.focus, search.id)
    assert.ok(has('Notes.txt') && has('Photo.png'))
    assert.ok(ui.edit(now += 16, frame.focus, EDIT_OP.type, 0, 0, '資料'))
    key(13)
    assert.ok(has('No results'))
    select(26, 1, true)
    assert.equal(control('搜尋檔案').value, '資料')
    assert.ok(has('找不到結果'))
    press('清除搜尋')
    assert.ok(has('Notes.txt') && has('Budget.csv'))
    assert.ok(ui.edit(now += 16, frame.focus, EDIT_OP.type, 0, 0, 'png'))
    tick()
    key(27)
    assert.equal(control('搜尋檔案').value, '')

    select(27)
    assert.ok(current('Design') && !current('Code') && current('Docs'))
    press('Code')
    assert.ok(current('Design') && current('Code') && current('Docs') && has('3 selected'))
    key(32)
    press('Docs')
    select(27, 2, true)
    assert.ok(current('设计') && !current('代码') && !current('文档') && has('已选择 1 项'))

    select(28)
    const expanded = name => Boolean(control(name).flags & A11Y_FLAG.expanded)
    assert.ok(expanded('Offline use') && has('Open saved files offline.'))
    press('Updates')
    assert.ok(!expanded('Offline use') && expanded('Updates'))
    assert.ok(has('Check for updates on launch.') && !has('Open saved files offline.'))
    key(13)
    assert.ok(!expanded('Offline use') && !expanded('Updates'))
    select(28, 1, true)
    press('更新')
    assert.ok(has('啟動時檢查更新。'))

    select(29)
    assert.ok(current('Inbox') && has('3 new messages'))
    press('Sent')
    assert.equal(frame.focus, control('Sent').id)
    assert.equal(frame.ring, false, 'clicking a tab must not request a keyboard ring')
    assert.ok(current('Sent') && has('12 sent'))
    key(63235)
    assert.equal(frame.focus, control('Drafts').id)
    assert.ok(frame.ring, 'tab arrow navigation must show keyboard focus')
    assert.ok(current('Drafts') && has('2 drafts'))
    select(29, 2, true)
    assert.ok(current('草稿') && has('2 份草稿'))
    press('收件箱')
    assert.ok(has('3 封新邮件'))
    select(30)
    assert.ok(checked('Violet') && has('Violet  ·  #8659DD'))
    press('Rose')
    assert.ok(checked('Rose') && has('Rose  ·  #DC506B'))
    assert.equal(frame.ring, false)
    key(63235)
    assert.equal(frame.focus, control('Sky').id)
    assert.ok(frame.ring && checked('Sky') && has('Sky  ·  #3984E3'))
    key(63235)
    assert.ok(checked('Violet'))
    select(30, 1, true)
    press('薄荷綠')
    assert.ok(checked('薄荷綠') && has('薄荷綠  ·  #159A83'))
    assert.ok(frame.runs.find(r => r.text.includes('#159A83')).w >= 130, 'Full CJK name and hex value must fit')

    select(31)
    assert.ok(has('Ctrl') && has('Shift') && has('P'))
    press('Show macOS keys')
    assert.ok(has('Cmd') && !has('Ctrl'))
    press('Show Windows keys')
    assert.ok(has('Ctrl'))
    select(31, 1, true)
    press('macOS 快捷鍵')
    assert.ok(control('Windows 快捷鍵').rect[2] >= 130, 'Reserve padding around the mixed-language label')

    select(32)
    assert.ok(has('Active users · This week') && has('1,284') && has('+30.2%'))
    press('Last week')
    assert.ok(has('986') && has('−4.2%') && !has('1,284'))
    press('This week')
    assert.ok(has('1,284'))

    select(33)
    assert.ok(has('No files yet'))
    const addY = control('Add file').rect[1]
    press('Add file')
    assert.ok(has('Notes.txt') && !has('No files yet'))
    assert.equal(control('Remove file').rect[1], addY)
    press('Remove file')
    assert.ok(has('No files yet') && !has('Notes.txt'))

    select(34)
    const profileY = control('Show profile').rect[1]
    assert.ok(!has('Ada Chen'))
    press('Show profile')
    assert.ok(has('Ada Chen') && has('Product designer'))
    assert.equal(control('Show skeleton').rect[1], profileY)
    press('Show skeleton')
    assert.ok(!has('Ada Chen'))
    select(34, 2)
    press('显示个人资料')
    assert.ok(frame.runs.find(r => r.text === '产品设计师').w >= 75, 'The full CJK role must fit')

    select(35)
    assert.ok(has('1 of 3 complete') && has('Account') && has('Profile') && has('Review'))
    press('Next step')
    assert.ok(has('2 of 3 complete'))
    press('Finish')
    assert.ok(has('3 of 3 complete'))
    press('Reset')
    assert.ok(has('0 of 3 complete'))
    press('Next step')
    assert.ok(has('1 of 3 complete'))
    select(36)
    assert.ok(has('100%'))
    press('Zoom out')
    assert.ok(has('90%') && !frame.ring)
    press('Reset')
    assert.ok(has('100%'))
    press('Zoom in')
    assert.ok(has('110%'))

    select(37)
    assert.ok(checked('Medium'))
    press('Small')
    assert.ok(checked('Small') && !frame.ring)
    key(63232) // Up from the first item wraps to the last
    assert.ok(checked('Large') && frame.ring && frame.focus === control('Large').id)
    key(63233)
    assert.ok(checked('Small') && !checked('Medium') && !checked('Large'))

    select(38)
    assert.ok(has('09') && has('30'))
    press('Increase hour')
    assert.ok(has('10') && has('30') && !frame.ring)
    press('Decrease minute')
    assert.ok(has('10') && has('29'))
    key(63232)
    assert.ok(has('10') && has('30'))
    select(38, 2, true)
    press('减少小时')
    assert.ok(has('09') && has('30'))

    select(39)
    assert.ok(has('+2') && !has('EL'))
    press('Show all five')
    assert.ok(has('EL') && !has('+2'))
    press('Show fewer')
    assert.ok(has('+2'))

    select(40)
    assert.ok(has('Updates available'))
    press('Dismiss')
    assert.ok(!has('Updates available'))
    press('Show banner')
    assert.ok(has('Updates available') && control('Dismiss'))

    select(41)
    assert.ok(expanded('File details') && has('Notes.txt · 24 KB'))
    press('File details')
    assert.ok(!expanded('File details') && !has('Notes.txt · 24 KB') && !frame.ring)
    key(13)
    assert.ok(expanded('File details') && has('Notes.txt · 24 KB'))

    // Text and the actual painted data must both respond to the same input.
    for (const [id, button, before, after] of [
      [42, 'Last week', 'This week · 108 tasks', 'Last week · 86 tasks'],
      [43, 'Last year', 'This year · Users 32 → 124', 'Last year · Users 28 → 97'],
      [44, 'Team files', '55%', '25%'],
      [45, 'Switch project', 'Alpha · 108 commits', 'Beta · 85 commits'],
      [46, '+10', '65%', '75%'],
      [47, 'Yesterday', '60%', '35%'],
    ]) {
      select(id)
      assert.ok(has(before) && frame.strokeCount > 0, items[id].id)
      const first = frame.strokes.slice()
      press(button)
      tick(600)
      assert.ok(has(after) && !has(before), items[id].id)
      assert.notDeepEqual(frame.strokes, first, items[id].id)
    }
    select(48)
    assert.ok(current('Name Ben') && !current('Name Ada'))
    const tasks = () => frame.controls.filter(c => c.name.startsWith('Tasks ')).map(c => c.name.slice(6))
    assert.deepEqual(tasks(), ['12', '3', '24', '8'])
    press('Tasks')
    assert.ok(current('Name Ben') && !frame.ring)
    assert.deepEqual(tasks(), ['3', '8', '12', '24'])
    key(13)
    assert.deepEqual(tasks(), ['24', '12', '8', '3'])
    key(63233) // Down enters the first displayed row.
    assert.ok(frame.ring && current('Tasks 24') && frame.focus === control('Tasks 24').id)
    key(63273) // Home
    assert.ok(current('Name Dan'))
    key(63233)
    assert.ok(current('Name Ada'))
    key(63275) // End
    assert.ok(current('Tasks 12'))
    press('Name')
    assert.deepEqual(tasks(), ['12', '3', '8', '24'])
    assert.ok(current('Tasks 12'))
    select(48, 1, true)
    assert.ok(current('任務 12') && has('設計'))
    assert.ok(frame.runs.find(r => r.text === '姓名').w >= 24, 'The sort arrow must leave both CJK glyphs visible')
    select(48, 2, true)
    assert.ok(current('任务 12') && has('设计'))
    press('任务')
    assert.ok(frame.runs.find(r => r.text === '任务').w >= 24, 'Right-aligned sorted headers must also fit')

    for (const [lang, [ready, busy]] of [['Download', 'Downloading'], ['下載', '下載中'], ['下载', '下载中']].entries()) {
      select(49, lang, lang === 1)
      const files = ['Notes.pdf', 'Photos.zip', 'Budget.csv']
      const idle = frame.controls
      const active = (lang + 1) % files.length
      const label = name => ready + ' ' + name
      assert.deepEqual(idle.map(c => c.name), files.map(label))
      assert.ok(frame.runs.find(r => r.text === '24 MB').w >= 40, 'Leave room for the browser font')
      press(label(files[active]))
      const expected = files.map((name, i) => (i === active ? busy : ready) + ' ' + name)
      assert.deepEqual(frame.controls.map(c => c.name), expected)
      assert.ok(frame.controls.every(c => c.flags & A11Y_FLAG.disabled))
      assert.deepEqual(frame.controls.map(c => c.rect), idle.map(c => c.rect))
      assert.equal(frame.runs.filter(r => r.text === busy).length, 1)
      assert.equal(frame.runs.filter(r => r.text === ready).length, 2)
      if (lang) assert.ok(frame.runs.find(r => r.text === busy).w >= 42)
      assert.equal(frame.strokeCount, 2, 'Only one row should draw an indicator')
      // Neither a competing request nor another press on the busy row can
      // restart the original 1800 ms timer. Each press advances ~298 ms.
      press(label(files[(active + 1) % files.length]))
      press(expected[active])
      assert.deepEqual(frame.controls.map(c => c.name), expected)
      tick(1000)
      assert.deepEqual(frame.controls, idle)
      assert.equal(frame.strokeCount, 0)
    }

    ui.setMotion('full')
    select(50)
    const toggle = control('Pause')
    assert.ok(has('Syncing files'))
    for (const motion of ['full', 'reduced', 'instant', 'full']) {
      ui.setMotion(motion)
      tick()
      const arc = frame.strokes.slice()
      tick(120)
      assert.equal(frame.strokeCount, 2)
      assert.equal(frame.wakeup.kind, motion === 'full' ? 'now' : 'idle')
      if (motion === 'full') assert.notDeepEqual(frame.strokes, arc)
      else assert.deepEqual(frame.strokes, arc)
    }
    press('Pause')
    assert.ok(has('Sync paused') && frame.strokeCount === 0)
    assert.equal(control('Resume').id, toggle.id)
    assert.equal(frame.focus, toggle.id)
    key(13)
    assert.ok(frame.focus === toggle.id && has('Syncing files') && frame.strokeCount === 2)
    select(50, 2, true)
    assert.ok(frame.runs.find(r => r.text === '正在同步文件').w >= 90)
    press('暂停')
    assert.ok(frame.runs.find(r => r.text === '已暂停同步').w >= 70)

    select(51)
    const visible = height >= 274 ? 4 : height >= 242 ? 3 : 2
    const files = () => frame.controls.filter(c => c.name.startsWith('File ')).map(c => c.name.slice(5))
    assert.ok(has('1000 rows') && has('1 / 40'))
    assert.deepEqual(files(), ['Brief.pdf', 'Costs.csv', 'Logo.png', 'Plan.pdf'].slice(0, visible))
    const pinned = control('File').rect
    const firstCell = control('File Brief.pdf').rect
    press('Scroll columns')
    key(63275) // End reveals the last column. The file name stays pinned.
    assert.equal(control('Scroll columns').value, '100')
    assert.deepEqual(control('File').rect, pinned)
    assert.deepEqual(control('File Brief.pdf').rect, firstCell)
    assert.ok(control('Version') && control('Version 84').rect[2] > 40)
    key(63273)
    assert.equal(control('Scroll columns').value, '0')
    assert.ok(control('Type PDF'))
    // The browser converts a wheel-down gesture to negative content motion.
    const [left, top] = control('File Brief.pdf').rect
    ui.step(now += 16, EV.move, 0, (left + 8) * 16, (top + 8) * 16)
    ui.step(now, EV.scroll, 0, 0, -64 * 16)
    tick()
    assert.equal(files()[0], 'Logo.png')
    ui.step(now += 16, EV.scroll, 0, 0, 64 * 16)
    tick()
    assert.equal(files()[0], 'Brief.pdf')
    press('File Brief.pdf')
    key(32) // A checked row is independent of the active cell.
    assert.ok(checked('Select Brief.pdf') && current('File Brief.pdf'))
    assert.equal(control('Select page').value, 'mixed')
    key(63277) // Page Down must mount the new row and focus it in one step.
    const nextFile = ['Logo.png', 'Plan.pdf', 'Rates.csv'][visible - 2]
    assert.equal(frame.focus, control('File ' + nextFile).id)
    assert.equal(files().length, visible)
    key(63276)
    assert.equal(frame.focus, control('File Brief.pdf').id)
    key(63235, 2) // Shift+Right followed by Shift+Down selects a rectangle.
    key(63233, 2)
    for (const name of ['File Brief.pdf', 'Type PDF', 'File Costs.csv', 'Type CSV']) assert.ok(current(name), name)
    assert.equal(ui.gridSelection(), 'Brief.pdf\tPDF\nCosts.csv\tCSV')
    assert.ok(checked('Select Brief.pdf') && !checked('Select Costs.csv'))
    key(63273)
    key(63232)
    key(13)
    assert.ok(ui.edit(now += 16, frame.focus, EDIT_OP.type, ...frame.selection, 'Draft.pdf'))
    tick()
    key(27)
    assert.equal(frame.focus, control('File Brief.pdf').id)
    press('Select page')
    assert.ok(checked('Select page') && has('25 selected'))
    press('Next page')
    assert.ok(has('2 / 40') && !checked('Select page') && !checked('Select Costs 2025-11.csv'))
    press('Select Costs 2025-11.csv')
    press('Previous page')
    assert.ok(checked('Select page') && has('26 selected'))
    press('Clear selection · 26 selected')
    assert.ok(has('1000 rows') && !checked('Select Brief.pdf'))
    press('All types')
    assert.ok(has('334 rows') && has('1 / 14'))
    press('Search')
    assert.ok(ui.edit(now += 16, frame.focus, EDIT_OP.type, 0, 0, 'PLAN'))
    tick()
    assert.ok(has('84 rows') && has('1 / 4'))
    assert.deepEqual(files().slice(0, 2), ['Plan.pdf', 'Plan 2025-12.pdf'])
    key(27)
    assert.ok(has('334 rows') && control('Search').value === '')
    for (const type of ['PDF', 'CSV', 'PNG']) press(type)
    assert.ok(has('1000 rows'))
    press('Type')
    key(63235) // Even the narrowest preview scrolls KB into view.
    assert.equal(frame.focus, control('KB').id)
    key(13)
    assert.ok(current('KB') && control('KB').value === 'Ascending' && control('KB 12'))
    key(13)
    assert.ok(control('KB').value === 'Descending' && control('KB 1011'))
    const fileWidth = control('File').rect[2]
    press('Resize File')
    key(63235) // Right expands the first column by eight logical points.
    assert.ok(Math.abs(control('File').rect[2] - fileWidth - 8) < 0.01)
    key(13)
    assert.equal(control('File').rect[2], fileWidth)
    press('Scroll rows')
    key(63275)
    assert.ok(control('KB 987') && control('Scroll rows').value === '100') // Last of the top 25.
    key(63273)
    assert.ok(control('KB 1011'))
    press('File ' + files()[0])
    key(13)
    assert.ok(ui.edit(now += 16, frame.focus, EDIT_OP.type, ...frame.selection, 'Report.pdf'))
    tick()
    key(13)
    assert.equal(frame.focus, control('File Report.pdf').id)
    select(51, 1, true)
    assert.ok(control('檔案 Report.pdf') && control('所有類型') && control('選取本頁'))
    select(51, 2)
    assert.ok(control('文件 Report.pdf') && control('全部类型') && control('选择本页'))
    select(52)
    press('Hide reply')
    control('Show reply')
    select(53)
    press('Read 2 files')
    assert.ok(!has('src/calendar.ts'))
    select(54)
    press('Next task')
    press('Next task')
    control('Restart')
    select(55)
    press('Reject')
    assert.ok(has('Rejected'))
    press('Review again')
    press('Allow once')
    assert.ok(has('Allowed once'))
    select(56)
    press('This device')
    key(63235)
    assert.ok(control('Shared folder').flags & 1)
    select(57)
    press('Write a reply')
    assert.ok(ui.edit(now += 16, frame.focus, EDIT_OP.type, ...frame.selection, 'Hello'))
    tick()
    press('Send message')
    assert.ok(has('Hello'))
    select(58)
    press('Find a command')
    assert.ok(ui.edit(now += 16, frame.focus, EDIT_OP.type, ...frame.selection, 'set'))
    tick()
    assert.ok(!has('Files') && has('Settings'))
    key(13)
    assert.ok(frame.runs.filter(r => r.text === 'Settings').length > 1)
    select(59)
    press('2026-10-12, complete 90%')
    assert.ok(control('2026-10-12, complete 90%').flags & 1)
    select(60)
    press('Next month')
    assert.ok(has('November 2026'))
    for (const i of [61, 62, 63]) {
      select(i)
      const name = firstLabel[i][0]
      const flags = control(name).flags
      press(name)
      assert.notEqual(control(name).flags, flags)
    }
    select(64)
    press('Next sample')
    assert.ok(has('27%'))
    console.log('All ' + items.length + ' previews passed at ' + width + ' × ' + height)
  } finally {
    ui.close()
  }
}
