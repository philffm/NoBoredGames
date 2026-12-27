// Guests talk to the host's browser directly (WebRTC). One request is one message; the answer is a header and bytes.
import { SIGNAL, ICE } from './config.js';

const sleep = ms => new Promise(r => setTimeout(r, ms));
const id = () => [...crypto.getRandomValues(new Uint8Array(10))].map(b => (b % 36).toString(36)).join('');
const post = (room, box, data) => fetch(`${SIGNAL}?room=${room}&box=${box}`, { method: 'POST', body: JSON.stringify(data) });
const take = async (room, box) => { try { return await (await fetch(`${SIGNAL}?room=${room}&box=${box}`, { cache: 'no-store' })).json(); } catch (e) { return []; } };
const gathered = pc => new Promise(done => {
  if (pc.iceGatheringState === 'complete') return done();
  pc.addEventListener('icegatheringstatechange', () => pc.iceGatheringState === 'complete' && done());
  setTimeout(done, 3000);
});
const CHUNK = 16000;

export const newRoom = id;

/** The host: answers every guest who knocks; handle(method, path, body) -> {status, type, body}. */
export async function host(room, handle) {
  for (;;) {
    for (const offer of await take(room, 'host')) {
      const pc = new RTCPeerConnection({ iceServers: ICE });
      pc.ondatachannel = ({ channel }) => {
        let turn = Promise.resolve();   // answers go out one whole after the other
        channel.onmessage = async ({ data }) => {
          const q = JSON.parse(data), a = await handle(q.method, q.path, q.body);
          turn = turn.then(async () => {
            if (channel.readyState !== 'open') return;
            channel.send(JSON.stringify({ n: q.n, status: a.status, type: a.type, size: a.body.length }));
            for (let at = 0; at < a.body.length; at += CHUNK) {
              while (channel.bufferedAmount > 1e6) await sleep(20);
              channel.send(a.body.subarray(at, at + CHUNK));
            }
          }).catch(() => {});
        };
      };
      try {
        await pc.setRemoteDescription(offer.sdp);
        await pc.setLocalDescription(await pc.createAnswer());
        await gathered(pc);
        await post(room, offer.guest, { sdp: pc.localDescription });
      } catch (e) { console.warn(e); }
    }
    await sleep(1500);
  }
}

/** A guest: returns request(method, path, body) once connected. */
export async function join(room) {
  const me = id(), pc = new RTCPeerConnection({ iceServers: ICE }), channel = pc.createDataChannel('table');
  channel.binaryType = 'arraybuffer';
  await pc.setLocalDescription(await pc.createOffer());
  await gathered(pc);
  await post(room, 'host', { guest: me, sdp: pc.localDescription });
  for (let i = 0; ; i++) {
    const [answer] = await take(room, me);
    if (answer) { await pc.setRemoteDescription(answer.sdp); break; }
    if (i > 20) throw new Error('the table does not answer');
    await sleep(1000);
  }
  await new Promise((done, fail) => { channel.onopen = done; setTimeout(() => fail(new Error('no direct connection: are you on the same Wi-Fi?')), 15000); });
  const waiting = new Map();
  let n = 0, now = null;
  channel.onmessage = ({ data }) => {
    if (typeof data === 'string') { const h = JSON.parse(data); now = { h, body: new Uint8Array(h.size), at: 0 }; }
    else { now.body.set(new Uint8Array(data), now.at); now.at += data.byteLength; }
    if (now.at >= now.body.length) { const w = waiting.get(now.h.n); waiting.delete(now.h.n); w && w({ status: now.h.status, type: now.h.type, body: now.body }); }
  };
  channel.onclose = () => { document.body.innerHTML = '<p style="font:16px sans-serif;padding:16px">The table is gone. Reload to join again.</p>'; };
  return (method, path, body) => new Promise(done => { waiting.set(++n, done); channel.send(JSON.stringify({ n, method, path, body })); });
}
