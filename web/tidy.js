// On the players' page, in the browser version: room for the language and the "i", and the add-a-player form only when asked for.
(function(){
  if(document.getElementById('tidy'))return;
  var css=document.createElement('style');css.id='tidy';
  css.textContent='h1{padding-right:110px;min-height:44px;box-sizing:border-box}html[data-os=desktop] h1{flex-wrap:wrap}html[data-os=desktop] h1>span{margin-left:auto;text-align:right}.addlink{display:block;margin:14px auto;background:none;border:0;color:#000;text-decoration:underline;font-weight:400;min-height:44px;padding:4px 12px}';
  document.head.appendChild(css);
  function fold(){
    document.querySelectorAll('.card > b').forEach(function(b){
      if(b.textContent.indexOf('Playing on this phone too')!=0)return;
      var card=b.parentNode;if(card.dataset.folded)return;card.dataset.folded=1;
      if(window.ADDING)return;
      var link=document.createElement('button');link.className='addlink';link.textContent='+ Add a player on this phone';
      link.onclick=function(){window.ADDING=true;link.remove();card.style.display=''};
      card.style.display='none';card.parentNode.insertBefore(link,card);
    });
  }
  new MutationObserver(fold).observe(document.body,{childList:true,subtree:true});fold();
})();
// the same pixel icon for every game as on the table's screen
(function(){
  if(!window.pixSvg||window.ICONED)return;window.ICONED=1;
  function add(){document.querySelectorAll('.g').forEach(function(row){
    var heart=row.querySelector('button.heart'),m=heart&&/like\('(\w+)'\)/.exec(heart.getAttribute('onclick')||'');
    if(!m||row.querySelector('.pix')||!PIXELS.icons[m[1]])return;
    var i=document.createElement('span');i.className='pix';i.style.cssText='flex:none;margin-right:10px';i.innerHTML=pixSvg(PIXELS.icons[m[1]],33);
    row.insertBefore(i,row.firstChild);
    if(row.children[1])row.children[1].style.marginRight='auto';
  })}
  new MutationObserver(add).observe(document.body,{childList:true,subtree:true});add();
})();
// a computer: 1 to 7 drop a disc into that column of Four in a Row
if(!window.DIGITS){window.DIGITS=1;document.addEventListener('keydown',function(e){
  if(document.documentElement.getAttribute('data-os')!='desktop'||e.ctrlKey||e.metaKey||e.altKey||/^(INPUT|SELECT|TEXTAREA)$/.test(e.target.tagName))return;
  var b=document.querySelectorAll('.cols button')[+e.key-1];if(b&&!b.disabled){b.click();e.preventDefault()}
})}
