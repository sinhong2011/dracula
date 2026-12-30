#Requires -Version 7.0
# Exercise the v2 template independently of the Blood declaration reader.
param([string]$TypeScript = (Join-Path $PSScriptRoot '../web/docs/node_modules/typescript/bin/tsc'))
$ErrorActionPreference = 'Stop'
$compiler = (Get-Item -LiteralPath $TypeScript).FullName
$template = [IO.File]::ReadAllText("$PSScriptRoot/bindings-client.ts")
$root = [IO.Directory]::CreateDirectory([IO.Path]::GetTempPath()).FullName
$work = Join-Path $root "dracula-client-$([guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory -Path $work
Push-Location -LiteralPath $work
try {
    $declarations = @'
const records = {
  Empty: {},
  Change: { delta: 'i64' },
  Count: { count: 'u64' },
  List: { items: 'Vec<Count>', search: 'Option<str>', previous: 'Option<Count>' },
  Query: { ratio: 'f64', active: 'bool', values: 'Option<Vec<Option<Count>>>', list: 'List' }
} as const
const calls = {
  'counter.add': { input: 'Change', output: 'Count' },
  search: { input: 'Query', output: 'List' },
  clear: { input: 'Empty', output: 'Empty' }
} as const
const streams = {
  download: { input: 'Change', chunk: 'List', output: 'Count' },
  upload: { input: 'Empty', source: 'List', output: 'Count' },
  transform: { input: 'Query', source: 'Change', chunk: 'Count', output: 'List' }
} as const
const events = { 'counter.changed': 'Count', results: 'List' } as const
'@
    $empty = @'
const records = {} as const
const calls = {} as const
const streams = {} as const
const events = {} as const
'@
    [IO.File]::WriteAllText("$work/client.ts", $declarations + [Environment]::NewLine + $template)
    [IO.File]::WriteAllText("$work/empty.ts", $empty + [Environment]::NewLine + $template)
    @'
import {
  call, on, stream, plugin, type PluginClient, type PluginPayload,
  type CallInput, type CallOutput, type EventData, type RecordData,
  type Stream, type StreamInput, type StreamChunk, type StreamOutput, type StreamSource, type StreamOptions
} from './client.js'
const list: RecordData<'List'> = { items: [], search: null, previous: { count: 2 } }
list.items.push({count: 1})
const request: CallInput<'search'> = {list, ratio: 0.5, active: true, values: [null, {count: 1}]}
const result: Promise<CallOutput<'search'>> = call('search', request)
const stop: () => void = on('results', (value: EventData<'results'>) => value.search?.toLowerCase())
call('counter.add', {delta: 2}).then(v => v.count.toFixed())
call('clear', {})
const signal = new AbortController().signal
call('clear', {}, {signal})
const watch: PluginClient = plugin('watch')
const data: PluginPayload = {items: [null, {id: 2}, 'file'], active: true}
const status: Promise<unknown> = watch.call('status', data, {signal})
const off: () => void = watch.on('changed', value => {
  // @ts-expect-error plugin data needs a runtime type guard
  value.revision
})
// @ts-expect-error plugin handles are immutable
watch.on = watch.on
// @ts-expect-error a payload is a record
watch.call('status', [1, 2])
// @ts-expect-error record members must be JSON values
watch.call('status', {items: [() => {}]})
// @ts-expect-error require a topic name
watch.on(null, () => {})
// @ts-expect-error unknown payloads must be narrowed
watch.call('status').then(value => value.revision)
const plain: Stream<StreamChunk<'download'>, StreamOutput<'download'>> = stream('download', {delta: 0})
stream('download', {delta: 1}, {signal}).result.then(data => data.count.toFixed())
const upload = stream('upload', {}, {source: [list]})
const uploadResult: Promise<RecordData<'Count'>> = upload.result
const exchange: StreamInput<'transform'> = request
async function* changes(): AsyncGenerator<StreamSource<'transform'>> { yield {delta: 2} }
const options: StreamOptions<'transform'> = {source: changes(), signal}
const duplex = stream('transform', exchange, options)
async function consume() {
  for await (const chunk of plain) chunk.items[0]?.count.toFixed()
  for await (const chunk of duplex) {
    chunk.count.toFixed()
    // @ts-expect-error chunks differ from source items
    chunk.delta
  }
  for await (const chunk of upload) {
    // @ts-expect-error source-only streams yield no chunks
    chunk.count
  }
  const end = await duplex.result
  end.search?.toLowerCase()
  // @ts-expect-error final output differs from chunks
  end.count
  duplex.cancel()
  await duplex.return()
}
// @ts-expect-error invalid signal
call('clear', {}, {signal: true})
// @ts-expect-error unary methods cannot be streamed
stream('counter.add', {delta: 1})
// @ts-expect-error stream methods cannot be called as unary
call('download', {delta: 1})
// @ts-expect-error stream input follows the schema
stream('download', {count: 3})
// @ts-expect-error cannot send a source to a receive-only stream
stream('download', {delta: 1}, {source: [list]})
// @ts-expect-error upload requires a source
stream('upload', {})
// @ts-expect-error duplex also requires a source
stream('transform', exchange, {signal})
// @ts-expect-error source items are validated against their own record
stream('transform', exchange, {source: [list]})
// @ts-expect-error unsupported producer type
stream('upload', {}, {source: list})
// @ts-expect-error Option is nullable and still required
const missing: RecordData<'List'> = {items: [], previous: null}
// @ts-expect-error unknown record
type Bad = RecordData<'Absent'>
// @ts-expect-error wrong method payload
call('counter.add', request)
// @ts-expect-error unknown method
call('counter.write', {delta: 4})
// @ts-expect-error unregistered event
on('unknown', () => {})
// @ts-expect-error nested array item type
call('search', {...request, values: [{count: '1'}]})
// @ts-expect-error no undeclared fields on an empty record
call('clear', {extra: true})
// @ts-expect-error nested event members must be typed
on('results', value => value.items[0]!.count.toUpperCase())
'@ | Set-Content -LiteralPath 'consumer.ts' -Encoding utf8NoBOM
    & node $compiler --strict --exactOptionalPropertyTypes --noUncheckedIndexedAccess --noEmitOnError --target es2020 --module commonjs consumer.ts empty.ts
    if ($LASTEXITCODE) { throw 'TypeScript inference checks failed.' }

    @'
const assert = require('node:assert/strict')
const {call, on, stream, plugin} = require('./client.js')
const list = {items: [{count: Number.MAX_SAFE_INTEGER}], previous: null, search: '繁中'}
const query = {active: true, ratio: 1.25, list, values: [null, {count: 0}]}
let sent = 0, input, receive, callOptions, reply = list
global.window = {dracula: {
  async call(name, data, options) { sent++; input = data; callOptions = options; return reply },
  on(name, fn) { receive = fn; return () => { receive = undefined } }
}}
async function test() {
  const {signal} = new AbortController()
  assert.throws(() => plugin('watch'), /plugin bridge unavailable/)
  const watch = Object.freeze({
    call: async method => ({method}),
    on: (name, fn) => { fn(name); return () => {} }
  })
  window.dracula.plugin = name => { assert.equal(name, 'watch'); return watch }
  assert.equal(plugin('watch'), watch)
  assert.deepEqual(await plugin('watch').call('status'), {method: 'status'})
  delete window.dracula.plugin
  assert.deepEqual(await call('search', query, {signal}), list)
  assert.equal(callOptions.signal, signal)
  assert.deepEqual(input, query)
  assert.notEqual(input.list.items[0], list.items[0])
  await call('search', {...query, values: null, ratio: 1e250})
  let read = false
  const getter = {get count() { read = true; return 1 }}
  const invalid = [
    {active: 1}, {ratio: Infinity}, {ratio: NaN}, {values: undefined}, {values: [getter]},
    {values: [{count: -1}]}, {values: [{count: 0.01}]}, {values: [{count: 2**53}]},
    {values: [Object.create({count: 3})]}, {values: new Array(1)},
    {values: [JSON.parse('{"count":2,"__proto__":{}}')]},
    {values: [{constructor: 1}]}, {values: Object.assign([], {foo: 'bar'})},
    {list: {...list, search: false}}, {list: {...list, previous: {count: '0'}}},
    {list: {...list, items: [null]}}, {list: {items: [], previous: null}}
  ]
  for (const patch of invalid) await assert.rejects(call('search', {...query, ...patch}), TypeError)
  for (const delta of [0.1, 2**53, -(2**53), NaN, Infinity, '3', 3n, null])
    await assert.rejects(call('counter.add', {delta}), TypeError)
  for (const name of ['constructor', '__proto__', 'toString']) {
    await assert.rejects(call(name, {}), TypeError)
    assert.throws(() => on(name, () => {}), TypeError)
  }
  assert.equal(sent, 2)
  assert.equal(read, false)
  reply = {count: 0}
  for (const delta of [Number.MIN_SAFE_INTEGER, Number.MAX_SAFE_INTEGER])
    assert.deepEqual(await call('counter.add', {delta}), reply)
  reply = {...list, items: [{count: Infinity}]}
  await assert.rejects(call('search', query), TypeError)
  let event
  const stop = on('results', data => { event = data })
  for (const data of [null, [], reply, {...list, extra: 1}, {...list, items: [{}]}])
    assert.throws(() => receive(data), TypeError)
  assert.equal(event, undefined)
  receive(list)
  assert.deepEqual(event, list)
  stop()
  assert.equal(receive, undefined)
  await testStreams(signal)
}

function deferred() {
  let resolve, reject
  const promise = new Promise((ok, fail) => { resolve = ok; reject = fail })
  return {promise, resolve, reject}
}

// Step through the host API without timers. The host owns source cleanup
// and flow control. The client validates exactly what the host asks for.
let opened = 0, host
window.dracula.stream = (name, data, options) => {
  opened++
  const end = deferred(), read = deferred()
  const state = host = {name, data, options, read, end, pulls: 0, cancels: 0}
  function cancel(reason) {
    state.cancels++
    state.reason = reason
    read.reject(reason)
    end.reject(reason)
  }
  return {
    result: end.promise,
    next() { state.pulls++; return read.promise },
    cancel,
    async return() { state.closed = true; cancel('return'); return {done: true} },
    async throw(reason) { cancel(reason); throw reason }
  }
}

async function testStreams(signal) {
  for (const open of [
    () => stream('constructor', {}),
    () => stream('download', {delta: NaN}),
    () => stream('download', {delta: 1}, {source: []}),
    () => stream('upload', {}),
    () => stream('upload', {}, {source: {}}),
    () => stream('transform', {...query, active: 0}, {source: []})
  ]) assert.throws(open, TypeError)
  assert.equal(opened, 0)

  let handle = stream('download', {delta: 2}, {signal})
  assert.equal(host.options.signal, signal)
  assert.equal(handle[Symbol.asyncIterator](), handle)
  assert.equal(host.pulls, 0)
  host.read.resolve({done: false, value: list})
  for await (const item of handle) {
    assert.deepEqual(item, list)
    assert.notEqual(item.items, list.items)
    break
  }
  assert.equal(host.closed, true)
  assert.equal(host.pulls, 1)
  await assert.rejects(handle.result, e => e === 'return')

  handle = stream('upload', {}, {source: [list]})
  const source = host.options.source[Symbol.asyncIterator]()
  const sent = await source.next()
  assert.deepEqual(sent.value, list)
  assert.notEqual(sent.value.items, list.items)
  assert.equal((await source.next()).done, true)
  host.end.resolve({count: 1})
  assert.deepEqual(await handle.result, {count: 1})

  let requests = 0, closed = false
  const pending = deferred()
  const producer = {
    [Symbol.asyncIterator]() { return this },
    async next() {
      requests++
      if (requests === 1) return {done: false, value: {delta: -8}}
      if (requests === 2) return {done: false, value: {delta: '8'}}
      return pending.promise
    },
    async return() { closed = true; return {done: true} }
  }
  handle = stream('transform', query, {source: producer, signal})
  assert.deepEqual(host.data, query)
  assert.notEqual(host.data.list.items, list.items)
  const outgoing = host.options.source[Symbol.asyncIterator]()
  assert.equal(requests, 0)
  assert.deepEqual((await outgoing.next()).value, {delta: -8})
  await assert.rejects(outgoing.next(), TypeError)
  assert.equal(requests, 2)
  const waiting = outgoing.next()
  const closing = outgoing.return()
  assert.equal(closed, true)
  pending.resolve({done: true})
  await Promise.all([waiting, closing])
  host.end.resolve({...list, previous: {count: -1}})
  await assert.rejects(handle.result, TypeError)

  for (const transfer of [
    () => stream('download', {delta: 0}),
    () => stream('upload', {}, {source: []})
  ]) {
    handle = transfer()
    const first = handle.next()
    await assert.rejects(handle.next(), /Already reading/)
    host.read.resolve({done: false, value: {count: 1}})
    await assert.rejects(first, TypeError)
    assert.equal(host.pulls, 1)
    assert.equal(host.cancels, 1)
    await assert.rejects(handle.result, error => error === host.reason)
  }

  for (const method of ['cancel', 'throw', 'return']) {
    handle = stream('download', {delta: 0})
    const next = handle.next()
    const reason = new Error('stop now')
    const closed = handle[method](reason)
    assert.equal(host.cancels, 1)
    const check = error => error === (method === 'return' ? 'return' : reason)
    if (method === 'throw') await assert.rejects(closed, check)
    else await closed
    await assert.rejects(next, check)
    // Deliberately leave .result unread to exercise rejection handling.
  }
}
test().catch(e => { console.error(e); process.exitCode = 1 })
'@ | Set-Content -LiteralPath 'runtime.cjs' -Encoding utf8NoBOM
    & node --unhandled-rejections=strict runtime.cjs
    if ($LASTEXITCODE) { throw 'Nested bridge client checks failed.' }
    Write-Host 'TypeScript record and stream inference, plugin access, validation and cancellation passed.'
} finally {
    Pop-Location
    $dir = Get-Item -LiteralPath $work
    if (!$dir.LinkType -and $dir.Parent.FullName -eq $root.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $dir.Name -match '^dracula-client-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
