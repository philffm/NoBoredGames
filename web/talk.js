// What is in a recording, second by second: for the data view on the info screen. It decides nothing.
//   gaps: the share of 20 ms pieces much quieter than their second. Speech often has many, a song often few, but real
//         stations overlap too much for this to sort talk from music.
//   side: how much left and right differ (a mono voice: nothing).
export async function measure(bytes) {
  const b = await new OfflineAudioContext(2, 2, 44100).decodeAudioData(bytes.slice().buffer);
  const left = b.getChannelData(0), right = b.getChannelData(Math.min(1, b.numberOfChannels - 1));
  const step = Math.round(b.sampleRate / 50), gaps = [], side = [];
  for (let at = 0; at + 50 * step <= left.length; at += 50 * step) {
    const rms = []; let mid = 0, sides = 0;
    for (let f = 0; f < 50; f++) {
      let e = 0;
      for (let i = at + f * step; i < at + (f + 1) * step; i++) {
        const m = (left[i] + right[i]) / 2, s = (left[i] - right[i]) / 2;
        e += m * m; mid += m * m; sides += s * s;
      }
      rms.push(Math.sqrt(e / step));
    }
    const mean = rms.reduce((a, v) => a + v, 0) / 50;
    gaps.push(Math.round(100 * rms.filter(v => v < mean / 2).length / 50));
    side.push(Math.round(100 * (mid ? sides / mid : 0)));
  }
  return { gaps, side };
}
