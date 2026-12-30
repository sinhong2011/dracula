import { spawnSync } from "node:child_process"
import { createRequire } from "node:module"
import { cpSync, existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs"
import { dirname, join, relative, resolve } from "node:path"
import { text as galleryText } from "../../docs/gallery/ui.js"

process.chdir(import.meta.dirname)
const read = path => readFileSync(path, "utf8").replaceAll("\r\n", "\n")
const docs = resolve("../../docs")
const locales = JSON.parse(read("site.json"))
const catalog = JSON.parse(read(join(docs, "gallery/catalog.json")))
const languages = catalog.locales
const stage = resolve(".stage")
const routes = resolve("src/routes")
const requested = process.argv[2]
if (requested && !languages.includes(requested)) throw new Error("Unknown language " + requested)
const guides = readdirSync("content/en").filter(name => name.endsWith(".mdx"))

// The plain reference uses a list. Render its parameter block with the same
// column labels and values as the gallery, escaping pipes in callback types.
function parameters(item, index) {
  const row = cells => "| " + cells.map(value => value.replaceAll("|", "\\|")).join(" | ") + " |"
  const inline = value => "`" + value + "`"
  return [
    row([galleryText.param[index], galleryText.type[index], galleryText.description[index]]),
    "| --- | --- | --- |",
    ...item.params.map(p => row([inline(p.name), inline(p.type), p.description[index]])),
  ].join("\n")
}

function generate(lang) {
  const { path, groups } = locales[lang]
  const dir = routes + path
  const index = languages.indexOf(lang)
  // File-routes must contain the entire GitHub Pages prefix, even for deep links.
  rmSync(routes, { recursive: true, force: true })
  mkdirSync(dir + "/components", { recursive: true })
  const layout = relative(dirname(dir), resolve("src/Layout")).replaceAll("\\", "/")
  writeFileSync(dir + ".tsx", `export { default } from "${layout}"\n`)
  for (const file of guides) {
    const text = read(`content/${lang}/${file}`)
    const order = text.match(/^order: (\d+)$/m)
    if (!order) throw new Error("Missing order in " + file)
    const group = groups[Number(order[1]) > 3 ? 1 : 0]
    writeFileSync(join(dir, file), text.replaceAll("@GUIDE@", path)
      .replace("---\n", `---\ngroup: ${JSON.stringify(group)}\n`))
  }

  // Keep API signatures, usage and availability in sync with dracula gallery.
  let order = 10
  for (const [group, ids] of Object.values(catalog.groups).entries()) {
    for (const id of ids) {
      const item = catalog.items.find(entry => entry.id === id)
      const reference = read(join(docs, "reference", lang === "en" ? "" : lang, id + ".md"))
      const [, , links, ...instructions] = reference.split("\n\n")
      const body = [links, "## " + locales[lang].install, ...instructions]
        .map(block => /^- `[^`]+` \(`/.test(block) ? parameters(item, index) : block).join("\n\n")
        .replace("/dracula/gallery/#", "/dracula/gallery/?lang=en#")
        .replace("https://sinhong2011.github.io/dracula/#install", path + "/installation")
        .replace("https://github.com/sinhong2011/dracula/blob/main/docs/package.md", path + "/package")
        .replace(/https:\/\/github.com\/sinhong2011\/dracula\/blob\/main\/docs\/adoption(?:\.en)?\.md/, path + "/adoption")
      const meta = { title: item.name[index], description: item.summary[index], group: groups[group + 2], order: order++ }
      const yaml = Object.entries(meta).map(([key, value]) => `${key}: ${JSON.stringify(value)}`).join("\n")
      writeFileSync(`${dir}/components/${id}.mdx`, `---\n${yaml}\n---\n\n${body}`)
    }
  }
}

function build(lang) {
  generate(lang)
  const result = spawnSync(process.execPath, ["node_modules/quartzdocs/dist/cli.js", "build"], {
    stdio: "inherit", env: { ...process.env, DOCS_LANG: lang },
  })
  if (result.error) throw result.error
  if (result.status !== 0) throw new Error("QuartzDocs build failed for " + lang)

  const base = locales[lang].path
  const out = stage + base
  const client = resolve("dist/client")
  const copy = (src, dest) => cpSync(src, dest, { recursive: true })
  copy(client + base, out)
  copy(client + base + ".md", out + ".md")
  const shared = stage + locales.en.path
  copy(join(client, "assets"), join(shared, "assets"))
  if (lang === "en") {
    const quartz = createRequire(import.meta.resolve("quartzdocs/vite"))
    let notices = read(join(client, "third-party.md"))
    for (const font of ["geist-mono", "inter", "newsreader"]) {
      const dir = dirname(quartz.resolve("@fontsource-variable/" + font + "/package.json"))
      notices += "\n## " + font + "\n\n" + read(join(dir, "LICENSE")) + "\n"
    }
    writeFileSync(join(shared, "third-party.md"), notices.trimEnd() + "\n")
  }
  const index = read(join(client, "llms.txt"))
  writeFileSync(join(out, "llms.txt"), index)
  writeFileSync(join(out, "llms-full.txt"), absoluteLinks(read(join(client, "llms-full.txt"))))
  const slugs = guides.map(file => file === "index.mdx" ? "" : "/" + file.slice(0, -4))
  for (const { id } of catalog.items) slugs.push("/components/" + id)
  for (const slug of slugs) {
    const page = out + slug
    const html = read(page + "/index.html")
    const md = page + ".md"
    if (!existsSync(md) || !index.includes(base + slug + ".md)") || !html.includes('href="/dracula/" rel="external"')) {
      throw new Error("Incomplete page " + page)
    }
    if (slug.startsWith("/components/") && (!html.includes("#" + slug.split("/").pop() + '"') || !html.includes("<table"))) {
      throw new Error("Missing preview or API table on " + page)
    }
    writeFileSync(md, absoluteLinks(read(md)))
  }
  console.log(lang + ": verified " + slugs.length + " pages and Markdown files")
}

// Keep links usable when Copy page is pasted into an editor or assistant.
function absoluteLinks(text) {
  return text.replaceAll("](/dracula/guide", "](https://sinhong2011.github.io/dracula/guide")
}

rmSync(stage, { recursive: true, force: true })
for (const lang of requested ? [requested] : languages) build(lang)
if (!requested) {
  const output = join(docs, "guide")
  rmSync(output, { recursive: true, force: true })
  cpSync(stage + locales.en.path, output, { recursive: true })
  cpSync(stage + locales.en.path + ".md", output + ".md")
}
