// node --test tools/web_runtime_tests.mjs with an existing Playwright install.
// NODE_PATH may point at a local node_modules. No server or network is needed.
import assert from 'node:assert/strict'
import { existsSync, readFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { test } from 'node:test'

const playwright = createRequire(import.meta.url)('playwright')
const read = path => readFileSync(new URL(path, import.meta.url), 'utf8')
const runtime = read('web-runtime.js')
const policy = /const APP_POLICY: str = r#"(.+)"#/.exec(read('../pkg/dracula_web/app.blood'))[1]
const bridge = /const APP_RUNTIME: str = r#"([\s\S]+)"#/.exec(read('../pkg/dracula_web/runtime.blood'))[1]
const theme = JSON.parse(/const THEME: str = (.+)/.exec(read('../pkg/dracula_web/tokens.blood'))[1])
const html = `<section data-key=list><input id=title><input type=password id=secret>
<input type=checkbox id=flag><select data-dracula-key=colors multiple>
<option value="a">a</option><option value="b">b</option></select>
<textarea data-key=body></textarea><button id=click>Test</button>
<div style="height:600px"></div></section><div style="height:1600px"></div>`
const css = 'section{height:150px;overflow:auto}button{color:red}'
const js = `
window.mounts++
window.current = {root, signal, dracula}
dracula.on('counter.changed', () => window.events++)
root.querySelector('button').onclick = () => window.clicks++
return () => window.cleanups++`

async function fixture(browser, {live=true, source=js} = {}) {
  const page = await browser.newPage({viewport:{width:720,height:540}})
  await page.setContent(`<!doctype html>${policy}<script>
  window.mounts = window.events = window.cleanups = window.clicks = window.hooks = 0
  window.sent = []
  window.chrome ??= {}
  window.chrome.webview = {
    postMessage(raw) { sent.push(JSON.parse(raw)) },
    addEventListener(name, receive) { window.deliver = data => receive({data:JSON.stringify(data)}) }
  }
  window.fire = () => deliver({v:1, kind:'event', name:'counter.changed', payload:{count:1}})
  ${live ? 'window.__draculaLive = apply => { window.hooks++; window.update = apply }' : ''}
  </script><script>${bridge}</script>
  <style id="dracula-style">${css}</style><div id="dracula-root">${html}</div>
  <script id="dracula-script" type="text/plain">${source}</script>
  <script>${runtime}</script>`)
  return page
}

for (const name of ['chromium', 'webkit']) {
  test(name + ' trusted WebUI under the AppPage CSP', async t => {
    const browser = await playwright[name].launch({
      executablePath: process.env['DRACULA_' + name.toUpperCase()]
    })
    t.after(() => browser.close())
    if (name === 'chromium' && process.platform === 'win32') {
      await t.test('Windows draws Chinese button glyphs in the selected system family', async t => {
        if (!['msyh.ttc', 'msjh.ttc'].every(file => existsSync(process.env.WINDIR + '/Fonts/' + file))) {
          return t.skip('Both Windows Chinese language font packs are needed')
        }
        const page = await browser.newPage({locale: 'en-US'})
        t.after(() => page.close())
        const cdp = await page.context().newCDPSession(page)
        await cdp.send('DOM.enable')
        await cdp.send('CSS.enable')
        await page.setContent(`<!doctype html><html lang="en">${policy}<style>${theme}</style>
          <body><button>Save</button><code>system()</code></body></html>`)
        const {root} = await cdp.send('DOM.getDocument')
        async function rendered(selector) {
          const {nodeId} = await cdp.send('DOM.querySelector', {nodeId:root.nodeId, selector})
          const {fonts} = await cdp.send('CSS.getPlatformFontsForNode', {nodeId})
          assert.equal(fonts.length, 1)
          assert.ok(fonts[0].glyphCount > 0 && !fonts[0].isCustomFont)
          return fonts[0].postScriptName
        }
        const mono = await rendered('code')
        for (const [lang, text, face] of [
          ['zh-Hant', '儲存', /^MicrosoftJhengHeiUI/],
          ['zh-Hans', '保存', /^MicrosoftYaHeiUI/],
          ['en', 'Save', /^SegoeUI/]
        ]) {
          await page.evaluate(async ([lang, text]) => {
            document.documentElement.lang = lang
            document.querySelector('button').textContent = text
            await document.fonts.ready
          }, [lang, text])
          assert.match(await rendered('button'), face)
          assert.equal(await rendered('code'), mono)
        }
        for (const folder of ['web', 'typescript/web']) {
          const sheet = await page.addStyleTag({content:read('../examples/bridge/' + folder + '/style.css')})
          await page.evaluate(async () => {
            document.documentElement.lang = 'zh-Hant'
            const button = document.querySelector('button')
            button.lang = 'zh-Hans'
            button.textContent = '保存'
            await document.fonts.ready
          })
          assert.match(await rendered('button'), /^MicrosoftYaHeiUI/)
          await sheet.evaluate(style => style.remove())
        }
      })
    }
    await t.test('both bridge templates honor button language overrides', async () => {
      const page = await browser.newPage()
      for (const folder of ['web', 'typescript/web']) {
        const style = read('../examples/bridge/' + folder + '/style.css')
        await page.setContent(`<!doctype html><html lang="zh-Hant">${policy}<style>${theme}</style>
          <style>${style}</style><body><button>儲存</button><button lang="zh-Hans">保存</button></body></html>`)
        const [tw, cn] = await page.locator('button').evaluateAll(nodes =>
          nodes.map(node => getComputedStyle(node).fontFamily))
        assert.match(tw, /^system-ui,.*Microsoft JhengHei UI/)
        assert.match(cn, /^system-ui,.*Microsoft YaHei UI/)
        assert.doesNotMatch(cn, /JhengHei/)
      }
      await page.close()
    })
    await t.test('offline UI fonts follow local language changes and preserve code', async () => {
      const page = await browser.newPage()
      const requests = []
      page.on('request', request => requests.push(request.url()))
      await page.setContent(`<!doctype html><html lang="en">${policy}<style>${theme}</style>
        <body><section lang="zh-Hant"><button>儲存</button>
          <span lang="zh-Hans"><input value="保存"></span><i lang="en">Save</i>
          <code><span lang="zh-Hans">example()</span></code>
        </section></body>`)
      const fonts = await page.evaluate(() => {
        const family = selector => getComputedStyle(document.querySelector(selector)).fontFamily
        const mixed = ['body', 'button', 'input', 'i', 'code', 'code span'].map(family)
        document.querySelector('section').lang = 'zh-CN'
        document.documentElement.lang = 'zh-TW'
        return [...mixed, family('button'), family('body')]
      })
      const [english, traditional, simplified, nested, code, snippet, cn, tw] = fonts
      assert.match(english, /^system-ui,/)
      assert.match(traditional, /^system-ui,.*Microsoft JhengHei UI.*PingFang TC.*Noto Sans CJK TC/)
      assert.match(simplified, /^system-ui,.*Microsoft YaHei UI.*PingFang SC.*Noto Sans CJK SC/)
      assert.equal(nested, english)
      assert.equal(cn, simplified)
      assert.equal(tw, traditional)
      assert.match(code, /monospace/)
      assert.equal(snippet, code)
      assert.deepEqual(requests, [])
      await page.close()
    })
    await t.test('trusted UI and passive replies share type roles without overriding authored text', async t => {
      const page = await browser.newPage()
      t.after(() => page.close())
      for (const mode of ['app', 'reply']) {
        await page.setContent(`<!doctype html><html lang="zh-Hant" data-dracula-${mode}>
          ${policy}<style>${theme}</style><style>
          h3 { font: italic 500 22px/31px serif }
          .local { font: var(--type-heading) }
          .code { font: var(--type-code) }
          </style><body>
          <h1>Title</h1><h2>Heading</h2><p>Body</p><label>Label</label><small>Caption</small>
          <button>Go</button><input><h3>Custom</h3><code class="code">print()</code>
          <div lang="zh-Hans"><span class="local">标题</span></div>
          <div style="font-size:19px;line-height:29px;font-weight:700">Custom text</div>
          </body>`)
        const actual = await page.evaluate(() => {
          const style = selector => getComputedStyle(document.querySelector(selector))
          const metrics = selector => {
            const {fontSize, lineHeight, fontWeight} = style(selector)
            return [parseFloat(fontSize), parseFloat(lineHeight), parseInt(fontWeight)]
          }
          const dimensions = ['h1', 'h2', 'p', 'label', 'small', 'button', 'input', '.code', '.local',
            'h3', 'div:last-child'].map(metrics)
          const ink = document.createElement('div')
          document.body.append(ink)
          const ctx = document.createElement('canvas').getContext('2d')
          const colors = ['light', 'dark', 'darcula', 'darcula-light'].map(key => {
            document.documentElement.dataset.draculaTheme = key
            document.documentElement.classList.toggle('dark', key === 'dark' || key === 'darcula')
            return ['primary', 'secondary', 'tertiary', 'disabled'].map(level => {
              ink.style.color = 'var(--ink-' + level + ')'
              ctx.clearRect(0, 0, 1, 1)
              ctx.fillStyle = getComputedStyle(ink).color
              ctx.fillRect(0, 0, 1, 1)
              return ctx.getImageData(0, 0, 1, 1).data[3]
            })
          })
          return {dimensions, colors, families: ['body', '.local', '.code', 'h3'].map(s => style(s).fontFamily)}
        })
        assert.deepEqual(actual.dimensions, [
          [26,32,600], [17,24,600], [14,21,400], [13,18,500], [12,16,400], [13,18,500],
          [14,21,400], [13,21,400], [17,24,600], [22,31,500], [19,29,700],
        ])
        assert.match(actual.families[0], /Microsoft JhengHei UI/)
        assert.match(actual.families[1], /Microsoft YaHei UI/)
        assert.doesNotMatch(actual.families[1], /JhengHei/)
        assert.match(actual.families[2], /monospace/)
        assert.equal(actual.families[3], 'serif')
        for (const row of actual.colors) {
          row.forEach((alpha, i) => assert.ok(Math.abs(alpha / 255 - [1, .72, .55, .38][i]) < .005, row))
        }
      }
    })
    await t.test('production mount and disposal without the development hook', async () => {
      const page = await fixture(browser, {live:false})
      assert.deepEqual(await page.evaluate(() => {
        fire()
        window.dispatchEvent(new Event('pagehide'))
        fire()
        return [mounts, hooks, typeof window.update, cleanups, current.signal.aborted, events]
      }), [1,0,'undefined',1,true,1])
    })

    await t.test('style refresh keeps DOM and live tasks, then remount retains keyed state', async () => {
      const page = await fixture(browser)
      const next = {html, css:css + 'button{color:blue}', js}
      assert.deepEqual(await page.evaluate(async snapshot => {
        const prev = window.previous = current
        window.input = document.querySelector('#title')
        input.value = '早安 Dracula'
        input.focus()
        input.setSelectionRange(2, 6, 'backward')
        document.querySelector('#secret').value = 'leave behind'
        document.querySelector('#flag').checked = true
        document.querySelector('select').options[1].selected = true
        document.querySelector('textarea').value = 'draft'
        // WebKit may scroll the focused selection into view on its next paint.
        // Complete that step before simulating a user scrolling away.
        await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)))
        document.querySelector('section').scrollTop = 85
        scrollTo(0, 213)
        window.caller = new AbortController()
        prev.dracula.stream('samples', {}, {signal: caller.signal})
        prev.dracula.call('sample', {}).catch(e => {window.canceled = e.name})
        update(snapshot)
        fire()
        const button = document.querySelector('#click')
        button.click()
        return [hooks, mounts, cleanups, input === document.activeElement, prev === current,
          events, clicks, sent.length, getComputedStyle(button).color]
      }, next), [1,1,0,true,true,1,1,2,'rgb(0, 0, 255)'])
      assert.deepEqual(await page.evaluate(snapshot => {
        update(snapshot)
        fire()
        const field = document.querySelector('#title')
        return [mounts, cleanups, events, previous.signal.aborted, caller.signal.aborted,
          current.root !== previous.root, field === document.activeElement, field.value,
          field.selectionStart, field.selectionEnd, field.selectionDirection,
          document.querySelector('#flag').checked, document.querySelector('#secret').value,
          document.querySelector('select').value, document.querySelector('textarea').value,
          document.querySelector('section').scrollTop, window.scrollY,
          sent.filter(m => m.kind === 'cancel').length]
      }, {...next, html:'<p>New</p>' + html}), [
        2,1,2,true,false,true,true,'早安 Dracula',2,6,'backward',true,'','b','draft',85,213,2
      ])
      assert.equal(await page.evaluate(() => window.canceled), 'AbortError')
      assert.deepEqual(await page.evaluate(snapshot => {
        update(snapshot)
        document.querySelector('#click').click()
        fire()
        return [mounts, cleanups, events, clicks, document.querySelector('#title').value]
      }, {...next, html:'<p>New</p>' + html, js:js.replace('clicks++','clicks += 3')}), [3,2,3,4,'早安 Dracula'])
    })

    await t.test('malformed and throwing scripts preserve the last working mount', async () => {
      const page = await fixture(browser)
      assert.deepEqual(await page.evaluate(snapshot => {
        const old = current, title = document.querySelector('#title')
        title.value = 'keep'
        title.focus()
        const errors = []
        for (const change of [null, {...snapshot, js:'const broken ='},
          {...snapshot, js:`dracula.on('counter.changed', () => window.events += 99)
            dracula.stream('broken', {})
            throw Error("broken mount")`}]) {
          try { update(change) } catch (error) { errors.push(error.name) }
        }
        fire()
        const button = document.querySelector('#click')
        button.click()
        return [errors, title === document.activeElement, title.value, old.signal.aborted,
          old.root.isConnected, clicks, events, cleanups, getComputedStyle(button).color,
          sent.map(m => m.kind)]
      }, {html:'<p>Broken</p>',css:'button{color:blue}'}), [
        ['TypeError','SyntaxError','Error'], true, 'keep', false, true, 1, 1, 0, 'rgb(255, 0, 0)', ['open','cancel']
      ])
    })

    await t.test('broken initial script can be repaired by a new snapshot', async () => {
      const page = await fixture(browser, {source:'throw Error("retry")'})
      assert.deepEqual(await page.evaluate(snapshot => {
        update(snapshot)
        fire()
        return [hooks, mounts, events, cleanups]
      }, {html,css,js}), [1,1,1,0])
    })

    await t.test('replacing a page releases plugin listeners and pending calls', async () => {
      const page = await fixture(browser)
      const result = await page.evaluate(async next => {
        const plugin = current.dracula.plugin('watch')
        const received = []
        plugin.on('changed', payload => received.push(payload.n))
        const notify = n => deliver({v:1, kind:'event', name:'plugin.watch.changed', payload:{n}})
        notify(1)
        const pending = plugin.call('status', {}).catch(error => error.name)
        update(next)
        notify(2)
        return [received, await pending, sent.map(frame => frame.kind), sent[0].name]
      }, {html,css,js:js + '\n// restart'})
      assert.deepEqual(result, [[1], 'AbortError', ['call','cancel'], 'plugin.watch.status'])
      await page.close()
    })
    await t.test('caller and mount cancellation also work without AbortSignal.any', async () => {
      const page = await fixture(browser)
      assert.deepEqual(await page.evaluate(async snapshot => {
        Object.defineProperty(AbortSignal, 'any', {value: undefined})
        const controller = new AbortController()
        const {signal} = controller
        const active = new Set()
        const add = signal.addEventListener.bind(signal)
        const remove = signal.removeEventListener.bind(signal)
        signal.addEventListener = (event, fn, options) => { active.add(fn); add(event, fn, options) }
        signal.removeEventListener = (event, fn) => { active.delete(fn); remove(event, fn) }
        const request = current.dracula.call('get', {}, {signal})
        deliver({v:1, kind:'result', id:sent[0].id, payload:{}})
        await request
        const completed = active.size
        const stream = current.dracula.stream('samples', {}, {signal})
        controller.abort('stop')
        const reason = await stream.result.catch(e => e)
        const other = new AbortController()
        const pending = current.dracula.call('get', {}, {signal:other.signal}).catch(e => e.name)
        current.root.className = 'stale'
        update(snapshot)
        return [completed, active.size, reason, await pending, other.signal.aborted,
          current.root.className, sent.map(m => m.kind)]
      }, {html,css,js:js + '\n// change'}), [0,0,'stop','AbortError',false,'',['call','open','cancel','call','cancel']])
    })
  })
}
