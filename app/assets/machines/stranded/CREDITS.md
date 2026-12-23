# Machine sprites

- **Artist:** Penusbmic
- **Pack:** [Stranded Factory Pack](https://penusbmic.itch.io/stranded-factory-pack)
- **Source:** extracted from `stranded_sprites.zip` in the repository root (originally from the pack's animated preview GIF, 38 frames at 60 ms each)
- **Changes:** native 1× horizontal sprite strips and matching Godot `SpriteFrames` resources created at `16.6667` fps (60 ms per frame)

**Licence: paid pack.** Check the licence and purchase/get permission before publishing this project or redistributing the assets.

## Sheet layout

- `machines/` holds the horizontal animation strips with solid drop shadows.
- `machines_no_shadow/` holds the matching shadowless strips.
- Machine cells are 32×32 px; the 16×16 floor tile starts at `(8, 16)`.
- Conveyors (`conveyor_up`, `conveyor_left`) and `transporter_pad` use 16×16 px cells.
- `quarry_green` animations are palette-swapped from `quarry_gold`.
- `quarry_green_blocked` has the area hidden behind a rock filled in from `quarry_gold`.
