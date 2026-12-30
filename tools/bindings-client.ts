// The generated records, calls and events above retain their literal types.
// Option<T> is a required JSON key whose value can be null.
type Wire<T> =
  T extends 'str' ? string :
  T extends 'bool' ? boolean :
  T extends 'i64' | 'u64' | 'f64' ? number :
  T extends `Vec<${infer U}>` ? Wire<U>[] :
  T extends `Option<${infer U}>` ? U extends `Option<${string}>` ? never : Wire<U> | null :
  T extends keyof typeof records ? RecordData<T> : never

type Fields<R> = R extends object
  ? keyof R extends never ? Record<string, never> : { -readonly [K in keyof R]: Wire<R[K]> }
  : never

export type RecordData<N extends keyof typeof records> = Fields<(typeof records)[N]>
export type CallInput<N extends keyof typeof calls> = RecordData<(typeof calls)[N]['input']>
export type CallOutput<N extends keyof typeof calls> = RecordData<(typeof calls)[N]['output']>
export type EventData<N extends keyof typeof events> = RecordData<(typeof events)[N]>

interface Bridge {
  call(name: string, payload: object): Promise<unknown>
  on(name: string, receive: (payload: unknown) => void): () => void
}

function bridge(): Bridge {
  const host = (window as Window & { dracula?: Bridge }).dracula
  if (!host) throw new Error('Dracula bridge unavailable')
  return host
}

function lookup<T>(registry: Record<string, T>, name: string): T {
  if (typeof name !== 'string' || !Object.prototype.hasOwnProperty.call(registry, name)) {
    throw new TypeError('Unknown bridge name ' + name)
  }
  return registry[name]!
}

// Read only own data fields. Keep getters, inherited properties and custom
// serializers out of the validated snapshot sent to the other side.
function field(data: object, key: string | number, type: string, path: string): unknown {
  const property = Object.getOwnPropertyDescriptor(data, key)
  if (!property?.enumerable || !Object.prototype.hasOwnProperty.call(property, 'value')) {
    throw new TypeError('Invalid field ' + path)
  }
  const value: unknown = property.value
  if (type.startsWith('Option<') && type.endsWith('>')) {
    type = type.slice(7, -1)
    if (type.startsWith('Option<')) throw new TypeError('Nested option at ' + path)
    if (value === null) return null
  }
  switch (type) {
    case 'str': if (typeof value === 'string') return value; break
    case 'bool': if (typeof value === 'boolean') return value; break
    case 'i64': if (Number.isSafeInteger(value)) return value; break
    case 'u64': if (typeof value === 'number' && Number.isSafeInteger(value) && value >= 0) return value; break
    case 'f64': if (Number.isFinite(value)) return value; break
    default:
      if (type.startsWith('Vec<') && type.endsWith('>')) {
        if (!Array.isArray(value) || Reflect.ownKeys(value).length !== value.length + 1) break
        const inner = type.slice(4, -1)
        const list: unknown[] = []
        for (let i = 0; i < value.length; i++) {
          list.push(field(value, i, inner, path + '[' + i + ']'))
        }
        return list
      }
      return record(type, value, path)
  }
  throw new TypeError('Expected ' + type + ' at ' + path)
}

function record(type: string, data: unknown, path: string): Record<string, unknown> {
  const shape = lookup<Record<string, string>>(records, type)
  const names = Object.keys(shape)
  if (!data || typeof data !== 'object' || Array.isArray(data) || Reflect.ownKeys(data).length !== names.length) {
    throw new TypeError('Invalid ' + type + ' at ' + path)
  }
  return Object.fromEntries(names.map(key => [key, field(data, key, shape[key]!, path + '.' + key)]))
}

export async function call<N extends keyof typeof calls>(name: N, payload: CallInput<N>): Promise<CallOutput<N>> {
  const spec = lookup<{ input: string, output: string }>(calls, name)
  const input = record(spec.input, payload, name)
  const result = await bridge().call(name, input)
  return record(spec.output, result, name) as CallOutput<N>
}

export function on<N extends keyof typeof events>(name: N, receive: (payload: EventData<N>) => void): () => void {
  const type = lookup<string>(events, name)
  return bridge().on(name, data => receive(record(type, data, name) as EventData<N>))
}
