#!/usr/bin/env python3
"""NoBoredGames' pixel art, the one source: faces, the logo's letters and one icon per game.
'#' is ink, 'o' the accent, '.' nothing. Run it to write web/pixels.js."""
def face(eyes, mouth):
    return ['.############.', '#............#', '#............#'] + eyes + ['#............#'] + mouth + ['#............#', '.############.']
FACES = {
    'bored': face(['#.####..####.#', '#..##....##..#', '#............#'], ['#...######...#', '#............#']),
    'awake': face(['#..##....##..#', '#..##....##..#', '#..##....##..#'], ['#..oooooooo..#', '#...oooooo...#']),
    'sly':   face(['#.###...###..#', '#...##....##.#', '#............#'], ['#.......##...#', '#..#####.....#']),
    'blink': face(['#............#', '#.####..####.#', '#............#'], ['#..oooooooo..#', '#...oooooo...#']),
    'sleep': face(['#............#', '#.####..####.#', '#............#'], ['#.....##.....#', '#.....##.....#']),
}
GLYPHS = {   # 5 x 7, only what the name needs
    'n': ['.....', '.....', '####.', '#...#', '#...#', '#...#', '#...#'],
    'o': ['.....', '.....', '.###.', '#...#', '#...#', '#...#', '.###.'],
    '_': ['.....', '.....', '.....', '.....', '.....', '.....', '#####'],
    'b': ['#....', '#....', '####.', '#...#', '#...#', '#...#', '####.'],
    'r': ['.....', '.....', '#.##.', '##..#', '#....', '#....', '#....'],
    'e': ['.....', '.....', '.###.', '#...#', '#####', '#....', '.###.'],
    'd': ['....#', '....#', '.####', '#...#', '#...#', '#...#', '.####'],
    'g': ['.....', '.....', '.####', '#...#', '.####', '....#', '.###.'],
    'a': ['.....', '.....', '.###.', '....#', '.####', '#...#', '.####'],
    'm': ['.....', '.....', '##.#.', '#.#.#', '#.#.#', '#.#.#', '#.#.#'],
    's': ['.....', '.....', '.####', '#....', '.###.', '....#', '####.'],
    '|': ['.....', 'ooooo', 'ooooo', 'ooooo', 'ooooo', 'ooooo', 'ooooo'],
}
ICONS = {   # 11 x 11
    'fourrow':   ['.........oo', '.........oo', '...........', '......##...', '......##...', '...........', '...##......', '...##......', '...........', '##.........', '##.........'],
    'tilewords': ['......ooooo', '......o...o', '......oo.oo', '......oo.oo', '......ooooo', '#####......', '##.##......', '#.#.#......', '#...#......', '#.#.#......', '#####......'],
    'talk':      ['###########', '#.........#', '#.........#', '#.##.##.oo#', '#.##.##.oo#', '#.........#', '###########', '..###......', '..##.......', '..#........', '...........'],
    'likely':    ['.......ooo.', '......o...o', '......o.o.o', '......o...o', '.....#.ooo.', '..####.....', '....##.....', '...#.#.....', '..#........', '.#.........', '#..........'],
    'rather':    ['#####.#####', '#####.#...#', '#####.#...#', '#####.#...#', '#####.#.o.#', '#####.#...#', '#####.#...#', '#####.#...#', '#####.#...#', '#####.#...#', '#####.#####'],
    'spy':       ['.###...###.', '#####.#####', '#####.#####', '#####.#####', '.###...###.', '...........', '.###...ooo.', '#####.o...o', '#####.o...o', '#####.o...o', '.###...ooo.'],
    'chess':     ['...........', '...##......', '...#####...', '..##.####..', '.#########.', '.###.#####.', '....######.', '...######..', '..oooooooo.', '..oooooooo.', '...........'],
    'bingo':     ['ooo.###.###', 'ooo.###.#.#', 'ooo.###.###', '...........', '###.ooo.###', '#.#.ooo.###', '###.ooo.###', '...........', '###.###.ooo', '###.#.#.ooo', '###.###.ooo'],
    'backspin':  ['#..........', '#...####...', '#.##....##.', '####.....#.', '.#........#', '#....oo...#', '#....oo...#', '#.........#', '.#.......#.', '.##....##..', '...####....'],
}
def anim(frames, seconds, box, ground='#fff', ink='#111111', acc='#b4461c'):
    """An SVG that shows the frames one after the other, forever. frames: [(rects, share of the time)].
    Who asked for less motion sees the last frame, still."""
    total = sum(s for _, s in frames)
    css, body, at = '', '', 0.0
    for k, (rects, share) in enumerate(frames):
        a, b = 100 * at / total, 100 * (at + share) / total
        at += share
        css += '.f%d{opacity:0;animation:k%d %ss steps(1) infinite}@keyframes k%d{0%%{opacity:%d}%.2f%%{opacity:1}%.2f%%{opacity:0}}' % (k, k, seconds, k, 1 if a == 0 else 0, a, b) if b < 100 else \
               '.f%d{opacity:0;animation:k%d %ss steps(1) infinite}@keyframes k%d{0%%{opacity:0}%.2f%%,100%%{opacity:1}}' % (k, k, seconds, k, a)
        body += '<g class="f%d">%s</g>' % (k, rects)
    css += '@media (prefers-reduced-motion:reduce){g{animation:none!important}.f%d{opacity:1!important}}' % (len(frames) - 1)
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s" shape-rendering="crispEdges"><style>%s</style><rect x="-50" y="-50" width="200" height="200" fill="%s"/>%s</svg>\n' % (box, css, ground, body)

