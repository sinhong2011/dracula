// node --test tools/extension_runtime_tests.mjs with Playwright and its browsers.
// Exercise the page bootstrap and the real AppPage bridge under the production CSP.
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { test } from 'node:test'

const playwright = createRequire(import.meta.url)('playwright')
function literal(file, name) {
  const source = readFileSync(new URL('../pkg/dracula_web/' + file + '.blood', import.meta.url), 'utf8')
  return source.split('const ' + name + ': str = r#"')[1].split('"#')[0]
}
const policy = literal('app', 'APP_POLICY')
const bridge = literal('runtime', 'APP_RUNTIME')
const boot = literal('extensions_runtime', 'EXTENSIONS_BOOT')

async function fixture(browser, name) {
  const page = await browser.newPage()
  await page.setContent(`<!doctype html>${policy}<script>
  window.receipts = []
  window.log = []
  const send = raw => {
    const msg = JSON.parse(raw)
    if (msg.kind !== 'call') return
    receipts.push([msg.name, msg.payload])
    queueMicrotask(() => deliver({v:1,kind:'result',id:msg.id,payload:{}}))
  }
  if ('${name}' === 'webkit') {
    window.webkit = {messageHandlers:{dracula:{postMessage:send}}}
    window.deliver = msg => window.__draculaReceive(JSON.stringify(msg))
  } else {
    window.chrome ??= {}
    window.chrome.webview = {
      postMessage:send,
      addEventListener(_, fn) { window.deliver = msg => fn({data:JSON.stringify(msg)}) }
    }
  }
  </script><script>${bridge}</script>${boot}
  <main><h1>Notes</h1></main><script>
  window.command = (op, id, token, args={}) => deliver({v:1,kind:'event',
    name:'dracula.extensions.command', payload:{op,id,token,...args}})
  window.list = () => Array.from(document.querySelectorAll('main > div'),
    el => [el.dataset.extension, el.dataset.build, el.textContent])
  window.api = {
    'note.read': () => '工作日誌',
    'note.write': () => { throw Error('ungranted') },
    'log': value => log.push(value)
  }
  window.ready = DraculaExtensions.start(document.querySelector('main'), api)
  </script>`)
  assert.deepEqual(await page.evaluate(async () => {
    await ready
    return receipts.shift()
  }), ['dracula.extensions.ready', {}])
  return page
}

const note = 'org.dracula.notes'
const counter = 'org.dracula.counter'
const good = `(await Promise.resolve())
const internalName = root.dataset.build
if (root.isConnected || !Object.isFrozen(api) || Object.getPrototypeOf(api) ||
    'note.write' in api || 'toString' in api) throw new Error('Invalid scope')
root.textContent = api['note.read']() + ' </script>'
signal.addEventListener('abort', () => api.log('abort:' + internalName))
return async () => {
  await new Promise(resolve => setTimeout(resolve, 10))
  api.log('cleanup:' + internalName)
}`

function action(page, op, id, token) {
  return page.evaluate(args => command(...args), [op,id,token])
}
function trial(page, id, build, token, source, capabilities=['log','note.read']) {
  return page.evaluate(({id,build,token,source,capabilities}) => {
    command('begin', id, token, {build, capabilities})
    for (const data of Array.isArray(source) ? source : [source]) command('chunk', id, token, {data})
    command('trial', id, token)
  }, {id,build,token,source,capabilities})
}
async function receipt(page, method, id, token, ok=true) {
  await page.waitForFunction(() => receipts.length, null, {timeout:3000})
  assert.deepEqual(await page.evaluate(() => receipts.shift()), ['dracula.extensions.' + method, {id,token,ok}])
}
async function install(page, id, build, token, source) {
  await trial(page, id, build, token, source)
  await receipt(page, 'trial', id, token)
  await action(page, 'commit', id, token)
  await receipt(page, 'done', id, token)
}

