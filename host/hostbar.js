// Put on top of the players' page on the host's own phone only: one bar with the way back to the table and, in Backspin,
// the radio's genre; a Start button for each game instead of hearts. Guests never get these.
(function(){
  if(document.getElementById('hostbar'))return;
  document.documentElement.classList.add('hosted');   // on <html>: the page sets body's class itself
  var css=document.createElement('style');
  css.textContent='#hostbar{display:flex;gap:8px;align-items:center;min-height:44px;padding:0 110px 0 4px;border-bottom:1px solid #000}'+
    '#hostbar .back{border:0;background:none;color:#000;font-weight:700;padding:0 10px;min-height:44px;min-width:44px;border-radius:0}#hostbar .back .chev::before{content:"\u2039 "}'+
    '#hostbar select{font:inherit;padding:6px;min-height:44px}#hostbar small:empty{display:none}.hosted button.heart,.hosted .next:not(:has(b)){display:none}.g button.go{margin-left:8px}';
  document.head.appendChild(css);
  var bar=document.createElement('div');bar.id='hostbar';
  bar.innerHTML='<button class="back" aria-label="Table"><span class="chev" aria-hidden="true"></span><span class="word">Table & code</span></button><label class="r" hidden>Radio: <select></select></label><small></small>';
  bar.querySelector('.back').onclick=function(){parent.showTable&&parent.showTable()};
  var sel=bar.querySelector('.r select'),note=bar.querySelector('small');
  kindSelect(sel);
  function start(game,l,then){
    note.textContent='…';
    fetch('/api/kstart',{method:'POST',body:'game='+game+'&lang='+l+'&deck=4'})
      .then(function(r){return r.json()}).then(function(r){note.textContent=r.error||then})
      .catch(function(){note.textContent='no answer'});
  }
  sel.onchange=function(){
    localStorage.kind=sel.value;
    if(window.S&&S.game=='backspin')start('backspin','to-'+sel.value,'from the next song');
  };
  document.body.insertBefore(bar,document.body.firstChild);
  var english=function(s){var t=s.firstChild;return t&&t.nodeType==3?(t._en||t.nodeValue):''};   // i18n.js may have put it into German already
  function add(){   // the list of games is drawn anew on every change
    document.querySelectorAll('.g').forEach(function(row){
      var heart=row.querySelector('button.heart'),m=heart&&/like\('(\w+)'\)/.exec(heart.getAttribute('onclick')||'');
      if(!m||row.querySelector('.go'))return;
      var b=document.createElement('button');b.className='go ghost';b.textContent='Start';
      b.onclick=function(){if(m[1]!='backspin')return start(m[1],localStorage.lang||'en','');pickKind(function(k){sel.value=k;start(m[1],k,'')})};
      row.appendChild(b);
    });
    document.querySelectorAll('small').forEach(function(s){if(english(s).indexOf('The host starts the game')==0)s.textContent='Start one here, or from the table.'});
  }
  new MutationObserver(add).observe(document.body,{childList:true,subtree:true});add();
  setInterval(function(){bar.querySelector('.r').hidden=!(window.S&&S.game=='backspin')},500);
})();
