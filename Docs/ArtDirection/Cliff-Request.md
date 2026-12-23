# Artist request: recoloured cliffs

Approved by the owner as the next art job, 2026-12-23. The artist makes and approves the colours. Nothing here has been made or placed yet.

## The problem

The big cliffs (`Bluff1`, `Bluff2`, `Bluff3` from Habitats 03) are all strong blue with near-white tops. There are 58 copies in the reef, so they fill most of the skyline. The home reference mixes slate, terracotta and purple rock with warm sandstone tops.

- Target: `Docs/ArtDirection/References/2-home-reef.jpg`
- Now: `Captures/12g-ocean-overhaul/boards/01-home-wide.jpg`

## What to make

**No new models.** Three new palette pictures, used on the three cliffs we already have. Tested in Studio on 2026-12-23: a copy of `Bluff1` took a different palette picture and changed colour, with the same mesh.

| File | Look |
|---|---|
| `Palette-Slate.png` | Grey-violet slate, warm sandstone tops. The most common one |
| `Palette-Terracotta.png` | Terracotta and dusty rose bands between slate, sandstone tops |
| `Palette-Purple.png` | Muted purple rock, paler sandstone tops |

## How

Start from `Models/Habitats03/Palette.png`: 256 x 256, 8 x 8 flat squares of 32 pixels. The same colours are the list `P` in `Art/Habitats-03/build.py`. Change only the seven rock squares marked below and leave the other 57 exactly as they are, because they colour the coral and blossom growing on the cliffs.

Squares are counted from 0, starting at the **bottom left** of the picture, going right and then up.

| Square | Row from bottom, column | Now | Part of the cliff |
|---:|---|---|---|
| 41 | 6, 2 | #233575 | Lowest rock, darkest |
| 42 | 6, 3 | #3549A6 | Main rock |
| 43 | 6, 4 | #5366C5 | Lighter rock |
| 44 | 6, 5 | #7480EC | Not used by the cliffs. Leave it |
| 45 | 6, 6 | #9157CB | Thin band |
| 46 | 6, 7 | #B574D3 | Thin band |
| 50 | 7, 3 | #D4B79D | Edge under the top |
| 51 | 7, 4 | #F3D7BA | Top |

So seven squares change: 41, 42, 43, 45, 46, 50 and 51. In `Palette-Terracotta.png` the terracotta belongs in 45 and 46, and may also go in 43.

Points read from the reference, as a starting point only: sandstone top #F3CC94, shaded top #D3A87D, dark slate #293459, terracotta in shade #A34E68.

The game's water light makes everything bluer. Sandstone tops of #F3D7BA already look almost white in the game, so go warmer and darker than looks right in Blender.

## Please deliver

1. The three PNG files, 256 x 256, hard edges, no smoothing.
2. One render of the three cliffs in each palette, side by side.
3. The seven colours used in each, as text.

## Limits

- Same meshes, names, sizes and pivots. If a mesh does have to change, stay at or under its triangles now: 9,430, 8,108 and 8,108.
- No surface detail pictures and no gradients.

## What happens after delivery

1. The three pictures are uploaded once, after the owner agrees.
2. Every cliff gets one of the palettes in `tools/BuildReefArt.luau`, so that neighbours differ. The 26 older `Cliff1` to `Cliff8` copies can be tried with them too; which squares those use has not been checked.
3. Colours, frame rate and memory are measured again against version 241, from the same cameras. Three more pictures of 256 x 256 should cost very little, but copies with different pictures cannot be drawn together, so draw calls may rise.

## Addition after Task 12I: square 44 and the sand shelves

The three delivered palettes are now also on the older cliffs, the boulders and the hanging islands. Their models were checked square by square. One square is still blue there, and the `Sand` shelves have two squares of their own.

Wanted: the same three PNG files, with these squares changed too. All other squares stay as delivered.

| Square | Row, column | Now | Used on | Slate | Terracotta | Purple |
|---:|---|---|---|---|---|---|
| 44 | 6, 5 | #7480EC | `Cliff1` to `Cliff8` (4 to 7% of the surface), `Rock01` to `Rock12` (6 to 9%), islands (4%) | Between #696685 and #795977 | Between #965463 and #A24852 | Between #795994 and #905682 |
| 48 | 7, 1 | White | Tops of `Sand1` to `Sand6` | About #ECB573 | About #EFA961 | About #EEBF88 |
| 52 | 7, 5 | #FFF2D1 | Sides of `Sand1` to `Sand6` | About #C78C5C | About #C17C51 | About #C99472 |

The colours are starting points read from the delivered palettes. **Check squares 48 and 52 against the coral first**: if any coral uses them, leave them and say so. Only four `Sand` shelves are left, beside King Puffer, so 44 is the one that matters.

After delivery: three uploads with the owner's consent, and three numbers in `tools/BuildReefArt.luau`.
