# Steal a Sea Egg | Art direction and first playable reef

Use this alongside CLAUDE.md. Keep the game's code and design documents in sync. Preserve working systems. Never publish as part of an art pass.

## What the player should see

From a personal reef, look past a pair of turquoise rope posts toward a broken coral arch. Through its gap, see the round silhouette of a sleeping pufferfish and three eggs. Beyond them, tall kelp bends across the brighter blue water. Turn around from the nest and the amber pearl suspended over the sanctuary arch immediately says home.

This is a proposed scene to playtest. The underwater concept supplied by the owner guides the palette, light, creature expression and materials. Its tiny labels and duplicated controls are not UI specifications. Use original meshes, patterns, icons and layouts.

## Fixed world rules

- Swim everywhere, including the sanctuary and shops. No walking, running, surfacing, oxygen countdown or compulsory descent.
- The ocean stretches straight along positive Z. Home lies toward negative Z. The player can ascend or descend freely. A player who only steers horizontally should be able to complete the first trip.
- Keep a single movement controller. Visual changes never reset velocity or the camera.
- Existing planning dimensions are 400 × 350 studs for home, 300 × 300 for each zone and 100 studs of swim height. Test proportions before building permanent geometry. Measure travel time at actual starting and upgraded speeds.

## First commission

Build one representative sanctuary plot, the entrance to Coral Reef, one functioning guardian encounter if gameplay exists, and the silhouette of the next kelp zone. Reserve space for the remaining plots. Keep the other biomes out of scope. If swimming or interactions do not exist, use clearly labelled test stand-ins and report what cannot yet be tested.

### Pass 1 • Shape and navigation

1. Inspect the Studio place, movement controller, camera, environment settings and existing art. Record what already works. Isolate new work under a named model and make the pass reversible.
2. Use plain shapes first. Place a home arch behind the safe line, a low scalloped rock ledge to the left of the outbound route and a tall broken arch on the right. Offset the nest toward the arch, visible through the gap. Keep a wide central escape lane. Give the arch a second way through.
3. Try a guardian roughly four diver lengths across. Position the face toward the interaction point. One hero egg and two smaller eggs should read separately against a quiet sand patch. Keep the pickup prompt off the face.
4. Switch off labels. Swim out, circle the nest, turn toward home and swim back. Check low, middle and high routes. Fix framing, occlusion, camera clipping and scale before decoration. If running this pass only, stop here.

### Pass 2 • Original environment kit

- Make three recognisably different limestone shapes, one broken arch, two fan coral silhouettes, one tube sponge family, a ribbon kelp, a clam incubator and a distinctive braided rope post. Reuse meshes, vary orientation and scale within a family. Avoid identical repeating groups.
- Build clusters around rock seams and sheltered pockets. Give each cluster one dominant shape, two supporting masses and small accents. Leave open stretches of rippled sand. No uniformly random scatter.
- Sand is warm and pale. Distant stone is muted blue-green. Use lavender and salmon on living coral. Turquoise rope marks personal plots. Give the amber home beacon a split-shell shape so its meaning survives colour loss.
- Guardian identity comes from silhouette. The puffer has a pear-shaped resting body, paddle fins and short folded spines. On alert, fins spread, cheeks expand and the spines fan out before it lunges. The hatchling repeats the cheek markings and has tiny fins.
- Keep the camera side of the sanctuary low. Group large pets near the rear, small swimmers in front, with a clear path to the clam. Never put an opaque sign between the player and the main interaction.

### Pass 3 • Light, water and motion

- Start with neutral light. Check silhouettes and surface contrast first. Add bright upper water, a slightly deeper cyan distance and soft separation at the sand. Keep warm shell interiors readable.
- Test soft moving patches of light on a small area of sand. Add a few sparse bubbles near vents, a slow sway in grouped kelp and occasional fish crossing behind the guardian. Leave the egg outline clean.
- Avoid whole-screen blur, uniform blue tint, dense full-screen particles and glow on ordinary props. Reserve the strongest brief highlight for a cracking egg. Check that navigation works with expensive effects disabled.
- Blend environment changes locally per player. Use one shared transition system and smoothly reverse on a turn. Test two clients on opposite sides of the boundary. If using Terrain water, inspect its existing underwater effects before adding more.
- Keep decorative meshes out of movement and camera collision where appropriate. Test simplified collision on the arch and rocks. Check streamed-in geometry on the fastest return route.

### Pass 4 • Interface and play

- At home, show balances, collection access and one relevant nearby prompt. Collapse detailed income labels until a pet is selected. Avoid duplicated buttons.
- During a chase, show a home bearing, distance to safety and a drop action separated from movement controls. Keep the carried egg below the central sightline. Use shape, sound and movement as well as colour for danger.
- At hatching, let the shell and creature take centre stage. Reveal the name and rarity after the silhouette appears. Allow repeat players to skip the reveal.

## Review at the end of every pass

Capture these views from the real gameplay camera. Use matched before and after frames. If capture is unavailable, give exact camera positions and list missing evidence. Never substitute generated concept art for test evidence.

| Frame | What should be obvious | First fix if it fails |
|---|---|---|
| Spawn, facing out | Where to swim and what lies beyond | Lower foreground props or widen the arch gap |
| Reef at half distance | Guardian, nest and route around it | Separate overlapping silhouettes |
| Pickup, looking across the nest | Which egg is selected and when danger begins | Move prompt or guardian head |
| Escape with largest egg | Home and the next obstacle | Lower carry pose or shift camera |
| Sanctuary with several pets | Which clam is free and where to approach | Reposition pets and hide idle labels |
| Reef to kelp and back | Distinct regions without a visible flash | Smooth the transition or adjust landmark spacing |

Review on a phone-sized landscape viewport, then on a real phone when available. Test low graphics, highest intended speed, respawn and two clients. Record device, quality, observed frame rate and any stutter. A first proposed performance target is steady 30 FPS on a chosen lower-end phone. Studio emulation alone cannot establish that.

Ask a new player to reach a nest and return without coaching. Note the first hesitation. Change one thing and retest. When improving a confusing scene, remove or move competing detail before adding a marker.

## Handoff

Record changed instances, scripts, test results, screenshots, missing assets, known issues and the single highest-priority next change in PROGRESS.md. Do not expand the map until the first round trip works and its key views are readable.

## Reference links

- [Gameplay screenshots and zone guide](https://allthings.how/steal-an-egg-zones-every-zone-in-order-and-how-to-run-them/)
- [Roblox lighting and effects](https://create.roblox.com/docs/environment)
- [Roblox performance design](https://create.roblox.com/docs/performance-optimization/design)
- [Studio test modes](https://create.roblox.com/docs/studio/testing-modes)
