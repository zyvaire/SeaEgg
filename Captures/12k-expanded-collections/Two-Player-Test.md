# Two players with full reefs

24 December 2026. `tools/TestTwoCollections.luau`: one Studio server and two real clients, driven by script, with **test storage**. **18 of 18 passed** in 120 seconds. After this run only client pictures and texts changed: the prompt's reach, the prompt on phones, one message.

| Check | Result |
|---|---|
| Own reef for each player, test storage | Pass |
| Two reefs filled to 20 at once | 20 and 20 |
| A 21st creature | Refused, "Full", stays in the bag |
| Both see all | 40 and 40 |
| Moving a Clownfish and a Veilwing | The other player sees them at the new spot and turn |
| Move, store or place another's creature | All refused, Shells unchanged |
| Collect from your own | Paid once |
| 540 fast random requests from each player | 18 and 24 accepted, nothing lost or doubled |
| Hatch into a full reef | Creature kept |
| Leave | Creatures go too |
| Move one and leave at once, come back in another reef | 22 of 22 identical, new spot included |
| Leave while moving | 22 of 22 identical |
| Leave during a hatch | Creature kept, no egg left |
| 20 placed, then the limit goes back to six | 6 placed, all 23 still owned |
| Larger limit again | All owned |
| Any item in two bags | None |

- **Coming back is partly simulated.** A Studio test client never returns as the same player, so the stored record of the one who left was given to a new client. The real loading code reads it.
- Leaving while carrying an egg was tested in [12J](../12j-performance-scalability/Two-Player-Test.md). That code did not change and was not run again.
- One player alone also sent wrong ids, other people's ids, endless and missing numbers and spots outside the reef: all refused. Of 20 equal requests at once, one was accepted.
