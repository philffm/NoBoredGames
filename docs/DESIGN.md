# Design: the phone's own look, the same rules everywhere

NoBoredGames comes from Pocket Pumpkin, whose screens follow Palm OS on an e-ink Kindle. In the browser each phone
gets the look its owner already knows: **iPhone and iPad look like iOS, Android phones like Material 3, a computer is the
table's big screen** (a bar on top, what runs big on the left, the code and the people on the right; its players' page
keeps the Palm look). What makes it NoBoredGames stays the same in all of them.

## The same in every look

- Black on white. No other colour except one accent, the pumpkin (`#b4461c`), for whose turn it is, always with words too.
- Filled means "do this" or "on", outlined or grey means "you can". **One filled button on a screen.**
- Players told apart by shape and hatching, not by colour.
- One word for one thing, everywhere (see Words). No toasts.
- **Perks in the browser, never on the Kindle** (`web/perks.js`): short sounds made on the spot (a tick on a tap, a
  chime when it is your turn, a pop for a Bingo square, a drop for a disc, a little tune for a win, a blip when someone
  joins) and a little motion (a press, a lift on hover, the new Bingo question coming in, confetti for your own win).
  They never say anything the screen does not say: **Sounds** in the "i" sheet turns them off, and with Reduce Motion
  there is no motion. The games and the players' page stay the same; the perks only watch them.
- An error says what happened and what to do next, with **Try again** where trying again helps.
- System fonts only: nothing is downloaded (SF on Apple devices, Roboto on Android, the system's on computers).

## The three looks

| | Computer (Palm) | iPhone, iPad (iOS) | Android (Material 3) |
|---|---|---|---|
| Title | black tab standing on a line | large title on the left, under the bar | top app bar, title on the left |
| Language and **i** | framed, top right | white round buttons in the bar | icon buttons in the app bar |
| Lists | dotted rules | grouped, rounded, hairlines | full width, 64 dp rows |
| Buttons | 2 px frame, rounded | capsules: black filled, grey otherwise | fully rounded: filled or outlined |
| Invite on the table | button under the code | black capsule with the share sign | outlined button with the share sign |
| Either-or (A or B) | two buttons | segmented control | segmented buttons with a tick |
| Choices (a name, a number) | framed buttons | white tiles | filter chips, the chosen one with a tick |
| Back to the table | "‹ Table" in the host's bar | "‹ Table" like a navigation bar | an arrow |
| Sheets (how it works, genre, how to play) | over the page | bottom sheet over a dimmed page | bottom sheet with a handle |
| Targets | at least 44 × 44 px | at least 44 pt | at least 48 dp |

How it is done: `index.html` decides the look from the user agent (an iPad's Safari says "Macintosh", so a touch screen
there counts as iOS) and sets `data-os` on `<html>`. `app.js` copies it into the two frames, with `data-doc` (`main`,
`table`, `page`), and puts `web/look.css` into each. All of the iOS and Android look is in that one file, under
`html[data-os=ios]` and `html[data-os=android]`; the screens themselves keep the Palm look. The players' page is the
Kindle's, so it gets its look from outside, as it gets its German.

To see a look on a computer: `…/NoBoredGames/?os=ios`, `?os=android` or `?os=desktop`.

## Where the web differs from the Kindle, and why

| | Palm OS on the Kindle | Web | Why |
|---|---|---|---|
| Sizes | units of `kui.h`, targets 48 u | CSS pixels, targets 44 (48 on Android), body text 16 | fingers on phones; browser zoom |
| Screen | fixed, paged `‹ 2 / 5 ›` | scrolls | phones scroll well; e-ink does not |
| Bottom bar and dock | fixed bar, one thumb | no bar; the main button sits under what it acts on | the browser's own bar is at the bottom |
| Controls | Palm drop-down, checkbox, dialog | the phone's own select, share sheet, keyboard | familiar, accessible, no code |
| Unavailable | left out | shown faded **with the reason** ("needs 2 more") | the host must see what more players would unlock |
| Colour | none | one accent (pumpkin) for "your turn", always with words too | colour screen; never colour alone |
| Being connected | the device is the table | must be shown: joining, **The table is away**, **Try again** | two phones and a network can fail |
| Who leads | seat 1 (whoever joined first) | the player on the table's phone; seat 1 when nobody plays there | the host keeps control of their table |
| Links | none | a link invites to the table (`#join`) or to one game (`#play`) | the reason to be on the web |
| Language | the system's | EN / DE at the top right, beside **i**; on the table's phone also the questions' language | each phone reads its own |
| Help | the app's menu | **How to play** at the top of every game (opens by itself once); the **i** for the table | new players should not have to ask |
| Dark mode | the system inverts | not yet | open |

## Words

**Table** (the host's phone and its game), **Invite** (every way of sending the link: the button under the code, the one on a one-game link), **Start**, **End the game**, **How to play**, **Try again**.

## Check a new screen

1. Is there exactly one filled button?
2. Is every target at least 44 px (48 on Android)?
3. Can a guest tell what to do without being told?
4. What does it show while waiting, and when the table is away?
5. Does it still read without colour?
6. Does it look right with `?os=ios`, `?os=android` and `?os=desktop`?

## The brand: one bit

The name is **NoBoredGames** in running text; `no_bored games▮` is the logo only. Black, white and one pumpkin
(`#b4461c`, 5.5:1 with white). All pictures are pixels from one source, `tools/pixels.py`: the faces (asleep, bored,
awake, sly), the logo's letters and one icon per game. It writes `web/pixels.js`, `web/anim/*.svg` and, in the Kindle
repository, `apps/Games/pixelart.h`. No font is downloaded.

- **The face tells the state of the table:** bored while nobody is there, awake when somebody comes.
- **Start screen:** the code first, because playing together is the point; the games underneath; one accent button at the
  bottom right. **Start now** also works with nobody there (this device), and others can scan in later.
- **Computer:** the code on the left, the games two across on the right. Keys: arrows or 1 to 7 choose a game, Enter starts it, I
  invites; in Four in a Row 1 to 7 drop into a column. Focus is always visible.
- **Phones:** the system's own look (above), with the same pixels.
- **Movement:** a blink, the logo's cursor, an icon that hops under the mouse; none with "reduce motion", and none on e-ink.

