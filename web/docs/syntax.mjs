// Match the gallery's Blood palette. Leave other languages to AshlarJS's Shiki preset.
function tokenizer(rules) {
  return new RegExp(Object.entries(rules).map(([name, rule]) => "(?<" + name + ">" + rule.source + ")").join("|"), "gm")
}

const blood = tokenizer({
  comment: /\/\/[^\n]*/,
  string: /"(?:\\.|[^"\\\n])*"/,
  keyword: /\b(?:pub|fn|let|mut|move|if|else|match|for|in|return|true|false|struct|enum|dracula)\b/,
  name: /\b(?:[A-Z]\w*|[a-z_]\w*(?=(?:<\w+>)?\())/,
  number: /\b\d+(?:\.\d+)?\b/,
})
const shell = tokenizer({
  comment: /(?<!\S)#[^\n]*/,
  string: /"(?:\\.|[^"\\\n])*"|'[^'\n]*'/,
  keyword: /(?:^|(?<=[|=] ))(?:\.\/)?[\w.-]+|(?<!\S)--?[\w-]+/,
  name: /\$[\w.]+/,
})

function tokens(source, pattern) {
  const text = value => ({ type: "text", value })
  const result = []
  let start = 0
  for (const match of source.matchAll(pattern)) {
    if (start < match.index) result.push(text(source.slice(start, match.index)))
    const kind = Object.keys(match.groups).find(key => match.groups[key] !== undefined)
    result.push({
      type: "element", tagName: "span", properties: { className: ["tok-" + kind] },
      children: [text(match[0])],
    })
    start = match.index + match[0].length
  }
  if (start < source.length) result.push(text(source.slice(start)))
  return result
}

function visit(node, callback) {
  callback(node)
  for (const child of node.children ?? []) visit(child, callback)
}

// A temporary tag prevents Shiki from stripping the language and re-tokenizing these
// fences. Restore <pre><code> before MDX compiles QuartzDocs's usual copy control.
export const draculaSyntax = {
  remarkPlugins: [() => tree => visit(tree, node => {
    if (node.type !== "code" || !["blood", "sh", "powershell"].includes(node.lang)) return
    node.data = {
      ...node.data, hName: "dracula-code",
      hChildren: tokens(node.value, node.lang === "blood" ? blood : shell),
    }
  })],
  rehypePlugins: [() => tree => visit(tree, node => {
    if (node.tagName !== "pre") return
    const code = node.children[0]
    if (code?.tagName !== "dracula-code") return
    code.tagName = "code"
    node.properties.className = ["shiki"]
    node.properties.tabIndex = 0
    node.properties["data-language"] = code.properties.className[0].slice("language-".length)
  })],
}
