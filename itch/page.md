# itch.io page kit: Pocketlight: The Lantern Garden

Everything needed to refresh https://suryanshss1011.itch.io/pocketlight. Nothing here is published automatically.

## Basics

| Field | Value |
|---|---|
| Title | Pocketlight: The Lantern Garden |
| Short description / tagline | Some memories need a little light. A cosy story adventure about three friends and a garden that forgot them. |
| Classification | Games |
| Kind of project | HTML |
| Release status | Released |
| Pricing | No payments, or "$0 or donate" (your call) |
| Genre | Adventure |
| Tags (max 10) | cozy, story-rich, cute, point-and-click, puzzle, short, atmospheric, godot, fox, wholesome |
| AI disclosure | Yes. Character, environment and prop art were made with AI image generation. The music and sound effects were synthesized in code. The text and code were written by hand with AI help. itch asks creators to disclose AI-generated assets, so tick the box that matches. |
| Average session | About half an hour |
| Languages | English |
| Inputs | Keyboard, Mouse, Xbox controller, PlayStation controller, Touchscreen |
| Accessibility | Tick: Subtitles (all dialogue is text), Color-blind friendly (puzzles use shape and sound as well as colour) |

## Embed settings

- Upload `build/web` as a zip (the CI "Web build" workflow produces a `pocketlight-web` artifact, which downloads as a zip) and tick **This file will be played in the browser**.
- Viewport: **1280 × 800**. Tick **Mobile friendly** with **Landscape** orientation, and turn on the **Fullscreen button**.
- Leave **SharedArrayBuffer support** off, because the build is single-threaded and works without it on every browser, including Safari and itch's mobile app.
- Frame options: tick **Automatically start on page load** off, so the branded loader shows a click-to-start.

## Page theme (matches the game)

| Setting | Value |
|---|---|
| Background | `#16121F` |
| Inner background | `#221C2E` |
| Text | `#FFF0D1` |
| Link | `#EAC783` |
| Button | `#EAC783` with text `#221C2E` |
| Fonts | Header: "Fraunces"-like serif (itch's "Lora" is closest). Body: "Nunito" |
| Banner | `cover.png` works as the banner too, or leave none and let the title show |

## Media

- **Cover image (630 × 500):** `itch/cover.png`
- **Screenshots, in this order:** `itch/screenshots/1-nia.png`, `2-pip.png`, `3-handheld.png`, `4-workbench.png`, `5-archive-song.png`, `6-map.png`
- **GIF (2.5 MB):** `itch/clip.gif`. Milo crosses the courtyard, switches on the lens and finds a hidden echo. Upload it as the first screenshot so it plays on the page and in browse.

## Description

> Paste into the description editor. Headings use itch's Heading 2.

**Milo hasn't been back to the Lantern Garden since the summer he left without saying goodbye.**

Now the lamps are dark, the old crossing has fallen in, and the garden has started to forget the people who loved it. With a battered handheld in his pocket, Milo sets out to bring the light back, one memory at a time.

### What you'll do

- **Talk with old friends.** Nia the tinkerer and Pip the courier fox each have something to say about the summer Milo left.
- **Three short levels.** Rewire Nia's circuit and find a lost photograph, open the Moonpond crossing with Pip, then echo the archive's lost song. Pick any unlocked level from the menu.
- **Look closer.** Switch on the lens and the speaker to find hidden echoes of conversations the garden still remembers.
- **Keep the light alive.** Darkness and shadow wisps drain your handheld. Rest in lamplight, jump over wisps, and don't let the lantern go out.
- **Look up and jump.** Nine Lantern Stars float around the garden. Leap for them, thump the ground to shake hidden ones loose, hop the singing stones in the order your lens reveals, and get a boost from Pip.
- **Keep what matters.** Collect three memories for the handheld, then watch everything you found fill the night sky.

### Made for a cosy evening

- About half an hour from start to finish, with saves along the way
- Hand-painted scenes and an original soundtrack
- Plays with mouse, keyboard, gamepad or touch
- Gentle battery mode, reduced motion and separate volume sliders

### Controls

| | Keyboard | Gamepad |
|---|---|---|
| Move | WASD / arrows, or click a path | Left stick |
| Run | Hold Shift | RB |
| Jump | Space | B |
| Talk / use | E or click | A |
| Handheld | H | Y |
| Lens | L | X |
| Speaker | M | LB |
| Pause | Esc | Start |

On a phone or tablet, drag the pad on the left or tap where you want to go, and tap Jump to hop.

### Credits

Made by Suryansh with Godot 4.7. Addons: Dialogue Manager and Sound Manager by Nathan Hoad, Controller Icons by rsubtil, Phantom Camera by Marcus Skov, GUT for tests. Fonts: Fraunces and Nunito (SIL Open Font License). Music and sound effects are original, synthesized in code for Pocketlight. Full credits are in the game's `CREDITS.md`.

## Before publishing

1. Merge the open PRs, then run the **Web build** workflow (or export locally) and download the zip.
2. On the itch dashboard, upload the zip, replace the cover and screenshots, paste the description and apply the theme.
3. Play it once on the itch page in Chrome and Safari, and on a phone, before you save as public.
4. Optional: set the `BUTLER_API_KEY` secret so future builds can be pushed from the Web build workflow's **publish** option.
