// The table: games.c as WebAssembly. A request goes in as the bytes a browser would have sent; the answer comes back.
import { wasi } from './wasi.js';

const enc = new TextEncoder(), dec = new TextDecoder();

export async function startTable() {
  const files = new Map(), conns = new Map();
  let x, next = 100;
  const { instance } = await WebAssembly.instantiateStreaming(fetch('games.wasm'), {
    wasi_snapshot_preview1: wasi(files, () => x.memory),
    js: {
      send(c, p, n) { const k = conns.get(c); if (k) k.parts.push(new Uint8Array(x.memory.buffer, p, n).slice()); },
      close(c) { const k = conns.get(c); if (!k) return; conns.delete(c); k.done(answer(k.parts)); }
    }
  });
  x = instance.exports;
  x._initialize();
  x.init(crypto.getRandomValues(new Uint32Array(1))[0]);
  const put = s => { const b = enc.encode(s).slice(0, x.capacity()); const at = new Uint8Array(x.memory.buffer, x.buffer(), b.length + 1); at.set(b); at[b.length] = 0; return b.length; };
  const string = p => { const m = new Uint8Array(x.memory.buffer); let e = p; while (m[e]) e++; return dec.decode(m.subarray(p, e)); };

  function answer(parts) {   // "HTTP/1.1 200 OK\r\nContent-Type: ...\r\n\r\nbody"
    let n = 0; for (const p of parts) n += p.length;
    const all = new Uint8Array(n); let at = 0; for (const p of parts) { all.set(p, at); at += p.length; }
    let e = 0; while (e + 3 < n && !(all[e] === 13 && all[e + 1] === 10 && all[e + 2] === 13 && all[e + 3] === 10)) e++;
    const head = dec.decode(all.subarray(0, e));
    return { status: +(head.split(' ')[1] || 500), type: (/content-type: *([^\r\n]+)/i.exec(head) || [])[1] || '', body: all.slice(e + 4) };
  }
  function request(method, path, body, local) {
    return new Promise(done => {
      const c = next++, b = body || '';
      conns.set(c, { parts: [], done });
      x.request(c, put(`${method} ${path} HTTP/1.1\r\nContent-Length: ${enc.encode(b).length}\r\n\r\n${b}`), local ? 1 : 0);
    });
  }
  setInterval(() => x.tick(), 250);
  return {
    request,
    qr: text => { put(text); return string(x.qr()); },
    read: path => files.has(path) ? dec.decode(files.get(path)) : null,
    bytes: path => files.get(path),
    write: (path, data) => files.set(path, data),
    remove: path => files.delete(path)
  };
}
