#!/bin/sh
# Takes the games server from the Kindle repository. The files in core/ are copies: change them there, not here.
set -e
cd "$(dirname "$0")/.."
K=${KINDLE_REPO:-../kindle-palmos-repo}
for f in games.c chess.h party.h talk.h; do cp "$K/pumpkinos-kindle/games/$f" core/; done
cp "$K/apps/Mastodon/qrcodegen.c" "$K/apps/Mastodon/qrcodegen.h" core/
python3 -I tools/mkpage.py "$K/pumpkinos-kindle/games/page.html"
echo "$(git -C "$K" rev-parse --short HEAD)" > core/SOURCE
# Backspin's stations: the list inside listen.sh
sed -n "/<<'ADFREE'/,/^ADFREE/p" "$K/pumpkinos-kindle/listen.sh" | sed '1d;$d' > core/stations.txt
python3 tools/mkkoradio.py "$K"   # Backspin's radio helper for the KOReader plugin
