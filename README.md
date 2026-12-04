# LOW BATTERY — The Lantern Garden

An illustrated Godot adventure by Suryansh Sijwali. Milo explores a forgotten garden with a handheld whose lens and speaker use battery power. Nia helps repair the handheld; Pip helps restore the crossing. Three recovered memories resolve the story at the archive beacon.

## Play

Use the published web link when available, or serve the web release from a local HTTP server. Opening the exported HTML as a file does not work.

- Move with WASD / arrows, or click a clear path.
- Click a character or object to walk over and interact; E interacts nearby.
- Hold Shift to run. H opens the handheld; L toggles the lens; M toggles the speaker.
- Escape pauses or closes a panel. Enter advances dialogue and activates focused buttons.
- On a touch device, play in landscape. Tap paths and objects, or drag the lower-left movement pad.

Controls, sound volume, and gentle battery mode are available from the home screen. Discoveries and room transitions save to this browser/device. Clearing browser site data removes that local save. There are no accounts, telemetry, purchases, or network gameplay.

## Open and build

Import `project.godot` in Godot 4.7.2. Use the Compatibility renderer and the matching Godot web export templates. The included Web preset uses single-threaded export and writes to the adjacent `low-battery-web/dist/game/index.html`.

```sh
godot --headless --path . --script res://tests/test_adventure.gd
godot --headless --path . --export-release Web
```

Project structure: `scripts/actor.gd` contains character movement, collision, and directional animation; `scripts/progress.gd` contains story, battery, and save state; `scripts/main.gd` builds the rooms, interactions, menus, and puzzles. Images are in `assets/`. Tests cover the adventure state and actual character navigation across the restored bridge.

## This release

Four connected rooms: courtyard, workshop, Moonpond, and archive. Nia's circuit puzzle installs the lens and speaker. Pip holds the crossing plate, then receives his lost invitation. The archive's visible musical clue restores Nia's first song. Milo's photograph completes the memory collection. The handheld includes tools, a room map, and a memory list.

This is a small complete adventure slice. The cast animation and puzzle difficulty can be improved through player feedback. Desktop browser rendering and adventure progression have been checked; physical Android and iOS testing remains outstanding.

See `CREDITS.md` and `ART-DIRECTION.md` for asset provenance.
