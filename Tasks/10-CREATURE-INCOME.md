TASK 10 — CREATURE INCOME AND SHELL COLLECTION

Project: SeaEgg
Repository: zyvaire/SeaEgg
Starting branch: task/09c-tidegarden-studio
Current development place: Version 99

IMPORTANT WORKING RULES

Work as a SINGLE agent.

Do not swarm.
Do not delegate to subagents.
Do not use parallel agents.
Be efficient with token usage.
Only inspect files relevant to this task.
Avoid unnecessary repeated testing and screenshots.

Read PROGRESS.md, CLAUDE.md and the relevant existing
creature, inventory, placement and UI scripts.

Preserve all existing working systems.

Create a new branch named task/10-creature-income.

OBJECTIVE

Build a satisfying, polished creature income system
that gives players a meaningful reason to collect,
hatch and upgrade their creatures.

The gameplay loop should become:

Swim out → Steal egg → Escape → Hatch creature →
Generate Shells → Collect earnings → Repeat.

This task focuses exclusively on generating and
collecting currency.

--------------------------------------------------
1. CREATURE INCOME SYSTEM
--------------------------------------------------

Every creature actively placed in a player's
sanctuary must generate Shells automatically.

Use the existing creature configuration and income
values wherever available.

Income should respect:

- Base creature income
- Creature size multiplier
- Mutation multiplier
- Existing applicable bonuses

Calculate everything on the server.

Creatures inside inventories must not earn currency.

Each placed creature should accumulate its own
uncollected earnings.

When a creature is moved, preserve its earnings.

When a creature is returned to inventory, safely
credit outstanding earnings to its owner exactly once.

The system must support future additions including
hundreds of species without rewriting the economy.

Use efficient elapsed-time calculations.

Avoid creating an individual infinite loop or
Heartbeat connection for every creature.

--------------------------------------------------
2. PHYSICAL CURRENCY COLLECTION
--------------------------------------------------

I want collecting money to feel extremely satisfying.

Each placed creature should have a small underwater
collection area associated with its placement point.

The player swims close to their creature to collect
its accumulated Shells automatically.

No button should be required.

Collection should feel responsive and effortless.

Players should be able to swim through their
sanctuary and collect from multiple creatures
in one continuous movement.

Requirements:

- Only the owner can collect.
- Collection works while swimming.
- Use a forgiving three-dimensional collection range.
- Prevent repeated collection of the same earnings.
- No collection spam while standing still.
- Require leaving and re-entering the collection
  area before another automatic collection.
- Handle overlapping collection areas correctly.
- Preserve free creature placement.

Do not introduce large collection platforms that
ruin the natural appearance of the sanctuary.

--------------------------------------------------
3. COLLECTION AREA ART DIRECTION
--------------------------------------------------

Create a subtle, beautiful underwater collection
effect beneath each earning creature.

Visual direction:

- Soft circular seabed glow.
- Delicate golden or turquoise rim.
- Tiny floating shell particles.
- Gentle underwater shimmer.
- Subtle pulsing when earnings are available.

It should resemble natural underwater treasure.

Keep it elegant and readable.

Avoid giant neon circles, excessive bloom,
oversized particle effects and artificial-looking
plastic platforms.

Collection effects must follow the creature's
placement anchor, not its swimming animation.

--------------------------------------------------
4. CREATURE INFORMATION DISPLAY
--------------------------------------------------

Create a polished floating information display
above each active creature.

Example:

KING PUFFER
LEGENDARY
+1,250 Shells/s
🐚 24,500

Use the game's actual creature names and values.

Visual requirements:

- Bold, readable Roblox-style typography.
- Dark text outlines.
- Rarity-specific colours.
- Golden accumulated earnings.
- Clear visual hierarchy.
- Compact layout.
- Smooth appearance and disappearance.
- Appropriate scaling across devices.

Use the existing UI design language where possible.

Keep the screen clean when multiple creatures
are close together.

Prioritise nearby creatures and the creature the
player is looking at.

Hide unnecessary detail at a distance.

Other players may see creature names and rarity,
but private uncollected balances should only be
shown to the owner.

--------------------------------------------------
5. PREMIUM COLLECTION ANIMATIONS
--------------------------------------------------

This is an important part of the task.

Make collecting currency feel rewarding enough
that players enjoy swimming around their base.

When collecting:

1. The collection ring briefly contracts.
2. A small golden burst appears.
3. Several beautiful shell icons emerge.
4. Shells travel along curved paths towards the
   player's currency HUD.
5. A floating +amount appears.
6. The currency counter smoothly increases.
7. The currency icon performs a small bounce.
8. The creature gives a subtle happy reaction.
9. The collection area settles back down.

Use smooth easing, staggered timing and controlled
particle counts.

The animation should feel premium and responsive.

Small collections should be quick.

Large collections should feel more impressive
without blocking gameplay.

Do not interrupt swimming.

Do not lock or shake the camera.

Avoid excessive visual clutter when collecting
from several creatures at once.

Combine overlapping currency effects intelligently.

Respect Reduced Motion settings.

--------------------------------------------------
6. CURRENCY HUD
--------------------------------------------------

Create the first polished section of our permanent
gameplay HUD.

