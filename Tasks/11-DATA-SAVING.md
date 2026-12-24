TASK 11 — PERMANENT DATA SAVING AND OFFLINE EARNINGS

Project: SeaEgg
Repository: zyvaire/SeaEgg
Starting branch: task/10-creature-income
Current development place: Version 105
Rollback point: Version 105

WORKING RULES

Work as a SINGLE agent.
No swarming or subagents.
Be efficient with token usage.
Inspect only relevant files and dependencies.
Avoid unnecessary repeated screenshots and tests.

Read PROGRESS.md, CLAUDE.md and the existing inventory,
economy, creature placement and income services.

Create a new branch:
task/11-data-saving

OBJECTIVE

Implement reliable permanent player data saving,
loading, recovery and offline earnings.

Players must be able to leave the game and return
with their progress intact.

This system must be expandable for future updates.

Preserve all existing gameplay systems.

--------------------------------------------------
1. PLAYER DATA ARCHITECTURE
--------------------------------------------------

Create a centralized server-side player data service.

Use Roblox DataStoreService with a reliable session
locking implementation or an established, reviewed
profile management library.

Keep each player's related persistent data together
in one versioned profile keyed by their UserId.

Persist:

- Shell balance
- Uncollected creature earnings
- Fractional earnings
- All owned creatures
- All secured unhatched eggs
- Unique item IDs
- Species
- Rarity
- Mutations
- Size
- Weight
- Creature levels
- Creature placement
- Inventory ordering
- Persistent hotbar assignments, if supported
- First join timestamp
- Last accounted earnings timestamp
- Data schema version

Prepare the architecture for future:

- Swimming speed
- Training progression
- Rebirths
- Base upgrades
- Inventory upgrades
- Creature index discoveries
- Equipped trails
- Player settings
- Quests
- Premium entitlements
- Additional currencies

Do not implement those future gameplay systems yet.

Do not save temporary gameplay states such as
guardian aggression, loose wild eggs, or unsecured
stolen eggs.

--------------------------------------------------
2. INTEGRATE EXISTING SERVICES
--------------------------------------------------

Reuse and review the existing:

- InventoryService.export and import
- EconomyService.export and import
- CreatureIncomeService.export and import

Do not create competing inventory or economy systems.

Ensure these services synchronize correctly.

Load inventory first, then economy, then income.

Ensure the player's base is assigned before restoring
placed creatures.

Prevent duplicate income, duplicate inventory entries
and duplicate creature models during loading.

Recalculate income from trusted server configuration.

Never trust client-supplied saved values.

--------------------------------------------------
3. RESTORE SANCTUARY PLACEMENTS
--------------------------------------------------

Players can receive a different plot when they rejoin.

Save creature positions and rotations relative to
their personal plot's placement origin.

Never depend on fixed world coordinates.

When players rejoin:

- Assign their available sanctuary.
- Restore their inventory.
- Restore their placed creatures.
- Restore their previous arrangement.
- Restore outstanding earnings.
- Restart normal income generation.
- Restore their currency HUD.

Validate all placements against current plot bounds.

If a previous placement becomes invalid, preserve the
creature safely in inventory or a recovery area.

Never delete a creature because its position is invalid
or the inventory is full.

--------------------------------------------------
4. RELIABLE AUTOMATIC SAVING
--------------------------------------------------

Implement:

- Periodic autosaving, approximately every 90 seconds.
- Staggered saves between players.
- Saving when players leave.
- Safe shutdown saving through BindToClose.
- Dirty-state tracking.
- DataStore request budget awareness.
- Bounded retries with exponential backoff and jitter.
- Session ownership protection.
- Protection against concurrent profile loading.
- Safe release of session locks.
- Profile schema migrations.

Use UpdateAsync appropriately for atomic updates.

Prevent older server sessions from overwriting newer
player progress.

Do not write to DataStore every time a creature earns
or collects currency.

Capture a consistent snapshot of inventory, balance
and earnings before any asynchronous save.

Ensure existing PlayerRemoving cleanup cannot erase
the data before the save snapshot is captured.

--------------------------------------------------
5. DATA LOSS PROTECTION
--------------------------------------------------

This is critical.

If player data fails to load:

- Never overwrite existing data with a blank profile.
- Never grant access to normal gameplay using
  unconfirmed default data.
- Display a clear loading or retry message.
- Retry safely.
- If recovery fails, disconnect the player safely
  with an appropriate message.

Handle:

- Unexpected server shutdown.
- Player disconnects during loading.
- Rapid leaving and rejoining.
- Concurrent sessions.
- DataStore throttling.
- Invalid or corrupted records.
- Missing configuration entries.
- Older data versions.
- Duplicate item IDs.
- Interrupted hatch sequences.

Preserve recoverable data.

Document an owner-only recovery procedure using
available DataStore versions and backups.

Never expose recovery functionality to normal players.

--------------------------------------------------
6. OFFLINE EARNINGS
--------------------------------------------------

Implement configurable offline creature earnings.

Initial balance settings:

- Offline multiplier: 25% of normal income.
- Maximum offline earning duration: 8 hours.
- Minimum absence for welcome-back popup: 5 minutes.

Keep these values in a central configuration file.

