"""host/host.html as a C string, so that the iOS app carries it without a resource step."""
import os
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
part = lambda n: open(os.path.join(root, 'host', n), 'rb').read()
data = part('host.html').replace(b'/*KINDS*/', part('kinds.js'))
with open(os.path.join(root, 'core', 'hosthtml.h'), 'w') as f:
    f.write('/* generated from host/host.html by tools/mkhost.py */\nstatic const char HOSTHTML[] = {\n')
    for i in range(0, len(data), 20):
        f.write(''.join('%d,' % (b if b < 128 else b - 256) for b in data[i:i + 20]) + '\n')
    f.write('0};\n')
