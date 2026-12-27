#!/usr/bin/env python3
"""More stations for the web version, from the community directory radio-browser.info: only those that name the current
song and let a web page read the stream. Run at each deployment; prints "kinds|address|name" lines."""
import concurrent.futures as cf, json, re, socket, sys, time, urllib.parse, urllib.request

socket.setdefaulttimeout(8)
UA, ORIGIN = 'pocket-pumpkin-Listen/1.0', 'https://philffm.github.io'
KINDS = [('pop', 'pop'), ('rock', 'rock'), ('70s', '70s'), ('80s', '80s'), ('90s', '90s'), ('2000s', '00s'), ('2010s', '10s'),
         ('hiphop', 'hiphop'), ('schlager', 'de schlager'), ('german', 'de'), ('french', 'fr'), ('spanish', 'es'),
         ('english', 'en'), ('oldies', ''), ('indie', '')]
BAD = re.compile(r'remix|\bdj\b|party|\bmix\b|top ?100|sex|erotic|porn|xxx|comedy|news|talk', re.I)
PER_KIND = 30


def get(url, headers={}, method='GET'):
    return urllib.request.urlopen(urllib.request.Request(url, method=method, headers={'User-Agent': UA, **headers}), timeout=8)


def directory(tag):
    query = dict(hidebroken='true', is_https='true', codec='MP3', order='clickcount', reverse='true', limit=80)
    query['language' if tag in ('english', 'french', 'spanish', 'german') else 'tag'] = tag
    for host in ('de1', 'de2', 'fi1'):
        try:
            return json.load(get(f'https://{host}.api.radio-browser.info/json/stations/search?{urllib.parse.urlencode(query)}'))
        except Exception:
            pass
    return []


def usable(url):
    """The stream names "Artist - Title" and a page on another site may read both it and the audio."""
    try:
        start = time.time()
        r = get(url, {'Icy-MetaData': '1', 'Origin': ORIGIN})
        step = int(r.headers.get('icy-metaint') or 0)
        if not r.geturl().startswith('https') or r.headers.get('access-control-allow-origin') not in ('*', ORIGIN) or not 0 < step <= 65536:
            return False
        for _ in range(3):
            left = step
            while left:
                part = r.read(min(left, 8192))
                if not part:
                    return False
                left -= len(part)
            n = r.read(1)[0] * 16
            title = re.search(rb"StreamTitle='(.*?)';", r.read(n) if n else b'')
            if title and title.group(1):
                break
            if time.time() - start > 8:
                return False
        else:
            return False
        r.close()
        if b' - ' not in title.group(1):
            return False
        pre = get(url, {'Origin': ORIGIN, 'Access-Control-Request-Method': 'GET', 'Access-Control-Request-Headers': 'icy-metadata'}, 'OPTIONS')
        allowed = (pre.headers.get('access-control-allow-headers') or '').lower()
        return 'icy-metadata' in allowed or allowed == '*'
    except Exception:
        return False


def main():
    have = {line.split('|')[1] for line in open(sys.argv[1], encoding='utf-8') if line.count('|') >= 2} if len(sys.argv) > 1 else set()
    total = 0
    with cf.ThreadPoolExecutor(20) as pool:
        for tag, kinds in KINDS:
            found = []
            for s in directory(tag):
                url, name = s.get('url_resolved', ''), re.sub(r'[\x00-\x1f|]+|  +', ' ', s.get('name', '')).strip()[:40]
                if url.startswith('https') and '|' not in url and not s.get('hls') and name and not BAD.search(name) and url not in have:
                    found.append((url, name))
                    have.add(url)
            good = [f for f, ok in zip(found, pool.map(usable, [u for u, _ in found])) if ok][:PER_KIND]
            for url, name in good:
                print(f'{kinds}|{url}|{name}', flush=True)
            total += len(good)
            print(f'{tag}: {len(good)} of {len(found)}', file=sys.stderr)
    print(f'{total} more stations', file=sys.stderr)


if __name__ == '__main__':
    main()
