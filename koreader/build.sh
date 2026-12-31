#!/bin/sh
# The KOReader plugin: the games server for each processor a reader may have (from core/, with zig, which must be on
# PATH), the questions from core/, and the zip to install (dist/noboredgames.koplugin.zip: unpack it into KOReader's
# plugins folder).
#   koreader/build.sh
set -eu
cd "$(dirname "$0")/.."
P=koreader/noboredgames.koplugin
command -v zig > /dev/null || { echo "zig is not on PATH (brew install zig)"; exit 1; }
python3 tools/mkkoquestions.py
mkdir -p $P/bin
for t in arm:arm-linux-musleabihf:-mcpu=cortex_a8 arm64:aarch64-linux-musl: x86_64:x86_64-linux-musl:; do
  name=${t%%:*}; rest=${t#*:}; target=${rest%%:*}; cpu=${rest#*:}
  zig cc -target "$target" $cpu -Os -static -s -Icore -o "$P/bin/pumpkin-games-$name" core/games.c core/qrcodegen.c
  echo "bin/pumpkin-games-$name: $(wc -c < "$P/bin/pumpkin-games-$name") bytes"
done
mkdir -p koreader/dist
rm -f koreader/dist/noboredgames.koplugin.zip
(cd koreader && zip -qr -X dist/noboredgames.koplugin.zip noboredgames.koplugin -x '*/.DS_Store')
echo "koreader/dist/noboredgames.koplugin.zip: $(wc -c < koreader/dist/noboredgames.koplugin.zip) bytes"