Position the currency display in the upper-right
safe area.

Design direction:

- Dark navy translucent background.
- Rounded corners.
- Subtle turquoise or cyan border.
- Custom stylized golden seashell icon.
- Bold white currency amount.
- Smaller income-per-second display.
- Soft highlights and restrained shadows.
- Smooth counter animations.

Example:

🐚  1.25M
    +12.5K /s

The HUD must display:

- Current Shell balance.
- Total active income per second.

Use consistent number formatting:

999
1.2K
15.4K
1.25M
2.8B
1.4T

Design number formatting to support future
high-value progression.

Keep exact balances on the server within safe
numeric precision.

Plan for future large-number support without
overengineering this task.

The HUD should look intentional, polished and
consistent with our underwater world.

Do not use emoji as the final currency artwork.

Create a clean original shell icon using the best
available approved asset or rendering method.

If custom artwork is needed from ChatGPT,
document the exact dimensions and requirements.

--------------------------------------------------
7. SOUND DESIGN
--------------------------------------------------

Create satisfying collection sounds using approved
Roblox audio assets already available to the project
where possible.

Include:

- Soft underwater pickup sound.
- Gentle sparkling chime.
- Currency counter feedback.
- Slight pitch variation.
- Stronger reward sound for large collections.

Prevent overlapping sounds from becoming loud or
annoying.

Keep the existing underwater ambience audible.

Do not upload unapproved audio.

--------------------------------------------------
8. SERVER ARCHITECTURE AND SECURITY
--------------------------------------------------

Create a clean modular economy architecture.

Suggested responsibilities:

- EconomyService
- CreatureIncomeService
- CurrencyConfig
- CurrencyFormatter
- CurrencyHUD
- CollectionEffects

Adapt these names to existing project conventions.

All currency calculations must be server-authoritative.

The client must never decide:

- How much currency it receives.
- Its income multiplier.
- Whether it owns a creature.
- Whether a collection is valid.

Validate ownership, active placement, proximity,
player state and previous collection state.

Protect against duplicate rewards and invalid
requests.

Use efficient replication.

Do not send unnecessary remote events every frame.

Prepare clean export and import functions for
Task 11 data saving.

For Task 10, session-based currency is acceptable.

Do not implement permanent DataStore saving yet.

Document exactly which data must be saved later.

--------------------------------------------------
9. SMALL EXISTING UI FIX
--------------------------------------------------

ChatGPT reviewed the Task 09C screenshots and
identified an issue.

The egg refresh countdown currently overlaps
King Puffer and other important scenery.

Review WildEggView.luau.

Move the countdown to a suitable unobtrusive
screen-space position.

Preserve the existing countdown behaviour.

Make sure it does not conflict with the new
currency HUD, mobile controls or hatch effects.

--------------------------------------------------
10. PERFORMANCE REQUIREMENTS
--------------------------------------------------

Keep the system lightweight.

Support:

- Eight active players.
- Six active creatures per player initially.
- Future increased creature capacity.
- Multiple simultaneous collections.
- Low-end mobile devices.

Use pooled or reusable effects where worthwhile.

Distance-cull unnecessary visual effects.

Avoid excessive BillboardGuis and particles.

Do not create unnecessary physical parts.

Preserve the performance improvements from Task 09C.

--------------------------------------------------
11. TARGETED TESTING
--------------------------------------------------

Test the following in Roblox Studio:

- Hatch and place a creature.
- Verify income starts correctly.
- Accumulate earnings for a measured period.
- Verify the exact expected reward.
- Collect the earnings.
- Confirm the HUD updates correctly.
- Confirm the creature balance resets.
- Confirm no duplicated rewards.
- Collect from six creatures.
- Move an earning creature.
- Return a creature to inventory.
- Test different mutations and sizes.
- Confirm inventory creatures earn nothing.
- Confirm another player cannot collect my income.
- Test two clients where available.
- Test respawning.
- Test mobile screen layout.
- Test Reduced Motion.
- Check for script errors and memory leaks.

Use targeted tests and concise reporting.

--------------------------------------------------
12. DELIVERABLES
--------------------------------------------------

Provide the following for ChatGPT review:

1. A screenshot of a sanctuary with six earning
   creatures.

2. A close-up of one creature's income display.

3. A screenshot of the currency HUD.

4. A mobile screenshot.

5. One short recording showing a player swimming
   through their sanctuary and collecting Shells
   from multiple creatures.

6. Income calculations and test results.

7. Updated PROGRESS.md and installation notes.

8. Any custom artwork requirements for ChatGPT.

Save the development place as a new version.

Preserve version 99 as our rollback point.

Commit and push the changes to GitHub.

Open a pull request against the starting branch
and provide its link.

Do not merge.
Do not publish.
Do not begin Task 11.
Do not alter unrelated systems.

QUALITY STANDARD

I want this to feel like a professionally produced
Roblox simulator with a distinctive underwater
identity.

The collection animation, currency counter and
sound should reinforce each other.

Focus on clarity, responsiveness and satisfaction.

Avoid generic developer UI and unfinished placeholder
visuals wherever possible.

Work independently as one agent.

No swarming.

Begin Task 10 now.
