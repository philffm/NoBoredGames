// Guests talk to the host's browser directly (WebRTC). One request is one message; the answer is a header and bytes.
import { BROKERS, ICE } from './config.js';
import { connect } from './mqtt.js';

const sleep = ms => new Promise(r => setTimeout(r, ms));
const enc = new TextEncoder(), dec = new TextDecoder();
const b64 = a => btoa(String.fromCharCode(...a)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
const unb64 = s => Uint8Array.from(atob(s.replace(/-/g, '+').replace(/_/g, '/')), c => c.charCodeAt(0));
const random = n => crypto.getRandomValues(new Uint8Array(n));
const id = () => [...random(10)].map(b => (b % 36).toString(36)).join('');

/** The secret of a table: it goes into the link after "#", which browsers do not send to any server. */
export const newRoom = () => b64(random(16));

/** From the secret: the key for the messages, and a topic name that does not give the secret away. */
async function table(room) {
  const raw = unb64(room);
  const key = await crypto.subtle.importKey('raw', raw, 'AES-GCM', false, ['encrypt', 'decrypt']);
  const hash = new Uint8Array(await crypto.subtle.digest('SHA-256', new Uint8Array([...enc.encode('fun-tabletop topic'), ...raw])));
  return {
    topic: 'fun-tabletop/' + b64(hash.slice(0, 18)),
    async seal(o) { const iv = random(12), c = new Uint8Array(await crypto.subtle.encrypt({ name: 'AES-GCM', iv }, key, enc.encode(JSON.stringify(o)))); const out = new Uint8Array(12 + c.length); out.set(iv); out.set(c, 12); return out; },
    async open(d) { try { return JSON.parse(dec.decode(await crypto.subtle.decrypt({ name: 'AES-GCM', iv: d.slice(0, 12) }, key, d.slice(12)))); } catch (e) { return null; } }   // not ours
  };
}
const gathered = pc => new Promise(done => {
  if (pc.iceGatheringState === 'complete') return done();
  pc.addEventListener('icegatheringstatechange', () => pc.iceGatheringState === 'complete' && done());
  setTimeout(done, 3000);
});
const CHUNK = 16000;

/** The host: answers every guest who knocks; handle(method, path, body) -> {status, type, body}. */
export async function host(room, handle) {
  const t = await table(room), seen = new Set(), links = new Map();
  async function knock(data) {
    const offer = await t.open(data);
    if (!offer || !offer.sdp || !/^[a-z0-9]{10}$/.test(offer.guest) || seen.has(offer.guest) || seen.size > 500) return;
    seen.add(offer.guest);   // it arrives once from each broker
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
        const answer = await t.seal({ sdp: pc.localDescription });
        for (const link of links.values()) link.publish(t.topic + '/' + offer.guest, answer);
      } catch (e) { console.warn(e); }
  }
  for (;;) {   // stay connected to the brokers, so guests can come at any time
    await Promise.all(BROKERS.filter(url => !links.has(url)).map(async url => {
      try { links.set(url, await connect(url, t.topic, knock, () => links.delete(url))); } catch (e) { console.warn(e.message); }
    }));
    await sleep(5000);
  }
}

/** A guest: returns request(method, path, body) once connected. */
export async function join(room, onGone) {
  const me = id(), pc = new RTCPeerConnection({ iceServers: ICE }), channel = pc.createDataChannel('table');
  channel.binaryType = 'arraybuffer';
  await pc.setLocalDescription(await pc.createOffer());
  await gathered(pc);
  const t = await table(room), links = [];
  let answered = false, got;
  const answer = new Promise(r => got = r);
  const listen = async data => { const a = await t.open(data); if (a && a.sdp && !answered) { answered = true; got(a); } };
  await Promise.all(BROKERS.map(async url => { try { links.push(await connect(url, t.topic + '/' + me, listen)); } catch (e) { console.warn(e.message); } }));
  if (!links.length) throw new Error('cannot reach the message brokers: is this phone online?');
  const offer = await t.seal({ guest: me, sdp: pc.localDescription });
  let reply = null;
  for (let i = 0; i < 5 && !reply; i++) {   // again if the host was just reconnecting
    for (const link of links) link.publish(t.topic, offer);
    reply = await Promise.race([answer, sleep(5000)]);
  }
  for (const link of links) link.close();
  if (!reply) throw new Error('the table does not answer: is it still open?');
  await pc.setRemoteDescription(reply.sdp);
  await new Promise((done, fail) => { channel.onopen = done; setTimeout(() => fail(new Error('no direct connection: are you on the same Wi-Fi?')), 15000); });
  const waiting = new Map();
  let n = 0, now = null;
  channel.onmessage = ({ data }) => {
    if (typeof data === 'string') { const h = JSON.parse(data); now = { h, body: new Uint8Array(h.size), at: 0 }; }
    else { now.body.set(new Uint8Array(data), now.at); now.at += data.byteLength; }
    if (now.at >= now.body.length) { const w = waiting.get(now.h.n); waiting.delete(now.h.n); w && w.done({ status: now.h.status, type: now.h.type, body: now.body }); }
  };
  // gone: whatever still waits fails at once, so the page asks again (over the next connection) instead of hanging
  channel.onclose = () => { for (const w of waiting.values()) w.fail(new Error('the table is gone')); waiting.clear(); onGone && onGone(); };
  return (method, path, body) => new Promise((done, fail) => {
    if (channel.readyState !== 'open') return fail(new Error('the table is gone'));
    waiting.set(++n, { done, fail }); channel.send(JSON.stringify({ n, method, path, body }));
  });
}
