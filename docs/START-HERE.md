# Gravitas — Project command center

Last organized: 2026-12-26. This document reflects the current design discussion and Gravity Snap prototype.

**Current objective:** make the existing multiplayer movement feel excellent, then implement foundational parkour before tagging.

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
- **[Studio multiplayer trial](../README.md#multiplayer-trial)** - server simulation, prediction, replicated avatars, 0.52 s manual practice cooldown. Automated pair tests use 5 s. Seeker (4 s) exists in Rules only. No player collision, capture, role assignment, rounds or loadouts.

## Next session — first achievable milestone

1. Keep `main` at `2d3007c`. In GravitasTrial, retest the [hold-to-sprint candidate](../README.md#hold-to-sprint) on `movement-sprint` with diagonal turns and mid-turn snaps. The local tester reported the run-start hitch resolved at `ff1244e`. See [animation checks](ANIMATION-CHECKS.md).
2. Run `GravitasPair` and `GravitasPairEarly`, verify animation onset and rollback in Studio, and play manual two-person traversal. Keep the default playground intact.
3. Test [right-click Snap and Q dash](MOVEMENT-ARCHITECTURE.md#ground-dash), [slide and slide jump](MOVEMENT-ARCHITECTURE.md#slide-and-slide-jump) and run `GravitasSlidePair` before proceeding to vault, wall kick and landing roll (gate 2). Tagging and rounds are deferred; preserve `chase-foundation` without merging it.

Stop expanding mechanics when movement or prediction regresses. Use the roadmap acceptance criteria before advancing.

## Design status vocabulary

- **Agreed direction:** aligns with explicit user preferences.
- **Proposed:** a sensible starting choice awaiting user/playtest validation.
- **Implemented:** exists in the project and is independently verifiable.
- **Deferred:** deliberately outside the next milestone.

Keep changes to game design, tuning and actual implementation distinguishable. When choices change, update the relevant documents alongside the code.
