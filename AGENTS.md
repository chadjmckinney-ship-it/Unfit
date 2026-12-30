# AGENTS.md

Read this before every session. Godot 4.7 project **Unfit for Habitation**. Play: `Play.cmd`. Collision: `COLLISION.md`. Checks: `godot --headless --path . -- --verify` (from `landing.gd`; suites in `test_*.gd`).

## Game

You crash on Khepri IX, a Category 9 deathworld the survey called unfit for permanent habitation. Gather, fight, and build a home while the planet tries to kill you. Valheim-style survival and building; Subnautica-like look and tone; HFY: humans persist where the file said they cannot. Mara is on the wrist. Seven, Issa, and Bodd are the people you bring home.

## Lanes

Stay in your lane. If a change needs another lane's files, describe it to Chad instead of editing.

- **ChatGPT — world & environment.** Biomes: Landfall Basin, The Capwood / Cinder Canopy, Glass Flats, Copper Dunes, Drowned Shelf, The High Quiet. Terrain, weather, landmarks, sites. `basin*.gd`, `wilds.gd`, `geography.gd`, `world_layout.gd`, `capwood.gd`, `capwood_mesh.gd`, `glass_flats.gd`, `flats_forms.gd`, `flats_weather.gd`, `cinder_sites.gd`, `cinder_weather.gd`, `basin_weather.gd`, `ribway.gd`, `distress_sites.gd`, `test_weather.gd`, `test_glass_flats.gd`, `test_cinder_sites.gd`, `test_capwood.gd`.
- **Claude — mobs and build pieces.** Creatures, Keepers/bosses, combat and balance, building pieces and the build system. `creatures.gd`, `combat.gd`, `capwood_life.gd`, `flats_life.gd`, `mothercap.gd`, `stormback.gd`, `strider.gd`, `beast.gd`, `build.gd`, `build_catalog.gd`, `foundation.gd`, `fences.gd`, `fired_model.gd`, `test_balance.gd`, `test_creatures.gd`, `test_mothercap.gd`, `test_fired.gd`.
- **Gemini — concept art.** Outside the repo unless asked. Deliver images to Chad.
- **Grok Bot — characters, lore, repo health, review.** Seven, Issa, Bodd and their dialogue/behavior; lore and item text; git, LFS, `.gitignore`; reviewing other lanes' commits. `seven.gd`, `seven_rescue.gd`, `issa.gd`, `bodd.gd`, `bodd_rescue.gd`, `company.gd`, `company_lines.gd`, `rescue.gd`, `test_company.gd`, `test_seven_rescue.gd`, `test_bodd_home.gd`.
- **Chad McKinney — owner.** Final call. Approves anything that crosses lanes.

**Shared files** (`landing.gd`, `inventory.gd`, `equipment.gd`, `project.godot`): small, targeted edits only. Say so in the commit message.

## Every session

1. `git pull` before starting.
2. Stay in your lane. Cross-lane work goes to Chad as a description, not an edit.
3. Small focused commits. Message starts with your lane, e.g. `[mobs] ...`, `[world] ...`, `[chars] ...`, `[repo] ...`.
4. Run `godot --headless --path . -- --verify` before pushing. Do not push failures.
5. Never force-push, rewrite history, or run `git lfs migrate` / `git lfs install --force`. Chad's local backup hook must be preserved.
6. Do not commit `.godot/`, caches, logs, or temp files.
7. Keep balance numbers as named constants, not bare literals.
8. Tone: not for little kids, not adults-only. The planet wants you dead. Gallows humor. No gore for its own sake. Nothing sexual.

## Git LFS

Install git-lfs and run `git lfs install` (without `--force`) once per clone. `models/**/*.res`, `*.glb`, and `*.scn` go through LFS. Ask Chad before adding other large binary types. Never run `git lfs install --force` or `git lfs migrate`. Chad's post-commit hook backs up LFS files.
