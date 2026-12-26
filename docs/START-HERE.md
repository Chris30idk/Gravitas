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
- **Current prototype is not the live game:** Q still uses a 0.52-second cooldown. Player collisions, replicated movement, capture, roles, rounds, loadouts, persistence and competitive balance are not implemented.
- **Leading design choice:** start with one gravity shift every 5 seconds for hiders and around 4 seconds for seekers. Validate against shorter alternatives. This has not been implemented or tested.

## Next session — first achievable milestone

1. Verify a separate Studio place backup. Record the baseline routes and buffer boundaries.
2. Extract Playground and Competitive settings, then the shared solver. Verify playground parity after each change.
3. Trial Server Authority in a place copy. Validate one predicted snap and correction before migrating the controller.
4. Verify the two-client chase, then add basic tag and rounds. Use [roadmap gates 0–2](ROADMAP.md) before adding parkour.

Stop adding content if the chase is not enjoyable yet. Use the roadmap's acceptance criteria before expanding.

## Design status vocabulary

- **Agreed direction:** aligns with explicit user preferences.
- **Proposed:** a sensible starting choice awaiting user/playtest validation.
- **Implemented:** exists in the project and is independently verifiable.
- **Deferred:** deliberately outside the next milestone.

Keep changes to game design, tuning and actual implementation distinguishable. When choices change, update the relevant documents alongside the code.
