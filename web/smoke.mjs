// No browser or npm dependencies. Exercise the checked-in WASM with its actual host ABI.
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { EV } from '../docs/live/blood/abi.js'
import { openWindow } from '../docs/live/blood/window.js'

const bytes = await readFile(new URL('../docs/live/surface.wasm', import.meta.url))
for (const width of [278, 390, 560, 840]) {
  const ui = await openWindow(bytes, width, 420, true)
  try {
    let now = 0
    let frame = ui.step(now)
    function control(name) {
      const found = frame.controls.find(item => item.name === name)
      assert.ok(found, 'Missing control ' + name)
      return found
    }
    function press(name, fraction = 0.5) {
      const [left, top, w, h] = control(name).rect
      const x = Math.round(16 * (left + w * fraction))
      const y = Math.round(16 * (top + h / 2))
      for (const event of [EV.move, EV.down, EV.up]) {
        frame = ui.step(now += 16, event, 0, x, y)
      }
      frame = ui.step(now += 250, EV.tick)
    }
    assert.equal(control('Progress').value, '64')
    press('Progress', 0.8)
    assert.ok(Number(control('Progress').value) > 75)
    press('Mint')
    const before = control('Dark mode').flags
    press('Dark mode')
    assert.notEqual(control('Dark mode').flags, before)
    press('繁體')
    press('重設')
    assert.equal(control('進度').value, '64')
    press('简体')
    press('进度', 0.15)
    assert.ok(Number(control('进度').value) < 25)
    press('EN')
    assert.ok(Number(control('Progress').value) < 25)
    console.log('Live Dracula controls passed at ' + width + 'px')
  } finally {
    ui.close()
  }
}
