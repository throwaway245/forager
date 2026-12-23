# Character sprites

- **Artist:** SnowHex
- **Pack:** [Pixel Plains](https://snowhex.itch.io/pixel-plains)
- **Source:** the pack's animated preview, [found on Pinterest](https://de.pinterest.com/pin/819162619753623867/)
- **Changes:** scaled back to native resolution, background removed, frames arranged on a sheet

The pack page allows use and modification in commercial and non-commercial projects **with credit**. It forbids reselling, repackaging or redistributing the assets, even modified. The game must credit SnowHex when it is released.

## Sheet layout

`character.png` has 40×24 px cells. The feet rest on y = 22 and the character is centred on x = 20.

| Row | Animation | Frames |
|---|---|---|
| 0 | idle | 3 |
| 1 | run | 4 |
| 2 | hurt | 1 |
| 3 | sit | 1 |
| 4 | death | 9 |
| 5 | knockback_death | 10 |

`character_frames.tres` defines the frame order and timing.

## Taller version

`character_tall.png` is a modified version made for this project. Nothing is redrawn: every frame is the original with one body row and one leg row copied, which makes the character two pixels taller. In the lying poses, columns are copied instead, and the sitting pose has both extra rows in the body. The licence and credit are the same, and so are the layout and timing.
