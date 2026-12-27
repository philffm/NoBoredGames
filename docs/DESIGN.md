# Design: Palm on paper, and the same in a browser

Fun Tabletop comes from Pocket Pumpkin, whose screens follow Palm OS on an e-ink Kindle. The web version keeps the look
and drops what only the hardware needed. The rule of thumb: **it should look like Palm and behave like a web page.**

## The same in both

- Black on white. The title is a black tab standing on a line.
- Filled means "do this" or "on", outlined means "you can". **One filled button on a screen.**
- Rounded frames, dotted rules between rows, players told apart by shape and hatching, not by colour.
- One word for one thing, everywhere. No animation, no toasts.
- An error says what happened and what to do next.

## Where the web differs, and why

| | Palm OS on the Kindle | Web | Why |
|---|---|---|---|
| Sizes | units of `kui.h`, targets 48 u | CSS pixels, targets at least 44 × 44, body text 16 | fingers on phones; browser zoom |
| Screen | fixed, paged `‹ 2 / 5 ›` | scrolls | phones scroll well; e-ink does not |
| Bottom bar and dock | fixed bar, one thumb | no bar; the main button sits under what it acts on | the browser's own bar is at the bottom |
| Controls | Palm drop-down, checkbox, dialog | the phone's own select, share sheet, keyboard | familiar, accessible, no code |
| Unavailable | left out | shown faded **with the reason** ("needs 2 more") | the host must see what more players would unlock |
| Secondary actions | a button in the bar | an underlined word may do | keeps one button per row |
| Colour | none | one accent (pumpkin) for "your turn", always with words too | colour screen; never colour alone |
| Waiting | a status line above the bar | a line or card where the result will appear | there is no bar |
| Being connected | the device is the table | must be shown: joining, table gone, **Try again** | two phones and a network can fail |
| Links | none | a link invites to the table (`#join`) or opens one game (`#play`) | the reason to be on the web |
| Language | the system's | EN / DE at the top right, beside **i**; on the table's phone also the questions' language | each phone reads its own |
| Help | the app's menu | the **i** at the top right: a sheet, never a new tab | a background tab may stop the table |
| Keyboard | full Tab navigation, focus ring | the browser's | it already works |
| Dark mode | the system inverts | not yet | open |

## Words

**Table** (the host's phone and its game), **Invite** (send a link to the table), **Start**, **End the game**,
**Try again**.

## Check a new screen

1. Is there exactly one filled button?
2. Is every target at least 44 px?
3. Can a guest tell what to do without being told?
4. What does it show while waiting, and when the table is gone?
5. Does it still read without colour?
