# h4rd3r Modular Island Tileset

- **Artist:** h4rd3r (on Twitter/X)
- **Source:** [Pinterest pin 52846995619811345](https://de.pinterest.com/pin/52846995619811345/) (`originals/cf/75/5f/cf755f1a731bfbde9927fe5e9b345121.png`, lossless 1100×1100 2× upscale)
- **Changes:** downscaled losslessly 2× to native 550×550 pixel art and split into a reusable 8×4 modular `16×16` tile atlas (`terrain_atlas.png`) plus a standalone transparent blossom tree sprite (`blossom_tree.png`). The original artwork is **not** pasted as a whole scene; the island layout, coves, cobblestone paths, and islets are built tile-by-tile on Godot `TileMapLayer` nodes.

**Licence: unknown.** No licence was found for this artwork. Get the artist's permission, or replace the sprites, before publishing this project or redistributing the assets.

## Atlas layout (`terrain_atlas.png`, 128×64, 16×16 cells)

- **Row 0:** plain water `(0,0)`, water shimmer `(1–2,0)`, plain ochre grass `(3,0)`, grass tufts `(4–5,0)`, tall straw clump `(6,0)`, dappled grass `(7,0)`
- **Row 1:** left edges `(0–1,1)`, right edges `(2–3,1)`, top edge `(4,1)`, top-left/top-right corners `(5–6,1)`, small white flower `(7,1)`
- **Row 2:** horizontal bottom cliff banks `(0–1,2)`, bottom-left/bottom-right cliff corners `(2–3,2)`, diagonal cliff slopes `(4–5,2)`, open water filler `(6–7,2)`
- **Row 3:** cobblestone path tiles `(0–3,3)`, plain lily pads `(4,3)` & `(7,3)`, white lotus lily pad `(5,3)`, big white daisy cluster `(6,3)`

## Plains Biome variant (`terrain_atlas_plains.png`, 128×64, 16×16 cells)

Recolored grass & lily-pad variant using the same layout as `terrain_atlas.png` (mounted as `sources/1` in `terrain_tileset.tres`), inspired by the spring-green palette in [Pinterest pin 706009679102941784](https://de.pinterest.com/pin/706009679102941784/) and toned down to match the luminance of the golden meadow (`#6fa850` base, `#5c9647` mid tuft, `#38834d` emerald shadow, `#1f5c43` deep edge shade, `#c2cc4f` flower center).

## Rock / Cliff Biome variant (`terrain_atlas_rock.png`, 128×64, 16×16 cells)

- **Artist:** HNDSM_Valentine (Grassland Grove pack preview)
- **Source:** [Pinterest pin 1113303971665339945](https://de.pinterest.com/pin/1113303971665339945/) (`originals/3f/a3/94/3fa394c1442d0ee42c3853a64f0be630.png`, lossless 1120×1120 5× upscale)
- **Changes:** downscaled losslessly 5× to native 224×224 pixel art, kept all 8 authentic rock/cliff grey colors unchanged (`#a7a6ae`, `#959299`, `#878186`, `#7b7377`, `#6e6367`, `#494650`, `#2d2e37`, `#15161b`), remapped the blue water background to match the game's ocean turquoise (`#8bd1d4` base, `#73adb4`/`#5f969b`/`#4f8187` shadows), and packed flat cracked stone tops, vertical cliff walls, corners, and coastal sea stacks/boulders into the shared 8×4 `16×16` layout mounted as `sources/2` in `terrain_tileset.tres`.
- **Cliff Side Wall sheet (`terrain_atlas_cliff_sides.png`, 128×96, 8×6 `16×16` cells, `sources/3`):** extracted **all 48 cliff-side tiles** with **transparent backgrounds** so they layer seamlessly over Autumn Meadow, Plains, and Ocean water — including outer left/right corners, upper & lower striated cliff faces, narrow cliff pillars, inner concave cliff alcoves, recessed rock window, protruding cliff tongue tip, 2-tile sea stack columns, and small/chunky coastal boulders. Rendered on the `CliffSides` `TileMapLayer` with full collision polygons.

**Licence: unknown.** Get the artist's permission, or replace the sprites, before publishing this project or redistributing the assets.
