// The generated records, calls, streams and events retain their literal types.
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

type StreamName = keyof typeof streams
type StreamItem<S, K extends string> =
  S extends Record<K, infer T extends keyof typeof records> ? RecordData<T> : never
export type StreamInput<N extends StreamName> = RecordData<(typeof streams)[N]['input']>
export type StreamOutput<N extends StreamName> = RecordData<(typeof streams)[N]['output']>
export type StreamChunk<N extends StreamName> = StreamItem<(typeof streams)[N], 'chunk'>
export type StreamSource<N extends StreamName> = StreamItem<(typeof streams)[N], 'source'>
export type CallOptions = { signal?: AbortSignal }
export type StreamOptions<N extends StreamName> = CallOptions & ([StreamSource<N>] extends [never]
  ? { source?: never }
  : { source: Iterable<StreamSource<N>> | AsyncIterable<StreamSource<N>> })

export interface Stream<Chunk, Output> extends AsyncIterableIterator<Chunk, void, void> {
  readonly result: Promise<Output>
  cancel(reason?: unknown): void
  return(): Promise<IteratorReturnResult<void>>
  throw(reason?: unknown): Promise<never>
}

// Plugins have their own schemas. Require a JSON object for input and leave
// replies and events unknown until the plugin's client validates them.
type PluginValue = string | number | boolean | null | readonly PluginValue[] | PluginPayload
export type PluginPayload = { readonly [field: string]: PluginValue }
export interface PluginClient {
  readonly call: (method: string, payload?: PluginPayload, options?: CallOptions) => Promise<unknown>
  readonly on: (topic: string, receive: (payload: unknown) => void) => () => void
}

interface Bridge {
  call(name: string, payload: object, options?: CallOptions): Promise<unknown>
  stream(name: string, payload: object, options: CallOptions & { source?: AsyncIterable<object> }): Stream<unknown, unknown>
  on(name: string, receive: (payload: unknown) => void): () => void
  plugin?(name: string): PluginClient
}

// The module bundler closes over the current mount. A standalone client
// imported by an external frontend still uses the window's normal API.
declare const __DRACULA_SCOPED_BRIDGE__: Bridge | undefined

function bridge(): Bridge {
  const host = typeof __DRACULA_SCOPED_BRIDGE__ === 'undefined'
    ? (window as Window & { dracula?: Bridge }).dracula
    : __DRACULA_SCOPED_BRIDGE__
  if (!host) throw new Error('Dracula bridge unavailable')
  return host
}

export function plugin(name: string): PluginClient {
  const host = bridge()
  if (typeof host.plugin !== 'function') throw new Error('Dracula plugin bridge unavailable')
  return host.plugin(name)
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

export async function call<N extends keyof typeof calls>(
  name: N, payload: CallInput<N>, options?: CallOptions
): Promise<CallOutput<N>> {
  const spec = lookup<{ input: string, output: string }>(calls, name)
  const input = record(spec.input, payload, name)
  const result = await bridge().call(name, input, options)
  return record(spec.output, result, name) as CallOutput<N>
}

// A native pull advances the producer by one item. Forward return() directly
// so cancellation reaches a producer even while its next() is unresolved.
function checkedSource(type: string, source: unknown, name: string): AsyncIterable<object> {
  const open = (source as AsyncIterable<unknown>)?.[Symbol.asyncIterator]
    ?? (source as Iterable<unknown>)?.[Symbol.iterator]
  if (typeof open !== 'function') throw new TypeError('Expected an iterable source for ' + name)
  return {
    [Symbol.asyncIterator]() {
      const iterator: AsyncIterator<unknown> | Iterator<unknown> = open.call(source)
      return {
        async next() {
          const item = await iterator.next()
          if (!item || typeof item !== 'object') throw new TypeError('Invalid iterator for ' + name)
          if (item.done) return { done: true, value: undefined }
          return { done: false, value: record(type, item.value, name + '.source') }
        },
        async return() {
          await iterator.return?.()
          return { done: true, value: undefined }
        }
      }
    }
  }
}

export function stream<N extends StreamName>(
  name: N, payload: StreamInput<N>,
  ...args: [StreamSource<N>] extends [never] ? [options?: StreamOptions<N>] : [options: StreamOptions<N>]
): Stream<StreamChunk<N>, StreamOutput<N>> {
  const spec = lookup<{ input: string, output: string, source?: string, chunk?: string }>(streams, name)
  const input = record(spec.input, payload, name)
  const options: CallOptions & { source?: unknown } = args[0] ?? {}
  const request: CallOptions & { source?: AsyncIterable<object> } = {}
  if (options.signal !== undefined) request.signal = options.signal
  if (spec.source) request.source = checkedSource(spec.source, options.source, name)
  else if ('source' in options) throw new TypeError('Unexpected source for ' + name)
  const raw = bridge().stream(name, input, request)
  const result = raw.result.then(data => record(spec.output, data, name) as StreamOutput<N>)
  // Iteration and result both observe cancellation. Either may be used alone.
  result.catch(() => {})
  let reading = false
  return {
    result,
    [Symbol.asyncIterator]() { return this },
    cancel: reason => raw.cancel(reason),
    return: () => raw.return(),
    throw: reason => raw.throw(reason),
    async next() {
      if (reading) throw new TypeError('Already reading from ' + name)
      reading = true
      try {
        const item = await raw.next()
        if (item.done) return item
        try {
          if (!spec.chunk) throw new TypeError('Unexpected chunk for ' + name)
          const value = record(spec.chunk, item.value, name + '.chunk') as StreamChunk<N>
          return { done: false, value }
        } catch (error) {
          raw.cancel(error)
          throw error
        }
      } finally {
        reading = false
      }
    }
  }
}

export function on<N extends keyof typeof events>(name: N, receive: (payload: EventData<N>) => void): () => void {
  const type = lookup<string>(events, name)
  return bridge().on(name, data => receive(record(type, data, name) as EventData<N>))
}
