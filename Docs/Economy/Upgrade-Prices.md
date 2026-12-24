# Upgrade prices, economy version 1

**Proposed, for development only.** Outside Studio nobody can buy anything. All numbers are in [`UpgradeConfig`](../../src/ReplicatedStorage/SeaEgg/UpgradeConfig.luau). Shells only, no Robux.

A price is `first × growth ^ level`, rounded to two leading digits, so the short way of writing it (`2.5M`) is exact.

## Reef Room, at the upgrade pad

Grows 7 times a level. The first six places are free.

| Level | Creatures living in the reef | Price |
|---:|---:|---:|
| 1 | 6 | free |
| 2 | 8 | 2,000 |
| 3 | 10 | 14,000 |
| 4 | 12 | 98,000 |
| 5 | 15 | 690,000 |
| 6, experimental | 20 | 4,800,000 |

Together 5,604,000.

## Swim Speed, at the trainer

Grows 2.7 times a level. 2% each.

| Level | Speed | Price |
|---:|---:|---:|
| 1 | +2% | 500 |
| 2 | +4% | 1,400 |
| 3 | +6% | 3,600 |
| 4 | +8% | 9,800 |
| 5 | +10% | 27,000 |
| 6 | +12% | 72,000 |
| 7 | +14% | 190,000 |
| 8 | +16% | 520,000 |
| 9 | +18% | 1,400,000 |
| 10 | +20% | 3,800,000 |

Together 6,024,300.

## Carry Strength, at the trainer

Grows 5 times a level. Needs Swim Speed 2 and two kinds of creature found.

| Level | Slowdown taken away, Titanic egg | Price |
|---:|---:|---:|
| 1 | 10% | 4,000 |
| 2 | 20% | 20,000 |
| 3 | 30% | 100,000 |
| 4 | 40% | 500,000 |
| 5 | 50% | 2,500,000 |

Together 3,124,000. **Everything together: 14,752,300.**

## Why these prices

- 500 is one or two good first creatures, so the first purchase comes in the first minutes.
- Growth of 2.7, 5 and 7 mixes cheap and dear steps, so there is nearly always one upgrade in sight.
- They were chosen with the [simulation](Balance-Simulation.md), not by watching players.

## Prices I would look at first

- **Beginner:** the first extra room takes 18.7 minutes against an aim of 15. 1,500 instead of 2,000 would help. Not changed, because the other players already meet the aim or come close.
- **The end:** all 20 levels are bought within 1.6 to 3.6 hours. A longer game needs more to buy, not only higher prices.
