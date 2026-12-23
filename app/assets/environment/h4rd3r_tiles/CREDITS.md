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
