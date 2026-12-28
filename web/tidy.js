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
