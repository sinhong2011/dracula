// Trusted frontend compiler. The application supplies browser inputs only.
// No project JavaScript, package scripts, tsconfig plugins or local CLI run.
'use strict'
const fs = require('node:fs')
const path = require('node:path')
const { TextDecoder } = require('node:util')
const [, , moduleFile, workspace] = process.argv
const esbuild = require(moduleFile)
const web = path.join(fs.realpathSync(workspace), 'web')
const dependencies = path.join(web, 'node_modules')
const decoder = new TextDecoder('utf-8', { fatal: true })
const limit = 512 * 1024
const inputs = new Map()
const names = new Map()
let remaining = 8 * 1024 * 1024
const loaders = new Map(Object.entries({
  '.ts':'ts', '.tsx':'tsx', '.mts':'ts', '.cts':'ts',
  '.js':'js', '.mjs':'js', '.cjs':'js', '.jsx':'jsx',
  '.json':'json', '.css':'css', '.png':'dataurl', '.jpg':'dataurl',
  '.jpeg':'dataurl', '.webp':'dataurl', '.gif':'dataurl', '.avif':'dataurl', '.svg':'dataurl'
}))

function under(base, file) {
  const relative = path.relative(base, file)
  return relative !== '' && !path.isAbsolute(relative) &&
    relative !== '..' && !relative.startsWith('..' + path.sep)
}

