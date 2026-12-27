# Fun Tabletop

Multiplayer party games for one table: one phone is the table, everybody else joins by scanning its code. No accounts,
and nothing to install for the guests.

**Play in the browser: https://philffm.github.io/fun-tabletop/**

This is the games table of [Pocket Pumpkin](https://github.com/philffm/pocket-pumpkin) without the Kindle: in the
browser, and as an Android and iOS app.

Games: Four in a Row, Tilewords, Tell me more, Most likely to, Would you rather, Imposter, Backspin.

## Build

    tools/sync.sh                      # take the games server from a Pocket Pumpkin checkout next to this one
    ZIG_VM=kbuild android/build.sh     # -> android/build/games.apk (or with zig installed: android/build.sh)
    open ios/Games.xcodeproj           # pick your team under Signing, then Run
    web/build.sh                       # -> web/dist/: static files for any https server (needs zig or pip ziglang)

`core/` is a copy of the Kindle server: change the games there, then run `tools/sync.sh`.

## The web version

The server (WebAssembly), the games and Backspin's radio run in the host's browser; guests are connected to it directly
(WebRTC). The site is only static files, published with GitHub Pages by `.github/workflows/pages.yml`.

To introduce a guest to the host, two public MQTT brokers (EMQX and HiveMQ, see `web/config.js`) pass one message each
way. The messages are encrypted with a key that exists only in the invitation link, after the `#`. The brokers see the
ciphertext, the connecting IP addresses and the time.

- Tested with two browser tabs on one computer; not yet on phones, and not in Safari.
- The table lives in the host's tab: it has to stay open and in front.
- No STUN or TURN server is set up: everybody has to be on the same Wi-Fi, without client isolation.
- Backspin only hears stations a web page may read (CORS over https): about two thirds of the list let the audio be read,
  fewer also name the song. No Spanish station of the list does; the radio directory fills in where it can.
- The web version plays the clips but offers no saving. The music belongs to its owners.

## The apps: what works, what does not

| | Android | iOS |
|---|---|---|
| Server, host screen, joining | tested in the emulator | tested in the simulator |
| Starting a game | button not yet tapped in a test | tested through the server, button not yet tapped |
| On a real phone | not tested | not tested |
| Backspin: find a song, record it, send it | works on a phone | works in the simulator |
| Playing a whole game | not tested | not tested |

**Not in this version**

- **The single-player games** (FreeCell, Mahjong, Sudoku, Nonogram, Lights Out, ...). They are Palm OS programs and would
  have to be written again.
- **Word check in Tilewords.** No word list is shipped, so every word counts.

**Limits**

- The table only runs while the app is open. iOS stops it as soon as the app goes to the background; Android may too.
  The app keeps the screen on.
- Everybody must be on the same network. Guest and public Wi-Fi often keep devices apart; the host phone's hotspot works.
- iOS may ask for access to the local network; whether joining works when that is refused is not tested.
- There is no Wi-Fi code to scan: apps cannot read the Wi-Fi password.
- The traffic is plain HTTP inside the local network. Backspin uses the Wi-Fi or mobile data of the host phone
  (about 0.5 MB a song); many stations are plain HTTP, so the iOS app allows that, which a store review will ask about.

**App stores**

- Not prepared for a store: on Android the server runs as a second process from a library file, which should become a JNI
  library; iOS allows any web address for the radio streams, which a review will ask about.
- Backspin with recorded radio, and saving clips, would be a copyright problem in a store.

## Licence

GPL-3.0, see `LICENSE`. The QR code generator (`core/qrcodegen.*`) is by Project Nayuki, MIT.
