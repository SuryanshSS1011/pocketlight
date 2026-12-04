# Art direction and generation briefs

## Production approach

Built-in image generation was used for raster assets. The established Milo/Pip/Nia concept sheet served as the cast reference. Transparent assets were requested with real alpha and visually verified in Godot. Room backgrounds were generated separately; interactive props, characters, collisions, and visual effects are engine layers. No Python image editing was used.

## Final asset briefs

- **Milo / `milo.png`:** Cream hat, sage coat, rose scarf, small violet handheld. A readable storybook chibi explorer. Transparent 6-column by 4-row sprite sheet; front, right, back, and left walking loops. Keep scale and feet consistent, leave separation between frames, and simplify fine details for game-scale readability.
- **Pip and Nia / `cast.png`:** Transparent 4-column by 2-row sheet. Pip is an orange fox courier with satchel; Nia is a curly-haired tinkerer with goggles and lavender clothes. Idle, alert/working, carrying/listening, and happy expressions. Preserve the established cast silhouette and warm painted style.
- **Courtyard / `courtyard.png`:** Three-quarter top-down, warm storybook garden and lantern-lit workshop across the upper edge. Open grass and dirt walking areas through the middle and lower scene. Dense flowers at the edges, no characters or HUD, no central foreground obstruction.
- **Moonpond / `pond.png`:** Same camera, scale, palette, and painterly texture. A vertical pond divides two walkable banks, with a central broken crossing and visible path to the archive. Clear open space for separate actors and bridge props.
- **Archive / `archive.png`:** Warm old library interior with books, stone floor, shelves at the upper edge, and a broad readable floor for exploration and a musical pedestal. No characters, text, or HUD.
- **Workshop / `workshop.png`:** Cozy wooden workshop interior with tinkering equipment and a top-edge bench. Clear central floor and lower exit area. Same three-quarter camera and scale as the garden.
- **Props / `props.png`:** Transparent painted flowering tree, standing garden lamp, copper mechanism/lever, violet handheld concept, glowing memory token, and AA batteries. Clean isolated silhouettes. Engine atlas regions follow each asset's actual bounds.
- **Handheld / `device.png`:** A single complete violet handheld with cream controls, botanical decoration, rounded warm highlights, and a large empty green LCD. Transparent background, front-facing view, no writing or premade interface. Engine controls and text fit inside its screen.
- **Bridge / `bridge.png`:** A complete horizontal wooden footbridge, transparent background, slight three-quarter view, warm painted wood and clear crossing surface, matching Moonpond's environment.

## Integration constraints

World art is 1280 × 800 in Godot. Milo has four directional six-frame walk animations. NPCs use expression variants and gentle idle motion. Character and prop layers sort by ground position; Milo has a foot shadow and real collisions. The handheld zooms on compact displays while keeping its close controls in view.

These briefs record the final visual production intent; generated results are not a guarantee of frame-perfect animation consistency. Continued animation cleanup should preserve this cast and palette.
