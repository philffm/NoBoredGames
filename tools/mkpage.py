#!/usr/bin/env python3
"""The Kindle's page.html -> core/page.h, with the sentences that name the Kindle put in other words."""
import sys
WORDS = [('The Kindle starts the game (and asks which language). Heart the ones you would like.',
          'The host starts the game. Heart the ones you would like.'),
         ('Join the table on the Kindle.', 'Join the table.'),
         ('The Kindle does not answer', 'The table does not answer'),
         ("TITLES[S.game])||'Games')", "TITLES[S.game])||'Fun Tabletop')")]   # one name on every screen
html = open(sys.argv[1], encoding='utf-8').read()
for old, new in WORDS:
    assert html.count(old) == 1, 'page.html changed, not found: ' + old
    html = html.replace(old, new)
with open('core/page.h', 'w', encoding='utf-8') as f:
    f.write('// Generated from page.html by tools/mkpage.py. Do not edit.\nstatic const char PAGE[] =\n')
    for line in html.split('\n'):
        f.write('  "%s\\n"\n' % line.replace('\\', '\\\\').replace('"', '\\"'))
    f.write(';\n')
