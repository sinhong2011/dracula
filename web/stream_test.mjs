// Exercise the published Blood parser without a browser or npm dependencies.
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { openReplyStream } from '../docs/live/blood/stream.js'

const bytes = await readFile(process.argv[2] ?? new URL('../docs/replies/replies.wasm', import.meta.url))
const encoder = new TextEncoder()
const encode = text => encoder.encode(text)
const prose = '本週 🗓️\n'
const html = '<b>進度</b>'
const widget = '{"type":"Card","children":[{"type":"Title","value":"完成"}]}'
const open = 'root = Stack([cta])\ncta = Button("比較", @ToAssistant("Compare"))'
const fence = '```'
const block = (kind, body) => fence + kind + '\n' + body + '\n' + fence + '\n'
const message = prose + block('html', html) + block('chatkit', widget) + block('openui', open) + 'Done'
const expected = [
  { kind: 'text', text: prose },
  { kind: 'html', text: html },
  { kind: 'chatkit', text: widget },
  { kind: 'openui', text: open },
  { kind: 'text', text: 'Done' },
]

// Only a complete opening line announces a pending block. The adapter cannot
// see any of its contents until the parser accepts the closing line.
for (const [kind, body] of [['html', html], ['openui', open], ['chatkit', widget]]) {
  const stream = await openReplyStream(bytes)
  const opener = encode(fence + kind + '\r\n')
  const input = encode(fence + kind + '\r\n' + body + '\r\n' + fence + '\r\n')
  for (let i = 0; i < input.length; i++) {
    assert.equal(stream.pendingKind(), i >= opener.length ? kind : null)
    assert.deepEqual(stream.blocks(), [])
    assert.ok(stream.push(input.subarray(i, i + 1)))
  }
  assert.equal(stream.pendingKind(), null)
  assert.deepEqual(stream.blocks(), [{ kind, text: body }])
  stream.close()
  assert.equal(stream.pendingKind(), null)
}

// Byte boundaries may split a scalar, language tag, closing fence or payload.
for (const size of [1, 7, 1024]) {
  const stream = await openReplyStream(bytes)
  const input = encode(message)
  const end = encode(prose + block('html', html)).length
  for (let i = 0; i < input.length; i += size) {
    assert.ok(stream.push(input.subarray(i, i + size)))
    const blocks = stream.blocks()
    if (i + size < end) assert.ok(blocks.every(b => b.kind === 'text'))
    for (const b of blocks) assert.ok(!b.text.includes('�'))
  }
  assert.ok(stream.finish())
  assert.deepEqual(stream.blocks(), expected)
  assert.equal(stream.push(encode('late')), false)
  assert.deepEqual(stream.blocks(), expected)
  stream.close()
  stream.close()
  assert.deepEqual(stream.blocks(), [])
  assert.equal(stream.finish(), false)
  assert.equal(stream.push(encode('late')), false)
}

{
  const a = await openReplyStream(bytes)
  const b = await openReplyStream(bytes)
  assert.ok(a.push(encode('one')))
  const before = a.blocks()
  assert.deepEqual(before, [{ kind: 'text', text: 'one' }])
  assert.ok(a.push(encode(' two\r\n' + fence + 'html\r\n' + html + '\r\n' + fence)))
  const pending = a.blocks()
  assert.equal(a.pendingKind(), 'html')
  assert.deepEqual(pending, [{ kind: 'text', text: 'one two\r\n' }])
  assert.equal(before[0].text, 'one')
  assert.ok(a.finish())
  assert.equal(a.pendingKind(), null)
  assert.equal(a.blocks()[0], pending[0])
  assert.deepEqual(a.blocks()[1], { kind: 'html', text: html })
  assert.ok(b.push(encode(fence + 'python\n' + fence + 'openui\n')))
  assert.equal(b.pendingKind(), null)
  assert.ok(b.push(encode(fence + '\n' + fence + 'openui\n')))
  assert.equal(b.pendingKind(), 'openui')
  b.cancel()
  assert.equal(b.pendingKind(), null)
  assert.equal(b.finish(), false)
  assert.deepEqual(b.blocks(), [])
  assert.equal(b.push(encode('late')), false)
  assert.equal(a.blocks().length, 2)
  a.close()
  b.close()
}

{
  const stream = await openReplyStream(bytes)
  assert.throws(() => stream.push('wrong type'), TypeError)
  assert.ok(stream.push(encode(block('html', html))))
  const first = stream.blocks()[0]
  assert.ok(stream.push(encode(block('html', 'x').repeat(63))))
  assert.equal(stream.blocks().length, 64)
  assert.equal(stream.blocks()[0], first)
  assert.ok(stream.finish())
  stream.close()
}

for (const invalid of [
  encode(fence + 'html\nunfinished'),
  encode(block('chatkit', '{"type":"Script"}')),
  encode(block('openui', 'root = Unknown()')),
  new Uint8Array([0xf0, 0x9f]),
  new Uint8Array([0xff]),
  new Uint8Array((1 << 20) + 1),
  encode(block('html', 'x').repeat(64)),
]) {
  const stream = await openReplyStream(bytes)
  assert.ok(stream.push(encode(prose)))
  assert.equal(stream.blocks().length, 1)
  stream.push(invalid)
  assert.equal(stream.finish(), false)
  assert.equal(stream.pendingKind(), null)
  assert.deepEqual(stream.blocks(), [])
  stream.close()
}

// Force the scratch space to grow on read as well as on write.
{
  const stream = await openReplyStream(bytes)
  const chunk = 'x'.repeat(8192)
  for (let i = 0; i < 128; i++) assert.ok(stream.push(encode(chunk)))
  assert.equal(stream.blocks()[0].text.length, 1 << 20)
  assert.equal(stream.push(encode('!')), false)
  assert.deepEqual(stream.blocks(), [])
  stream.close()
}
console.log('Blood reply stream passed mixed blocks, byte splits, cancellation and limits.')

// Each press produces a single event even when it repeats the last payload.
{
  const { openWindow } = await import('../docs/live/blood/window.js')
  const { EV } = await import('../docs/live/blood/abi.js')
  const ui = await openWindow(bytes, 300, 72, true)
  try {
    let now = 0
    const step = (event, x = 0, y = 0) => ui.step(now += 16, event, 0, x, y)
    assert.ok(ui.setReply('openui', 'root = Button("確認", @ToAssistant("繼續"))', false, true))
    const initial = step(EV.tick)
    assert.equal(initial.replyHeight, 44)
    const [x, y, w, h] = initial.controls[0].rect
    for (let i = 0; i < 2; i++) {
      const actions = [EV.move, EV.down, EV.up, EV.tick].map(event =>
        step(event, Math.round(16 * (x + w / 2)), Math.round(16 * (y + h / 2))).replyAction
      ).filter(Boolean)
      assert.deepEqual(actions, [{ format: 'openui', action: 'ToAssistant', payload: '繼續', index: 0 }])
    }
    assert.ok(ui.setReply('chatkit', widget, true, true))
    const next = step(EV.tick)
    assert.equal(next.replyAction, undefined)
    assert.equal(next.controls.length, 0)
    assert.ok(next.replyHeight > initial.replyHeight)
  } finally { ui.close() }
}
console.log('Inline card height and repeated action delivery passed.')
