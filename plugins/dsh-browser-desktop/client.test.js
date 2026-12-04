import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'
import vm from 'node:vm'

const clientSource = fs.readFileSync(new URL('./client.js', import.meta.url), 'utf8')

function loadClient({ baseURI, href = baseURI, fetchImpl = async () => { throw new Error('unexpected fetch') } }) {
  let loaded
  const cleanups = []
  const React = {
    createElement: (...args) => args,
    useEffect(effect) {
      const cleanup = effect()
      if (typeof cleanup === 'function') cleanups.push(cleanup)
    },
    useLayoutEffect() {},
    useMemo: (fn) => fn(),
    useRef: (initial) => ({ current: initial }),
    useState: (initial) => [typeof initial === 'function' ? initial() : initial, () => {}],
    useSyncExternalStore: (_subscribe, getSnapshot) => getSnapshot()
  }

  const windowObj = {
    navigator: { language: 'en-US' },
    location: { href },
    setTimeout: () => 1,
    clearTimeout: () => {},
    addEventListener: () => {},
    removeEventListener: () => {},
    open: () => {},
    __ModuleLoader__: {
      load(spec) {
        loaded = spec
      }
    }
  }

  const context = vm.createContext({
    URL,
    window: windowObj,
    document: {
      baseURI,
      documentElement: { clientWidth: 1280, clientHeight: 800 },
      body: { style: { setProperty: () => {}, removeProperty: () => {} } }
    },
    fetch: fetchImpl
  })

  vm.runInContext(clientSource, context, { filename: 'plugins/dsh-browser-desktop/client.js' })
  assert.ok(loaded, 'client module should register with __ModuleLoader__')
  const exports = loaded.factory((name) => {
    assert.equal(name, 'react')
    return React
  })

  return {
    exports,
    cleanup() {
      for (const fn of cleanups) fn()
    }
  }
}

test('stateUrl resolves browser-desktop/state against document.baseURI', () => {
  const { exports } = loadClient({ baseURI: 'https://app.example/ui/' })

  assert.equal(
    exports.stateUrl(),
    'https://app.example/ui/browser-desktop/state'
  )
  assert.equal(
    exports.stateUrl('http://127.0.0.1:3080/'),
    'http://127.0.0.1:3080/browser-desktop/state'
  )
  assert.equal(
    exports.stateUrl('https://app.example/tools/dsh/index.html?token=secret'),
    'https://app.example/tools/dsh/browser-desktop/state'
  )
})

test('desktopUrl preserves mount prefix on same-port proxies and uses root on separate ports', () => {
  const { exports } = loadClient({ baseURI: 'https://app.example/ui/' })
  const novncPath = '/novnc-debian-1.6.0-2/vnc.html?autoconnect=1&resize=scale&view_only=0&reconnect=1'

  assert.equal(
    exports.desktopUrl(6080, novncPath, 'http://127.0.0.1:3080/'),
    `http://127.0.0.1:6080${novncPath}`
  )
  assert.equal(
    exports.desktopUrl(8443, novncPath, 'https://dsh.lan:8443/'),
    `https://dsh.lan:8443${novncPath}`
  )
  assert.equal(
    exports.desktopUrl(443, novncPath, 'https://app.example/ui/'),
    `https://app.example/ui${novncPath}`
  )
  assert.equal(
    exports.desktopUrl(8443, novncPath, 'https://app.example:8443/ui/'),
    `https://app.example:8443/ui${novncPath}`
  )
  assert.equal(
    exports.desktopUrl(6080, novncPath, 'https://app.example/ui/'),
    `https://app.example:6080${novncPath}`
  )
})

test('BrowserOverlay polls state endpoint relative to document.baseURI', async () => {
  const calls = []
  const { exports, cleanup } = loadClient({
    baseURI: 'https://app.example/ui/',
    fetchImpl: async (url, init) => {
      calls.push({ url, init })
      return {
        ok: true,
        status: 200,
        async json() {
          return {
            revision: 0,
            openedAt: 0,
            pollIntervalMs: 750,
            desktop: { port: 443, path: '/novnc-test/vnc.html?autoconnect=1' }
          }
        }
      }
    }
  })

  const registered = new Map()
  exports.apply({
    slots: {
      inject(_slot, registerFn) {
        registerFn()
      },
      register(meta, component) {
        registered.set(meta.id, component)
      }
    }
  })

  const Overlay = registered.get('browser-desktop-overlay')
  assert.equal(typeof Overlay, 'function')
  Overlay()
  await new Promise((resolve) => setImmediate(resolve))
  cleanup()

  assert.equal(calls.length, 1)
  assert.equal(calls[0].url, 'https://app.example/ui/browser-desktop/state')
  assert.equal(calls[0].init?.cache, 'no-store')
})
