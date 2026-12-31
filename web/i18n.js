// English or German, chosen at the top right. The screens are written in English; in German their texts are replaced as
// they appear (the players' page is the Kindle's, so it is translated from outside). localStorage.lang holds the choice,
// which on the table's phone is also the language of the questions.
(function(){
  if(window.i18n)return;
  var games={'Four in a Row':'Vier in einer Reihe','Tilewords':'Tilewords','Tell me more':'Erzähl mehr','Most likely to':'Wer am ehesten','Would you rather':'Was wäre dir lieber','Imposter':'Imposter','Backspin':'Backspin','Chess':'Schach'};
  var de={
    'Games':'Spiele','Join the table.':'Setz dich an den Tisch.','Join':'Mitmachen','At the table':'Am Tisch','Your name':'Dein Name','Name of the next player':'Name der nächsten Person',
    'What shall we play?':'Was spielen wir?','two players, the others watch':'zu zweit, die anderen schauen zu','words on a shared board, 2 to 4 players':'Wörter auf einem Brett, 2 bis 4',
    'questions that start a conversation, 2 to 4 players':'Fragen, die ins Reden bringen, 2 bis 4','point at a friend, 2 to 4 players':'zeig auf jemanden, 2 bis 4',
    'pick a side and guess the table, 2 to 4 players':'wähle eine Seite und rate die anderen, 2 bis 4','one has a different word, 3 to 4 players':'eine Person hat ein anderes Wort, 3 bis 4',
    'hear a song and place it in time; the phones are the speakers':'Song hören und zeitlich einordnen; die Handys sind die Boxen',
    'The host starts the game. Heart the ones you would like.':'Der Tisch startet das Spiel. Gib ein Herz, worauf du Lust hast.',
    'Start one here, or from the table.':'Hier oder am Tisch starten.',
    'Playing on this phone too?':'Noch jemand an diesem Handy?','Add another player here and pass the phone between turns.':'Füge sie hier hinzu und gebt das Handy weiter.',
    'Add a player on this phone':'Person an diesem Handy hinzufügen','+ Add a player on this phone':'+ Person an diesem Handy hinzufügen',
    'Pass the phone':'Handy weitergeben','Next up:':'Als Nächstes:','After this:':'Danach:','Remove?':'Entfernen?','A draw':'Unentschieden','Game over':'Spiel vorbei','Your move':'Du bist dran','Waiting for':'Warten auf',
    'Your turn':'Du bist dran',': read it out and answer':': lies vor und antworte','Up now:':'Jetzt dran:','Next person':'Nächste Person','Skip to the next':'Zur nächsten','Listen, then ask one more thing.':'Hör zu und frag einmal nach.','Deck':'Stapel','Swap card (1 left)':'Karte tauschen (noch 1)',
    'Who is it?':'Wer ist es?','You pointed. You can change it until the table is done.':'Du hast gezeigt. Ändern geht, bis alle fertig sind.','Tap a name. Nobody sees who you pointed at.':'Tippe auf einen Namen. Niemand sieht deine Wahl.',
    'Points':'Punkte','How many pick A?':'Wie viele nehmen A?','Pick your side, then guess. The closest guess scores.':'Erst deine Seite, dann raten. Wer am nächsten liegt, punktet.','The table':'Der Tisch','Reveal now':'Jetzt aufdecken','Finish':'Fertig','Next round':'Nächste Runde','Final scores':'Endstand','Back to the games':'Zurück zu den Spielen',
    'Say one word that fits. Not too clear: the imposter has a close word and should not notice.':'Sag ein passendes Wort. Nicht zu deutlich: Der Imposter hat ein ähnliches und soll es nicht merken.',
    'Everyone has spoken: vote':'Alle waren dran: abstimmen','Who is the imposter?':'Wer ist der Imposter?','Caught!':'Erwischt!','Got away!':'Entkommen!','The table had':'Der Tisch hatte','The imposter had':'Der Imposter hatte',
    'Which letter shall the blank be?':'Welcher Buchstabe soll der Joker sein?','Your turn: drag the letters onto the board':'Du bist dran: zieh die Buchstaben aufs Brett','· no word list':'· jedes Wort zählt','Play':'Legen','Take back':'Zurücknehmen','Pass':'Passen','Let it pass':'Gelten lassen','No':'Nein','Take it back':'Zurücknehmen',
    'Finding a song':'Song wird gesucht','finding stations':'Sender werden gesucht','recording it':'wird aufgenommen','almost there':'gleich geht es los','Try again':'Nochmal versuchen','Play here':'Hier abspielen','Sound: on':'Ton: an','Hear it again':'Nochmal hören','Skip song':'Song überspringen','Where does it go?':'Wohin gehört er?','keeps it':'behält ihn','Not there: it goes back':'Falsch: er geht zurück','See who won':'Wer hat gewonnen?','Next song':'Nächster Song','Play again':'Nochmal spielen','Songs tonight':'Songs heute Abend','Your years:':'Deine Jahre:','none yet':'noch keine','Before':'Vor','or later':'oder später','Between':'Zwischen','Right place:':'Richtig:',
    'What should the radio play?':'Was soll das Radio spielen?','Cancel':'Abbrechen','Any':'Alles','Deutsch':'Deutsch','Radio:':'Radio:',
    'Play together':'Zusammen spielen','Table & code':'Tisch & Code','for everyone here':'für alle am Tisch',
    'Start now':'Jetzt starten','Show the code':'Code zeigen','Open the game':'Zum Spiel','on this phone':'an diesem Handy','on this computer':'an diesem Rechner','up to 4 phones':'bis zu 4 Handys',
    'needs more players':'es fehlen noch Leute','ready':'bereit','change':'ändern','Play on this phone too':'Auch an diesem Handy mitspielen','Play on this computer too':'Auch an diesem Rechner mitspielen',
    '1+ players':'ab 1','2 players':'2 Personen','2–4 players':'2 bis 4','3–4 players':'3 bis 4','pass it around · 2':'reihum · 2','pass it around · 2–4':'reihum · 2 bis 4','pass it around · 3–4':'reihum · 3 bis 4',
    '← → ↑ ↓ choose a game · Enter start · I invite':'← → ↑ ↓ Spiel wählen · Enter starten · I einladen',
    'Scan to join · same Wi-Fi':'Scannen zum Mitmachen · selbes WLAN','Play on this computer':'An diesem Rechner mitspielen','Let\'s go':'Los geht’s','← → ↑ ↓ choose a game · Enter start · I invite · P play on this computer':'← → ↑ ↓ Spiel wählen · Enter starten · I einladen · P an diesem Rechner mitspielen','Link copied':'Link kopiert','Nobody here yet':'Noch niemand da','Play on this phone':'An diesem Handy mitspielen','End the game':'Spiel beenden','Invite':'Einladen','Start':'Start','running':'läuft','from the next song':'ab dem nächsten Song',
    'Table':'Tisch','Loading …':'Lädt …','Setting the table …':'Der Tisch wird gedeckt …','Joining the table …':'Verbinde mit dem Tisch …','Close':'Schließen',
    'No table':'Kein Tisch','This link is not complete':'Der Link ist unvollständig','Scan the code again, or ask for the link once more.':'Scanne den Code erneut oder lass dir den Link nochmal schicken.',
    'Same Wi-Fi as the table? Mobile data does not work.':'Im selben WLAN wie der Tisch? Mobile Daten gehen nicht.','Is the table phone unlocked, with the page in front?':'Ist das Tisch-Handy entsperrt und die Seite offen?',
    'The table is gone':'Der Tisch ist weg','The table does not answer: is it still open?':'Der Tisch antwortet nicht. Ist er noch offen?','No direct connection: are you on the same Wi-Fi?':'Keine direkte Verbindung. Selbes WLAN?','Cannot reach the message brokers: is this phone online?':'Keine Verbindung zum Vermittler. Ist das Handy online?',
    'type a name':'Gib einen Namen ein','the table is full':'Der Tisch ist voll','no song found, try again':'Kein Song gefunden, nochmal versuchen','it is not your turn':'Du bist nicht dran','join first':'Erst mitmachen','talk first, the vote comes next':'Erst reden, dann abstimmen','this round is over':'Die Runde ist vorbei','pick somebody else':'Wähle jemand anderen','nobody at the table yet':'Noch niemand am Tisch','only the host moves on':'Nur der Gastgeber geht weiter','only the host picks the deck':'Nur der Gastgeber wählt den Stapel','only the host starts a game':'Nur der Gastgeber startet ein Spiel','only the host starts it':'Nur der Gastgeber startet es','only the host removes others':'Nur der Gastgeber entfernt andere','that name is taken':'Der Name ist schon vergeben',
    'no answer from the table, try again':'Keine Antwort vom Tisch, nochmal versuchen','No song this time':'Diesmal kein Song','the radio helper does not answer':'Das Radio antwortet nicht','the radio helper does not answer':'Das Radio antwortet nicht',
    'Chess needs two players':'Schach braucht zwei','Checkmate':'Schachmatt','Check.':'Schach.','· you are white':'· du spielst Weiß','· you are black':'· du spielst Schwarz',
    'your king is in check':'dein König steht im Schach','that piece cannot go there':'da darf die Figur nicht hin',
    '♟ pawn':'♟ Bauer','♛︎ queen':'♛︎ Dame','♜︎ rook':'♜︎ Turm','♝︎ bishop':'♝︎ Läufer','♞︎ knight':'♞︎ Springer',
    'Tap a piece, then one of the marked squares. White begins. The game is over at checkmate; with no move left and no check it is a draw. A pawn that reaches the far side can become a queen, rook, bishop or knight. Everybody after the first two watches.':'Erst eine Figur antippen, dann eines der markierten Felder. Weiß beginnt. Schachmatt beendet die Partie; kein Zug mehr und kein Schach ist ein Patt. Ein Bauer auf der letzten Reihe wird Dame, Turm, Läufer oder Springer. Alle nach den ersten beiden schauen zu.',
    'Four in a Row needs two players':'Vier in einer Reihe braucht zwei','Tilewords needs at least two players':'Tilewords braucht mindestens zwei','Tell me more needs at least two players':'Erzähl mehr braucht mindestens zwei','That was the last round.':'Das war die letzte Runde.','Vote: who is the imposter?':'Abstimmen: Wer ist der Imposter?','Everybody passed. Game over':'Alle haben gepasst. Spiel vorbei'
  };
  var more={
    'The table is away':'Der Tisch antwortet gerade nicht','Its phone may be locked or showing another app. Ask whoever has it to unlock it and open this page again.':'Das Tisch-Handy ist vielleicht gesperrt oder zeigt eine andere App. Bitte es entsperren und diese Seite wieder öffnen.',
    'This screen comes back by itself.':'Diese Anzeige kommt von selbst zurück.','Still nothing? The table may have been closed: scan its code again.':'Immer noch nichts? Vielleicht wurde der Tisch geschlossen: Scanne seinen Code noch einmal.',
    'How to play':'So geht es','OK':'OK',
    'Take turns dropping a disc into a column. Four of yours in a row wins: across, up and down, or diagonal. Everybody after the first two watches.':'Werft abwechselnd eine Scheibe in eine Spalte. Vier eigene in einer Reihe gewinnen: waagrecht, senkrecht oder schräg. Alle nach den ersten zwei schauen zu.',
    'Drag letters from your rack onto the board, then tap Play. Every word must touch the letters already there; the first one covers the star. Rare letters and the marked squares score more. Stuck? Pass.':'Zieh Buchstaben aus deiner Bank aufs Brett und tippe auf Legen. Jedes Wort muss an liegende Buchstaben anschließen, das erste liegt auf dem Stern. Seltene Buchstaben und die markierten Felder zählen mehr. Nichts geht? Passen.',
    'Whoever is up reads the question out and answers it. The others ask one more thing, then tap Next person. Everybody may swap one card.':'Wer dran ist, liest die Frage vor und beantwortet sie. Die anderen fragen einmal nach, dann Nächste Person. Alle dürfen eine Karte tauschen.',
    'Read the line and tap the person at the table it fits best. Nobody sees whom you picked. When everybody has picked, the points are shown.':'Lies den Satz und tippe auf die Person am Tisch, zu der er am besten passt. Niemand sieht deine Wahl. Wenn alle gewählt haben, kommen die Punkte.',
    'Pick A or B for yourself, then guess how many at the table pick A. The closest guess scores a point.':'Wähle A oder B für dich und rate dann, wie viele am Tisch A nehmen. Wer am nächsten liegt, bekommt einen Punkt.',
    'Everybody gets the same word except the imposter, whose word is close. In turn, say one word that fits without giving it away. Then vote: who is the imposter?':'Alle bekommen dasselbe Wort, nur der Imposter ein ähnliches. Reihum sagt jede Person ein passendes Wort, ohne es zu verraten. Dann abstimmen: Wer ist der Imposter?',
    'A few seconds of a song from live radio. Whoever is up places it on their timeline: before, between or after the years they have. Right place, it stays. Six years win.':'Ein paar Sekunden eines Songs aus dem Radio. Wer dran ist, ordnet ihn auf der eigenen Zeitleiste ein: vor, zwischen oder nach den Jahren, die schon da sind. Richtig, dann bleibt er. Sechs Jahre gewinnen.'
  };
  for(var k in more)de[k]=more[k];
  de['Most likely to…']='Wer am ehesten…';
  // Bingo
  de['Which Bingo?']='Welches Bingo?';
  de['find people for the squares, or tell your year, 2 to 4 players']='Leute für die Felder finden oder vom Jahr erzählen, 2 bis 4';de['Find somebody who…']='Finde jemanden, der …';de['Everybody is finding people for their squares.']='Alle suchen Leute für ihre Felder.';de['Yes, that is me']='Ja, das bin ich';de['asks: is this you?']='fragt: Bist du das?';de['On your card, and something to tell? Tick it.']='Auf deiner Karte, und du hast etwas zu erzählen? Abhaken.';de['Tap a square, then the person it fits. Nobody more than twice.']='Tippe auf ein Feld, dann auf die Person, die passt. Niemand mehr als zweimal.';de['Who is it?']='Wer ist es?';de['Me']='Ich';de['you']='du';de['Filled.']='Ausgefüllt.';de['You are watching: the table has four cards.']='Du schaust zu: Am Tisch gibt es vier Karten.';de['Draw the next question']='Nächste Frage ziehen';de['No questions left']='Keine Fragen mehr';de['New cards']='Neue Karten';de['Kind']='Art';de['People']='Leute';de['My year']='Mein Jahr';de['Another kind deals new cards.']='Eine andere Art gibt neue Karten.';de['Bingo needs at least two players']='Bingo braucht mindestens zwei';de['that one has not been drawn yet']='Das wurde noch nicht gezogen';de['that person is on your card twice already']='Die Person ist schon zweimal auf deiner Karte';de['that square is taken']='Das Feld ist schon belegt';de['nobody asked you that']='Das hat dich niemand gefragt';de['watchers have no card']='Wer zuschaut, hat keine Karte';de['the game is over']='Das Spiel ist vorbei';de['That was the last question.']='Das war die letzte Frage.';de['only the host starts it']='Nur der Gastgeber startet es';de['Four squares in a line win: across, down or diagonal. Two kinds. People: every square says something about somebody. Ask around, tap the square and the person it fits; they say yes on their own phone. Nobody fills more than two squares of your card. My year: the host draws a question. Is it on your card and do you have something to tell? Tick it. The first to tick tells.']='Vier Felder in einer Reihe gewinnen: waagrecht, senkrecht oder schräg. Zwei Arten. Leute: Jedes Feld sagt etwas über jemanden. Frag rum, tippe auf das Feld und die Person, die passt; sie sagt auf ihrem Handy Ja. Niemand füllt mehr als zwei Felder deiner Karte. Mein Jahr: Der Gastgeber zieht eine Frage. Steht sie auf deiner Karte und hast du etwas dazu zu erzählen? Abhaken. Wer zuerst abhakt, erzählt.';de['Would you rather…']='Was wäre dir lieber…';
  for(var g in games)de[g]=games[g];
  var rules=[
    [/^(.*?)(\d+) in the bag · no word list$/,'$1$2 im Beutel · jedes Wort zählt'],[/^(.*?)(\d+) in the bag$/,'$1$2 im Beutel'],
    [/^Before (\d+)$/,'Vor $1'],[/^(\d+) or later$/,'$1 oder später'],[/^Between (\d+) and (\d+)$/,'Zwischen $1 und $2'],[/^(\d+) – (\d+)$/,'$1 – $2'],
    [/^♥ (.+)$/,function(m,n){return '♥ '+(games[n]||n)}],
    [/^needs (\d+) more$/,'noch $1 nötig'],[/^How to play (.+)$/,function(m,n){return 'So geht '+(games[n]||n)}],
    [/^Waiting for (.+) to go on\.$/,function(m,n){return 'Warten, bis '+(n=='the host'?'der Gastgeber':n)+' weitermacht.'}],[/^Waiting for (.+) to try again\.$/,function(m,n){return 'Warten, bis '+(n=='the host'?'der Gastgeber':n)+' es nochmal versucht.'}],[/^(\d+) more players? needed$/,'noch $1 nötig'],[/^(\d+) at the table$/,'$1 am Tisch'],[/^(\d+) at the table\. The host starts the game\.$/,'$1 am Tisch. Der Tisch startet das Spiel.'],
    [/^Here: (.*)$/,'Da: $1'],[/^Start (.+)$/,function(m,n){return (games[n]||n)+' starten'}],[/^Round (\d+)$/,'Runde $1'],[/^Round (\d+) of (\d+) · (\d+) of (\d+) answered$/,'Runde $1 von $2 · $3 von $4 haben geantwortet'],
    [/^(.*) · Card (\d+)$/i,'$1 · Karte $2'],[/^(.*) \(you\)$/,'$1 (du)'],[/^(.*) \(watching\)$/,'$1 (schaut zu)'],[/^(\d+) in the bag$/,'$1 im Beutel'],[/^Speaking order: (.*)$/,'Reihenfolge: $1'],[/^Category: (.*)$/i,'Kategorie: $1'],
    [/^Checkmate, (.*) wins$/,'Schachmatt, $1 gewinnt'],[/^Drawn · question (\d+)$/,'Gezogen · Frage $1'],[/^(.*) tells first\.$/,'$1 erzählt zuerst.'],[/^(.*) has bingo!$/,'$1 hat Bingo!'],[/^(.*) says: not me\.$/,'$1 sagt: Ich nicht.'],[/^Waiting for (.*) to say yes\.$/,'Warten, bis $1 Ja sagt.'],[/^(.*) \(twice\)$/,'$1 (zweimal)'],[/^(.*) wins$/,'$1 gewinnt'],[/^(.*) passed$/,'$1 hat gepasst'],[/^(.*) played (.+) for (\d+)$/,'$1 legt $2 für $3'],[/^(.*) left, the game ended\.$/,'$1 ist gegangen, das Spiel ist zu Ende.']
  ];
  var lang=function(){return localStorage.lang||((navigator.language||'').indexOf('de')==0?'de':'en')};
  function word(s){
    if(lang()!='de')return s;
    var t=s.trim();if(!t)return s;
    var out=Object.prototype.hasOwnProperty.call(de,t)?de[t]:null;
    for(var i=0;out===null&&i<rules.length;i++)if(rules[i][0].test(t))out=t.replace(rules[i][0],rules[i][1]);
    return out===null?s:s.replace(t,function(){return out});
  }
  function node(n){
    if(n.nodeType==3){
      var p=n.parentNode;if(!p||/^(SCRIPT|STYLE|TEXTAREA)$/.test(p.nodeName)||p.closest('[data-own]'))return;
      if(n.nodeValue!==n._shown)n._en=n.nodeValue;   // the page wrote something new here
      var w=word(n._en);n._shown=w;if(n.nodeValue!==w)n.nodeValue=w;
    }else if(n.nodeType==1){
      if(n.placeholder!==undefined&&n.placeholder){if(n._ph===undefined)n._ph=n.placeholder;var v=word(n._ph);if(n.placeholder!==v)n.placeholder=v}
      for(var c=n.firstChild;c;c=c.nextSibling)node(c);
    }
  }
  window.i18n=function(){document.documentElement.lang=lang();node(document.body)};
  new MutationObserver(function(all){all.forEach(function(m){if(m.type=='characterData')node(m.target);else m.addedNodes.forEach(node)})}).observe(document.body,{childList:true,subtree:true,characterData:true});
  window.i18n();
})();
