// Just enough MQTT 3.1.1 over a WebSocket to pass a few small messages: connect, subscribe, publish, ping.
const enc = new TextEncoder(), dec = new TextDecoder();
const str = s => { const b = enc.encode(s); return [b.length >> 8, b.length & 255, ...b]; };

function packet(type, body) {
  const len = []; let n = body.length;
  do { len.push(n % 128 | (n > 127 ? 128 : 0)); n = Math.floor(n / 128); } while (n);
  const out = new Uint8Array(1 + len.length + body.length);
  out.set([type, ...len]); out.set(body, 1 + len.length);
  return out;
}

/** Connects and subscribes to one topic; resolves once messages for it will arrive. */
export function connect(url, topic, onMessage, onClose) {
  return new Promise((done, fail) => {
    const ws = new WebSocket(url, 'mqtt');
    ws.binaryType = 'arraybuffer';
    let buf = new Uint8Array(0), ping = null, ready = false;
    const giveUp = setTimeout(() => ws.close(), 8000);
    const link = {
      publish(to, data) {
        if (ws.readyState !== 1) return;
        const head = str(to), body = new Uint8Array(head.length + data.length);
        body.set(head); body.set(data, head.length);
        ws.send(packet(0x30, body));
      },
      close() { ws.onclose = null; clearInterval(ping); ws.close(); }
    };
    ws.onopen = () => {
      const id = 'ft' + [...crypto.getRandomValues(new Uint8Array(9))].map(b => (b % 36).toString(36)).join('');
      ws.send(packet(0x10, new Uint8Array([...str('MQTT'), 4, 2, 0, 60, ...str(id)])));
    };
    ws.onmessage = ({ data }) => {
      const more = new Uint8Array(data), all = new Uint8Array(buf.length + more.length);
      all.set(buf); all.set(more, buf.length); buf = all;
      for (;;) {   // packets may arrive split or several at once
        let n = 0, mul = 1, i = 1, byte;
        do { if (i >= buf.length) return; byte = buf[i++]; n += (byte & 127) * mul; mul *= 128; } while (byte & 128 && i < 5);
        if (n > 100000) return ws.close();
        if (buf.length < i + n) return;
        const type = buf[0] >> 4, body = buf.slice(i, i + n);
        buf = buf.slice(i + n);
        if (type === 2) {
          if (body[1] !== 0) return ws.close();
          ws.send(packet(0x82, new Uint8Array([0, 1, ...str(topic), 0])));
          ping = setInterval(() => ws.readyState === 1 && ws.send(new Uint8Array([0xc0, 0])), 30000);
        } else if (type === 9) {
          ready = true; clearTimeout(giveUp); done(link);
        } else if (type === 3) {
          const t = body[0] << 8 | body[1];
          if (dec.decode(body.subarray(2, 2 + t)) === topic) onMessage(body.slice(2 + t));
        }
      }
    };
    ws.onclose = () => { clearTimeout(giveUp); clearInterval(ping); if (!ready) fail(new Error('no connection to ' + url)); else onClose && onClose(); };
  });
}
