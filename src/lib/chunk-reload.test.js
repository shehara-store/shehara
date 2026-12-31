import { test, expect } from 'bun:test';
import { installChunkReloadGuard } from './chunk-reload';
test('losing internet never reloads the storefront on a chunk failure', () => {
  const previousWindow = globalThis.window;
  const previousNavigator = Object.getOwnPropertyDescriptor(globalThis, 'navigator');
  const listeners = {};
  let reloads = 0;
  globalThis.window = {addEventListener: (type, callback) => { listeners[type] = callback; },location:{reload:()=>reloads++}};
  Object.defineProperty(globalThis,'navigator',{configurable:true,value:{onLine:false}});
  try {
    installChunkReloadGuard();
    listeners['vite:preloadError']({preventDefault(){}});
    listeners['error']({message:'Failed to fetch dynamically imported module'});
    expect(reloads).toBe(0);
  } finally {
    globalThis.window = previousWindow;
    if (previousNavigator) Object.defineProperty(globalThis,'navigator',previousNavigator); else delete globalThis.navigator;
  }
});
