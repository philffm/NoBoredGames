// Put on top of the players' page on the host's own phone only: back to the table, and Backspin's genre.
(function(){
  if(document.getElementById('hostbar'))return;
  var bar=document.createElement('div');bar.id='hostbar';
  bar.style.cssText='display:flex;gap:8px;align-items:center;padding:6px 0;border-bottom:1px solid #000;font:inherit';
  bar.innerHTML='<span>Radio:</span><select style="font:inherit;padding:6px"></select><small></small>';
  var sel=bar.querySelector('select'),note=bar.querySelector('small');
  kindSelect(sel);
  sel.onchange=function(){
    localStorage.kind=sel.value;note.textContent='…';
    fetch('/api/kstart',{method:'POST',body:'game=backspin&lang=to-'+sel.value+'&deck=4'})
      .then(function(r){return r.json()}).then(function(r){note.textContent=r.error||'from the next song'})
      .catch(function(){note.textContent='no answer'});
  };
  document.body.insertBefore(bar,document.body.firstChild);
  setInterval(function(){bar.style.display=window.S&&S.game=='backspin'?'flex':'none'},500);
})();
