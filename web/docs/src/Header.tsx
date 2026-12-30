import { useLocation } from "@solidjs/router"
import { createSignal, For, onSettled } from "solid-js"
import locales from "../site.json"

const lang = __DOCS_LANG__

// Keep the current component when switching from its guide to the gallery.
export function HeaderNav(props: { links: { title: string; href: string }[]; linkClass: string }) {
  const location = useLocation()
  const base = locales[lang].path
  const current = () => location.pathname.replace(/\/$/, "") === base + "/showcase" ? base + "/showcase" : base
  const component = () => location.pathname.match(/\/components\/([a-z0-9-]+)\/?$/)?.[1]
  return (
    <For each={props.links}>
      {link => (
        <a class={props.linkClass} aria-current={current() === link.href ? "page" : undefined}
           rel={link.href.startsWith(base) ? undefined : "external"}
           href={link.href + (component() && link.href.startsWith("/dracula/gallery/") ? "#" + component() : "")}>
          {link.title}
        </a>
      )}
    </For>
  )
}

export const ThemeMenu = undefined
export const HeaderEnd = undefined

export function HeaderActions() {
  const location = useLocation()
  let menu!: HTMLDetailsElement
  const title = { en: "Language", "zh-Hant": "語言", "zh-Hans": "语言" }
  const current = { en: "EN", "zh-Hant": "繁中", "zh-Hans": "简中" }
  const slug = () => location.pathname.slice(locales[lang].path.length).replace(/\/$/, "")
  const [section, setSection] = createSignal("")
  const page = () => slug() + "/" + (slug() === "/showcase" ? section() || location.hash : "")
  const visibleSection = () => {
    if (slug() !== "/showcase") return ""
    // Snapshot the section on the summary click. Toggle fires later, and the
    // browser may scroll the page again when focusing a language option.
    const hash = window.location.hash || location.hash
    if (!window.scrollY) return hash
    const headings = Array.from(document.querySelectorAll(".typeset h2[id]"))
    const atEnd = window.scrollY + window.innerHeight >= document.documentElement.scrollHeight - 1
    const cutoff = atEnd ? window.innerHeight : window.innerHeight / 3
    const active = headings.reverse().find(h => h.getBoundingClientRect().top <= cutoff)
    return active ? "#" + active.id : hash
  }
  onSettled(() => {
    document.documentElement.toggleAttribute("data-apple", /Mac|iPhone|iPad/.test(navigator.platform))
    const close = () => { menu.open = false }
    const dismiss = (event: Event) => {
      if (!menu.contains(event.target as Node)) close()
    }
    window.addEventListener("blur", close)
    document.addEventListener("pointerdown", dismiss)
    document.addEventListener("focusin", dismiss)
    return () => {
      window.removeEventListener("blur", close)
      document.removeEventListener("pointerdown", dismiss)
      document.removeEventListener("focusin", dismiss)
    }
  })
  return (
    <>
      <a class="repo-link" href="https://github.com/sinhong2011/dracula" aria-label="Dracula · GitHub" title="GitHub">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor"
          stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
          <path d="M9 21c-4 1-4-2-6-2m12 4v-4a3 3 0 0 0-1-2.5c4-.5 7-2 7-7a5.5 5.5 0 0 0-1.5-4A5 5 0 0 0 19 1.8c-1.3 0-3 .9-4 1.5a12 12 0 0 0-6 0C8 2.7 6.3 1.8 5 1.8A5 5 0 0 0 4.5 5.5 5.5 5.5 0 0 0 3 9.5c0 5 3 6.5 7 7A3 3 0 0 0 9 19v4"/>
        </svg>
      </a>
      <details ref={menu} class="languages" onKeyDown={e => {
        if (e.key === "Escape" && menu.open) {
          menu.open = false
          menu.querySelector("summary")?.focus()
        }
      }}>
        <summary aria-label={title[lang]} title={title[lang]} onClick={() => setSection(visibleSection())}>
          <svg width="16" height="16" fill="none" stroke="currentColor" stroke-width="1.65" viewBox="0 0 24 24" aria-hidden="true">
            <circle cx="12" cy="12" r="9.5"/><ellipse cx="12" cy="12" rx="4" ry="9.5"/><path d="M2.5 12h19"/>
          </svg>
          {current[lang]}
          <svg width="12" height="12" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.5" aria-hidden="true"><path d="m3 6 5 5 5-5"/></svg>
        </summary>
        <div>
          <For each={Object.entries(locales)}>
            {([key, { path, language }]) => (
              <a href={path + page()} lang={key} hreflang={key} rel="external"
                 aria-current={key === lang ? "true" : undefined}>{language}</a>
            )}
          </For>
        </div>
      </details>
    </>
  )
}
