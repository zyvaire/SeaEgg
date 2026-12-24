# Two players on the final scripts

24 December 2026. `tools/TestTwoPlayers.luau`: one Studio server and two real clients, driven by script, with **test storage**. No live or development save was touched. **26 of 26 checks passed.** The first run gave 21 of 23: one hatch spot was blocked by a giant, and living creatures were counted as leftover effects. Both were mistakes in the test. Three stricter checks were added and everything was run again.

| Check | Result |
|---|---|
| Own reef for each player, test storage in use | Pass |
| Two players steal one egg | One gets it, the other gets nothing |
| Escape with an egg | Saved in the bag |
| Caught by a guardian | Egg lost, bag unchanged, free to swim |
| Place another player's egg | Refused |
| Both hatch at once | Pass, one creature each |
| Large and Titanic eggs | Pass |
| Creatures living in two reefs, seen by both | 4 and 4 |
| Pick up another's creature, or collect from it | Refused, no Shells |
| Collect from your own | 427 to 469 Shells |
| Pick up and put back | Pass |
| Seventh creature in a full reef | Refused, nothing lost |
| Stealing with a full bag | Refused |
| Any item in two bags | None, checked twice |
| Leave while carrying | The nest still has 3 eggs |
| Leave with creatures out | They go too |
| Rejoin after placing | 6 of 6 in the same spots |
| Rejoin after collecting | No Shells lost, none doubled |
| Both see them again | 9 |
| Leave during a hatch | One creature, no egg left, nothing doubled |
| Leftover effects | None |
| Everyone can still swim | Pass |

- **Rejoining is partly simulated.** A Studio test client never comes back as the same player, so the stored record of the one who left was given to a new client. The real loading code reads it.
- Script errors: 0. Studio wrote 36 notes, all "No asset content representation found" about versions of our pictures. The pictures were shown.
- Not covered: more than two real players, real internet delay, real saving.

## Other automatic tests, on a Play server with test storage

| Test | Result |
|---|---|
| `CheckReefRoutes` | PASS, 14,400 samples |
| `TestPlayerData` | 51 of 51 |
| `TestReefLayouts`, 3 x 1,000 reefs | PASS, nothing lost, doubled or moved |

`CheckExoticStorage` was not run: it writes to a real test store, and nothing about saving changed.
