// The gallery and documentation tools consume the same static JSON.
import catalog from './catalog.json' with { type: 'json' }

export const { items, groups, locales, release, bloodVersion } = catalog
