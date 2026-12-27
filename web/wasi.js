// The little of WASI the server needs: a few files in memory, the clock, and stderr to the console.
export function wasi(files, memory) {
  const open = new Map();   // fd -> {path, pos}
  let next = 4;
  const view = () => new DataView(memory().buffer), bytes = () => new Uint8Array(memory().buffer);
  const text = (p, n) => new TextDecoder().decode(bytes().slice(p, p + n));
  const full = (p, n) => '/' + text(p, n).replace(/^\/+/, '');
  const vecs = (p, n) => { const v = view(), a = []; for (let i = 0; i < n; i++) a.push([v.getUint32(p + 8 * i, true), v.getUint32(p + 8 * i + 4, true)]); return a; };
  return {
    fd_prestat_get(fd, out) { if (fd !== 3) return 8; view().setUint32(out, 0, true); view().setUint32(out + 4, 1, true); return 0; },
    fd_prestat_dir_name(fd, p) { bytes()[p] = 47; return 0; },
    fd_fdstat_get(fd, out) { bytes().fill(0, out, out + 24); view().setUint8(out, fd === 3 ? 3 : fd < 3 ? 2 : 4); view().setBigUint64(out + 8, 0xffffffffn, true); view().setBigUint64(out + 16, 0xffffffffn, true); return 0; },
    fd_fdstat_set_flags() { return 0; },
    path_open(dir, look, p, n, oflags, base, inherit, fdflags, out) {
      const path = full(p, n);
      if (!files.has(path)) { if (!(oflags & 1)) return 44; files.set(path, new Uint8Array(0)); }
      if (oflags & 8) files.set(path, new Uint8Array(0));
      open.set(next, { path, pos: fdflags & 1 ? files.get(path).length : 0 });
      view().setUint32(out, next++, true);
      return 0;
    },
    fd_close(fd) { open.delete(fd); return 0; },
    fd_read(fd, iov, n, out) {
      const f = open.get(fd); if (!f) return 8;
      let got = 0;
      for (const [p, len] of vecs(iov, n)) { const part = (files.get(f.path) || new Uint8Array(0)).subarray(f.pos, f.pos + len); bytes().set(part, p); f.pos += part.length; got += part.length; }
      view().setUint32(out, got, true);
      return 0;
    },
    fd_write(fd, iov, n, out) {
      let done = 0;
      for (const [p, len] of vecs(iov, n)) {
        const data = bytes().slice(p, p + len);
        if (fd < 3) console.log(new TextDecoder().decode(data));
        else {
          const f = open.get(fd); if (!f) return 8;
          const old = files.get(f.path) || new Uint8Array(0), all = new Uint8Array(Math.max(old.length, f.pos + len));
          all.set(old); all.set(data, f.pos); files.set(f.path, all); f.pos += len;
        }
        done += len;
      }
      view().setUint32(out, done, true);
      return 0;
    },
    fd_seek(fd, off, whence, out) {
      const f = open.get(fd); if (!f) return 70;
      f.pos = Number(off) + (whence === 1 ? f.pos : whence === 2 ? (files.get(f.path) || []).length : 0);
      view().setBigUint64(out, BigInt(f.pos), true);
      return 0;
    },
    path_create_directory() { return 0; },
    path_filestat_get(dir, look, p, n, out) {
      const path = full(p, n); if (!files.has(path)) return 44;
      bytes().fill(0, out, out + 64); view().setUint8(out + 16, 4); view().setBigUint64(out + 32, BigInt(files.get(path).length), true);
      return 0;
    },
    path_rename(d1, p1, n1, d2, p2, n2) { const a = full(p1, n1); if (!files.has(a)) return 44; files.set(full(p2, n2), files.get(a)); files.delete(a); return 0; },
    path_unlink_file(dir, p, n) { return files.delete(full(p, n)) ? 0 : 44; },
    clock_time_get(id, precision, out) { const ms = id === 0 ? Date.now() : performance.now(); view().setBigUint64(out, BigInt(Math.round(ms * 1e6)), true); return 0; },
    proc_exit(code) { throw new Error('server exit ' + code); }
  };
}
