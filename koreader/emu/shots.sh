#!/bin/sh
# Pictures of every screen of the KOReader plugin, from desktop KOReader in Docker (Colima or Docker Desktop must
# run): koreader/emu/shots.sh [OUTDIR] [en|de] [WIDTHxHEIGHT]. Build the plugin first (koreader/build.sh).
# The image koreader-emu (Dockerfile here) is built on first use. The files go in and out as tar streams, so the
# Docker VM needs no shared folder.
set -eu
cd "$(dirname "$0")"
OUT=${1:-$PWD/shots}; LANG_=${2:-en}; SIZE=${3:-1072x1448}
mkdir -p "$OUT"; rm -f "$OUT"/*.png "$OUT"/errors.txt "$OUT"/koreader.log
docker image inspect koreader-emu > /dev/null 2>&1 || docker build -q -t koreader-emu .
case "$(docker info --format '{{.Architecture}}')" in x86_64) A=x86_64;; *) A=arm64;; esac
[ -f ../noboredgames.koplugin/bin/pumpkin-games-$A ] || { echo "run koreader/build.sh first"; exit 1; }
tar -C .. -cf - noboredgames.koplugin -C emu 2-nbg-shots.lua | docker run --rm -i -e SDL_VIDEODRIVER=dummy \
  -e EMULATE_READER_W=${SIZE%x*} -e EMULATE_READER_H=${SIZE#*x} -e EMULATE_READER_DPI=300 -e NBG_SHOTS=/shots -e NBG_LANG=$LANG_ \
  koreader-emu sh -c 'mkdir -p /in /shots /opt/lib/koreader/patches && tar -xf - -C /in \
    && mv /in/noboredgames.koplugin /opt/lib/koreader/plugins/ && mv /in/2-nbg-shots.lua /opt/lib/koreader/patches/ \
    && cd /opt/lib/koreader && timeout 240 ./reader.lua > /shots/koreader.log 2>&1; tar -cf - -C /shots .' | tar -xf - -C "$OUT"
echo "$(ls "$OUT" | grep -c png) pictures in $OUT"
[ ! -s "$OUT/errors.txt" ] || { echo "errors:"; cat "$OUT/errors.txt"; }
