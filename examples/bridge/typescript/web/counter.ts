import { call, on, stream, type RecordData } from './dracula'

export function formatCount(count: number): string {
  return `Web  ·  ${count}`
}

// Native code owns the count. Read it again on every mount, including a
// hot reload, and listen for changes from the native buttons.
export function counter(signal: AbortSignal, render: (value: RecordData<'Count'>) => void) {
  const subscribe = () => on('counter.changed', render)
  const add = (delta: 0 | 1) => call('counter.add', { delta }, { signal }).then(render)
  const start = () => stream('counter.run', { steps: 5, delay_ms: 500 }, { signal })
  return { subscribe, add, start }
}
