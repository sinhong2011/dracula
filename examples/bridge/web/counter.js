const render = ({count}) => root.querySelector('output').textContent = 'Web  ·  ' + count
dracula.on('counter.changed', render)
async function add(delta) {
  try { render(await dracula.call('counter.add', {delta})) }
  catch (error) { root.querySelector('output').textContent = error.message }
}
root.querySelector('button').onclick = () => add(1)
const run = root.querySelector('#run')
let current
run.onclick = async () => {
  if (current) { current.cancel(); return }
  try {
    current = dracula.stream('counter.run', {steps:5, delay_ms:500})
    run.textContent = 'Stop'
    for await (const value of current) render(value)
    render(await current.result)
  } catch (error) {
    if (error.name !== 'AbortError') root.querySelector('output').textContent = error.message
  } finally {
    current = undefined
    run.textContent = 'Auto +5'
  }
}
add(0)
