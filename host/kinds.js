var KINDS=[['any','Any'],['70s','70s'],['80s','80s'],['90s','90s'],['00s','00s'],['10s','10s'],['rock','Rock'],['pop','Pop'],['hiphop','Hip-Hop'],['schlager','Schlager'],['de','Deutsch'],['en','English'],['fr','Français'],['es','Español']];
function kindSelect(sel){
  KINDS.forEach(function(k){var o=document.createElement('option');o.value=k[0];o.textContent=k[1];sel.appendChild(o)});
  sel.value=localStorage.kind||'any';
}
// Backspin asks what to listen to when it is started, not before. A sheet over the page (look.css shapes it per phone):
// a tap only chooses; "Let's go", two thirds of the bottom row, starts.
// Bingo asks which kind: people for the squares, or questions about the year. The same sheet, two choices.
function pickBingo(then){
  pickKind(then,[['0','People'],['1','My year']],'Which Bingo?','bkind');
}
function pickKind(then,choices,question,key){
  choices=choices||KINDS;key=key||'kind';
  if(!document.getElementById('kinds-css')){
    var css=document.createElement('style');css.id='kinds-css';
    css.textContent='.kinds{position:fixed;inset:0;background:#fff;overflow:auto;z-index:9;padding:44px 16px 0;text-align:center}'+
      '.kinds>b{display:block;font-size:19px;margin-bottom:12px}.kinds .grid,.kinds .foot{display:grid;gap:8px;max-width:420px;margin:0 auto}.kinds .grid{grid-template-columns:repeat(2,1fr)}'+
      '.kinds button{font:inherit;font-weight:700;min-height:48px;margin:0;width:100%;border:2px solid #000;border-radius:8px;background:#fff;color:#000}.kinds button.on{background:#000;color:#fff}'+
      '.kinds .foot{grid-template-columns:1fr 2fr;position:sticky;bottom:0;background:inherit;padding:12px 0 calc(12px + env(safe-area-inset-bottom))}'+
      '.kinds .foot button.go{background:#b4461c;border-color:#b4461c;color:#fff;min-height:56px;font-size:18px}';
    document.head.appendChild(css);
  }
  var back=document.createElement('div');back.className='kinds';back.setAttribute('role','dialog');
  back.innerHTML='<b>'+(question||'What should the radio play?')+'</b><div class="grid"></div><div class="foot"></div>';
  var grid=back.querySelector('.grid'),foot=back.querySelector('.foot'),chosen=localStorage[key]||choices[0][0];
  function button(to,text,cls,click){
    var b=document.createElement('button');b.textContent=text;b.className=cls;b.onclick=click;to.appendChild(b);return b;
  }
  choices.forEach(function(k){
    var b=button(grid,k[1],k[0]==chosen?'on':'',function(){
      chosen=k[0];
      Array.prototype.forEach.call(grid.children,function(x){x.className=x==b?'on':'';x.setAttribute('aria-pressed',x==b)});
    });
    b.setAttribute('aria-pressed',k[0]==chosen);
  });
  function close(){back.remove()}
  button(foot,'Cancel','cancel',close);
  var go=button(foot,"Let's go",'go',function(){close();localStorage[key]=chosen;then(chosen)});
  back.onkeydown=function(e){e.stopPropagation();if(e.key=='Escape')close()};
  document.body.appendChild(back);go.focus();
}
