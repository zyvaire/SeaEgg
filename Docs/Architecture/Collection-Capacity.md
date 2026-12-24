# Collection capacity

## How it worked before Task 12K (development version 280, the rollback point)

### The limit of six

One number, `ReefConfig.ActiveCreatures = 6`, was the limit for every player. It was a starting value for the design. Nothing technical needed it, and it was not tied to a purchase, a game pass, an upgrade or progress; a comment only said that upgrades would raise it one day. It was never written into a saved profile.

Every place that knew about six:

| Where | What it did |
| --- | --- |
| `ReefConfig.ActiveCreatures` | The number itself |
| `InventoryService.import` | Copied it into the player's state as `capacity` and sent that to the client |
| `InventoryService.capacity` | Gave it to the server's placement check |
| `PlacementService.place` | Refused with "Full" at the limit |
| `PlacementService.settle` | On loading, moved creatures over the limit to the bag |
| `Hotbar` | Showed `Reef n/6`; started with 6 until the first state arrived |
| `Placement` (client) | Turned the preview red at the limit |
| `CollectRings.MAX = 8` | Drew at most eight collecting rings: "a full reef plus two at a neighbour's" |
| `BaseLayout.Creatures` | Six example spots, used only by the Studio preview of a base |
| `tools/TestReefLayouts`, `tools/TestTwoPlayers` | Tests written for six |

`ReefConfig.HotbarSlots` is also 6. That is the number of hotbar cells and has nothing to do with the reef.

### Five different numbers

| | Limit | Where |
| --- | --- | --- |
| Owned | bag + reef | `ProfileSchema` list of items |
| Stored | 40 (`InventorySlots`); placed creatures do not count | `InventoryService` |
| Placed | 6 | `ReefConfig.ActiveCreatures` |
| Earning | every placed creature, and no other | `CreatureIncomeService` |
| Drawn | decided on each client by distance and graphics level | `CreatureDetail`, `ExoticView` |

### Placing

- Already free: any spot on the sand, turned in steps of 45 degrees. There were no slots, stands or cages.
- Every creature took a **circle** as wide as its longest side, whatever way it faced. A giant took a circle of 5 studs for its mooring and one of the swimming lanes in the water above.
- The client drew the preview; the server checked everything again with the same rules (`PlacementRules`).
- To move a creature its owner had to pick it up into the bag and place it again. With a full bag this was refused.
- There was no way to cancel except by choosing another hotbar cell.

### Saving

Each creature is saved with its id, species, rarity, mutation, size, weight and `placement = { x, z, yaw, lane }`, measured from the middle of its own reef's gate. That is why a collection already came back correctly on a different plot. The schema is version 1.

## How it works now

### The limit

`ReefCapacity.limit()` is the only place that decides. Everything else asks it.

| Where | Limit |
|---|---:|
| Outside Studio, so every real player | **6**, unchanged (`ReefConfig.ActiveCreatures`) |
| In Studio | **20** (`ReefCapacity.Trial`) |
| In Studio with the Workspace attribute `SeaEggCapacity` | Any number from 1 to 30 (`ReefCapacity.Most`) |

- To go back, set `ReefCapacity.TrialOn = false`. Creatures over the limit then wait in the bag at the next visit. Tested: none is lost.
- No purchase, upgrade or progress gives more places, and none was skipped.
- 20 is a limit, not a promise. Large bodies fill the sand or the water sooner.
- `CollectRings` no longer stops at eight rings.

### How much room a creature takes

Small ones no longer take a full circle. Each species has its own half width and half length (`CreatureConfig.body`), measured from its approved model with the movement of fins, wings and tail, then enlarged by its size. The result is a shape like a pill that turns with the creature. The server and the preview use the same rule.

Creatures that fit in one empty reef, spots chosen at random:

| Size | Before | Now |
|---|---:|---:|
| Small | 282 | 370 |
| Normal | 191 | 247 |
| Large | 117 | 154 |
| Huge | 73 | 94 |
| Titanic | 40 | 50 |
| Mixed | 198 | 259 |

So 20 always fits on the sand. The limit is there for speed and the economy, not for room.

**Giants** (Tidecrown, Lunara, Riftfang, Veilwing) use the sand only for a mooring, and swim in lanes above it. The water is what runs out:

| In one reef | Small | Normal | Large | Huge | Titanic |
|---|---:|---:|---:|---:|---:|
| Riftfang or Veilwing only | 8 | 4 | 2 | 2 | 2 |
| Tidecrown only | 8 | 8 | 8 | 4 | 4 |
| Lunara only | 8 | 2 | 2 | 2 | 2 |
| Kinds mixed | 10 | 7 | 3 | 3 | 3 |

One too many is refused with "The giants here leave no open water for one this big. Store one of them first". Nothing is ever made smaller to fit.

### Placing, moving and storing

| | Mouse and keyboard | Touch | Controller |
|---|---|---|---|
| Choose the spot | Point at the sand | Drag it, or tap the sand | Look at the sand |
| Turn | R | TURN | D-pad left, right |
| Confirm | Click | PLACE | A |
| Cancel | Q | CANCEL | B |
| Move a placed creature | Hold E | Hold the MOVE prompt | Hold Y |
| Store it while moving | F | STORE | Y |

- The preview is the approved model, slightly see-through, with a thin outline of the room it takes and an arrow for its front. Green fits. Red does not, and the text says why.
- **Moving no longer goes through the bag**, so it works with a full bag. Until it is confirmed the creature stays where it was. Cancel changes nothing. Its identity, unpaid Shells and level stay.
- Only one creature has a prompt: the one pointed at. Tested in a reef of 20: right for 20 of 20.
- On a phone the MOVE prompt is hidden while the placing buttons are out.

### What the server checks

A new RemoteFunction, `MoveCreature(id, x, z, yaw)`. The client only asks. The server checks ownership, that the numbers are real numbers, that the player is in their own reef and near enough, the edge, gate, stations, coral, other creatures, water for giants, and how often it is asked. Placing and storing go through the same checks as before.

### Hatching when the reef is full

A placed egg hatches at once, as before, and does not count against the limit. Its creature always goes into the owner's bag and hands first, also when the bag is full. So a crowded reef can never cost a creature. Then the owner chooses its spot. Rolls and chances are untouched.

### Saving

**The schema did not change.** A creature still has `placement = { x, z, yaw, lane }`, measured from its own reef's gate, so it returns correctly in any reef. Old profiles with six load as before. Bad or outdated spots are moved to a free one or to the bag, never deleted.

`TestReefLayouts` loaded 3,300 made-up reefs, among them old, broken and overfull ones: none lost, none doubled, none touching.

## Which limit to give real players

| | Recommended | Why |
|---|---:|---|
| Today | 6 | Shells buy nothing yet, so prices cannot be judged |
| First step, once Shells have prices | **10** | Eight reefs with 10 stay inside 660,000 triangles on the swim home (654,000) |
| When the light creature art is in | **20** | Eight reefs with 20 reach 677,000 today and hide some far creatures |

30 ran at 60 frames a second on the test PC, but it is a stress test only.
See [the economy report](Collection-Economy-Impact.md), [the measurements](../../Captures/12k-expanded-collections/Measurements.md) and [the art that is needed](../ArtDirection/Creature-LOD-Requirements.md).
