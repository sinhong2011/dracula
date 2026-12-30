import { useLocation } from "@solidjs/router"
import { For, onSettled } from "solid-js"
import locales from "../site.json"

const lang = __DOCS_LANG__

// Keep the built-in navigation, theme picker and page controls.
export const HeaderNav = undefined
export const ThemeMenu = undefined
export const HeaderEnd = undefined

export function HeaderActions() {
  const location = useLocation()
  let menu!: HTMLDetailsElement
  const title = { en: "Language", "zh-Hant": "語言", "zh-Hans": "语言" }
  const current = { en: "EN", "zh-Hant": "繁中", "zh-Hans": "简中" }
  const page = () => location.pathname.slice(locales[lang].path.length).replace(/\/$/, "") + "/"
  onSettled(() => {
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
    <details ref={menu} class="languages" onKeyDown={e => {
      if (e.key === "Escape" && menu.open) {
        menu.open = false
        menu.querySelector("summary")?.focus()
      }
    }}>
      <summary aria-label={title[lang]} title={title[lang]}>
        <svg width="16" height="16" fill="none" stroke="currentColor" stroke-width="1.65" viewBox="0 0 24 24" aria-hidden="true">
          <circle cx="12" cy="12" r="9.5"/><ellipse cx="12" cy="12" rx="4" ry="9.5"/><path d="M2.5 12h19"/>
        </svg>
        {current[lang]}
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
  )
}
