# LOW BATTERY — The Lantern Garden

An illustrated Godot adventure by Suryansh Sijwali. Milo explores a forgotten garden with a handheld whose lens and speaker use battery power. Nia helps repair the handheld; Pip helps restore the crossing. Three recovered memories resolve the story at the archive beacon. The story is played as three short levels.

## Play

Use the published web link when available, or serve the web release from a local HTTP server. Opening the exported HTML as a file does not work.

- Move with WASD / arrows, or click a clear path.
- Click a character or object to walk over and interact; E interacts nearby.
- Hold Shift to run. H opens the handheld; L toggles the lens; M toggles the speaker.
- Gamepads work everywhere: left stick moves, A interacts, Y opens the handheld, X lens, LB speaker, RB runs, Start pauses, B goes back.
- Escape pauses or closes a panel. Enter advances dialogue and activates focused buttons.
- On a touch device, play in landscape. Tap paths and objects, or drag the lower-left movement pad.

Controls, sound volume, and gentle battery mode are available from the home screen. Discoveries and room transitions save to this browser/device. Clearing browser site data removes that local save. There are no accounts, telemetry, purchases, or network gameplay.

## Open and build

Import `project.godot` in Godot 4.7.2 (Compatibility renderer) with the matching web export templates. The web export uses a branded loading page (`web/shell.html`) and ships about 7 MB of game data plus the engine.

GitHub Actions runs the tests on every PR and builds the web version on every push to `main` (download it from the run's artifacts). To publish to itch.io, add a `BUTLER_API_KEY` repository secret and run the **Web build** workflow by hand with *publish* ticked.

```sh
godot --headless --import                                   # first run only
godot --headless --path . -s addons/gut/gut_cmdln.gd        # run the test suite (GUT)
godot --headless --path . --export-release Web              # web build → build/web/
```

### Project layout

| Path | What it holds |
|---|---|
| `scenes/main.tscn`, `scripts/game.gd` | The game root: rooms, interactions, saving, settings |
| `scenes/rooms/*.tscn` | One scene per room. Obstacles, interactables (`scripts/interactable.gd`) and spawn markers are edited visually |
| `scripts/progress.gd` | Story state, puzzles and save data |
| `scripts/levels.gd` | Level list (rooms, starting state, stars) and the campaign save |
| `scripts/actor.gd` | Milo's movement and animation |
| `dialogue/garden.dialogue` | Every conversation, edited with the Dialogue Manager panel |
| `ui/theme.tres` | Shared theme: fonts, colours, buttons, panels |
| `ui/hud.gd`, `ui/screens/*.gd` | HUD and every menu, puzzle and handheld screen |
| `scripts/juice.gd`, `scripts/sfx.gd` | Button feel, pops and shakes; named sound effects |
| `tests/` | GUT tests, including a full playthrough |
| `tools/capture.tscn` | Renders key screens to PNG for visual review (`xvfb-run godot --path . res://tools/capture.tscn -- --out=/tmp/shots`) |

Addons: Dialogue Manager, Sound Manager, Controller Icons, Phantom Camera and GUT (see `CREDITS.md`).

## This release

The adventure is split into three short levels, each with its own goal, its own lantern stars, and a battery that can run out:

1. **Light the Lamp** (courtyard + workshop). The garden is dark and a shadow wisp guards the path. Rewire Nia's circuit (a 4x3 grid of copper tiles that must carry power from the battery to the lamp), then use the new lens to find Milo's photograph.
2. **Moonpond Crossing** (pond). Pip holds the pressure plate while Milo pulls the lens-revealed lever, then returns Pip's invitation from the far shore. The lens numbers the singing stones for a bonus star.
3. **The Archive Song** (archive). Echo Nia's song in three growing rounds (3, 4, then 5 notes; wrong notes cost charge), then light the beacon for the finale.

The home screen has Continue (resumes the level in progress, or the next unfinished one), Choose level (any unlocked level, with stars and best time), and New game. Losing offers Try again (last room entry), Restart level, or the level list. Level unlocks, stars and best times save to `user://pocketlight-levels.json`; the level in progress saves to `user://lantern-garden-2d.json`.

The HUD shows the level and objective, a ten-cell lantern gauge with recharging/draining state, this level's stars and the three memory slots, a mini-map of the garden, and lens/speaker pills.

Desktop browser rendering and progression are checked by the test suite; physical Android and iOS testing remains outstanding.

See `CREDITS.md` and `ART-DIRECTION.md` for asset provenance.
