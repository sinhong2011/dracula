import { HydrationScript } from "@solidjs/web"
import { ThemeScript } from "quartzdocs"
import type { ParentProps } from "solid-js"
import locales from "../site.json"

export default function Document(props: ParentProps) {
  return (
    <html lang={__DOCS_LANG__}>
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width,initial-scale=1" />
        <link rel="icon" href="/dracula/mark.svg" type="image/svg+xml" />
        <link rel="alternate" href={locales[__DOCS_LANG__].path + "/llms.txt"} type="text/plain" />
        <ThemeScript />
        <HydrationScript />
      </head>
      <body class="bg-background font-sans text-foreground antialiased">{props.children}</body>
    </html>
  )
}
