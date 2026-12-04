# LOW BATTERY — The Lantern Garden

An illustrated Godot adventure by Suryansh Sijwali. Milo explores a forgotten garden with a handheld whose lens and speaker use battery power. Nia helps repair the handheld; Pip helps restore the crossing. Three recovered memories resolve the story at the archive beacon.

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
| `scripts/actor.gd` | Milo's movement and animation |
| `dialogue/garden.dialogue` | Every conversation, edited with the Dialogue Manager panel |
| `ui/theme.tres` | Shared theme: fonts, colours, buttons, panels |
| `ui/hud.gd`, `ui/screens/*.gd` | HUD and every menu, puzzle and handheld screen |
| `scripts/juice.gd`, `scripts/sfx.gd` | Button feel, pops and shakes; named sound effects |
| `tests/` | GUT tests, including a full playthrough |
| `tools/capture.tscn` | Renders key screens to PNG for visual review (`xvfb-run godot --path . res://tools/capture.tscn -- --out=/tmp/shots`) |

Addons: Dialogue Manager, Sound Manager, Controller Icons, Phantom Camera and GUT (see `CREDITS.md`).

## This release

Four connected rooms: courtyard, workshop, Moonpond, and archive. Nia's circuit puzzle installs the lens and speaker. Pip holds the crossing plate, then receives his lost invitation. The archive's visible musical clue restores Nia's first song. Milo's photograph completes the memory collection. The handheld includes tools, a room map, and a memory list.

This is a small complete adventure slice. The cast animation and puzzle difficulty can be improved through player feedback. Desktop browser rendering and adventure progression have been checked; physical Android and iOS testing remains outstanding.

See `CREDITS.md` and `ART-DIRECTION.md` for asset provenance.
