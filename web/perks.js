// Perks of the browser version, never on the Kindle: short sounds made on the spot (nothing is downloaded) and a little
// motion. The games and their pages stay the same: this only watches what they show. Nothing here says something that
// the screen does not say too, so muted or with less motion everything still works.
//   index.html loads it: it makes the sounds (one AudioContext for every frame) and the switch in the "i" sheet.
//   app.js puts it into the frames too: there it watches the table's screen or the players' page and asks for sounds.
(function () {
  if (window.PERKS) return; window.PERKS = 1;
  var doc = document.documentElement.getAttribute('data-doc') || 'main';
  var still = function () { return matchMedia('(prefers-reduced-motion: reduce)').matches; };

  if (doc == 'main') {
    var ctx = null, out = null;
    var on = function () { return localStorage.sfx != 'off'; };
    var audio = function () {
      if (!ctx) { var A = window.AudioContext || window.webkitAudioContext; if (!A) return null; ctx = new A(); out = ctx.createGain(); out.gain.value = 0.16; out.connect(ctx.destination); }
      if (ctx.state == 'suspended') ctx.resume();
      return ctx;
    };
    addEventListener('pointerdown', audio, true);   // a browser plays sound only after a touch or a click
    // one note: frequency (or a glide to a second one), start in seconds from now, length, wave, loudness
    var note = function (f, at, len, wave, vol, to) {
      var t = ctx.currentTime + at, o = ctx.createOscillator(), g = ctx.createGain();
      o.type = wave || 'sine'; o.frequency.setValueAtTime(f, t); if (to) o.frequency.exponentialRampToValueAtTime(to, t + len);
      g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vol || 1, t + 0.008); g.gain.exponentialRampToValueAtTime(0.0001, t + len);
      o.connect(g); g.connect(out); o.start(t); o.stop(t + len + 0.02);
    };
    var SOUNDS = {
      tick: function () { note(1900, 0, 0.025, 'square', 0.12); },
      turn: function () { note(659, 0, 0.14, 'sine', 0.9); note(988, 0.11, 0.32, 'sine', 0.8); },
      pop: function () { note(480, 0, 0.09, 'sine', 0.9, 920); },
      drop: function () { note(420, 0, 0.2, 'triangle', 0.9, 110); },
      move: function () { note(820, 0, 0.04, 'triangle', 0.8); note(520, 0.035, 0.05, 'triangle', 0.5); },
      err: function () { note(196, 0, 0.16, 'square', 0.25); note(147, 0.12, 0.2, 'square', 0.25); },
      join: function () { note(523, 0, 0.1, 'sine', 0.7); note(784, 0.08, 0.18, 'sine', 0.7); },
      leave: function () { note(784, 0, 0.1, 'sine', 0.6); note(523, 0.08, 0.18, 'sine', 0.6); },
      start: function () { [523, 659, 784].forEach(function (f, i) { note(f, i * 0.08, 0.16, 'triangle', 0.8); }); },
      draw: function () { note(260, 0, 0.22, 'sine', 0.5, 780); note(1046, 0.2, 0.18, 'triangle', 0.5); },
      win: function () { [523, 659, 784, 1046].forEach(function (f, i) { note(f, i * 0.1, 0.22, 'triangle', 0.85); }); [523, 659, 784].forEach(function (f) { note(f, 0.42, 0.7, 'sine', 0.45); }); },
      end: function () { note(659, 0, 0.18, 'triangle', 0.6); note(523, 0.16, 0.36, 'triangle', 0.6); }
    };
    window.SFX = function (name) {
      if (!on() || !SOUNDS[name] || !audio() || ctx.state != 'running') return;
      SOUNDS[name]();
      if (name == 'turn' && navigator.vibrate) navigator.vibrate(40);   // Android: a short buzz when it is your turn
    };
    // the switch, in the "i" sheet
    var add = function () {
      var box = document.querySelector('#about .box'); if (!box || document.getElementById('sfx')) return;
      var p = document.createElement('p'), b = document.createElement('button');
      b.id = 'sfx'; b.className = 'sfx';
      var show = function () { var de = localStorage.lang == 'de'; b.textContent = (de ? 'Töne: ' : 'Sounds: ') + (on() ? (de ? 'an' : 'on') : (de ? 'aus' : 'off')); b.setAttribute('aria-pressed', String(on())); };
      b.onclick = function () { localStorage.sfx = on() ? 'off' : 'on'; show(); window.SFX('tick'); };
      p.appendChild(b); box.insertBefore(p, box.children[1] || null); show();
      document.getElementById('lang').addEventListener('change', show);
    };
    if (document.readyState == 'loading') addEventListener('DOMContentLoaded', add); else add();
    return;
  }

  var sfx = function (n) { try { parent.SFX && parent.SFX(n); } catch (e) {} };
  // motion that a redraw cannot restart: hover and press only, plus a short burst of confetti on a win
  var css = document.createElement('style');
  css.textContent = '@media (prefers-reduced-motion:no-preference){' +
    'button,.tile,a.save{transition:transform .12s ease,box-shadow .12s ease,background-color .12s ease}' +
    'button:not(:disabled):active,.tile:active{transform:scale(.97)}' +
    'html[data-os=desktop] .tile:not(:disabled):hover,html[data-os=desktop][data-doc=page] button.ghost:not(:disabled):hover{transform:translateY(-2px)}' +
    '.perk-in{animation:perkin .38s cubic-bezier(.2,.9,.3,1.2)}@keyframes perkin{from{opacity:0;transform:translateY(14px)}}' +
    '.perk-bit{position:fixed;top:-20px;width:10px;height:10px;z-index:50;pointer-events:none;animation:perkfall 1.6s cubic-bezier(.3,.1,.6,1) forwards}' +
    '@keyframes perkfall{to{transform:translate(var(--dx),110vh) rotate(var(--r))}}}';
  document.head.appendChild(css);
  var confetti = function () {
    if (still()) return;
    for (var i = 0; i < 46; i++) {
      var b = document.createElement('i'); b.className = 'perk-bit';
      b.style.left = Math.random() * 100 + 'vw'; b.style.background = i % 3 ? '#000' : '#b4461c';
      if (i % 4 == 0) b.style.borderRadius = '50%';
      b.style.setProperty('--dx', (Math.random() * 160 - 80) + 'px'); b.style.setProperty('--r', (Math.random() * 720 - 360) + 'deg');
      b.style.animationDelay = Math.random() * 0.35 + 's';
      document.body.appendChild(b); setTimeout(b.remove.bind(b), 2200);
    }
  };
  var enter = function (e) { if (!e || still()) return; e.classList.remove('perk-in'); void e.offsetWidth; e.classList.add('perk-in'); };
  // a tap on a button: the faintest tick
  document.addEventListener('click', function (e) { var b = e.target.closest && e.target.closest('button'); if (b && !b.disabled) sfx('tick'); }, true);

  var last = null;
  if (doc == 'table') {   // the table's screen: people coming and going, a game starting, Bingo's next question
    setInterval(function () {
      var now = { n: window.N || 0, game: window.GAME || 'none', q: (document.getElementById('lq') || {}).textContent || '', tell: /pill/.test((document.getElementById('lt') || {}).innerHTML || '') };
      if (last) {
        if (now.n > last.n) sfx('join'); else if (now.n < last.n) sfx('leave');
        if (now.game != last.game && now.game != 'none') sfx('start');
        else if (now.q && now.q != last.q && now.game == last.game) { sfx('draw'); enter(document.getElementById('lq')); }
        if (now.tell && !last.tell) sfx('turn');
      }
      last = now;
    }, 250);
    return;
  }

  // the players' page: what the state says, not the page's markup (it is drawn anew on every change)
  var seats = function () { var s = (window.LP || []).map(function (p) { return p.seat; }); if (window.S && S.me > 0) s.push(S.me); return s; };
  var count = function (a) { var n = 0; (a || []).forEach(function (m) { if (m) n++; }); return n; };
  setInterval(function () {
    var S = window.S; if (!S) return;
    var mine = seats(), playing = S.game && S.game != 'none';
    var now = {
      game: S.game, turn: playing && !S.winner && !S.over && mine.indexOf(S.turn) >= 0,
      won: !!S.winner && mine.indexOf(S.winner) >= 0, done: !!(S.winner || S.over),
      marks: count(S.marks), board: S.board ? JSON.stringify(S.board) : '', err: window.ERR || S.error || '', n: (S.players || []).length
    };
    if (last) {
      if (now.game != last.game && playing) sfx('start');
      else {
        if (now.done && !last.done) { if (now.won) { sfx('win'); confetti(); } else sfx('end'); }
        else if (now.turn && !last.turn) sfx('turn');
        if (now.marks > last.marks) sfx('pop');
        if (now.board && last.board && now.board != last.board) sfx(S.game == 'fourrow' ? 'drop' : 'move');
      }
      if (now.err && now.err != last.err) sfx('err');
      if (now.n > last.n && !playing) sfx('join');
    }
    last = now;
  }, 200);
})();