function validPart(part) {
  return part && !/[\x00-\x1f\x7f\\:*?"<>|]|[ .]$/u.test(part) &&
    !/^(?:CON|PRN|AUX|NUL|CONIN\$|CONOUT\$|(?:COM|LPT)[0-9¹²³]) *(?:\.|$)/i.test(part)
}

function local(file) {
  if (!under(web, file)) throw Error('Import must stay inside web/')
  const parts = path.relative(web, file).split(path.sep)
  if (!parts.every(validPart)) throw Error('Invalid WebUI import path')
  return 'web/' + parts.join('/')
}

// Source trees are regular files. pnpm may link a package to the virtual
// store within web/node_modules. Do not follow workspace or global links.
function checkPath(file, name, mustExist) {
  let current = web
  for (const part of name.slice(4).split('/')) {
    current = path.join(current, part)
    const st = fs.lstatSync(current, { throwIfNoEntry: false })
    if (!st && !mustExist) return
    if (st?.isSymbolicLink()) {
      if (!under(dependencies, current) || !under(dependencies, fs.realpathSync(current))) {
        throw Error('Refusing linked WebUI path ' + name)
      }
    } else if (!st || (current !== file && !st.isDirectory()) ||
               (current === file && !st.isFile() && (!st.isDirectory() || mustExist))) {
      throw Error('Expected a regular WebUI module at ' + name)
    }
  }
  const actual = fs.realpathSync(file)
  const base = under(dependencies, file) ? dependencies : web
  if (!under(base, actual)) throw Error('Resolved outside the WebUI tree at ' + name)
}

function load(file) {
  const name = local(file)
  if (inputs.has(name)) return inputs.get(name)
  const previous = names.get(name.toLowerCase())
  if (previous) throw Error('Ambiguous WebUI path casing: ' + previous + ' and ' + name)
  if (inputs.size >= 512) throw Error('WebUI module graph exceeds 512 files')
  const loader = loaders.get(path.extname(file).toLowerCase())
  if (!loader || /\.d\.[cm]?ts$/i.test(file)) throw Error('Unsupported WebUI module ' + name)
  checkPath(file, name, true)
  const flags = fs.constants.O_RDONLY | (fs.constants.O_NOFOLLOW || 0) | (fs.constants.O_NONBLOCK || 0)
  const fd = fs.openSync(file, flags)
  let bytes
  try {
    const st = fs.fstatSync(fd)
    if (!st.isFile() || (!under(dependencies, file) && st.nlink !== 1)) {
      throw Error('Expected a regular unlinked WebUI module at ' + name)
    }
    if (st.size > remaining) throw Error('WebUI module graph exceeds 8 MiB at ' + name)
    remaining -= st.size
    bytes = Buffer.alloc(st.size)
    let at = 0
    while (at < bytes.length) {
      const n = fs.readSync(fd, bytes, at, bytes.length - at)
      if (!n) throw Error('Module changed during read: ' + name)
      at += n
    }
    if (fs.readSync(fd, Buffer.alloc(1), 0, 1)) throw Error('Module changed during read: ' + name)
  } finally { fs.closeSync(fd) }
  let contents = bytes
  if (loader !== 'dataurl') {
    try { contents = decoder.decode(bytes).replace(/\r\n?/g, '\n') }
    catch { throw Error('Expected UTF-8 at ' + name) }
    if (contents.includes('\0')) throw Error('Unexpected NUL in ' + name)
  } else if (!bytes.length) throw Error('Empty WebUI image at ' + name)
  const result = { loader, contents, resolveDir:path.dirname(file) }
  inputs.set(name, result)
  names.set(name.toLowerCase(), name)
  return result
}

const resolver = {
  name: 'dracula-web',
  setup(build) {
    // Let esbuild select extensions, package exports and browser conditions.
    // Return a private namespace so every module must pass the guarded load.
    const delegate = {}
    build.onResolve({filter: /.*/}, async args => {
      if (args.pluginData === delegate) return
      const spec = args.path
      const css = args.kind === 'url-token' || args.kind === 'import-rule'
      if (args.kind === 'url-token' && /^(?:#|data:image\/)/i.test(spec)) {
        return { path: spec, external:true }
      }
      if (!spec || spec.startsWith('/') || /[\\:\0]/.test(spec)) throw Error('Expected an offline WebUI import: ' + spec)
      if (spec.startsWith('.') || css) {
        const target = path.resolve(args.resolveDir, spec)
        if (target !== web) checkPath(target, local(target), false)
      }
      const result = await build.resolve(spec, {
        resolveDir:args.resolveDir, importer:args.importer, kind:args.kind,
        namespace:'file', pluginData:delegate
      })
      if (result.errors.length) return { errors:result.errors }
      if (result.external || !result.path || result.namespace !== 'file') {
        throw Error('Unresolved WebUI import: ' + spec)
      }
      let file = result.path
      const name = local(file)
      if (under(dependencies, file)) {
        // Resolve transitive dependencies from the package's virtual store,
        // after checking the entire logical path for escaping symlinks.
        checkPath(file, name, true)
        file = fs.realpathSync(file)
      }
      return { path:file, namespace:'web', suffix:result.suffix, sideEffects:result.sideEffects }
    })
    // esbuild expands some computed imports into file globs directly.
    // Only modules that passed onResolve may supply browser code.
    build.onLoad({filter: /.*/, namespace:'file'}, () => {
      throw Error('Use a literal import path instead of a computed file glob')
    })
    build.onLoad({filter: /.*/, namespace:'web'}, args => load(args.path))
  }
}

async function bundle(entry) {
  // Retain the compiler service across saves, never the project's files or
  // the previous graph. Renames, deleted inputs and a new entry take effect.
  inputs.clear()
  names.clear()
  remaining = 8 * 1024 * 1024
  const relative = entry.slice(4)
  if (!entry.startsWith('web/') || !relative.split('/').every(validPart) ||
      !/\.(?:[cm]?[jt]s|[jt]sx)$/.test(entry) || relative.startsWith('node_modules/')) {
    throw Error('Expected a JavaScript or TypeScript entry in web/')
  }
  if (!fs.lstatSync(web).isDirectory()) throw Error('Expected a regular web/ directory')
  load(path.join(web, relative))
  const result = await esbuild.build({
    absWorkingDir:web, write:false, bundle:true, platform:'browser', charset:'utf8',
    target:['es2020'], format:'iife', globalName:'__draculaModule', jsx:'automatic',
    outfile:'bundle.js', plugins:[resolver], tsconfigRaw:{}, preserveSymlinks:true,
    stdin:{ contents:'export { mount } from ' + JSON.stringify('./' + relative),
            resolveDir:web, sourcefile:'dracula-entry.js' },
    logLevel:'silent', logLimit:6, minify:true, legalComments:'inline',
    define:{'process.env.NODE_ENV':'"production"'},
    logOverride:{'empty-glob':'error','unsupported-dynamic-import':'error','unsupported-require-call':'error',
                 'empty-import-meta':'error','direct-eval':'error','case-sensitive-paths':'error'},
    // Keep these identifiers in the enclosing function that web-runtime.js
    // creates per mount. No global bridge is swapped while two views overlap.
    banner:{ js:'const __DRACULA_SCOPED_BRIDGE__ = dracula;' },
    footer:{ js:`const dispose = __draculaModule.mount(root, signal);
if (dispose != null && typeof dispose !== "function") throw new TypeError("mount must return a cleanup function or nothing");
return dispose;` }
  })
  let js = '', css = ''
  for (const file of result.outputFiles) {
    if (file.path.endsWith('.js')) js = file.text
    else if (file.path.endsWith('.css')) css = file.text
    else throw Error('Unexpected external output ' + file.path)
  }
  if (!js || Buffer.byteLength(js) + Buffer.byteLength(css) > limit) {
    throw Error('WebUI bundle is empty or exceeds 512 KiB')
  }
  return {js, css, files:[...inputs.keys()].sort()}
}

function diagnostic(error) {
  const errors = error.errors || [{text:error.message}]
  return errors.slice(0, 6).map(issue => {
    const loc = issue.location
    const where = loc ? loc.file + ':' + loc.line + ':' + (loc.column + 1) + ': ' : ''
    return (where + issue.text).replaceAll(web, 'web').slice(0, 2048)
  }).join('\n')
}

async function compile() {
  // Blood CLI one-shot mode uses a literal argument, never a shell command.
  if (process.argv.length === 5) {
    let reply
    try { reply = await bundle(process.argv[4]) }
    catch (error) { reply = {error:diagnostic(error)} }
    process.stdout.write(JSON.stringify(reply) + '\n')
    return
  }
  const lines = require('node:readline').createInterface({input:process.stdin, terminal:false})
  for await (const line of lines) {
    let reply
    try { reply = await bundle(JSON.parse(line)) }
    catch (error) { reply = {error:diagnostic(error)} }
    process.stdout.write(JSON.stringify(reply) + '\n')
  }
}

compile().finally(() => esbuild.stop())
