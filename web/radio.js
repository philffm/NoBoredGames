import { measure } from './talk.js';
// Backspin's radio in the browser, over the host's own connection. Only stations a web page may read (CORS, https):
// those that answer the metadata request, and laut.fm through its own interface. It talks to the server through the
// same files as on the Kindle.
const LIVE = 20, FIRST = 6, AHEAD = 2;
const sleep = ms => new Promise(r => setTimeout(r, ms));
const clean = s => String(s || '').replace(/[\x00-\x1f|]+/g, ' ').replace(/  +/g, ' ').trim();
const simple = s => s.toLowerCase().replace(/&/g, 'and').replace(/[\x00-\x2f\x3a-\x40\x5b-\x60\x7b-\x7f]/g, '');
const bare = s => s.replace(/\s*\([^()]*\)/g, '').replace(/\s*\[[^\[\]]*\]/g, '').replace(/\s+fe?a?t\.? .*$/i, '').replace(/\s+-\s+[^-]*remaster.*$/i, '').trim();
const shuffle = a => { for (let i = a.length - 1; i > 0; i--) { const j = Math.random() * (i + 1) | 0; [a[i], a[j]] = [a[j], a[i]]; } return a; };

function timed(ms, outer) {   // a signal that ends after ms, or when outer does
  const c = new AbortController(), t = setTimeout(() => c.abort(), ms);
  if (outer) outer.addEventListener('abort', () => c.abort(), { once: true });
  c.signal.addEventListener('abort', () => clearTimeout(t), { once: true });
  return c;
}
async function json(url) {
  try { const r = await fetch(url, { signal: timed(8000).signal }); return r.ok ? await r.json() : null; } catch (e) { return null; }
}
function song(artist, title) {
  const a = bare(artist), t = bare(title), x = artist.toLowerCase(), y = title.toLowerCase();
  if (/^(unknown|various)/.test(x) || x === 'artist' || /^track\s*\d*$|^(unknown|untitled|no title)|^title$|listener/.test(y) || x.includes('commercial')) return null;
  return simple(a) && simple(t) ? { artist: clean(a), title: clean(t) } : null;
}
// The data view (info screen): the last stations looked at and what became of each. Kept in memory only, never sent.
export const trace = [];
let data = false;
export function watchData(on) { data = on; }
function note_(station, song, what) {
  const e = { at: new Date().toTimeString().slice(0, 8), station, song, what, gaps: null, side: null };
  trace.unshift(e); if (trace.length > 40) trace.pop();
  return e;
}

function laut(url) { const m = /laut\.fm\/([a-z0-9_-]+)/i.exec(url); return m && m[1]; }

async function nowPlaying(st) {
  const name = laut(st.url);
  if (name) { const j = await json('https://api.laut.fm/station/' + name + '/current_song'); return j && j.artist ? song(j.artist.name || '', j.title || '') : null; }
  const c = timed(8000);
  try {
    const r = await fetch(st.url, { headers: { 'Icy-MetaData': '1' }, signal: c.signal });
    const step = +r.headers.get('icy-metaint');
    if (!r.ok || !(step > 0 && step <= 65536)) return null;
    const reader = r.body.getReader();
    let audio = 0, left = -1, meta = [], blocks = 0;
    for (;;) {
      const { value, done } = await reader.read();
      if (done) return null;
      for (let i = 0; i < value.length; i++) {
        if (audio < step) { const skip = Math.min(step - audio, value.length - i); audio += skip; i += skip - 1; continue; }
        if (left < 0) left = value[i] * 16; else meta.push(value[i]);
        if (left >= 0 && meta.length === left) {
          let text; try { text = new TextDecoder('utf-8', { fatal: true }).decode(new Uint8Array(meta)); } catch (e) { text = new TextDecoder('latin1').decode(new Uint8Array(meta)); }
          const m = /StreamTitle='(.*?)';/.exec(text), p = m && /^(.*?)\s+-\s+(.+)$/.exec(m[1]);
          if (m && m[1]) return p ? song(p[1], p[2]) : null;
          if (++blocks === 4) return null;
          audio = 0; left = -1; meta = [];
        }
      }
    }
  } catch (e) { return null; } finally { c.abort(); }
}

/** Records for so many seconds into parts; onData sees what there is after each piece. */
async function record(url, seconds, signal, onData) {
  const c = timed(seconds * 1000, signal), parts = [];
  let size = 0;
  try {
    const r = await fetch(url, { signal: c.signal });
    if (!r.ok) return { parts, size };
    const reader = r.body.getReader();
    for (;;) {
      const { value, done } = await reader.read();
      if (done) break;
      parts.push(value); size += value.length;
      if (onData) onData(parts, size);
      if (size > 4e6) break;
    }
  } catch (e) { /* the time is up, or it was given up */ } finally { c.abort(); }
  return { parts, size };
}
function join(parts) {
  let n = 0; for (const p of parts) n += p.length;
  const all = new Uint8Array(n); let at = 0; for (const p of parts) { all.set(p, at); at += p.length; }
  return all;
}

