# What larger collections do to the economy

Task 12K, 24 December 2026. **Nothing was rebalanced.** Income, mutation multipliers, rarity chances, egg tables and offline income are exactly as in version 280. The larger limit works in Studio only (`ReefCapacity`); every real player still gets six.

Numbers marked **C** are calculated from the game's own tables. Nothing here comes from real players.

## How a creature earns

Shells a second = species × size × mutation, rounded to 0.01. Only creatures placed in the reef earn. Stored ones earn nothing.

| Species | Shells/s | Share of wild eggs |
|---|---:|---:|
| SunnyPuff | 2 | 40% |
| Clownfish | 4 | 25% |
| Butterflyfish | 8 | 15% |
| SeaTurtle | 15 | 10% |
| Stingray | 35 | 6% |
| RoyalPuffer | 75 | 3% |
| CrystalPuffer | 200 | 1% |
| Tidecrown, Lunara, Riftfang, Veilwing | 200 | Not in the wild yet |

| Size | × | Chance | | Mutation | × | Chance |
|---|---:|---:|---|---|---:|---:|
| Small | 0.8 | 25% | | Normal | 1 | 80% |
| Normal | 1 | 50% | | Silver | 1.5 | 10% |
| Large | 1.5 | 18% | | Golden | 2.5 | 6% |
| Huge | 3 | 6% | | Diamond | 5 | 3% |
| Titanic | 6 | 1% | | Rainbow | 10 | 0.9% |
| | | | | Abyssal | 25 | 0.1% |

- One average hatch earns 17.92 a second (C).
- The best single creature possible: 200 × 6 × 25 = **30,000 a second**.
- **Collecting:** the owner swims within the creature's radius plus 10 studs. Its whole pile is paid once, by the server.
- **Offline:** 25% of what the placed creatures earn, for at most 8 hours. It follows the number placed directly.
- **Spending:** nothing in the game costs Shells yet. So extra income cannot buy an advantage today, but it would fill wallets before the first shop opens.

## Full reefs compared (C)

| Reef | 6 placed | 10 placed | 20 placed | 30 placed |
|---|---:|---:|---:|---:|
| Average hatches | 108/s | 179/s | 358/s | 538/s |
| All CrystalPuffers or giants, Normal | 1,200/s | 2,000/s | 4,000/s | 6,000/s |
| All Titanic SunnyPuffs | 72/s | 120/s | 240/s | 360/s |
| All 200s, Titanic, Normal colour | 7,200/s | 12,000/s | 24,000/s | 36,000/s |
| All 200s, Large, Diamond | 9,000/s | 15,000/s | 30,000/s | 45,000/s |
| All 200s, Titanic, Rainbow | 72,000/s | 120,000/s | 240,000/s | 360,000/s |
| All 200s, Titanic, Abyssal: the ceiling | 180,000/s | 300,000/s | 600,000/s | 900,000/s |
| The ceiling, 8 hours offline | 1.30 billion | 2.16 billion | 4.32 billion | 6.48 billion |

Real Titanic giants are held back by the water: at most two to four of them fit in one reef. The ceilings above need twenty Titanic CrystalPuffers. Those do fit on the sand.

The largest wallet (9 quadrillion) would take about 475 years online at the ceiling with 20, instead of about 1,585 with six. There is no risk of a number overflowing.

## What a real collection would gain

The table above compares equal creatures. A real player keeps the **best** ones placed, so the extra places hold weaker creatures. Simulated 3,000 times for each row with the game's chances; the middle player is shown, in Shells a second (C):

| Eggs hatched | Best 6 | Best 10 | Best 15 | Best 20 | Best 30 | 20 against 6 |
|---:|---:|---:|---:|---:|---:|---:|
| 6 | 66 | 66 | 66 | 66 | 66 | the same |
| 20 | 222 | 255 | 275 | 286 | 286 | +29% |
| 40 | 410 | 482 | 534 | 565 | 603 | +38% |
| 100 | 792 | 981 | 1,138 | 1,236 | 1,367 | +56% |
| 200 | 1,251 | 1,588 | 1,878 | 2,082 | 2,382 | +66% |
| 500 | 2,062 | 2,748 | 3,344 | 3,798 | 4,492 | +84% |

**In plain words:** with 20 places a beginner gains nothing, a normal player earns about a third to a half more, and a very active player almost twice as much. Not 3.3 times, which is what 20 ÷ 6 suggests.

Two smaller effects:

- Creatures may stand closer together than before, so one swim collects more piles. The amount in each pile does not change.
- Moving a creature keeps its pile and does not pay it out. Storing one pays it out, as before.

## Before real players get more than six

The owner decides these. None is done.

1. Decide what Shells buy, and at what price, **with the final limit in mind**.
2. Choose between one limit for everybody and one that grows with play.
3. Decide whether offline income should count every placed creature. It is the part that grows without anybody playing.

If the total should stay where it is now, the gentlest ways are a smaller share for every creature after the sixth, or a higher price for later things. Both would be a change to live values, so neither was made.

## Going back

Set `ReefCapacity.TrialOn = false`. Studio then uses six as well. At their next visit players with more keep their first six placed; the rest wait in the bag. Tested: no creature is lost.
