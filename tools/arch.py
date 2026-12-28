#!/usr/bin/env python3
"""Draws the architecture sketch: web/arch.svg and web/arch-de.svg (info sheet and docs)."""
import os
from xml.sax.saxutils import escape

T = {
 'en': dict(pages='GitHub Pages', pages2='only hands out the files', brok='Public MQTT brokers', brok2='only introduce the phones',
            table='Table phone', screens='Screens', screens2='table + players’ page', server='Games server', server2='C, run as WebAssembly',
            radio='Radio', radio2='records song clips', guest='Guest phones', guest2='players’ page in the browser',
            direct='direct, encrypted (WebRTC)', moves='moves ↑  state, clips ↓', ext='Radio stations', ext2='+ year lookup (iTunes, MusicBrainz)'),
 'de': dict(pages='GitHub Pages', pages2='liefert nur die Dateien', brok='MQTT-Vermittler', brok2='öffentlich, stellen nur vor',
            table='Tisch-Handy', screens='Bildschirme', screens2='Tisch + Spielerseite', server='Spielserver', server2='C, läuft als WebAssembly',
            radio='Radio', radio2='nimmt Songschnipsel auf', guest='Gäste-Handys', guest2='Spielerseite im Browser',
            direct='direkt, verschlüsselt (WebRTC)', moves='Züge ↑  Stand, Songs ↓', ext='Radiosender', ext2='+ Jahr nachschlagen (iTunes, MusicBrainz)'),
}
ACC = '#b4461c'

def box(x, y, w, h, title, sub, dash=False, strong=False):
    d = ' stroke-dasharray="6 4"' if dash else ''
    cx = x + w / 2
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="#fff" stroke="{ACC if strong else "#000"}" stroke-width="2"{d}/>'
            f'<text x="{cx}" y="{y + h / 2 - 3}" font-size="14" font-weight="700">{escape(title)}</text>'
            f'<text x="{cx}" y="{y + h / 2 + 14}" font-size="11" fill="#555">{escape(sub)}</text>')

def line(path, dash=False, color='#000', width=2, both=False):
    d = ' stroke-dasharray="5 4"' if dash else ''
    start = ' marker-start="url(#a)"' if both else ''
    return f'<path d="{path}" fill="none" stroke="{color}" stroke-width="{width}"{d} marker-end="url(#a)"{start}/>'

def draw(t):
    o = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 360 560" width="360" height="560" font-family="system-ui,sans-serif" text-anchor="middle" fill="#000">',
         '<defs><marker id="a" viewBox="0 0 10 10" refX="8" refY="5" markerUnits="userSpaceOnUse" markerWidth="11" markerHeight="11" orient="auto-start-reverse"><path d="M0 0L10 5L0 10z"/></marker></defs>',
         '<rect width="360" height="560" fill="#fff"/>',
         box(8, 8, 164, 50, t['pages'], t['pages2'], dash=True),
         box(188, 8, 164, 50, t['brok'], t['brok2'], dash=True),
         # the table
         '<rect x="24" y="92" width="312" height="218" rx="12" fill="#f4f4f4" stroke="#000" stroke-width="2"/>',
         f'<text x="180" y="113" font-size="15" font-weight="800">{escape(t["table"])}</text>',
         box(44, 124, 272, 46, t['screens'], t['screens2']),
         box(44, 188, 272, 46, t['server'], t['server2'], strong=True),
         box(44, 252, 272, 46, t['radio'], t['radio2']),
         line('M180 172V186', both=True), line('M180 236V250', both=True),
         line('M90 60V90', dash=True),                 # files to the table
         line('M270 60V90', dash=True),                # introduction, table side
         line('M352 40H356V404H338', dash=True),       # introduction, guest side
         line('M8 40H4V404H22', dash=True),            # files to the guests
         line('M180 312V374', color=ACC, width=4, both=True),
         f'<text x="180" y="336" font-size="11" font-weight="700" stroke="#fff" stroke-width="5" paint-order="stroke">{escape(t["direct"])}</text>',
         f'<text x="180" y="356" font-size="11" stroke="#fff" stroke-width="5" paint-order="stroke">{escape(t["moves"])}</text>',
         box(24, 378, 312, 52, t['guest'], t['guest2']),
         box(44, 486, 272, 52, t['ext'], t['ext2'], dash=True),
         # the radio is heard by the table phone only
         line('M318 275H347V512H318', dash=True, both=True),
         '</svg>']
    return ''.join(o) + '\n'

web = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'web')
for lang, name in (('en', 'arch.svg'), ('de', 'arch-de.svg')):
    with open(os.path.join(web, name), 'w', encoding='utf-8') as f:
        f.write(draw(T[lang]))