// The same song written two ways is still the same song: only the first artist, no "the", no accents or punctuation.
export function songKey(artist, title) {
  const plain = s => String(s).toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');
  return simple(plain(artist).replace(/ *([,&;\/]| x | vs\.? | feat\.? | ft\.? | and | und ).*/, '').replace(/^the /, '')) + '|' + simple(bare(plain(title)));
}
const REST = 120000;   // a station is left alone this long after giving a song, unless there is no other

const years = new Map();
async function yearOf(artist, title) {
  const key = (artist + '|' + title).toLowerCase();
  if (years.has(key)) return years.get(key);
  const first = artist.replace(/ *[,&;/].*/, '').replace(/ x .*/i, '').replace(/ (vs\.* |feat|ft\.*).*/i, '');
  let best = null;
  const offer = (y, a, t, s) => { if (y > 1900 && (!best || y < best.year)) best = { year: y, artist: clean(a), title: clean(t), seconds: s | 0 }; };
  const itunes = async (a, t) => {
    const j = await json('https://itunes.apple.com/search?media=music&entity=song&limit=50&term=' + encodeURIComponent(a + ' ' + t));
    for (const r of (j && j.results) || [])
      if (simple(r.artistName || '').includes(simple(a)) && simple(bare(r.trackName || '')) === simple(t))
        offer(parseInt(r.releaseDate, 10), r.artistName, bare(r.trackName), (r.trackTimeMillis || 0) / 1000);
  };
  await itunes(artist, title);
  if (!best) await itunes(title, artist);
  if (!best && first && first !== artist) await itunes(first, title);
  if (!best) {
    const q = s => s.replace(/["\\]/g, ''), a = first || artist;
    const j = await json('https://musicbrainz.org/ws/2/recording?fmt=json&limit=60&query=' + encodeURIComponent(`artist:"${q(a)}" AND recording:"${q(title)}"`));
    for (const r of (j && j.recordings) || []) {
      const who = (r['artist-credit'] || []).map(c => c.name || '').find(n => simple(n).includes(simple(a)));
      if (who && simple(bare(r.title || '')) === simple(title)) offer(parseInt(r['first-release-date'], 10), who, bare(r.title), (r.length || 0) / 1000);
    }
  }
  if (best) years.set(key, best);
  return best;
}

export function startRadio(table, stationList, moreList, note) {
  const parse = list => list.split('\n').map(l => l.split('|')).filter(f => f.length >= 3)
    .map(([kinds, url, name]) => ({ kinds, url: url.replace(/^http:/, 'https:'), name }));
  const stations = parse(stationList), more = parse(moreList);   // hand-picked, and from the public directory
  let played = [];
  try { played = JSON.parse(localStorage.played || '[]'); } catch (e) { /* no memory, then */ }   // survives a reload
  const taken = new Set(), used = new Map();   // songs a search is recording right now; station -> when it gave one
  const had = k => taken.has(k) || played.includes(k);
  let queue = [], kind = 'any', maker = null, filler = null;
  const put = (n, s) => table.write('/g/Backspin/' + n, new TextEncoder().encode(s + '\n'));
  // the server reads Windows-1252, as on the Kindle
  const latin = s => new Uint8Array([...s + '\n'].map(ch => { const c = ch.codePointAt(0); return c < 256 ? c : ch === '’' ? 39 : 63; }));
  const status = s => { put('status', s); note && note(s); };
  const check = signal => { if (signal.aborted) throw new Error('given up'); };

  async function pick(k) {
    const tag = k === 'any' ? '' : k, decade = /^\d0s$/.test(tag);
    const fitting = from => {
      const first = [], rest = [];
      for (const s of from) {
        const has = s.kinds.split(' ').includes(tag);
        if (decade && /\d0s/.test(s.kinds) && !has) continue;
        if (decade || !tag ? !/\b(de|fr|es)\b/.test(s.kinds) : has) (decade && has ? first : rest).push(s);
      }
      return [shuffle(first), shuffle(rest)];
    };
    const mixed = (a, b) => { const out = []; for (let i = 0; i < a.length || i < b.length; i++) { if (i < a.length) out.push(a[i]); if (i < b.length) out.push(b[i]); } return out; };
    const [a1, a2] = fitting(stations), [b1, b2] = fitting(more);
    let list = mixed(a1, b1).concat(mixed(a2, b2));
    if (list.length < 8) {   // the list was not built, or is short here: ask the directory now
      const t = !tag ? 'pop' : tag === '00s' || tag === '10s' ? '20' + tag : { de: 'german', en: 'english', fr: 'french', es: 'spanish' }[tag] || tag;
      const j = await json('https://de1.api.radio-browser.info/json/stations/search?hidebroken=true&is_https=true&codec=MP3&order=clickcount&reverse=true&limit=60&tag=' + encodeURIComponent(t));
      const live = ((j || []).filter(s => /^https:/.test(s.url_resolved) && !s.hls && !/remix|dj|party|mix|top 100/i.test(s.name)))
        .map(s => ({ kinds: tag, url: s.url_resolved, name: clean(s.name) }));
      list = list.concat(shuffle(live).slice(0, 16));
    }
    const resting = s => Date.now() - (used.get(s.name) || 0) < REST;
    return list.filter(s => !resting(s)).concat(list.filter(resting));
  }

  /** A round from what one of the stations plays now: {found, station, bytes}, or null. */
  async function find(k, signal, live) {
    if (live) status('busy finding stations');
    const all = await pick(k);
    check(signal);
    for (let from = 0; from < Math.min(all.length, 48); from += 8) {
      const batch = all.slice(from, from + 8), songs = await Promise.all(batch.map(nowPlaying));
      check(signal);
      for (let i = 0; i < batch.length; i++) {
        const st = batch[i], s = songs[i];
        if (!s || s.artist.toLowerCase() === st.name.toLowerCase()) { note_(st.name, '', 'no song title to read'); continue; }
        const key = songKey(s.artist, s.title), named = s.artist + ' - ' + s.title;
        if (had(key)) { note_(st.name, named, 'played already'); continue; }
        const found = await yearOf(s.artist, s.title);
        check(signal);
        if (!found) { note_(st.name, named, 'no year found'); continue; }
        if (/^\d0s$/.test(k)) { let y = parseInt(k, 10); y += y < 30 ? 2000 : 1900; if (found.year < y || found.year >= y + 10) { note_(st.name, named, 'other decade: ' + found.year); continue; } }
        const keys = [key, songKey(found.artist, found.title)];
        if (keys.some(had)) continue;   // looked again: the other search may have taken it meanwhile
        keys.forEach(x => taken.add(x));
        let out = false, kept = false;
        try {
        if (live) status('busy recording it');
        const clip = await record(st.url, LIVE, signal, live ? (parts, size) => {   // start now, record on
          if (!out && size > FIRST * 16000) { out = true; table.write('/g/Backspin/round.more', new Uint8Array(0)); table.write('clip', join(parts)); publish({ found, station: st.name }); }
          else if (out) table.write('clip', join(parts));
        } : null);
        table.remove('/g/Backspin/round.more');
        check(signal);
        if (clip.size < 100000 && !out) { note_(st.name, named, 'recording too short: ' + clip.size + ' bytes'); continue; }
        kept = true;
        const entry = note_(st.name, named, (live ? 'played, ' : 'waiting as next, ') + found.year + ', ' + Math.round(clip.size / 1024) + ' KB');
        if (data) measure(join(clip.parts)).then(m => Object.assign(entry, m), () => { entry.what += ', cannot be read'; });
        played = played.concat([...new Set(keys)]).slice(-400);
        try { localStorage.played = JSON.stringify(played); } catch (e) { /* private mode */ }
        used.set(st.name, Date.now());
        return { found, station: st.name, bytes: join(clip.parts), published: out };
        } finally { keys.forEach(x => taken.delete(x)); if (!kept && out) { played = played.concat(keys); } }
      }
    }
    if (live) status('error: no song found, try again');
    return null;
  }

  function publish(r) {
    put('round.url', 'clip');
    table.write('/g/Backspin/round', latin([r.found.year, r.found.artist, r.found.title, clean(r.station), r.found.seconds, ''].join('|')));
    status('ok');
  }

  function fill() {
    if (filler) return;
    const c = filler = new AbortController(), k = kind;
    (async () => {
      try { for (let miss = 0; queue.length < AHEAD && miss < 3;) { const r = await find(k, c.signal, false); if (r) queue.push(r); else miss++; await sleep(2000); } }
      catch (e) { /* given up */ }
      if (filler === c) filler = null;
    })();
  }
  function newKind(k) { if (filler) filler.abort(); filler = null; kind = k; queue = []; }

  async function round(k) {
    if (maker) maker.abort();
    const c = maker = new AbortController();
    if (k !== kind) newKind(k);
    table.remove('/g/Backspin/round'); table.remove('/g/Backspin/round.more');
    try {
      const ready = queue.shift();
      if (ready) { table.write('clip', ready.bytes); publish(ready); }
      else {
        table.remove('clip');
        const r = await find(k, c.signal, true);
        if (!r) return;
        table.write('clip', r.bytes);
        if (!r.published) publish(r);
      }
      fill();
    } catch (e) { if (!c.signal.aborted) { console.warn(e); status('error: the radio failed, try again'); } }
  }

  setInterval(() => {
    const line = table.read('/g/Listen/request');
    if (line === null) return;
    table.remove('/g/Listen/request');
    const [what, k] = line.trim().split(' ');
    if (what === 'mystery') round(k);
    else if (what === 'mystery_kind' && k !== kind) { newKind(k); fill(); }
    else if (what === 'mystery_end') { if (maker) maker.abort(); newKind(kind); }
  }, 300);
}
