# Progression

How Shells, upgrades and the first steps work. Task 12L, 24 December 2026. **On trial: Studio only.**

## The loop

Find a guardian → steal → swim home → place the egg → it hatches at once → place the creature → it earns → swim past to collect → buy an upgrade → dare a harder guardian. No waiting timers, no Robux, and the first hatch costs nothing.

## Where things are

| | Where |
|---|---|
| Levels, values, prices, needs, version | `UpgradeConfig` |
| Steps for new players | `GuideConfig` |
| Buying, checked by the server | `UpgradeService`, remote `BuyUpgrade` |
| Progress of the steps, on the server | `GuideService` |
| Panel, steps, balance | `UpgradePanel`, `GuideView`, `ShellHud` |
| Saved data | sections `upgrades` and `guide` in `ProfileSchema`. The save version did not change |

## Switches

| Switch | Effect |
|---|---|
| `UpgradeConfig.TrialOn = false` | Everything off, also in Studio. Bought levels stay saved |
| Not in Studio | Always off: nothing to buy, six creatures, no steps |
| Workspace `SeaEggUpgrades = false` | Off for one test |
| Workspace `SeaEggPriceScale` | All prices times this, Studio only |
| Workspace `SeaEggCapacity` | Forces the room, Studio only |

To let real players have it, `UpgradeConfig.on()` has to be changed on purpose. Nobody should do that before the review.

## How a purchase is checked

The client sends only the name of the upgrade and the level it sees. The server decides all the rest: is it switched on, is the player quick-firing, is that still their level, are their hands free, are they at **their own** station, is there another level, is it unlocked, can they pay. Shells and level change in the same step and are saved in the same record, so one never arrives without the other.

## Swim Speed

Measured in Studio with the real key held down:

| Level | Studs a second | 143 studs from standing still |
|---:|---:|---:|
| 0 | 22.0 | 6.52 s |
| 5 | 24.2 | |
| 10 | 26.4 | 5.37 s |

With a stolen egg in hand **only a fifth of it counts** (`CarryShare`). In full it would let a Normal egg outswim the last guardian, and the chase would be over. This is a decision of this task and is easy to change. No guardian was changed.

## Carry Strength

It takes away part of the slowdown that was already there. Nothing got slower and no egg is forbidden. Studs a second with an egg:

| Egg | No upgrades | Swim 2, Carry 1 | Swim 5, Carry 5 | All bought |
|---|---:|---:|---:|---:|
| Small | 20.9 | 21.1 | 21.3 | 21.7 |
| Normal | 18.7 | 19.0 | 19.7 | 20.1 |
| Large | 17.6 | 18.1 | 19.5 | 19.9 |
| Huge | 16.5 | 17.1 | 19.4 | 19.7 |
| Titanic | 15.4 | 16.2 | 19.1 | 19.4 |

This table is calculated. The chases below were really swum, once each, by a script on a good line. A person will do worse.

| Guardian | Egg | No upgrades | All bought |
|---|---|---|---|
| Ember Lion | Normal | Safe after 13.2 s, 11 studs apart | Safe after 11.6 s, 16 apart |
| King Puffer | Normal | Safe, 11.6 s, 28 | Safe, 10.8 s, 33 |
| Moon Manta | Normal | Safe, 15.6 s, 16 | Safe, 14.5 s, 32 |
| Ember Lion | Titanic | Safe, 17.3 s, 9 | Safe, 13.6 s, 9 |
| King Puffer | Titanic | **Caught** just before the line | Safe, 11.3 s, 33 |
| Moon Manta | Titanic | **Caught** after 6.1 s | Safe, 15.1 s, 27 |

So a beginner can bring home even a Titanic egg from the first guardian, and upgrades open the other two. **Risk:** with everything bought, King Puffer and Moon Manta stay about 30 studs behind a good swimmer. If that feels too easy, lower `CarryShare` first.

## Reef Room

6, 8, 10, 12, 15 and 20 creatures. The bag is separate and still holds 40. If the room ever gets smaller, creatures that no longer fit go to the bag; none is lost or moved elsewhere. 20 stays experimental until speed is approved.

## First steps

Eight short steps, with a marker to the next place: find a guardian, steal, swim home, place the egg, watch it hatch, place the creature, collect, visit a station. The server ends each step when the thing has really happened. Can be skipped. Anybody who already has creatures or Shells never sees it.

## What did not change

Creature income, mutation multipliers, rarity and egg chances, size chances, offline earnings, guardians, art, light and the map.

Prices: [Upgrade-Prices](Upgrade-Prices.md). Simulation: [Balance-Simulation](Balance-Simulation.md).
