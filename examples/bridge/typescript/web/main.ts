import './style.css'
import { counter, formatCount } from './counter'

export function mount(root: HTMLElement, signal: AbortSignal) {
  const output = root.querySelector('output')
  const add = root.querySelector<HTMLButtonElement>('#add')
  const run = root.querySelector<HTMLButtonElement>('#run')
  if (!output || !add || !run) throw new Error('Missing counter controls')

  const render = ({ count }: { count: number }) => {
    if (!signal.aborted) output.textContent = formatCount(count)
  }
  const report = (error: unknown) => {
    if (signal.aborted || (error instanceof Error && error.name === 'AbortError')) return
    output.textContent = error instanceof Error ? error.message : 'Counter unavailable'
  }
  const model = counter(signal, render)
  let current: ReturnType<typeof model.start> | undefined

  add.addEventListener('click', () => model.add(1).catch(report), { signal })
  run.addEventListener('click', async () => {
    if (current) {
      current.cancel()
      return
    }
    try {
      current = model.start()
      run.textContent = 'Stop'
      for await (const value of current) render(value)
      render(await current.result)
    } catch (error) {
      report(error)
    } finally {
      current = undefined
      if (!signal.aborted) run.textContent = 'Auto +5'
    }
  }, { signal })

  const unsubscribe = model.subscribe()
  model.add(0).catch(report)
  return unsubscribe
}