for (const name of ['chromium', 'webkit']) {
  test(name + ' extension lifecycle', async t => {
    const browser = await playwright[name].launch({executablePath:process.env['DRACULA_' + name.toUpperCase()]})
    t.after(() => browser.close())

    await t.test('scopes grants, stages modules, swaps in place and retires only the requested id', async () => {
      const page = await fixture(browser, name)
      await assert.rejects(page.evaluate(() => DraculaExtensions.start(document.body, api)), /already started/)
      const scripts = await page.locator('script').count()
      await install(page, note, 1, 'a', [good.slice(0, 20), good.slice(20)])
      await install(page, counter, 9, 'b', 'root.textContent = "9"')
      await trial(page, note, 2, 'c', good)
      await receipt(page, 'trial', note, 'c')
      await action(page, 'commit', counter, 'c')
      await action(page, 'abort', note, 'a')
      const label = '工作日誌 </script>'
      assert.deepEqual(await page.evaluate(() => [list(), log, receipts, 'internalName' in window]),
        [[[note,'1',label], [counter,'9','9']], [], [], false])
      await action(page, 'commit', note, 'c')
      await receipt(page, 'done', note, 'c')
      assert.deepEqual(await page.evaluate(() => [list(),log]),
        [[[note,'2',label], [counter,'9','9']], ['abort:1','cleanup:1']])
      await action(page, 'remove', note, 'd')
      await receipt(page, 'done', note, 'd')
      assert.deepEqual(await page.evaluate(() => [list(),log, document.querySelector('h1').textContent]),
        [[[counter,'9','9']], ['abort:1','cleanup:1','abort:2','cleanup:2'], 'Notes'])
      assert.equal(await page.locator('script').count(), scripts)
    })

    await t.test('rejects invalid trials and leaves the running module attached', async () => {
      const page = await fixture(browser, name)
      await install(page, note, 1, 'live', good)
      const scripts = await page.locator('script').count()
      await page.evaluate(() => { window.old = document.querySelector('main > div') })
      const failures = [
        ['const broken ='], ['throw Error("bad")'], ['await Promise.reject(Error("bad"))'],
        ['return 1'], [''], [['//','x\0y']], [['//','字'.repeat(10000),'字'.repeat(10000)]],
        ['api.log("unexpected")', ['log','missing']], ['api.log("unexpected")', ['log','log']],
        ['api.log("unexpected")', ['log','constructor']]
      ]
      for (const [i, [source, caps]] of failures.entries()) {
        await trial(page, note, 2, String(i), source, caps)
        await receipt(page, 'trial', note, String(i), false)
        await action(page, 'commit', note, String(i))
      }
      assert.deepEqual(await page.evaluate(() => [old.isConnected, list().length, log, receipts]), [true,1,[],[]])
      assert.equal(await page.locator('script').count(), scripts)
    })

    await t.test('aborts pending or ready trials and retires late cleanup without stale receipts', async () => {
      const page = await fixture(browser, name)
      await install(page, note, 1, 'one', good)
      await page.evaluate(() => { api.wait = () => new Promise(resolve => { window.resume = resolve }) })
      await trial(page, note, 2, 'two', `
        signal.onabort = () => api.log('abort')
        await api.wait()
        return () => api.log('late')`, ['log','wait'])
      await action(page, 'commit', note, 'two')
      await action(page, 'abort', note, 'two')
      await trial(page, note, 3, 'three', good)
      await receipt(page, 'trial', note, 'three')
      await page.evaluate(() => resume())
      await action(page, 'abort', note, 'three')
      await page.waitForFunction(() => log.length === 4, null, {timeout:2000})
      assert.deepEqual(await page.evaluate(() => [list()[0][1],log,receipts]),
        ['1',['abort','late','abort:3','cleanup:3'],[]])
      await trial(page, counter, 4, 'four', good)
      await receipt(page, 'trial', counter, 'four')
      await page.evaluate(() => window.dispatchEvent(new Event('pagehide')))
      await action(page, 'commit', counter, 'four')
      await page.waitForFunction(() => log.length === 8, null, {timeout:2000})
      assert.deepEqual(await page.evaluate(() => [list(),log.slice(-4).sort(),receipts]),
        [[],['abort:1','abort:4','cleanup:1','cleanup:4'],[]])
    })

    await t.test('stuck or thrown cleanup cannot stall subsequent installs', async () => {
      const page = await fixture(browser, name)
      await install(page, note, 1, 'first', 'return () => new Promise(() => {})')
      await install(page, note, 2, 'next', 'return () => { throw Error("cleanup") }')
      await action(page, 'remove', note, 'removed')
      await receipt(page, 'done', note, 'removed')
      assert.deepEqual(await page.evaluate(() => list()), [])
    })
  })
}
