// Local, passive HTML for assistant messages. Build the document in an inert
// template, then serialize into a fresh opaque origin. Never mount this tree
// in the app or expose its contents to a privileged message handler.
const elements = new Set((
  'style article aside section main header footer div span p small b i em strong sup sub s u br hr ' +
  'h1 h2 h3 h4 h5 h6 pre code blockquote kbd mark time abbr ul ol li dl dt dd figure figcaption ' +
  'table thead tbody tfoot tr th td caption colgroup col details summary meter progress img ' +
  'svg g path line circle ellipse rect text tspan polyline polygon title desc defs stop lineargradient radialgradient'
).split(' '))
const allowed = new Set((
  'class id style dir lang role title alt open width height colspan rowspan scope value min max low high ' +
  'viewbox preserveaspectratio x y dx dy x1 x2 y1 y2 cx cy r rx ry points d transform opacity fill ' +
  'fill-opacity fill-rule stroke stroke-width stroke-linecap stroke-linejoin stroke-dasharray stroke-opacity ' +
  'text-anchor font-size font-family font-weight dominant-baseline offset stop-color stop-opacity'
).split(' '))
const policy = "default-src 'none'; style-src 'unsafe-inline'; img-src data:; script-src 'none'; base-uri 'none'; form-action 'none'; frame-src 'none'; connect-src 'none'"

const theme = fetch(new URL('./tokens.css', import.meta.url)).then(r => {
  if (!r.ok) throw Error('Missing WebUI theme')
  return r.text()
})

export async function htmlReply(source, title, dark = false, lang = document.documentElement.lang) {
  if (!source.trim() || source.includes('\0') || new TextEncoder().encode(source).length > 524288) {
    throw RangeError('Expected a nonempty HTML response up to 512 KiB')
  }
  const template = document.createElement('template')
  template.innerHTML = source
  for (const el of template.content.querySelectorAll('*')) {
    if (!elements.has(el.localName.toLowerCase())) {
      el.remove()
      continue
    }
    for (const { name, value } of Array.from(el.attributes)) {
      if (allowed.has(name.toLowerCase()) || name.startsWith('aria-')) continue
      if (name === 'data-dracula-motion' && (value === 'row' || value === 'bar')) continue
      if (name === 'src' && el.localName === 'img' && /^data:image\/(png|jpeg|gif|webp);base64,/i.test(value)) continue
      el.removeAttribute(name)
    }
  }
  const frame = document.createElement('iframe')
  frame.title = title
  frame.setAttribute('sandbox', '')
  frame.referrerPolicy = 'no-referrer'
  // Only emit known language tags in this generated HTML attribute. Nested
  // elements keep their own lang so mixed-script replies can switch families.
  const locale = ['en', 'zh-Hant', 'zh-Hans'].includes(lang) ? lang : 'en'
  frame.srcdoc = '<!doctype html><html lang="' + locale + '" class="' + (dark ? 'dark' : 'light') +
    '" data-dracula-reply><meta charset="utf-8"><meta http-equiv="Content-Security-Policy" content="' +
    policy + '"><style>' + await theme + '</style>' +
    template.innerHTML
  return frame
}
