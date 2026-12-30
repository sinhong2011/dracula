// Run with node --test tools/bridge_runtime_tests.mjs. Exercise the exact
// script that AppPage embeds, independently of the generated TS client.
import assert from 'node:assert/strict'
import { webcrypto } from 'node:crypto'
import { readFileSync } from 'node:fs'
import { setImmediate as tick } from 'node:timers/promises'
import test from 'node:test'
import vm from 'node:vm'

const source = readFileSync(new URL('../pkg/dracula_web/runtime.blood', import.meta.url), 'utf8')
const script = /const APP_RUNTIME: str = r#"([\s\S]+)"#/.exec(source)[1]
const plain = value => JSON.parse(JSON.stringify(value))
const aborted = { name: 'AbortError' }

function page(platform) {
  const sent = [], timers = new Map()
  let receive, hide, serial = 0
  const window = {
    addEventListener(name, fn) { if (name === 'pagehide') hide = fn },
    showOpenFilePicker() { throw new Error('Picker invoked') }
  }
  const host = {
    postMessage(raw) {
      assert.equal(typeof raw, 'string')
      assert.ok(Buffer.byteLength(raw) <= 65536)
      const message = JSON.parse(raw)
      assert.deepEqual(Object.keys(message).sort(), ['id', 'kind', 'name', 'payload', 'v'])
      assert.match(message.id, /^[0-9a-f]{24}$/)
      assert.equal(message.v, 1)
      sent.push(message)
    },
    addEventListener(name, fn) { if (name === 'message') receive = data => fn({data}) }
  }
  if (platform === 'WebView2') window.chrome = { webview: host }
  if (platform === 'WebKit') window.webkit = { messageHandlers: { dracula: host } }
  vm.runInNewContext(script, {
    window, document: {addEventListener() {}}, console, crypto: webcrypto, DOMException, TextEncoder,
    setTimeout(fn, ms) {
      assert.equal(ms, 30000)
      timers.set(++serial, fn)
      return serial
    },
    clearTimeout(id) { timers.delete(id) }
  }, {filename: 'runtime.blood'})
  if (platform === 'WebKit') receive = window.__draculaReceive
  assert.ok(Object.isFrozen(window.dracula))
  assert.equal(window.showOpenFilePicker, undefined)
  function from(request, kind, payload) {
    const field = kind === 'error' ? 'error' : 'payload'
    receive(JSON.stringify({v:1, id:request.id, kind, [field]:payload}))
  }
  return { ...window.dracula, sent, receive, from, hide, host, timers }
}

