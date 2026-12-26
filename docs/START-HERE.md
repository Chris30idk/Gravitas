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
- **[Studio multiplayer trial](../README.md#multiplayer-trial)** - server simulation, prediction, replicated avatars, 5 s cooldown for both players. Seeker (4 s) exists in Rules only. No player collision, capture, role assignment, rounds or loadouts.

## Next session — first achievable milestone

1. Repeat the automated pair check after network changes. Inspect early spawn, buffered corrections, focus, disconnects and cue replay.
2. Play a manual two-person chase in the trial. Check aim, reversal comfort and observer readability.
3. Add server-side tag and role assignment, then rounds. Use [roadmap gates 0-2](ROADMAP.md) before adding parkour.

Stop adding content if the chase is not enjoyable yet. Use the roadmap's acceptance criteria before expanding.

## Design status vocabulary

- **Agreed direction:** aligns with explicit user preferences.
- **Proposed:** a sensible starting choice awaiting user/playtest validation.
- **Implemented:** exists in the project and is independently verifiable.
- **Deferred:** deliberately outside the next milestone.

Keep changes to game design, tuning and actual implementation distinguishable. When choices change, update the relevant documents alongside the code.
