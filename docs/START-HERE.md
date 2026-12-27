# Gravitas — Project command center

Last organized: 2026-12-26. This document reflects the current design discussion and Gravity Snap prototype.

**Current objective:** prove that a gravity-based multiplayer chase is genuinely fun, readable, and fair before committing to a full content pipeline.

## Where everything lives

| File | Purpose |
| --- | --- |
| [GAME-DESIGN.md](GAME-DESIGN.md) | Vision, rules, roles, maps, art, business and launch scope |
| [MOVEMENT-ARCHITECTURE.md](MOVEMENT-ARCHITECTURE.md) | Movement decisions, solver contracts, prediction trial and acceptance checks |
| [MOVEMENT-AND-ABILITIES.md](MOVEMENT-AND-ABILITIES.md) | Movement foundation, candidate build moves, role abilities and balance |
| [ROADMAP.md](ROADMAP.md) | Prioritized tasks, milestones and acceptance criteria |
| [TECHNICAL-PLAN.md](TECHNICAL-PLAN.md) | Existing implementation, architecture, testing and production requirements |
| [../README.md](../README.md) | How to run the current prototype |

## Current checkpoint

- **Implemented and accepted in playtesting:** single-player Gravity Snap, momentum retention, wall/ceiling traversal, assisted targeting, camera easing, animations, optional mouse lock and feedback.
- **Source checkpoint** — `gravity-snap-v0.2` at `b963e78`. [Git and restore instructions](../README.md#local-checkpoint). Studio geometry is separate. A fresh build generates a simplified chamber on Studio Play.
- **Default playground** - local movement, 0.52 s cooldown, R reset. Local backup `Gravitas-v0.2-backup.rbxl` is separate from Git.
- **[Studio multiplayer trial](../README.md#multiplayer-trial)** - server simulation, prediction, replicated avatars, 5 s cooldown for both players. No player collision, capture, role assignment, rounds or loadouts in that baseline build.
- **[1v1 chase candidate](CHASE-TRIAL.md)** — separate build, role assignment, server-owned E tag, spawn protection, replicated capture status and reset-to-retry. Offline checks passed; Studio/network/manual acceptance pending.

## Next session — first achievable milestone

1. Run `GravitasPair` and `GravitasPairEarly` in the baseline build. Inspect startup correction telemetry, buffered corrections, focus, disconnects and cue replay.
2. Run `GravitasChasePair` and the [manual chase acceptance matrix](CHASE-TRIAL.md) with two players, with and without shaping. Check aim, reversal comfort, capture fairness and observer readability.
3. Once gate 1 is accepted, build the short match loop (gate 2). Do not add parkour until the chase is playable and stable.

Stop adding content if the chase is not enjoyable yet. Use the roadmap's acceptance criteria before expanding.

## Design status vocabulary

- **Agreed direction:** aligns with explicit user preferences.
- **Proposed:** a sensible starting choice awaiting user/playtest validation.
- **Implemented:** exists in the project and is independently verifiable.
- **Deferred:** deliberately outside the next milestone.

Keep changes to game design, tuning and actual implementation distinguishable. When choices change, update the relevant documents alongside the code.
