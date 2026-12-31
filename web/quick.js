// A link to one game (#play=…): put on top of the players' page while nobody is playing. The host gets the invitation
// and one Start button; guests are told what they are waiting for. window.QUICK says which game and who this is.
(function(){
  var Q=window.QUICK;if(!Q||document.getElementById('quick'))return;
  var css=document.createElement('style');
  css.textContent='.card:has(.g),.card:has(.g) ~ p{display:none!important}#quick{border:2px solid #000;border-radius:8px;padding:14px;margin:44px 14px 10px;text-align:center}'+
    '#quick h2{margin:0 0 6px}#quick canvas{width:min(220px,60vw);height:auto;image-rendering:pixelated;margin:8px auto;display:block}#quick button{margin:4px;min-height:44px}#quick small{display:block}#quick .glyph{display:none}';
  document.head.appendChild(css);
  var box=document.createElement('div');box.id='quick';
  box.innerHTML='<h2></h2><small class="who"></small>';
  box.querySelector('h2').textContent=Q.name;
  var who=box.querySelector('.who'),go=null;
  if(Q.host&&!Q.solo){
    var c=document.createElement('canvas'),rows=Q.qr.trim().split('\n'),n=rows.length,m=4,x=c.getContext('2d');
    c.width=c.height=(n+2*m)*4;x.fillStyle='#fff';x.fillRect(0,0,c.width,c.height);x.fillStyle='#000';
    rows.forEach(function(r,j){for(var i=0;i<n;i++)if(r[i]=='1')x.fillRect((i+m)*4,(j+m)*4,4,4)});
    var send=document.createElement('button');send.className='invite';
    send.innerHTML='<svg class="glyph" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 15V3M8 7l4-4 4 4M5 12v8h14v-8"/></svg><span>Invite</span>';
    send.onclick=function(){
      var done=function(){send.querySelector('span').textContent='Link copied'};
      if(navigator.share)navigator.share({title:Q.name,url:Q.url}).catch(function(){});
      else navigator.clipboard.writeText(Q.url).then(done,function(){prompt('The invitation',Q.url)});
    };
    go=document.createElement('button');
    var run=function(l){
      fetch('/api/kstart',{method:'POST',body:'game='+Q.game+'&lang='+(Q.game=='bingo'?(localStorage.lang||'en')+'&mode='+l:l)+'&deck=4'})
        .then(function(r){return r.json()}).then(function(r){if(r.error)who.textContent=r.error});
    };
    go.onclick=function(){if(Q.game=='backspin')pickKind(run);else if(Q.game=='bingo')pickBingo(run);else run(localStorage.lang||'en')};
    box.insertBefore(c,who);box.appendChild(send);box.appendChild(go);
  }
  if(Q.solo){   // one device: no code, only the Start button; a game for one needs no name either
    go=document.createElement('button');
    go.onclick=function(){
      var run=function(l){fetch('/api/kstart',{method:'POST',body:'game='+Q.game+'&lang='+(Q.game=='bingo'?(localStorage.lang||'en')+'&mode='+l:l)+'&deck=4'}).then(function(r){return r.json()}).then(function(r){if(r.error)who.textContent=r.error})};
      if(Q.game=='backspin')pickKind(run);else if(Q.game=='bingo')pickBingo(run);else run(localStorage.lang||'en');
    };
    box.appendChild(go);
  }
  var joined=false,asked=false;
  var main=document.querySelector('main')||document.body;main.parentNode.insertBefore(box,main);
  var quiet=document.createElement('style');quiet.textContent='h1{display:none}';   // the game's name is the title here
  function tick(){
    var lobby=!window.S||S.game=='none';box.hidden=!lobby;box.style.display=lobby?'':'none';
    if(lobby&&!quiet.parentNode)document.head.appendChild(quiet);if(!lobby){quiet.remove();return}
    var k=window.S&&S.players?S.players.length:0,need=Math.max(0,Q.min-k);
    if(Q.solo&&Q.min==1){
      var nm=document.getElementById('nm');
      if(!k&&!joined&&nm&&window.join){joined=true;if(!nm.value)nm.value=localStorage.lang=='de'?'Spieler 1':'Player 1';join()}
      if(k&&!asked&&window.S){asked=true;go.disabled=false;go.click()}
    }
    who.textContent=need?(need+(need==1?' more player':' more players')+' needed'):k+' at the table';
    if(go){go.disabled=!!need;go.textContent='Start '+Q.name;go.className=need?'ghost':'';if(send)send.className='invite'+(need?'':' ghost')}   // one filled button: Invite while players are missing, then Start
    else if(!need)who.textContent+='. The host starts the game.';
  }
  setInterval(tick,400);tick();
})();