def animations():
    face_box = '-2 -3 18 18'
    f = lambda n: svg(FACES[n], 1)
    z = lambda k: svg(['oooo', '..o.', '.o..', 'oooo'], 1, x=10 + k, y=-4 - k)   # a little z going up
    out = {
        'blink': anim([(f('awake'), 30), (f('blink'), 2), (f('awake'), 18), (f('blink'), 2)], 5, face_box),
        'wake': anim([(f('sleep') + z(0), 8), (f('sleep') + z(1), 8), (f('bored'), 12), (f('blink'), 3), (f('awake'), 25)], 6, '-2 -5 18 20'),
    }
    word1, w1 = word('no_bored', 1)
    word2, w2 = word('games', 1, x=0, y=9)
    cursor = svg(GLYPHS['|'], 1, x=30, y=9)
    out['logo'] = anim([(word1 + word2 + cursor, 1), (word1 + word2, 1)], 1.2, '-2 -2 %d 20' % (w1 + 4))
    cell = lambda x, y, c: svg([c * 2, c * 2], 1, x=x, y=y)
    discs = [(0, 9, '#'), (3, 6, 'o'), (6, 3, '#'), (9, 0, 'o')]
    fr = [(''.join(cell(*d) for d in discs[:n]), 2) for n in range(1, 4)] + [(''.join(cell(x, y, 'o') for x, y, _ in discs), 4)]
    out['fourrow'] = anim(fr, 2.5, '-2 -2 15 15')
    rec = ICONS['backspin']
    dots = [(5, 2), (8, 5), (5, 8), (2, 5)]
    out['backspin'] = anim([(svg(rec, 1) + svg(['o'], 1, x=x, y=y), 1) for x, y in dots], .8, '-2 -2 15 15')
    seat = [(0, 0), (6, 0), (6, 6), (0, 6)]
    blob = ['.###.', '#####', '#####', '#####', '.###.']
    ring = ['.ooo.', 'o...o', 'o...o', 'o...o', '.ooo.']
    out['spy'] = anim([(''.join(svg(ring if i == n else blob, 1, x=x, y=y) for i, (x, y) in enumerate(seat)), 1) for n in (0, 1, 2, 3)], 2.4, '-2 -2 15 15')
    return out

def check():
    for name, rows in list(FACES.items()) + list(GLYPHS.items()) + list(ICONS.items()):
        assert len({len(r) for r in rows}) == 1, name
def svg(rows, unit, ink='#111111', acc='#b4461c', x=0, y=0):
    out = ''
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != '.':
                out += '<rect x="%d" y="%d" width="%d" height="%d" fill="%s"/>' % (x + i * unit, y + j * unit, unit, unit, ink if c == '#' else acc)
    return out
def word(text, unit, ink='#111111', acc='#b4461c', x=0, y=0):
    """Letters side by side, one cell apart; returns the rects and the width."""
    out, at = '', x
    for ch in text:
        out += svg(GLYPHS[ch], unit, ink, acc, at, y)
        at += 6 * unit
    return out, at - x - unit
