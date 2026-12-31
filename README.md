# NoBoredGames

Multiplayer party games for one table: one phone is the table, everybody else joins by scanning its code. No accounts,
and nothing to install for the guests.

**Play in the browser: https://philffm.github.io/NoBoredGames/**

This is the games table of [Pocket Pumpkin](https://github.com/philffm/pocket-pumpkin) without the Kindle, in the
browser.

Games: Four in a Row, Chess, Tilewords, Tell me more, Most likely to, Would you rather, Imposter, Backspin, Bingo.

## Links

- `…/NoBoredGames/` sets up a table for all games.
- `…/NoBoredGames/#play=tilewords` sets up a table for one game, with the invitation and a Start button (`fourrow`,
  `chess`, `tilewords`, `talk`, `likely`, `rather`, `spy`, `backspin`, `bingo`).
- `…#join=<secret>&play=tilewords` brings others to a table that is already open, for that game.

How it works: [`docs/HOW-IT-WORKS.md`](docs/HOW-IT-WORKS.md). Design rules: [`docs/DESIGN.md`](docs/DESIGN.md). What the web version sends where: `web/privacy.html`.

## Build

    tools/sync.sh                      # take the games server from a Pocket Pumpkin checkout next to this one
    web/build.sh                       # -> web/dist/: static files for any https server (needs zig or pip ziglang)
    koreader/build.sh                  # -> koreader/dist/noboredgames.koplugin.zip: the KOReader plugin (needs zig)

`core/` is a copy of the Kindle server: change the games there, then run `tools/sync.sh`.

## The web version

The server (WebAssembly), the games and Backspin's radio run in the host's browser; guests are connected to it directly
(WebRTC). The site is only static files, published with GitHub Pages by `.github/workflows/pages.yml`.

To introduce a guest to the host, two public MQTT brokers (EMQX and HiveMQ, see `web/config.js`) pass one message each
way. The messages are encrypted with a key that exists only in the invitation link, after the `#`. The brokers see the
ciphertext, the connecting IP addresses and the time.

- Tested with two browser tabs on one computer; not yet on phones, and not in Safari.
- iPhones and iPads get an iOS look, Android phones a Material look, computers a big table screen for a TV or a laptop, its players' page in the Palm look (`?os=ios|android|desktop`
  forces one; see `docs/DESIGN.md`).
- The table lives in the host's tab: it has to stay open and in front.
- No STUN or TURN server is set up: everybody has to be on the same Wi-Fi, without client isolation.
- Backspin only hears stations a web page may read (CORS over https): about two thirds of the list let the audio be read,
  fewer also name the song. No Spanish station of the list does; the radio directory fills in where it can.
- The web version plays the clips but offers no saving. The music belongs to its owners.
- Beside the hand-picked stations in `core/stations.txt`, every deployment (and a weekly run) collects more from
  radio-browser.info (`tools/stations.py`): only those that name the current song and allow a web page to read them.

## On an e-reader with KOReader

`koreader/` is a KOReader plugin: the reader is the table (the same games server, built for its processor), phones join
by its QR code. Without phones, some games are played on the reader itself. See [`koreader/README.md`](koreader/README.md).

## Not in this version

- **The single-player games** (FreeCell, Mahjong, Sudoku, Nonogram, Lights Out, ...). They are Palm OS programs and would
  have to be written again.
- **Word check in Tilewords.** No word list is shipped, so every word counts.

## Licence

GPL-3.0, see `LICENSE`. The QR code generator (`core/qrcodegen.*`) is by Project Nayuki, MIT.
