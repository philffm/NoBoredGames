<p align="center"><img src="docs/home.png" width="220" alt="NoBoredGames on an e-reader"></p>

<h1 align="center">NoBoredGames for KOReader</h1>

<p align="center"><b>Your e-reader is the game table.</b><br>
Friends scan a QR code with their phones and play along. No app, no account, no internet needed (Backspin aside): just the same Wi-Fi.<br>
No phones at hand? Pass the reader around and play right on it.</p>

<p align="center"><a href="https://github.com/philffm/NoBoredGames/releases/latest/download/noboredgames.koplugin.zip"><b>⬇ Download the plugin</b></a> · works on Kindle, Kobo and PocketBook with KOReader</p>

<p align="center">
<img src="docs/table-people.png" width="200" alt="The table: a QR code, who is there, the games">
<img src="docs/game-bingo-next.png" width="200" alt="Bingo at the table">
<img src="docs/solo-bingo.png" width="200" alt="Bingo on the reader alone">
<img src="docs/game-chess.png" width="200" alt="Chess, played on two phones">
</p>

---

## Install in 3 steps

1. **Download** [`noboredgames.koplugin.zip`](https://github.com/philffm/NoBoredGames/releases/latest/download/noboredgames.koplugin.zip).
2. **Connect your reader to the computer** with a USB cable and **unzip** the file into KOReader's `plugins` folder:

   | Reader | Folder |
   |---|---|
   | Kindle | `koreader/plugins/` |
   | Kobo | `.adds/koreader/plugins/` (a hidden folder) |
   | PocketBook | `applications/koreader/plugins/` |

   Afterwards there is a folder `plugins/noboredgames.koplugin` with `main.lua` in it.
3. **Eject the reader and restart KOReader.** Open the menu at the top, then **Tools (🔧) ▸ NoBoredGames**.

To update, do the same again with the new zip. To remove it, delete the folder `noboredgames.koplugin`.

## How to play

### With phones: the reader is the table

1. Tap **Start the table**. The reader connects to Wi-Fi (it asks if Wi-Fi is off) and shows a QR code.
2. Everybody scans it with the phone camera and types a name. The phones need to be on **the same Wi-Fi** as the reader.
3. On their phones, players heart the games they want. The most wanted come first on the reader: tap **Start**.
4. The phones hold the cards, the letters and the buttons. The reader shows the game big, for everybody at the table.

Close the screen (✕) to stop the table. It also stops by itself after three hours.

### Without phones: pass the reader around

Tap **On this reader** (or **Here** in the table's list when too few phones have joined). No Wi-Fi needed.

## The games

| Game | Players | At the table (phones) | On the reader alone |
|---|---|:---:|:---:|
| **Tell me more**: questions to talk about, four decks | 2+ | ✓ | ✓ |
| **Most likely to**: everybody points at somebody | 2+ | ✓ | ✓ |
| **Would you rather**: two options, hands up | 2+ | ✓ | ✓ |
| **Imposter**: one player has a different word | 3+ | ✓ | ✓ (3 to 8) |
| **Bingo**: find people, or tell about your year | 2+ | ✓ (both kinds) | ✓ (my year) |
| **Four in a Row** | 2 | ✓ | ✓ |
| **Chess** | 2 | ✓ | |
| **Tilewords**: build words on a board | 2 to 4 | ✓ | |
| **Backspin**: a song from the radio, put its year in the right place | 2 to 4 | ✓ (needs internet) | |

Questions in English and German. The reader's screens follow KOReader's language (English or German).

## Questions

**The phones can't open the page.** They must be on the same Wi-Fi as the reader. Guest networks and some routers
keep devices apart ("client isolation"); a phone hotspot works well: connect the reader and the other phones to it.

**Does it need the internet?** No. The reader runs the games itself and the phones talk to it directly in your Wi-Fi.
Nothing is sent anywhere else, and there is no account. Only Backspin goes online: it plays songs from internet radio
stations and looks up their year.

**Does the reader go to sleep?** Not while the table is on. Closing the screen lets it sleep again.

**Android?** Not supported: KOReader on Android may not start the games server.

**Which version of KOReader?** A recent one. Made and tried with KOReader 2026.07.

**Is there more?** NoBoredGames also runs [in the browser](https://philffm.github.io/NoBoredGames/) (one phone is the
table) and on Kindles with [Pocket Pumpkin](https://github.com/philffm/pocket-pumpkin).

---

## For developers

The plugin runs the same games server as the browser version and Pocket Pumpkin (`core/games.c`), built as a static
program for the reader's processor. The reader starts it on port 8765, reads the table file it writes after every
change, and sends the table's own requests (start a game, next Bingo question) to 127.0.0.1. On a Kindle it opens the
port in the firewall while the table is on, as KOReader's SSH server does.

    koreader/build.sh                  # servers for arm, arm64, x86_64 + the questions + dist/noboredgames.koplugin.zip
    lua koreader/spec/logic_test.lua   # tests: the table file and the games played alone (Lua 5.1-5.4, LuaJIT)
    koreader/emu/shots.sh              # pictures of every screen from desktop KOReader in Docker -> koreader/emu/shots/
    koreader/emu/shots.sh DIR de 1448x1072   # German, landscape

**Releasing:** push a tag `koreader-vX.Y` (or run the workflow *KOReader plugin* by hand). The workflow tests, builds
and attaches the zip to a release; the download link above always points to the latest one.

`shots.sh` builds the Docker image `koreader-emu` (KOReader for Linux, `emu/Dockerfile`) on first use. A user patch
(`emu/2-nbg-shots.lua`) opens the plugin, lets three phones join by curl, goes through the screens and saves a picture
of each. The files go in and out of Docker as tar streams, so no shared folder is needed.

| File | |
|---|---|
| `main.lua`, `_meta.lua` | the plugin: the menu entry, opening the screen, stopping the server when KOReader quits |
| `nbg_screen.lua` | every screen (follows the Palm app `apps/Games` of Pocket Pumpkin) |
| `nbg_ui.lua` | the pieces: buttons, framed questions, pixel art, boards drawn by hand, the QR code |
| `nbg_server.lua` | starts and stops the server, reads its table file, sends the table's requests |
| `nbg_table.lua` | reads the table file (`out=` of the server). Pure Lua |
| `nbg_solo.lua` | the games played on the reader alone. Pure Lua |
| `nbg_i18n.lua` | the German texts |
| `nbg_questions.lua` | generated by `tools/mkkoquestions.py` from `core/party.h` and `core/talk.h` |
| `nbg_pixels.lua` | generated by `tools/pixels.py` |
| `radio/` | Backspin's radio helper, generated by `tools/mkkoradio.py` from Pocket Pumpkin's `listen.sh` (with `listen.lua` and `lib/json.lua`): finds a station that plays a song, looks up its year and records the start for the phones. Needs `curl`, which Kindle, Kobo and PocketBook have |
| `bin/` | made by `build.sh`, not in git: `pumpkin-games-arm` (Kindle, Kobo, PocketBook), `-arm64`, `-x86_64` |

After `tools/sync.sh` brought new questions, run `koreader/build.sh` again (it runs `mkkoquestions.py`).
Tilewords counts every word, unless `noboredgames/words.txt` (one word per line) is in KOReader's settings folder.

Backspin: the table starts `radio/radio.sh` beside the server (`radio=` of the server). It asks radio-browser.info, the
stations and iTunes or MusicBrainz for the year, so the reader needs the internet, not only the Wi-Fi. The recordings
stay in `/tmp` and are removed when the table stops. Its log is `noboredgames/radio/radio.log`.
