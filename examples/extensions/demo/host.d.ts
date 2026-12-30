/** The Drafts app's extension API, version 1.0. */
export interface DraftApi {
  'draft.read'(): string
  'draft.listen'(update: () => void): () => void
}

export type Cleanup = () => void | Promise<void>

/**
 * Type-check the entry as this function. Package only its body in words.js.
 * List the granted names in K when the manifest requests a subset of the API.
 * The root is detached until commit. Abort precedes cleanup on disposal.
 */
export type Activate<K extends keyof DraftApi = keyof DraftApi> = (
  root: HTMLDivElement,
  api: Readonly<Pick<DraftApi, K>>,
  signal: AbortSignal,
) => void | Cleanup | Promise<void | Cleanup>

declare global {
  interface Window {
    readonly DraculaExtensions: {
      /** Call once on the trusted host page, after creating the API. */
      start(root: HTMLElement, api: DraftApi): Promise<{ ok: boolean }>
    }
  }
}
