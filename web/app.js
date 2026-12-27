// One page for both sides: without #join it is the table, with it a guest. The host screen and the players' page are
// the ones the apps and the Kindle use, each in a frame whose fetch goes to the table instead of a server.
import { startTable } from './table.js';
import { startRadio } from './radio.js';
import * as peer from './peer.js';

const room = new URLSearchParams(location.hash.slice(1)).get('join');
const note = document.getElementById('note');
const frames = document.getElementById('frames');

function frame(html, send, after) {
  const f = document.createElement('iframe');
  f.allow = 'autoplay';
  const route = (url, o = {}) => {
    const u = new URL(String(url).replace(/^null(?=\/)/, ''), location.origin + '/');   // a srcdoc frame's origin is "null"
    const answer = send(o.method || 'GET', u.pathname + u.search, o.body && String(o.body))
      .then(a => new Response(a.body.length ? a.body : null, { status: a.status, headers: { 'Content-Type': a.type } }));
    return !o.signal ? answer : Promise.race([answer, new Promise((_, no) => o.signal.addEventListener('abort', () => no(new DOMException('aborted', 'AbortError'))))]);
  };
  window['route' + frames.childElementCount] = route;
  // no saving of clips here: the public version only plays them
  f.srcdoc = html.replace('<head>', `<head><style>.save{display:none!important}</style><script>window.fetch=parent.route${frames.childElementCount}<\/script>`);
  if (after) f.onload = () => after(f);
  frames.appendChild(f);
  return f;
}
const text = a => new TextDecoder().decode(a.body);
const load = async name => (await fetch(name)).text();

async function guest() {
  note.textContent = 'Joining the table …';
  const send = await peer.join(room);
  note.remove();
  frame(text(await send('GET', '/')), send);
}

async function hostSide() {
  note.textContent = 'Setting the table …';
  const table = await startTable();
  const [kinds, hostHtml, bar, stations] = await Promise.all(['kinds.js', 'host.html', 'hostbar.js', 'stations.txt'].map(load));
  startRadio(table, stations);
  const answer = async (method, path, body, local) => {
    if (path.startsWith('/clip')) { const c = table.bytes('clip'); return c ? { status: 200, type: 'audio/mpeg', body: c.slice() } : { status: 404, type: 'text/plain', body: new Uint8Array(0) }; }
    return table.request(method, path, body, local);
  };
  const local = (m, p, b) => answer(m, p, b, true);
  const code = sessionStorage.room || (sessionStorage.room = peer.newRoom());
  peer.host(code, (m, p, b) => answer(m, p, b, false));
  const url = location.origin + location.pathname + '#join=' + code;
  const qr = table.qr(url);
  note.remove();
  let player = null;
  const screen = frame(hostHtml.replace('/*KINDS*/', kinds), local, f => {
    f.contentDocument.addEventListener('click', e => {
      const a = e.target.closest('a[href="/"]');
      if (!a) return;
      e.preventDefault();
      show(true);
    });
    setInterval(() => f.contentWindow.update && f.contentWindow.update({ url, qr, table: table.read('/g/table') || '' }), 1000);
  });
  const back = document.getElementById('back');
  back.onclick = () => show(false);
  async function show(playing) {
    if (playing && !player) player = frame(text(await local('GET', '/')), local, f => {
      const s = f.contentDocument.createElement('script'); s.textContent = kinds + bar; f.contentDocument.body.appendChild(s);
    });
    screen.hidden = playing; if (player) player.hidden = !playing; back.hidden = !playing;
  }
  navigator.wakeLock && navigator.wakeLock.request('screen').catch(() => {});
  addEventListener('beforeunload', e => e.preventDefault());   // the table lives in this tab
}

addEventListener('hashchange', () => location.reload());   // a link pasted into an open tab
(room ? guest() : hostSide()).catch(e => { console.error(e); note.textContent = e.message || String(e); });
