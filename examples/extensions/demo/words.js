// The host supplies access to the current draft and its input events.
const stats = document.createElement('output')
stats.setAttribute('aria-live', 'polite')
root.append(stats)
const segmenter = new Intl.Segmenter(undefined, { granularity: 'word' })
function update() {
  const draft = api['draft.read']()
  let words = 0
  for (const part of segmenter.segment(draft)) if (part.isWordLike) words++
  const count = Array.from(draft).length
  stats.textContent = words + (words === 1 ? ' word' : ' words') + ' · ' +
    count + (count === 1 ? ' character' : ' characters')
}
update()
return api['draft.listen'](update)
