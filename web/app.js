// One page for both sides: without #join it is the table, with it a guest. The host screen and the players' page are
// the ones the Kindle uses, each in a frame whose fetch goes to the table instead of a server.
import { startTable } from './table.js';
import { startRadio } from './radio.js';
import * as peer from './peer.js';

const params = new URLSearchParams(location.hash.slice(1));
const room = params.get('join');
// a link to one game: #play=fourrow opens a table for it, #join=…&play=fourrow brings a guest to it
const QUICK = { fourrow: ['Four in a Row', 2], tilewords: ['Tilewords', 2], talk: ['Tell me more', 2], likely: ['Most likely to', 2], rather: ['Would you rather', 2], spy: ['Imposter', 3], backspin: ['Backspin', 1] };
const play = QUICK[params.get('play')] ? params.get('play') : null;
const script = (doc, code) => { const s = doc.createElement('script'); s.textContent = code; doc.body.appendChild(s); };
const quickScript = async extra => 'window.QUICK=' + JSON.stringify({ game: play, name: QUICK[play][0], min: QUICK[play][1], ...extra }).replace(/</g, '\\u003c') + ';\n' + await load('quick.js');
const note = document.getElementById('note');
const frames = document.getElementById('frames');

function frame(html, send, after) {
  const f = document.createElement('iframe');
  f.allow = 'autoplay; clipboard-write; web-share';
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
// next to each game on the table's screen: an invitation to this table, for that game
function gameLinks(doc, invite) {
  const add = () => doc.querySelectorAll('#games .row').forEach(row => {
    const m = /start\('(\w+)'\)/.exec(row.querySelector('button')?.getAttribute('onclick') || '');
    if (!m || row.querySelector('.link')) return;
    const b = doc.createElement('button');
    b.className = 'link'; b.textContent = 'Invite'; b.title = 'Invite others to this table for this game';
    b.onclick = () => {
      const url = invite + '&play=' + m[1], text = 'Play ' + QUICK[m[1]][0] + ' with me (same Wi-Fi)';
      if (navigator.share) navigator.share({ text, url }).catch(() => {});
      else navigator.clipboard.writeText(url).then(() => { b.textContent = 'Copied'; }, () => prompt('The invitation', url));
    };
    row.querySelector('.sub').appendChild(b);
  });
  new MutationObserver(add).observe(doc.body, { childList: true, subtree: true });
  add();
}
const chosen = document.getElementById('lang');
chosen.value = localStorage.lang || ((navigator.language || '').startsWith('de') ? 'de' : 'en');
localStorage.lang = chosen.value;
chosen.onchange = () => {
  localStorage.lang = chosen.value;
  window.i18n();
  for (const f of frames.children) f.contentWindow.i18n?.();
  about.querySelectorAll('[lang]').forEach(e => e.classList.toggle('on', e.lang === chosen.value));
};
// how it works, and privacy: a sheet on this page, so the table's tab never goes to the background for it
const about = document.getElementById('about');
const showAbout = () => about.querySelectorAll('[lang]').forEach(e => e.classList.toggle('on', e.lang === chosen.value));
document.getElementById('i').onclick = async () => {
  about.hidden = false;
  const box = document.getElementById('privacy');
  if (!box.childElementCount) {
    const page = new DOMParser().parseFromString(await load('privacy.html'), 'text/html');
    for (const part of page.body.querySelectorAll('div[lang]')) {
      part.querySelector('h1')?.remove();
      part.insertAdjacentHTML('afterbegin', `<h2>${part.lang === 'de' ? 'Datenschutz' : 'Privacy'}</h2>`);
      box.append(part);
    }
    showAbout();
  }
};
showAbout();
document.getElementById('close').onclick = () => { about.hidden = true; };
// every dead end looks the same: what happened, what to check, and one button
function fail(why) {
  const broken = /key|atob|encoded|decrypt/i.test(why);
  document.body.innerHTML = `<div class="stop"><h1>${broken ? 'This link is not complete' : 'No table'}</h1><p></p>
    <ul>${broken ? '<li>Scan the code again, or ask for the link once more.</li>' : '<li>Same Wi-Fi as the table? Mobile data does not work.</li><li>Is the table phone unlocked, with the page in front?</li>'}</ul><button>Try again</button></div>`;
  document.querySelector('.stop p').textContent = broken ? '' : why.charAt(0).toUpperCase() + why.slice(1);
  document.querySelector('.stop button').onclick = () => location.reload();
}
const text = a => new TextDecoder().decode(a.body);
const load = async name => (await fetch(name)).text();

async function guest() {
  note.textContent = 'Joining the table …';
  const send = await peer.join(room, () => fail('the table is gone'));
  note.remove();
  const extra = play && await quickScript({ host: false }), tidy = await load('tidy.js') + await load('i18n.js');
  frame(text(await send('GET', '/')), send, f => { script(f.contentDocument, tidy); if (extra) script(f.contentDocument, extra); });
}

async function hostSide() {
  note.textContent = 'Setting the table …';
  const table = await startTable();
  const [kinds, hostHtml, bar, stations] = await Promise.all(['kinds.js', 'host.html', 'hostbar.js', 'stations.txt'].map(load));
  startRadio(table, stations, await fetch('stations.more.txt').then(r => r.ok ? r.text() : '').catch(() => ''));
  const answer = async (method, path, body, local) => {
    if (path.startsWith('/clip')) { const c = table.bytes('clip'); return c ? { status: 200, type: 'audio/mpeg', body: c.slice() } : { status: 404, type: 'text/plain', body: new Uint8Array(0) }; }
    return table.request(method, path, body, local);
  };
  const local = (m, p, b) => answer(m, p, b, true);
  const code = sessionStorage.room || (sessionStorage.room = peer.newRoom());
  peer.host(code, (m, p, b) => answer(m, p, b, false));
  const base = location.origin + location.pathname;
  const url = base + '#join=' + code + (play ? '&play=' + play : '');
  const qr = table.qr(url);
  note.remove();
  let player = null;
  const words = await load('i18n.js');
  const screen = frame(hostHtml.replace('/*KINDS*/', kinds), local, f => {
    script(f.contentDocument, words);
    f.contentDocument.addEventListener('click', e => {
      const a = e.target.closest('a[href="/"]');
      if (!a) return;
      e.preventDefault();
      show(true);
    });
    gameLinks(f.contentDocument, base + '#join=' + code);
    if (play) show(true);
    setInterval(() => f.contentWindow.update && f.contentWindow.update({ url, qr, table: table.read('/g/table') || '' }), 1000);
  });
  const back = document.getElementById('back');
  back.onclick = () => show(false);
  async function show(playing) {
    if (playing && !player) {
      const extra = play ? await quickScript({ host: true, url, qr }) : '', tidy = await load('tidy.js') + await load('i18n.js');
      player = frame(text(await local('GET', '/')), local, f => { script(f.contentDocument, tidy); script(f.contentDocument, kinds + bar); if (extra) script(f.contentDocument, extra); });
    }
    screen.hidden = playing; if (player) player.hidden = !playing; back.hidden = !playing;
  }
  navigator.wakeLock && navigator.wakeLock.request('screen').catch(() => {});
  addEventListener('beforeunload', e => e.preventDefault());   // the table lives in this tab
}

addEventListener('hashchange', () => location.reload());   // a link pasted into an open tab
(room ? guest() : hostSide()).catch(e => { console.error(e); fail(e.message || String(e)); });
