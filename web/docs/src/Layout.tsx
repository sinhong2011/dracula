import { useLocation } from "@solidjs/router"
import { Link } from "@solidjs/meta"
import { For, Show, type ParentProps } from "solid-js"
import { DocsLayout, docsZhHans, docsZhHant, uiZhHans, uiZhHant } from "quartzdocs"
import locales from "../site.json"

const translations = {
  en: {},
  "zh-Hant": { labels: docsZhHant, messages: uiZhHant },
  "zh-Hans": { labels: docsZhHans, messages: uiZhHans },
}

export default function Guide(props: ParentProps) {
  const location = useLocation()
  const slug = () => location.pathname.slice(locales[__DOCS_LANG__].path.length).replace(/\/$/, "")
  const url = (path: string) => "https://sinhong2011.github.io" + path + slug()
  const component = () => location.pathname.match(/\/components\/([a-z0-9-]+)\/?$/)?.[1]
  const preview = { en: "Live preview", "zh-Hant": "互動預覽", "zh-Hans": "交互预览" }
  return (
    <DocsLayout locale={__DOCS_LANG__} {...translations[__DOCS_LANG__]}>
      <Link rel="canonical" href={url(locales[__DOCS_LANG__].path) + "/"} />
      <Link rel="alternate" type="text/markdown" href={url(locales[__DOCS_LANG__].path) + ".md"} />
      <For each={Object.entries(locales)}>
        {([lang, { path }]) => <Link rel="alternate" hreflang={lang} href={url(path) + "/"} />}
      </For>
      <Show when={!slug()}>
        <span class="guide-mark" aria-hidden="true" />
      </Show>
      <Show when={component()} keyed>
        {id => (
          <iframe class="preview" height="376" width="100%" loading="lazy"
            title={preview[__DOCS_LANG__] + " · " + id}
            src={"/dracula/gallery/?embed=1&lang=" + __DOCS_LANG__ + "#" + id} />
        )}
      </Show>
      {props.children}
    </DocsLayout>
  )
}