def mark(px, rows, ink='#111111', acc='#b4461c', label=None):
    w, h = len(rows[0]), len(rows)
    return ('<svg width="%d" height="%d" viewBox="0 0 %d %d" shape-rendering="crispEdges" %s>%s</svg>'
            % (px, px * h // w, w, h, 'role="img" aria-label="%s"' % label if label else 'aria-hidden="true"', svg(rows, 1, ink, acc)))
def logo(unit, ink='#111111', acc='#b4461c', two_lines=True):
    lines = ['no_bored', 'games|'] if two_lines else ['no_bored_games|']
    body, width = '', 0
    for k, text in enumerate(lines):
        r, w = word(text, 1, ink, acc, 0, k * 9)
        body += r
        width = max(width, w)
    height = len(lines) * 9 - 2
    return ('<svg class="nbg-logo" width="%d" height="%d" viewBox="0 0 %d %d" shape-rendering="crispEdges" role="img" aria-label="NoBoredGames">%s</svg>'
            % (width * unit, height * unit, width, height, body))
if __name__ == '__main__':
    import json, os
    check()
    here = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(here, '..', 'web', 'pixels.js'), 'w') as f:
        f.write('// Generated by tools/pixels.py. Do not edit.\n'
                'var PIXELS=' + json.dumps({'faces': FACES, 'icons': ICONS, 'glyphs': GLYPHS}, separators=(',', ':')) + ';\n'
                'function pixSvg(rows,px,label){var w=rows[0].length,h=rows.length,s="";for(var y=0;y<h;y++)for(var x=0;x<w;x++){var c=rows[y].charAt(x);'
                'if(c!=".")s+=\'<rect x="\'+x+\'" y="\'+y+\'" width="1.02" height="1.02" fill="\'+(c=="#"?"currentColor":"#b4461c")+\'"/>\'}'
                'return \'<svg width="\'+px+\'" height="\'+Math.round(px*h/w)+\'" viewBox="0 0 \'+w+" "+h+\'" shape-rendering="crispEdges" \'+(label?\'role="img" aria-label="\'+label+\'"\':\'aria-hidden="true"\')+">"+s+"</svg>"}\n')
    os.makedirs(os.path.join(here, '..', 'web', 'anim'), exist_ok=True)
    for name, text in animations().items():
        with open(os.path.join(here, '..', 'web', 'anim', name + '.svg'), 'w') as f:
            f.write(text)
    with open(os.path.join(here, '..', 'web', 'icon.svg'), 'w') as f:
        f.write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="-2 -3 18 18" shape-rendering="crispEdges">'
                '<rect x="-2" y="-3" width="18" height="18" fill="#fff"/>' + svg(FACES['awake'], 1) + '</svg>\n')
    with open(os.path.join(here, '..', 'web', 'pixels.js'), 'a') as f:
        f.write('function pixLogo(unit){var out="",wide=0;["no_bored","games|"].forEach(function(t,k){for(var n=0;n<t.length;n++){var g=PIXELS.glyphs[t.charAt(n)];'
                'for(var y=0;y<g.length;y++)for(var x=0;x<g[y].length;x++)if(g[y].charAt(x)!=".")out+=\'<rect x="\'+(n*6+x)+\'" y="\'+(k*9+y)+\'" width="1.02" height="1.02" fill="\'+(g[y].charAt(x)=="#"?"currentColor":"#b4461c")+\'"/>\'}wide=Math.max(wide,t.length*6-1)});'
                'return \'<svg width="\'+wide*unit+\'" height="\'+16*unit+\'" viewBox="0 0 \'+wide+\' 16" shape-rendering="crispEdges" role="img" aria-label="NoBoredGames">\'+out+"</svg>"}\n')
    print('web/pixels.js written')
    def lua_rows(rows): return '{ ' + ', '.join('"%s"' % r for r in rows) + ' }'
    out = ['-- NoBoredGames\' pixel art for the KOReader plugin. Generated by tools/pixels.py. Do not edit.',
           '-- "#" is ink, "o" the accent, "." nothing.', 'return {', '  faces = {']
    out += ['    %s = %s,' % (n, lua_rows(r)) for n, r in FACES.items()]
    out += ['  },', '  icons = {']
    out += ['    %s = %s,' % (n, lua_rows(r)) for n, r in ICONS.items()]
    out += ['  },']
    for name, text in (('word1', 'no_bored'), ('word2', 'games|')):
        out.append('  %s = %s,' % (name, lua_rows(['.'.join(GLYPHS[ch][y] for ch in text) for y in range(7)])))
    out.append('}')
    with open(os.path.join(here, '..', 'koreader', 'noboredgames.koplugin', 'nbg_pixels.lua'), 'w') as f:
        f.write('\n'.join(out) + '\n')
    print('koreader/noboredgames.koplugin/nbg_pixels.lua written')
    kindle = os.environ.get('KINDLE_REPO', os.path.join(here, '..', '..', 'kindle-palmos-repo'))
    if os.path.isdir(os.path.join(kindle, 'apps', 'Games')):
        def c_rows(rows): return '{ ' + ', '.join('"%s"' % r for r in rows) + ' }'
        out = ["// NoBoredGames' pixel art for the Palm app. Generated by tools/pixels.py of the games repository. Do not edit."]
        out += ['static const char *const FACE_%s[%d] = %s;' % (n.upper(), len(r), c_rows(r)) for n, r in FACES.items()]
        order = ['fourrow', 'tilewords', 'talk', 'likely', 'rather', 'spy', 'backspin', 'chess', 'bingo']   # the order of games.c's lists
        out.append('static const char *const GICON[%d][11] = {\n  ' % len(order) + ',\n  '.join(c_rows(ICONS[n]) for n in order) + '\n};')
        for name, text in (('WORD1', 'no_bored'), ('WORD2', 'games|')):
            out.append('static const char *const %s[7] = %s;' % (name, c_rows(['.'.join(GLYPHS[ch][y] for ch in text) for y in range(7)])))
        with open(os.path.join(kindle, 'apps', 'Games', 'pixelart.h'), 'w') as f:
            f.write('\n'.join(out) + '\n')
        print('apps/Games/pixelart.h written')
