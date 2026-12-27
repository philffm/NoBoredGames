var KINDS=[['any','Any'],['70s','70s'],['80s','80s'],['90s','90s'],['00s','00s'],['10s','10s'],['rock','Rock'],['pop','Pop'],['hiphop','Hip-Hop'],['schlager','Schlager'],['de','Deutsch'],['en','English'],['fr','Français'],['es','Español']];
function kindSelect(sel){
  KINDS.forEach(function(k){var o=document.createElement('option');o.value=k[0];o.textContent=k[1];sel.appendChild(o)});
  sel.value=localStorage.kind||'any';
}
// Backspin asks what to listen to when it is started, not before.
function pickKind(then){
  var back=document.createElement('div');
  back.style.cssText='position:fixed;inset:0;background:#fff;overflow:auto;z-index:9;padding:44px 16px 24px;text-align:center';
  back.innerHTML='<b style="display:block;font-size:19px;margin-bottom:12px">What should the radio play?</b><div style="display:grid;grid-template-columns:repeat(2,1fr);gap:8px;max-width:420px;margin:0 auto"></div>';
  var grid=back.querySelector('div'),last=localStorage.kind||'any';
  function button(text,on,click){
    var b=document.createElement('button');b.textContent=text;
    b.style.cssText='font:inherit;font-weight:700;min-height:48px;margin:0;width:100%;border:2px solid #000;border-radius:8px;background:'+(on?'#000':'#fff')+';color:'+(on?'#fff':'#000');
    b.onclick=function(){back.remove();click()};grid.appendChild(b);return b;
  }
  KINDS.forEach(function(k){button(k[1],k[0]==last,function(){localStorage.kind=k[0];then(k[0])})});
  button('Cancel',false,function(){}).style.gridColumn='1 / -1';
  document.body.appendChild(back);
}
