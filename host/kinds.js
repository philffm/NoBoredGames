var KINDS=[['any','Any'],['70s','70s'],['80s','80s'],['90s','90s'],['00s','00s'],['10s','10s'],['rock','Rock'],['pop','Pop'],['hiphop','Hip-Hop'],['schlager','Schlager'],['de','Deutsch'],['en','English'],['fr','Français'],['es','Español']];
function kindSelect(sel){
  KINDS.forEach(function(k){var o=document.createElement('option');o.value=k[0];o.textContent=k[1];sel.appendChild(o)});
  sel.value=localStorage.kind||'any';
}
// Backspin asks what to listen to when it is started, not before. A sheet over the page (look.css shapes it per phone).
function pickKind(then){
  if(!document.getElementById('kinds-css')){
    var css=document.createElement('style');css.id='kinds-css';
    css.textContent='.kinds{position:fixed;inset:0;background:#fff;overflow:auto;z-index:9;padding:44px 16px 24px;text-align:center}'+
      '.kinds>b{display:block;font-size:19px;margin-bottom:12px}.kinds .grid{display:grid;grid-template-columns:repeat(2,1fr);gap:8px;max-width:420px;margin:0 auto}'+
      '.kinds button{font:inherit;font-weight:700;min-height:48px;margin:0;width:100%;border:2px solid #000;border-radius:8px;background:#fff;color:#000}.kinds button.on{background:#000;color:#fff}.kinds .cancel{grid-column:1 / -1}';
    document.head.appendChild(css);
  }
  var back=document.createElement('div');back.className='kinds';back.setAttribute('role','dialog');
  back.innerHTML='<b>What should the radio play?</b><div class="grid"></div>';
  var grid=back.querySelector('.grid'),last=localStorage.kind||'any';
  function button(text,cls,click){
    var b=document.createElement('button');b.textContent=text;b.className=cls;
    b.onclick=function(){back.remove();click()};grid.appendChild(b);return b;
  }
  KINDS.forEach(function(k){button(k[1],k[0]==last?'on':'',function(){localStorage.kind=k[0];then(k[0])})});
  button('Cancel','cancel',function(){});
  document.body.appendChild(back);
}
