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
const events = { 'counter.changed': 'Count', results: 'List' } as const
'@
    $empty = @'
const records = {} as const
const calls = {} as const
const events = {} as const
'@
    [IO.File]::WriteAllText("$work/client.ts", $declarations + [Environment]::NewLine + $template)
    [IO.File]::WriteAllText("$work/empty.ts", $empty + [Environment]::NewLine + $template)
    @'
import { call, on, type CallInput, type CallOutput, type EventData, type RecordData } from './client.js'
const list: RecordData<'List'> = { items: [], search: null, previous: { count: 2 } }
list.items.push({count: 1})
const request: CallInput<'search'> = {list, ratio: 0.5, active: true, values: [null, {count: 1}]}
const result: Promise<CallOutput<'search'>> = call('search', request)
const stop: () => void = on('results', (value: EventData<'results'>) => value.search?.toLowerCase())
call('counter.add', {delta: 2}).then(v => v.count.toFixed())
call('clear', {})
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
    & node $compiler --strict --noUncheckedIndexedAccess --noEmitOnError --target es2020 --module commonjs consumer.ts empty.ts
    if ($LASTEXITCODE) { throw 'TypeScript inference checks failed.' }

    @'
const assert = require('node:assert/strict')
const {call, on} = require('./client.js')
const list = {items: [{count: Number.MAX_SAFE_INTEGER}], previous: null, search: '繁中'}
const query = {active: true, ratio: 1.25, list, values: [null, {count: 0}]}
let sent = 0, input, receive, reply = list
global.window = {dracula: {
  async call(name, data) { sent++; input = data; return reply },
  on(name, fn) { receive = fn; return () => { receive = undefined } }
}}
async function test() {
  assert.deepEqual(await call('search', query), list)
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
}
test().catch(e => { console.error(e); process.exitCode = 1 })
'@ | Set-Content -LiteralPath 'runtime.cjs' -Encoding utf8NoBOM
    & node runtime.cjs
    if ($LASTEXITCODE) { throw 'Nested bridge client checks failed.' }
    Write-Host 'TypeScript record inference, nested validation and numeric bounds passed.'
} finally {
    Pop-Location
    $dir = Get-Item -LiteralPath $work
    if (!$dir.LinkType -and $dir.Parent.FullName -eq $root.TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        $dir.Name -match '^dracula-client-[a-f0-9]{32}$') {
        Remove-Item -LiteralPath $dir.FullName -Recurse -Force
    }
}
