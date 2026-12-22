# Steal a Sea Egg | Working agreement

You implement Roblox Luau in Studio. The owner directs gameplay. The accompanying art and model kit establish the look. Read PROGRESS.md and the active task on start. Inspect the live place and existing code first. Record material differences. Keep working changes intact.

## Fixed decisions

- Original underwater multiplayer adventure. The avatar always swims, including in shops, plots, training and after respawn. Unlimited air. No walking. A single global movement controller.
- One continuous level route extending along world +Z. Home is toward −Z. No forced dives or loading screens. Visual regions change independently for each client.
- Eight individual reef plots. Four on each side, low cross-braced wooden dividers, open gates facing the shared lane. Each plot gets a sign, upgrade pad, clam incubator and current trainer. Place every plot on the safe side.
- Art/15 sets plot grouping and Art/16 sets entrances. Written gate orientation overrides the overhead art. Art/01 through 04 set gameplay framing. Other sheets guide style. Values and labels in illustrations are examples.
- Before environment work, read ART_DIRECTION.md. Keep the middle open. Alternate nest locations. Only expand after the first return trip plays well.

## How to work

Work on one task at a time. Use Studio MCP for the named development place only. Keep editable Luau copies under src/ and record each Studio path and script type in src/INSTALL.md. Files do not auto-sync. If live scripts differ from local copies, compare changes before updating. Avoid duplicate scripts, remotes and event connections. Do not publish, buy assets, touch unrelated places or change account settings.

Prefer small modules with typed interfaces. The client handles input, camera and effects. The server validates pickups, plot ownership, progress and rewards. Keep tuning in config. Avoid imported scripts and arbitrary third-party models. Stop play mode after testing and verify changes persist in Edit mode.

Update PROGRESS.md with changed paths, tests, bugs and exactly one next task. Separate observed results from assumptions. Record tests requiring human input as pending. Never substitute concept art for actual screenshots. Do not advance beyond the requested task.
