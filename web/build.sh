#!/bin/sh
# -> web/dist/: static files. The server is compiled to WebAssembly with zig (on PATH, from pip "ziglang", or ZIG_VM=<lima instance>).
set -e
cd "$(dirname "$0")/.."
rm -rf web/dist && mkdir -p web/dist
BUILD='zig cc -target wasm32-wasi -Os -s -mexec-model=reactor -D_WASI_EMULATED_SIGNAL -Iweb/stub -w web/server.c core/qrcodegen.c -lwasi-emulated-signal -o games.wasm'
if command -v zig > /dev/null; then sh -c "$BUILD" && mv games.wasm web/dist/
elif python3 -c 'import ziglang' 2> /dev/null; then python3 -m ziglang ${BUILD#zig } && mv games.wasm web/dist/
else
  [ -n "$ZIG_VM" ] || { echo "no zig: install it or set ZIG_VM"; exit 1; }
  COPYFILE_DISABLE=1 tar cf - core web/server.c web/stub | limactl shell "$ZIG_VM" -- bash -c \
    "d=\$(mktemp -d); cd \$d && tar xf - 2>/dev/null; zig() { ~/zigenv/bin/python -m ziglang \"\$@\"; }; $BUILD >&2 && cat games.wasm" > web/dist/games.wasm
fi
[ -s web/dist/games.wasm ]
cp web/index.html web/app.js web/table.js web/wasi.js web/radio.js web/talk.js web/peer.js web/mqtt.js web/config.js web/quick.js web/tidy.js web/perks.js web/i18n.js web/pixels.js web/icon.svg web/icon.png web/icon-192.png web/icon-mask.png web/manifest.webmanifest web/share.png web/look.css web/privacy.html web/arch.svg web/arch-de.svg web/dist/
mkdir -p web/dist/anim && cp web/anim/*.svg web/dist/anim/
cp host/host.html host/kinds.js host/hostbar.js core/stations.txt web/dist/
# the bigger station list takes a few minutes: at deployment (STATIONS=1), not on every local build
[ -z "$STATIONS" ] || python3 -I tools/stations.py core/stations.txt > web/dist/stations.more.txt || : > web/dist/stations.more.txt
echo "built web/dist: static files, serve them over https"
