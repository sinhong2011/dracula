import { readFileSync } from "node:fs"
import { quartzdocs, type GroupIcon } from "quartzdocs/vite"
import { defineConfig } from "vite-plus"
import locales from "./site.json"
import { draculaSyntax } from "./syntax.mjs"

const lang = (process.env.DOCS_LANG || "en") as keyof typeof locales
const { path, description, links, groups } = locales[lang]
const icons: GroupIcon[] = ["book", "terminal", "sliders", "type", "panel", "navigation", "chart", "sparkles", "play"]

export default defineConfig({
  // Share content-hashed fonts, styles and chunks between languages.
  base: locales.en.path + "/",
  build: { license: { fileName: "third-party.md" } },
  define: { __DOCS_LANG__: JSON.stringify(lang) },
  plugins: [
    // QuartzDocs 0.5.2 assumes it owns the origin. Leave links to the rest of
    // GitHub Pages to the browser and share the gallery's colour preference.
    {
      name: "dracula:integration",
      enforce: "pre",
      transform(code, id) {
        if (id.endsWith("/quartzdocs/dist/components/mobile-nav.jsx")) {
          // A lingering trigger tooltip can consume Escape inside the drawer.
          return code.replace('<Button ref=', '<Button tooltip={false} ref=')
        }
        if (/\/quartzdocs\/dist\/components\/(header|mobile-nav-drawer)\.jsx$/.test(id)) {
          return code.replace('href={href("/")}', 'href="/dracula/" rel="external"')
            .replace('href={href(link.href)}', 'href={href(link.href)} rel={link.href.startsWith(config.docs.base) ? undefined : "external"}')
        }
        if (id.endsWith("/quartzdocs/dist/mdx.jsx")) {
          return code.replace('<a {...props} href=', '<a {...props} rel={props.href?.startsWith("https://") ? "external" : props.rel} href=')
        }
        if (id.endsWith("/quartzdocs/dist/theme.js")) {
          return code.replace('THEME_KEY = "theme"', 'THEME_KEY = "dracula-theme"')
        }
      },
    },
    ...quartzdocs({
      title: "Dracula",
      description,
      logo: readFileSync("../../docs/mark.svg", "utf8"),
      siteUrl: "https://sinhong2011.github.io",
      docs: { dir: "src/routes" + path, base: path },
      header: "src/Header.tsx",
      links: [
        { title: links[0]!, href: path },
        { title: links[1]!, href: "/dracula/gallery/?lang=" + lang },
        { title: links[3]!, href: path + "/showcase" },
        { title: links[2]!, href: "/dracula/live/?lang=" + lang },
      ],
      defaultGroup: groups[0],
      groups: groups.map((title, i) => ({ title, icon: icons[i] })),
      accent: "violet",
      layout: "centered",
      // GitHub Pages has no server actions. Omit their per-build request ID
      // so an unchanged rebuild keeps the same entry chunk and HTML.
      ashlar: { deploy: "static", solid: { serverFunctions: false }, mdx: draculaSyntax },
    }),
  ],
})
