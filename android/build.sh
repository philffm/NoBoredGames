#!/bin/sh
# Builds build/games.apk with the SDK's own tools, without Gradle. The server is cross-compiled with zig
# (ZIG="zig", or a command that reads the sources as a tar stream: ZIG_VM=<lima instance>).
set -e
cd "$(dirname "$0")"
SDK=${ANDROID_HOME:-$HOME/Library/Android/sdk}
BT=$SDK/build-tools/$(ls "$SDK/build-tools" | sort -V | tail -1)
JAR=$SDK/platforms/android-35/android.jar
rm -rf build && mkdir -p build/classes build/dex build/lib/arm64-v8a build/assets
cp ../core/stations.txt build/assets/
FLAGS="-target aarch64-linux-musl -Os -static -s -DHOST_EXECUTABLE"
BUILD='zig cc $FLAGS -Dmain=games_main -include android.h -c games.c -o games.o && zig cc $FLAGS -c host.c -o host.o && zig cc $FLAGS -c qrcodegen.c -o qrcodegen.o && zig cc $FLAGS games.o host.o qrcodegen.o -o libgames.so'
if command -v zig > /dev/null; then
  (cd ../core && T=$(mktemp -d) && cp *.c *.h "$T" && cd "$T" && FLAGS="$FLAGS" sh -c "$BUILD" && cat libgames.so) > build/lib/arm64-v8a/libgames.so
else
  [ -n "$ZIG_VM" ] || { echo "no zig: install it or set ZIG_VM"; exit 1; }
  COPYFILE_DISABLE=1 tar -C ../core -cf - . | limactl shell "$ZIG_VM" -- bash -c \
    "d=\$(mktemp -d); cd \$d && tar xf - 2>/dev/null; zig() { ~/zigenv/bin/python -m ziglang \"\$@\"; }; FLAGS='$FLAGS'; $BUILD >&2 && cat libgames.so" \
    > build/lib/arm64-v8a/libgames.so
fi
[ -s build/lib/arm64-v8a/libgames.so ]
"$BT/aapt2" link $AAPT_EXTRA -o build/base.apk --manifest AndroidManifest.xml -I "$JAR" -A ../host -A build/assets
javac -nowarn --release 11 -classpath "$JAR" -d build/classes $(find src -name '*.java')
"$BT/d8" --min-api 26 --lib "$JAR" --output build/dex $(find build/classes -name '*.class')
(cd build/dex && zip -q ../base.apk classes.dex)
(cd build && zip -q base.apk lib/arm64-v8a/libgames.so)
"$BT/zipalign" -f 4 build/base.apk build/aligned.apk
[ -f ~/.android/debug.keystore ] || { echo "no debug keystore"; exit 1; }
"$BT/apksigner" sign --ks ~/.android/debug.keystore --ks-pass pass:android --out build/games.apk build/aligned.apk
echo "built $(pwd)/build/games.apk"
