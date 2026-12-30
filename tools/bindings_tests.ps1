#Requires -Version 7.0
# Run after installing web/docs development dependencies. Only tests use Node.
param([string]$TypeScript = (Join-Path $PSScriptRoot '../web/docs/node_modules/typescript/bin/tsc'))
$ErrorActionPreference = 'Stop'
$generator = Join-Path $PSScriptRoot 'bindings.ps1'
$sample = Join-Path $PSScriptRoot '../examples/bridge'
$compiler = (Get-Item -LiteralPath $TypeScript).FullName
& $generator -Schema "$sample/dracula.bridge.json" -OutFile "$sample/web/dracula.ts" -Check

function Assert-DraculaBindingError([scriptblock]$Action, [string]$Pattern) {
    try { & $Action } catch {
        if ($_.Exception.Message -notmatch $Pattern) { throw }
        return
    }
    throw "Expected a bindings error matching $Pattern."
}

$base = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$work = Join-Path $base "dracula bindings $([guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory -Path $work
Push-Location -LiteralPath $work
try {
    $schema = Join-Path $work 'dracula.bridge.json'
    $client = Join-Path $work 'web/dracula.ts'
    # Existing v1 projects use an explicit JSON schema without a Blood source.
    @'
{
  "version": 1,
  "calls": {
    "counter.add": {
      "input": { "delta": "number" },
      "output": { "count": "number" }
    }
  },
  "events": { "counter.changed": { "count": "number" } }
}
'@ | Set-Content -LiteralPath $schema -Encoding utf8NoBOM
    Assert-DraculaBindingError { & $generator -Check } 'missing or stale'
    if (Test-Path -LiteralPath $client) { throw 'Check created output.' }
    & $generator
    & $generator -OutFile 'second.ts'
    if ([IO.File]::ReadAllText($client) -cne [IO.File]::ReadAllText("$work/second.ts")) {
        throw 'Generation depends on the output location.'
    }
    $valid = [IO.File]::ReadAllText($schema)
    [IO.File]::WriteAllText($schema, $valid.Replace('counter.add', 'counter.increment'))
    Assert-DraculaBindingError { & $generator -Check } 'missing or stale'
    [IO.File]::WriteAllText($schema, $valid)
    & $generator -Check
    [IO.File]::WriteAllText("$work/custom.ts", 'export const x = 1')
    Assert-DraculaBindingError { & $generator -OutFile 'custom.ts' } 'handwritten'
    if ([IO.File]::ReadAllText("$work/custom.ts") -cne 'export const x = 1') { throw 'Replaced user code.' }

    $cases = @{
        'schema version' = $valid.Replace('"version": 1', '"version": "1"')
        'duplicate name' = $valid.Replace('"version": 1', '"version": 1, "version": 1')
        'missing calls' = $valid.Replace('"output": { "count": "number" }', '').Replace('"delta": "number" },', '"delta": "number" }')
        'unknown key' = $valid.Replace('"output"', '"typo"')
        'invalid name' = $valid.Replace('counter.add', 'counter\";alert(1)//')
        'expected number' = $valid.Replace('"number"', '"number\";alert(1)//"')
        'expected number, string' = $valid.Replace('"number"', '"numb\u0000er"')
        'expected an object' = $valid.Replace('{ "delta": "number" }', '[]')
    }
    foreach ($case in $cases.GetEnumerator()) {
        [IO.File]::WriteAllText($schema, $case.Value)
        Assert-DraculaBindingError { & $generator } $case.Key
    }
    [IO.File]::WriteAllText($schema, '{"version":1,"calls":{},"events":{}}')
    & $generator -OutFile 'empty.ts'
    $other = '{"version":1,"calls":{"reset":{"input":{},"output":{}},"write":{"input":{"text":"string","active":"boolean"},"output":{}}},"events":{}}'
    [IO.File]::WriteAllText($schema, $other)
    & $generator -OutFile 'more.ts'
    [IO.File]::WriteAllText($schema, $other.Replace('"text":"string","active":"boolean"', '"active":"boolean","text":"string"'))
    & $generator -OutFile 'more.ts' -Check

    @'
import { call, on } from './web/dracula.js'
import { call as more } from './more.js'
const result: Promise<{count: number}> = call('counter.add', {delta: 1})
const stop: () => void = on('counter.changed', ({count}) => count.toFixed())
more('reset', {})
more('write', {text: '繁體', active: true})
// @ts-expect-error unknown method
call('counter.delete', {})
// @ts-expect-error wrong argument type
call('counter.add', {delta: '1'})
// @ts-expect-error unknown payload field
call('counter.add', {delta: 1, scope: 'all'})
// @ts-expect-error unknown event
on('bad', () => {})
// @ts-expect-error event payload is typed
on('counter.changed', data => data.missing)
// @ts-expect-error an empty shape rejects fields
more('reset', {extra: true})
// @ts-expect-error required field
more('write', {text: 'ok'})
'@ | Set-Content -LiteralPath 'consumer.ts' -Encoding utf8NoBOM
    & node $compiler --strict --noUncheckedIndexedAccess --noEmitOnError --target es2020 --module commonjs consumer.ts empty.ts
    if ($LASTEXITCODE) { throw 'TypeScript client checks failed.' }

    @'
const assert = require('node:assert/strict')
const {call, on} = require('./web/dracula.js')
let listener, sent = 0
global.window = {dracula: {
  async call(name, data) {
    sent++
    assert.equal(name, 'counter.add')
    assert.equal('toJSON' in data, false)
    return {count: data.delta === 1 ? 1 : 'bad'}
  },
  on(name, receive) {
    assert.equal(name, 'counter.changed')
    listener = receive
    return () => { listener = undefined }
  }
}}
async function main() {
  assert.deepEqual(await call('counter.add', {delta:1}), {count:1})
  for (const data of [{delta:NaN}, {delta:Infinity}, {delta:'1'}, {}, [], null, {delta:1, extra:true}])
    await assert.rejects(call('counter.add', data), TypeError)
  await assert.rejects(call('toString', {}), TypeError)
  assert.equal(sent, 1)
  const custom = Object.assign(Object.create({toJSON: () => ({delta:0})}), {delta:1})
  assert.deepEqual(await call('counter.add', custom), {count:1})
  await assert.rejects(call('counter.add', {delta:2}), TypeError)
  let count
  const stop = on('counter.changed', data => { count = data.count })
  listener({count:2})
  for (const data of [{count:false}, {total:3}, {count:4, extra:1}, null, [], Object.create({count:5})])
    assert.throws(() => listener(data), TypeError)
  assert.equal(count, 2)
  stop()
  assert.equal(listener, undefined)
  assert.throws(() => on('constructor', () => {}), TypeError)
}
main().catch(e => { console.error(e); process.exitCode = 1 })
'@ | Set-Content -LiteralPath 'runtime.cjs' -Encoding utf8NoBOM
    & node runtime.cjs
    if ($LASTEXITCODE) { throw 'TypeScript client runtime checks failed.' }
    Write-Host 'Bridge generation, strict types, call results and event delivery passed.'
} finally {
    Pop-Location
    if ([IO.Path]::GetFullPath($work).StartsWith($base) -and (Split-Path -Leaf $work) -match '^dracula bindings [0-9a-f]{32}$') {
        Remove-Item -LiteralPath $work -Recurse -Force
    }
}