for (const platform of ['WebView2', 'WebKit']) {
  test(platform + ' scopes plugin calls and event listeners to the registered name', async () => {
    const p = page(platform)
    const watch = p.plugin('watch')
    assert.ok(Object.isFrozen(watch))
    assert.deepEqual(Object.keys(watch).sort(), ['call', 'on'])
    const seen = []
    const stop = watch.on('changed', value => seen.push(value))
    const stopOther = p.plugin('other').on('changed', value => seen.push({other:value}))
    const event = (name, revision) => p.receive(JSON.stringify({
      v:1, kind:'event', name, payload:{revision}
    }))
    event('changed', 0)
    event('plugin.watch.changed', 1)
    stop()
    stop()
    event('plugin.watch.changed', 2)
    event('plugin.other.changed', 3)
    stopOther()
    assert.deepEqual(plain(seen), [{revision:1}, {other:{revision:3}}])

    const status = watch.call('status')
    const other = p.plugin('other').call('status', {name:'文件'})
    const [a, b] = p.sent
    assert.equal(a.kind, 'call')
    assert.equal(a.name, 'plugin.watch.status')
    assert.deepEqual(a.payload, {})
    assert.equal(b.name, 'plugin.other.status')
    assert.deepEqual(b.payload, {name:'文件'})
    p.from(b, 'error', 'Plugin not installed')
    p.from(a, 'result', {revision:4})
    await assert.rejects(other, /Plugin not installed/)
    assert.deepEqual(plain(await status), {revision:4})

    const ac = new AbortController()
    const check = watch.call('status', {}, {signal:ac.signal})
    const request = p.sent.at(-1)
    ac.abort()
    await assert.rejects(check, aborted)
    assert.deepEqual(p.sent.at(-1), {...request, kind:'cancel'})
    assert.equal(p.timers.size, 0)
  })

  test(platform + ' rejects malformed plugin names and members before posting', async () => {
    const p = page(platform)
    const name = 'Z9_-' + 'a'.repeat(36)
    const client = p.plugin(name)
    const invalid = ['', 'a.b', 'x:y', 'a\n', '-a', '_a', '9a', 'a b', '測試', name + 'a',
                     'constructor', 'prototype', '__proto__', 123, null, ['valid'], {toString:() => 'valid'}]
    for (const part of invalid) {
      assert.throws(() => p.plugin(part), /Invalid plugin/)
      assert.throws(() => client.on(part, () => {}), /Invalid plugin/)
      await assert.rejects(client.call(part), /Invalid plugin/)
    }
    assert.throws(() => client.on('changed', {}), /Invalid event/)
    for (const body of [null, [], 1, 'string', () => {}, {toJSON:() => []}]) {
      await assert.rejects(client.call(name, body), /object/)
    }
    await assert.rejects(client.call(name, {revision:1n}), /BigInt/)
    await assert.rejects(client.call(name, {text:'界'.repeat(22000)}), /64 KiB/)
    assert.equal(p.sent.length, 0)
    const result = client.call(name)
    assert.equal(p.sent[0].name, 'plugin.' + name + '.' + name)
    p.hide()
    await assert.rejects(result, aborted)
    assert.equal(p.timers.size, 0)
  })

  test(platform + ' preserves calls and events, rejects aborts and ignores stale replies', async () => {
    const p = page(platform)
    let count = 0
    const stop = p.on('counter.changed', value => { count += value.delta })
    const event = JSON.stringify({v:1, kind:'event', name:'counter.changed', payload:{delta:2}})
    p.receive(event)
    stop()
    p.receive(event)
    assert.equal(count, 2)
    const ac = new AbortController()
    const dropped = p.call('counter.add', {delta:5}, {signal:ac.signal})
    const live = p.call('counter.add', {delta:1})
    const [first, second] = p.sent
    assert.equal(first.kind, 'call')
    assert.notEqual(first.id, second.id)
    const reason = new Error('no longer needed')
    ac.abort(reason)
    await assert.rejects(dropped, err => err === reason)
    assert.deepEqual(p.sent[2], {...first, kind:'cancel', payload:{}})
    p.from(first, 'result', {count:6})
    p.from(second, 'result', {count:1})
    assert.equal((await live).count, 1)
    await assert.rejects(p.call('counter.add', {}, {signal:ac.signal}), err => err === reason)
    const pre = p.stream('a', {}, {signal:ac.signal})
    await assert.rejects(pre.result, err => err === reason)
    await assert.rejects(pre.next(), err => err === reason)
    assert.equal(p.sent.length, 3)
    assert.equal(p.timers.size, 0)
  })

  test(platform + ' interleaved channels hold one credit and a break cancels only its producer', async () => {
    const p = page(platform)
    const a = p.stream('counter.watch', {count:3})
    const b = p.stream('counter.watch', {count:2})
    const [first, second] = p.sent
    assert.deepEqual(p.sent.map(m => m.kind), ['open', 'open'])
    p.from(first, 'chunk', {label:'甲'})
    const read = b.next()
    await assert.rejects(b.next(), /already pending/)
    p.from(second, 'chunk', {label:'乙'})
    assert.deepEqual(plain(await read), {done:false, value:{label:'乙'}})
    for await (const item of a) {
      assert.equal(item.label, '甲')
      assert.equal(p.sent.length, 2)
      break
    }
    await assert.rejects(a.result, aborted)
    a.cancel()
    assert.deepEqual(p.sent[2], {...first, kind:'cancel', payload:{}})
    p.from(first, 'chunk', {label:'late'})
    const next = b.next()
    assert.deepEqual(p.sent[3], {...second, kind:'ack', payload:{}})
    p.from(second, 'chunk', {label:'丙'})
    assert.equal((await next).value.label, '丙')
    const final = b.next()
    assert.deepEqual(p.sent[4], {...second, kind:'ack', payload:{}})
    p.from(second, 'result', {total:2})
    assert.equal((await final).done, true)
    assert.equal((await b.result).total, 2)
    assert.equal((await b.next()).done, true)
    await b.return()
    assert.equal(p.sent.length, 5)
    assert.equal(p.timers.size, 0)
  })

  test(platform + ' pulls source records only on demand and reports end', async () => {
    for (const async of [false, true]) {
      const p = page(platform)
      let reads = 0
      function* generate() {
        ++reads
        yield {name:'檔案 📁'}
        ++reads
        yield {name:'二'}
      }
      async function* generateAsync() { yield* generate() }
      const task = p.stream('items.send', {}, {source: async ? generateAsync() : generate()})
      const [open] = p.sent
      assert.equal(reads, 0)
      for (const [i, name] of ['檔案 📁', '二'].entries()) {
        p.from(open, 'pull')
        await tick()
        assert.equal(reads, i + 1)
        assert.deepEqual(p.sent[i + 1], {...open, kind:'source', payload:{name}})
      }
      p.from(open, 'pull')
      await tick()
      assert.deepEqual(p.sent[3], {...open, kind:'end'})
      p.from(open, 'result', {items:2})
      assert.equal((await task.result).items, 2)
      assert.equal(p.timers.size, 0)
    }
  })

  test(platform + ' alternates source and output in the same operation', async () => {
    const p = page(platform)
    const task = p.stream('transform', {mode:'double'}, {source:[{x:1}, {x:2}]})
    const [open] = p.sent
    let read = task.next()
    for (const x of [1, 2]) {
      p.from(open, 'pull')
      await tick()
      assert.deepEqual(p.sent.at(-1), {...open, kind:'source', payload:{x}})
      p.from(open, 'chunk', {y:2*x})
      assert.equal((await read).value.y, 2*x)
      read = task.next()
      assert.deepEqual(p.sent.at(-1), {...open, kind:'ack', payload:{}})
    }
    p.from(open, 'pull')
    await tick()
    assert.deepEqual(p.sent.at(-1), {...open, kind:'end', payload:{}})
    p.from(open, 'result', {sum:6})
    assert.equal((await read).done, true)
    assert.equal((await task.result).sum, 6)
    assert.equal(p.timers.size, 0)
  })

  test(platform + ' cancels in-flight source reads, rejects pending consumers and runs cleanup once', async () => {
    for (const cause of ['signal', 'pagehide', 'throw', 'error', 'overlap', 'return']) {
      const p = page(platform)
      const controller = new AbortController()
      let resolveRead, closed = 0
      const source = {
        [Symbol.asyncIterator]() { return this },
        next() { return new Promise(resolve => { resolveRead = resolve }) },
        async return() { ++closed; throw new Error('cleanup failure') }
      }
      const task = p.stream('duplex', {}, {source, signal:controller.signal})
      const read = task.next()
      const [open] = p.sent
      p.from(open, 'pull')
      const error = new Error('stopped')
      const expected = cause === 'overlap' ? /Unexpected source/ :
        cause === 'pagehide' || cause === 'return' ? aborted : /stopped/
      const checks = [assert.rejects(read, expected), assert.rejects(task.result, expected)]
      if (cause === 'signal') controller.abort(error)
      if (cause === 'pagehide') p.hide()
      if (cause === 'throw') await assert.rejects(task.throw(error), /stopped/)
      if (cause === 'error') p.from(open, 'error', error.message)
      if (cause === 'overlap') p.from(open, 'pull')
      if (cause === 'return') assert.equal((await task.return()).done, true)
      await Promise.all(checks)
      resolveRead({value:{late:true}})
      await tick()
      assert.equal(closed, 1)
      assert.deepEqual(p.sent.map(m => m.kind), cause === 'error' ? ['open'] : ['open', 'cancel'])
      assert.equal(p.timers.size, 0)
    }
  })

  test(platform + ' rejects invalid input and frames without leaking operations', async () => {
    const p = page(platform)
    await assert.rejects(p.call('a', {text:'界'.repeat(22000)}), /64 KiB/)
    await assert.rejects(p.call('a', {toJSON:() => []}), /object payload/)
    assert.equal(p.sent.length, 0)
    for (const item of [null, {}, {value:[]}, {value:{toJSON:() => null}},
                        {value:{text:'界'.repeat(22000)}}, new Error('source failed')]) {
      let closed = false
      const source = {
        [Symbol.iterator]() { return this },
        next() { if (item instanceof Error) throw item; return item },
        return() { closed = true }
      }
      const task = p.stream('load', {}, {source})
      p.from(p.sent.at(-1), 'pull')
      await assert.rejects(task.result, /source|object payload|64 KiB/)
      assert.equal(closed, true)
      assert.equal(p.sent.at(-1).kind, 'cancel')
    }
    for (const invalid of [[], null, 1, 'bad', {extra:true}]) {
      const task = p.stream('load')
      const open = p.sent.at(-1)
      if (invalid?.extra) p.from(open, 'chunk', {})
      p.from(open, 'chunk', invalid)
      // A consumer can use only the iterator without unhandled promise errors.
      await assert.rejects(task.next(), /Invalid bridge response/)
      assert.equal(p.sent.at(-1).kind, 'cancel')
    }
    assert.equal(p.timers.size, 0)
  })

  test(platform + ' refreshes idle timeout on progress and shares the pending limit', async () => {
    const p = page(platform)
    const a = p.stream('watch')
    const [before] = p.timers.keys()
    p.from(p.sent[0], 'chunk', {n:1})
    assert.equal(p.timers.has(before), false)
    await a.next()
    const [during] = p.timers.keys()
    const read = a.next()
    assert.equal(p.timers.has(during), false)
    const [timeout] = p.timers.values()
    timeout()
    await assert.rejects(read, /timed out/)
    await assert.rejects(a.result, /timed out/)
    assert.equal(p.sent.at(-1).kind, 'cancel')
    const calls = Array.from({length:16}, () => p.call('test'))
    const streams = Array.from({length:16}, () => p.stream('watch'))
    await assert.rejects(p.call('test'), /Too many/)
    await assert.rejects(p.plugin('watch').call('status'), /Too many/)
    assert.throws(() => p.stream('watch'), /Too many/)
    assert.equal(p.timers.size, 32)
    p.hide()
    await Promise.all([...calls, ...streams.map(s => s.result)].map(v => assert.rejects(v, aborted)))
    assert.equal(p.timers.size, 0)
    assert.equal(p.sent.filter(m => m.kind === 'cancel').length, 33)
  })

  test(platform + ' tears down failed transports and releases an early-returned source', async () => {
    const p = page(platform)
    let closed = 0
    const source = {
      [Symbol.iterator]() { return this },
      next() { throw new Error('should not pull') },
      return() { ++closed }
    }
    const first = p.stream('watch', {}, {source})
    p.from(p.sent[0], 'result', {})
    await first.result
    const second = p.stream('watch', {}, {source})
    p.from(p.sent[1], 'chunk', {})
    await second.next()
    p.host.postMessage = () => { throw new Error('transport closed') }
    await assert.rejects(second.next(), /transport closed/)
    await assert.rejects(p.stream('watch', {}, {source}).result, /transport closed/)
    await assert.rejects(p.call('test'), /transport closed/)
    assert.equal(closed, 3)
    assert.equal(p.timers.size, 0)
  })
}