Only creatures actively placed at the time of the
player's last saved state should earn offline income.

Creatures stored in inventory earn nothing.

Calculate using trusted server timestamps.

Example:

Player earns 100 Shells per second.
Player leaves for 1 hour.

100 × 3,600 × 0.25 = 90,000 offline Shells.

Requirements:

- Preserve existing uncollected earnings separately.
- Prevent negative elapsed time.
- Cap excessive elapsed time.
- Prevent repeated claims through rapid rejoining.
- Prevent offline and online earnings overlapping.
- Apply the offline award exactly once using a
  durable, atomic profile update.
- Do not rely on a client claim request.
- Do not discard excess value at the wallet limit.

Credit the offline reward automatically when the
profile loads successfully.

The welcome-back button simply acknowledges the
reward already granted.

--------------------------------------------------
7. PREMIUM WELCOME-BACK INTERFACE
--------------------------------------------------

Create an attractive underwater-themed welcome-back
popup.

Example layout:

WELCOME BACK!

Your creatures earned Shells
while you were away!

[Large golden seashell icon]

+90,000

Time away: 1h 00m
Offline income: 25%

[ COLLECT ]

Use the existing SeaEgg UI style.

Visual direction:

- Deep navy glass background.
- Rounded corners.
- Turquoise illuminated border.
- Golden currency highlights.
- Soft underwater light effects.
- Small drifting bubbles.
- Clean readable typography.
- Smooth entrance animation.
- Satisfying acknowledgement animation.

When the player presses COLLECT:

- Shell icons travel towards the currency HUD.
- Play existing collection sound effects.
- Animate the counter appropriately.
- Close the popup smoothly.

Do not award the currency a second time.

Keep the interface responsive on mobile and desktop.

Respect Reduced Motion.

Do not show the popup to first-time players or
players with zero offline earnings.

--------------------------------------------------
8. LOADING EXPERIENCE
--------------------------------------------------

Implement a clean loading state while player data
and sanctuary ownership are being prepared.

Use concise status messages such as:

- Diving into the ocean...
- Restoring your sanctuary...
- Gathering your creatures...
- Ready to swim!

Avoid artificial delays.

Prevent players from interacting with gameplay
systems before their profile is ready.

Do not briefly display incorrect zero balances or
empty inventories during loading.

Provide an appropriate retry state if loading
takes longer than expected.

--------------------------------------------------
9. SMALL TASK 10 FIXES
--------------------------------------------------

Address the following issues identified during review:

- The portrait mobile DIVE button overlaps the bag.
- Ensure balance limits cannot silently destroy
  outstanding creature earnings.
- Ensure crowded creature labels remain readable.

Keep these fixes focused.

Do not redesign the entire interface.

--------------------------------------------------
10. STUDIO AND PRODUCTION SAFETY
--------------------------------------------------

Use a separate development DataStore namespace.

Never test against live production player data.

Provide an isolated mock storage adapter for local
testing if Studio API access is unavailable.

Clearly distinguish mock storage tests from real
DataStore tests.

Do not enable production API access, publish the
game or modify unrelated experience settings.

If Studio configuration requires owner interaction,
explain the exact setting needed while completing
all other available work.

--------------------------------------------------
11. REQUIRED TESTING
--------------------------------------------------

Verify the following:

1. Brand-new player receives correct defaults.
2. Existing player loads successfully.
3. Shell balance survives leaving and rejoining.
4. Creatures survive leaving and rejoining.
5. Secured eggs survive leaving and rejoining.
6. Mutations, sizes and weights remain identical.
7. Creature placements restore on a different plot.
8. Uncollected earnings restore correctly.
9. Inventory creatures earn no offline income.
10. Offline earnings calculate correctly.
11. Eight-hour offline cap works.
12. Rapid rejoining cannot duplicate rewards.
13. Repeated loading cannot duplicate creatures.
14. Failed loading cannot overwrite existing data.
15. Simulated saving failure retries correctly.
16. Concurrent session protection works.
17. Player leaving during loading is handled.
18. Server shutdown saving works.
19. Respawning preserves all progress.
20. Existing stealing and hatching still work.

Use deterministic test clocks for offline income
testing instead of waiting for hours.

Test two separate players where available.

Run focused automated tests for data integrity.

Do not claim any test passed unless it was actually
performed.

--------------------------------------------------
12. DELIVERY
--------------------------------------------------

Provide:

- Summary of the saving architecture.
- Complete list of persisted player data.
- DataStore configuration and namespace.
- Offline earnings calculations.
- Test results with pass, fail and untested statuses.
- Screenshot of the loading interface.
- Screenshot of the welcome-back interface.
- Evidence of inventory and currency restoration.
- Known limitations.
- Instructions for recovering corrupted data.
- Any required custom UI artwork from ChatGPT.

Update PROGRESS.md and src/INSTALL.md.

Save the development place as a new version.

Preserve version 105 as our rollback point.

Commit and push everything to GitHub.

Open a pull request against task/10-creature-income.

Provide the pull request link for ChatGPT review.

Do not merge.
Do not publish.
Do not begin Task 12.
Do not use subagents.

Prioritize data integrity, reliability and efficient
implementation.

Begin Task 11 now.
