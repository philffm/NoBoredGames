// Put on top of the players' page on the host's own phone only: a Start button for each game, the language, and
// Backspin's genre. Guests never get these.
(function(){
  if(document.getElementById('hostbar'))return;
  var bar=document.createElement('div');bar.id='hostbar';
  bar.style.cssText='display:flex;flex-wrap:wrap;gap:8px;align-items:center;padding:6px 10px;border-bottom:1px solid #000;font:inherit';
  bar.innerHTML='<label class="l">Language: <select style="font:inherit;padding:6px"><option value="en">English</option><option value="de">Deutsch</option></select></label>'+
    '<label class="r">Radio: <select style="font:inherit;padding:6px"></select></label><small></small>';
  var lang=bar.querySelector('.l select'),sel=bar.querySelector('.r select'),note=bar.querySelector('small');
  lang.value=localStorage.lang||'en';lang.onchange=function(){localStorage.lang=lang.value};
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
  function add(){   // the list of games is drawn anew on every change
    document.querySelectorAll('.g').forEach(function(row){
      var heart=row.querySelector('button.heart'),m=heart&&/like\('(\w+)'\)/.exec(heart.getAttribute('onclick')||'');
      if(!m||row.querySelector('.go'))return;
      var b=document.createElement('button');b.className='go';b.textContent='Start';b.style.marginLeft='8px';
      b.onclick=function(){if(m[1]!='backspin')return start(m[1],lang.value,'');pickKind(function(k){sel.value=k;start(m[1],k,'')})};
      row.appendChild(b);
    });
    document.querySelectorAll('small').forEach(function(s){if(s.textContent.indexOf('The host starts the game')==0)s.textContent='Start one here, or from the table. Heart the ones you would like.'});
  }
  new MutationObserver(add).observe(document.body,{childList:true,subtree:true});add();
  setInterval(function(){
    var lobby=!!document.querySelector('.g'),spin=window.S&&S.game=='backspin';
    var alone=lobby&&!!window.QUICK;   // the language is chosen on the table's screen; a one-game link never shows that
    bar.querySelector('.l').hidden=!alone;bar.querySelector('.r').hidden=!spin;bar.style.display=alone||spin?'flex':'none';
  },500);
})();
