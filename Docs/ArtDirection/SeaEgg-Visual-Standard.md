# SeaEgg visual standard

What new art, places and effects are checked against. The approved targets are the three pictures in `References/`. The route is `Art/Reef-02/Previews/Route.jpg`.

**Not seen:** the video `v26044gc0000dc7aovvog65leegt75cg.mp4` and the Kraken sheet were never available. Nothing here is based on them.

## Identity

Premium, stylised, low-poly underwater fantasy. Big readable shapes, clean flat facets, strong colour, a bright inviting sea. It must still look good with bloom and particles off.

## What the references show

- Stepped cliffs with pale caps and blue bands frame every view and get taller toward the edge.
- One pink landmark, seen from far away and framed by an arch.
- Open golden sand down the middle, with light moving over it. Detail sits at the sides.
- Plate coral, tubes and branches grow in clusters of mixed height, never in even rows.
- Danger is dark rock and orange glow, seen before the nest is reached.

## Palette

| Use | Colours |
|---|---|
| Water | #42E5E7 #20C4DB #087FA8 #13517F #193B70 |
| Sand and stone | #FFE8AE #F3CE8B #C79C66 #D8BA8A #718A9C |
| Coral | #FF76B7 #E74686 #FF9277 #FF772F #FFC34F #B78BFF #8149D7 #52E8BC #137A78 |
| Accents | #86FFF7 #28CCFF #A366FF #FF70D7 #FFD65C |

About 60% water and sand, 30% reef, 10% accents. The brightest light belongs to creatures, rare eggs, portals and landmarks.

## Places

1. Keep a clear lane at least 26 studs wide. The largest nest egg model is 7.5 studs.
2. A landmark is visible from the swim out. The shell gate is visible on the way back.
3. Nothing solid inside a home reef. Edge plants stay outside the usable sand.
4. Mix sizes and turns. The same model should not stand twice side by side at the same angle.
5. Decoration has no collision. Rock uses plain boxes that follow it.
6. Fish loops and guardian paths are checked again after any layout change.

## Creatures

- Outline readable at 100 studs. A face you can read. One idea nobody else has.
- Giants: about 9,000 triangles, 14 or more bones, separate glow and wing materials, three clips (rest, swim, special).
- Mutations change the material and the light, never the shape.
- The hatch shows one thing at a time: egg, opening, body, face, name.

## Blender workflow

1. The artist makes and approves the model. Code never replaces the shape.
2. Supply FBX or GLB, one palette picture, triangle counts, front direction, pivot, and a render at the game camera.
3. Keep named children for anything that moves, glows or can be dropped far away.
4. Upload once, reuse the ids, and record them in the manifest.
5. Compare in a running game against the render, not in the editor.

## Lighting and water

- `ReefLifeConfig` holds the mood of each stretch of the route. Settings are tuned there, not by hand.
- Sun brightness is about 2.45 with darker ambient light, so shadows read. Darken the ambient light before adding sun, or the sand washes out.
- Slanted sun rays (`ReefSunlight`) fade out near the camera and need at least 10 segments, or they are invisible.
- The surface bends down behind the cliffs on four leaning slopes. Never let its flat edge show.
- The light net on the sand stays faint. Bright white lines everywhere look artificial.
- The surface and far water glow evenly, so they never turn grey in shadow. Their colours are darker in the settings than on screen.
- Lava has a small, soft light. Basalt stays matte.

## Effects

Short, coloured like their owner, and never over a button. One small reef event at a time. Reduce Motion stops drifting and swaying. An effect never changes another player's camera.

## Speed

| Level | Who | What changes |
|---|---|---|
| Ultra | Desktop, quality 9 or 10 | Everything, over a longer distance |
| High | Desktop, quality 7, 8 or automatic | Everything |
| Medium | Quality 4 to 6 | Fewer light strands and fish |
| Low | Touch, or quality 1 to 3 | Short sway range, few events, plain water edge |

Target: 60 frames a second on desktop, at least 30 on phones. Keep any normal view under about 660,000 triangles. The skyline uses Roblox's lighter mesh, and deep reef pieces are not drawn from the far end of home. More draw calls cost more here than more triangles.

## Future places (direction only, none started)

| Place | Direction |
|---|---|
| Heartbloom | Pink canopy, warm sand. The current start |
| Golden Coral Gardens | Honey stone, fans, low sun |
| Crystal Caverns | Deep blue, glowing clusters, narrow light |
| Atlantic Ruins | Pale broken columns, green growth |
| Volcanic Trench | Basalt steps, lava seams, red haze |
| Frozen Abyss | White shelves, cyan ice, slow snow |
| Celestial Depths | Indigo water, star threads |
| Kraken Territory | Near black, one light source, huge shapes |

A new place reuses the mood table, builder, collision boxes and fish loops. Only its art, palette and layout tables are new.

## Acceptance checklist

- [ ] Compared side by side with its target at the same camera, in a running game
- [ ] Looks right on low graphics and on a small phone
- [ ] Lane, nests, escapes and home reefs are clear with the largest egg
- [ ] No fish or guardian passes through rock
- [ ] Buttons and names never overlap
- [ ] Frame time measured before and after, with the device or emulator named
- [ ] Ids, sizes and triangles are in the manifest
- [ ] Known differences written down
