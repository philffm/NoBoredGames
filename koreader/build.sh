#!/bin/sh
# The KOReader plugin: the games server for each processor a reader may have (from core/, with zig on PATH or pip's
# ziglang), the questions from core/, and the zip to install (dist/noboredgames.koplugin.zip: unpack it into KOReader's
# plugins folder).
#   koreader/build.sh
set -eu
cd "$(dirname "$0")/.."
P=koreader/noboredgames.koplugin
if command -v zig > /dev/null; then ZIG=zig
elif python3 -c 'import ziglang' 2> /dev/null; then ZIG="python3 -m ziglang"   # pip install ziglang (as the Pages workflow does)
else echo "no zig: brew install zig, or pip install ziglang"; exit 1; fi
python3 tools/mkkoquestions.py
mkdir -p $P/bin
for t in arm:arm-linux-musleabihf:-mcpu=cortex_a8 arm64:aarch64-linux-musl: x86_64:x86_64-linux-musl:; do
  name=${t%%:*}; rest=${t#*:}; target=${rest%%:*}; cpu=${rest#*:}
  $ZIG cc -target "$target" $cpu -Os -static -s -Icore -o "$P/bin/pumpkin-games-$name" core/games.c core/qrcodegen.c
  echo "bin/pumpkin-games-$name: $(wc -c < "$P/bin/pumpkin-games-$name") bytes"
done
mkdir -p koreader/dist
rm -f koreader/dist/noboredgames.koplugin.zip
(cd koreader && zip -qr -X dist/noboredgames.koplugin.zip noboredgames.koplugin -x '*/.DS_Store')
echo "koreader/dist/noboredgames.koplugin.zip: $(wc -c < koreader/dist/noboredgames.koplugin.zip) bytes"
