var KINDS=[['any','Any'],['70s','70s'],['80s','80s'],['90s','90s'],['00s','00s'],['10s','10s'],['rock','Rock'],['pop','Pop'],['hiphop','Hip-Hop'],['schlager','Schlager'],['de','Deutsch'],['en','English'],['fr','Français'],['es','Español']];
function kindSelect(sel){
  KINDS.forEach(function(k){var o=document.createElement('option');o.value=k[0];o.textContent=k[1];sel.appendChild(o)});
  sel.value=localStorage.kind||'any';
}
