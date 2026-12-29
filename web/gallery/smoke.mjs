// Run the same WASM surface as the documentation. No browser or npm install needed.
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { EDIT_OP, EV, STRIDE } from '../../docs/live/blood/abi.js'
import { openWindow } from '../../docs/live/blood/window.js'
import { items } from '../../docs/gallery/catalog.js'

assert.deepEqual(items.map(i => i.id), [
  'button', 'switch', 'segmented', 'slider', 'field', 'sparkline', 'bars', 'ring',
  'progress', 'notice', 'toast', 'dialog', 'navigation', 'pane', 'popup', 'control', 'menu',
  'tooltip',
], 'Catalog order must match the select_example ABI')

const bytes = await readFile(new URL('../../docs/gallery/components.wasm', import.meta.url))
const firstLabel = [
  ['Save', '儲存', '保存'], ['Save automatically', '自動儲存', '自动保存'],
  ['Day', '日', '日'], ['Level', '數值', '数值'], ['Type a message', '輸入訊息', '输入消息'],
  ['Day', '日', '日'], ['Day', '日', '日'], ['−10'], ['−10'],
  ['Updates are available', '有可用更新', '有可用更新'], ['Show toast', '顯示通知', '显示通知'],
  ['Open dialog', '開啟對話框', '打开对话框'], ...Array(4).fill(['Replay', '重播', '重播']),
  ['English'], ['Storage', '儲存空間', '存储空间'],
]

for (const [width, height] of [[278, 245], [370, 235], [780, 360]]) {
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
    function press(name, fraction = 0.5) {
      const [left, top, w, h] = control(name).rect
      click(left + w * fraction, top + h / 2)
    }
    function click(px, py) {
      const x = Math.round(16 * px)
      const y = Math.round(16 * py)
      for (const event of [EV.move, EV.down, EV.up]) {
        frame = ui.step(now += 16, event, 0, x, y)
      }
      tick()
    }
    function key(code) {
      frame = ui.step(now += 16, EV.key, 0, code)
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
    console.log('All ' + items.length + ' previews passed at ' + width + ' × ' + height)
  } finally {
    ui.close()
  }
}
