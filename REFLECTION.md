# Pocketlight: Final Project Reflection

December 5, 2026 · Suryansh Sijwali

Text in **[FILL IN: …]** brackets is something only I know. Replace it before submitting, then delete this line. (The editable version of this reflection is a Claude Doc; this file is a copy.)

## Overview

Pocketlight (working title LOW BATTERY: The Lantern Garden) is a short, illustrated story adventure that runs in the browser. You play Milo, who explores a forgotten garden at night with a handheld device whose lens and speaker run on battery. Helped by Nia the tinkerer and Pip the fox courier, Milo recovers three memories and lights the archive beacon.

The game is played as three short levels: Light the Lamp, Moonpond Crossing and The Archive Song. Each level has its own goal and a win screen. Each level can also be lost, because if the lantern's charge reaches zero the light goes out and the level ends.

- Play it: [suryanshss1011.itch.io/pocketlight](https://suryanshss1011.itch.io/pocketlight) (HTML5, runs in desktop and mobile browsers)
- Source: [github.com/SuryanshSS1011/pocketlight](https://github.com/SuryanshSS1011/pocketlight)
- Length: about **[FILL IN: minutes]** for a first playthrough

## Vision and target audience

I wanted a cozy, warm game about bringing light back to a place that has gone dark, where the main thing you manage is the light itself. The handheld is both your tool and your health: using the lens or speaker, standing in the dark, or getting hit by a shadow wisp all cost charge, and lamps recharge it. That ties the theme (restoring light and memories) directly to the rules.

The audience is casual players who like short story games and gentle puzzles, and people browsing itch.io who will give a game ten or fifteen minutes in a browser tab. I kept the tone storybook-like and the failure gentle, so it also works for younger players or people who do not usually play games. **[FILL IN: anything specific from my pitch about who it was for, or why I chose this theme.]**

## Technologies used

| Area | What I used |
| --- | --- |
| Engine and language | Godot 4.7.2 (MIT license), GDScript, GL Compatibility renderer |
| Web build | Godot HTML5 export, single-threaded so it runs in every browser including Safari; custom loading page; game data cut from 23 MB to about 7 MB |
| Godot addons (all MIT) | Dialogue Manager 4.2.0 and Sound Manager 2.6.2 by Nathan Hoad, Controller Icons 3.1.8 by rsubtil, Phantom Camera 0.12.1.1 by Marcus Skov, GUT 9.7.1 by bitwes (tests only, not shipped) |
| Fonts | Fraunces and Nunito, SIL Open Font License |
| Audio tools | Python with NumPy and SciPy to synthesize music and effects, FFmpeg/libvorbis to encode |
| Testing | GUT, 54 automated tests including a full playthrough; Playwright with headless Chromium for browser checks |
| Source and hosting | GitHub (pull requests, GitHub Actions for tests and web builds), itch.io with butler for uploads |
| AI tools | Claude via Claude Code, OpenAI image generation (details under Acknowledgments) |

## Mechanics, win and loss

The game has five core mechanics, which is more than the three required.

1. **Light management.** The lantern has a ten-cell charge gauge. Dark areas, shadow wisps, falling in the pond and using tools drain it; standing in a lamp's light recharges it, and batteries top it up.
2. **Jumping.** Milo can hop over wisps, water and low obstacles, catch lantern stars in mid-air, and land with a thump that shakes hidden things loose. Pip can boost Milo up to a high ledge.
3. **Handheld tools.** The lens reveals hidden objects, levers and echoes, and numbers the singing stones. The speaker plays sound and holds wisps back. Both cost charge while on.
4. **Puzzles.** Each level has its own: a 4x3 grid of copper wire tiles that must carry power from the battery to the lamp (level 1), a two-person crossing where Pip holds a pressure plate while Milo pulls a lever (level 2), and a song echoed back in three growing rounds of 3, 4 and 5 notes where wrong notes cost charge (level 3).
5. **Exploration and collecting.** Nine lantern stars are hidden across the three levels, plus three memories. A clickable mini-map shows the garden and lets you travel.

**Win state.** Each level has a goal and a level-complete card with stars found and best time. Level 1 is won by rewiring the circuit and finding Milo's photograph, level 2 by opening the crossing and returning Pip's invitation, and level 3 by restoring the song and lighting the beacon. Winning level 3 plays the finale, a meteor shower and a constellation made from what you found, then the ending card.

**Loss state.** If the charge reaches zero, the lantern goes out and a game-over card offers Try again (from the last room you entered), Restart level, or the level list. Every level can be lost.

Levels unlock in order. Unlocks, stars and best times save in the browser, and the home screen has Continue, Choose level and New game. The game plays with keyboard, mouse, gamepad or touch.

## Alignment with my pitch and mid-semester prototype

**Pitch.** **[FILL IN: what I pitched, in two or three sentences: the core idea, the planned mechanics, and the planned scope.]** The final game keeps **[FILL IN: what stayed the same, for example the battery-powered handheld, the three characters, the garden setting]** and changes **[FILL IN: what changed and why]**.

**Mid-semester prototype.** **[FILL IN: what the mid-semester prototype had and what feedback I got on it.]**

**Where the game was before the final push.** Before the final week, Pocketlight was a single connected story slice: four rooms (courtyard, workshop, Moonpond, archive), Nia's circuit puzzle, Pip's pressure plate, a musical clue in the archive, and the photograph memory. Almost all of it was built in one 1,160-line script. It had no way to lose, no jumping, only three simple synthesized sounds, and one small test script.

**What the final version adds.** The final push turned that slice into a finished game:

- Rebuilt the code into room scenes, a shared UI theme and editable dialogue files, with gamepad support.
- Added an original soundtrack and sound effects, camera and feedback effects, and a smaller web build.
- Added jumping and lantern stars, then the loss state: darkness drains the lantern, lamps recharge it, and shadow wisps attack.
- Added singing stones, Pip's boost jump and the meteor-shower finale.
- Split the story into three short levels with a level select, a redesigned HUD with a mini-map, and reworked circuit and song puzzles.

## Intentional design choices

- **Light is both the theme and the health bar.** The story is about bringing light back, so running out of light is the natural way to lose. Every tool use is a small trade-off against staying lit.
- **Failure is gentle and recoverable.** Try again puts you back at the last room you entered with a fresh charge, so losing teaches rather than punishes. A gentle battery mode halves all drains for players who want a calmer run.
- **Short levels instead of one long run.** Each level starts from a fixed story state, so players can stop and come back, replay a level for stars or a better time, and I could test each part on its own.
- **Each level teaches one idea.** Level 1 teaches light and the circuit, level 2 teaches teamwork with Pip and timing around wisps, and level 3 combines everything with the song.
- **Exploring changes the ending.** The finale constellation is built from the stars and memories you found, so optional collecting has a visible payoff.
- **Jumping has a purpose.** I did not want a jump button that does nothing, so it is used for dodging wisps, crossing water, catching stars, the thump and Pip's boost.
- **Accessible by default.** All dialogue is text, puzzles use shape and sound as well as colour, there is a reduced-motion setting and separate volume sliders, and it plays with keyboard, mouse, gamepad or touch.
- **A consistent look.** I chose a storybook-at-night style with indigo panels, amber borders and two fonts, and left out new areas that would have needed art that did not match.

## Hurdles

- **One giant script.** The prototype built everything in code in one file, which made every change risky. I had to restructure it into room scenes, a theme resource and dialogue files before I could add features safely, and added automated tests so I would know when something broke.
- **Getting it to run well in a browser.** The first web build was about 23 MB. I compressed and trimmed assets to about 7 MB and used the single-threaded export so it would run in Safari and on itch.io's mobile app.
- **No sound library.** The free sound sites I wanted were blocked from the build environment, and an AI audio service I tried used up its credits without producing anything. In the end all music and effects were synthesized in code, which turned out to give a more consistent sound.
- **No more matching art.** I could not generate new art in the same style late in the project, so I designed the later additions (singing stones, Pip's boost, the meteor-shower finale) to work with the existing art and code-drawn effects, and left new areas for later.
- **Publishing.** The automated publish step failed because the itch.io key was not set up as a repository secret, so I uploaded builds with butler directly.
- **Balancing the battery.** Too much drain made the game frustrating and too little made the loss state meaningless. **[FILL IN: how I tuned it, and any playtest feedback.]**
- **[FILL IN: any personal hurdles, such as time, other classes, or learning Godot.]**

## Time spent

I spent about **[FILL IN: total hours]** hours on Pocketlight over the semester.

| Phase | Hours |
| --- | --- |
| Pitch and early design | [FILL IN] |
| Mid-semester prototype | [FILL IN] |
| Art direction and asset generation | [FILL IN] |
| Final push: restructuring, audio, polish, web build | [FILL IN] |
| Loss state, jumping, puzzles and levels | [FILL IN] |
| Testing, publishing and this reflection | [FILL IN] |

The final push happened mostly over December 3 to 5, 2026, through ten pull requests on GitHub.

## Future work

- **New areas.** A Starfall Hill beyond the archive, and longer term a "Four Seasons" expansion where the garden grows into a spring orchard, an autumn windmill and a winter observatory, each with new characters.
- **More jump depth.** Ledges and stepping stones, and upgrades such as a satchel glider or a charged leap that spends battery.
- **More challenge options.** A hard mode with faster drain, and more hidden echoes.
- **Better animation.** More character animation frames, and a real-time day-to-night transition.
- **Testing on real phones.** The browser build is tested on desktop; I have not yet tested on physical Android and iOS devices.
- **Playtesting.** Watch new players to tune puzzle difficulty and battery drain.

## Acknowledgments: work that is not my own

**Generative AI.**

- **Claude (Anthropic), through Claude Code.** In the final push, Claude wrote most of the GDScript, the automated tests, the UI theme, new dialogue for the added features, the itch.io page text, and the code that synthesizes the music and sound effects. I directed the work, made the design decisions, reviewed each change as a GitHub pull request, and chose what to merge. Claude also drafted this reflection from the project's notes and history; I edited it and filled in the parts only I know.
- **OpenAI image generation.** All illustrated art (Milo, Pip, Nia, the four environments, props, the bridge and the handheld) was generated from briefs and character references for this project. The briefs are recorded in ART-DIRECTION.md.
- **CellCog.** I tried this AI audio service, but the job produced no output, so nothing from it is in the game.
- **[FILL IN: which tools, if any, I used to write the prototype code and story before the final push, and which parts I wrote myself.]**

**Music and sound.** All music and effects are original, composed and synthesized in code (Python with NumPy and SciPy). No third-party samples are used.

**Engine, addons and fonts**, each used under its license, with license files included in the project:

- Godot Engine 4.7.2, MIT license
- Dialogue Manager 4.2.0 and Sound Manager 2.6.2 by Nathan Hoad, MIT
- Controller Icons 3.1.8 by rsubtil, MIT (including its keyboard and gamepad icon images)
- Phantom Camera 0.12.1.1 by Marcus Skov (ramokz), MIT
- GUT 9.7.1 by bitwes, MIT (tests only, not in the web build)
- Fraunces and Nunito typefaces, SIL Open Font License

**My own work.** The game concept, story, characters and setting; the design direction, including the light-as-health loss state, giving jumping a purpose, the art-free finale and the switch to short levels; and testing, reviewing and publishing. **[FILL IN: anything else I made by hand.]**
