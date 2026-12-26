# Gravitas — Project command center

Last organized: 2026-12-26. This document reflects the current design discussion and Gravity Snap prototype.

**Current objective:** prove that a gravity-based multiplayer chase is genuinely fun, readable, and fair before committing to a full content pipeline.

## Where everything lives

| File | Purpose |
| --- | --- |
| [GAME-DESIGN.md](GAME-DESIGN.md) | Vision, rules, roles, maps, art, business and launch scope |
| [MOVEMENT-AND-ABILITIES.md](MOVEMENT-AND-ABILITIES.md) | Movement foundation, candidate build moves, role abilities and balance |
| [ROADMAP.md](ROADMAP.md) | Prioritized tasks, milestones and acceptance criteria |
| [TECHNICAL-PLAN.md](TECHNICAL-PLAN.md) | Existing implementation, architecture, testing and production requirements |
| [../README.md](../README.md) | How to run the current prototype |

## Current checkpoint

- **Implemented and accepted in playtesting:** single-player Gravity Snap, momentum retention, wall/ceiling traversal, assisted targeting, camera easing, animations, optional mouse lock and feedback.
- **Existing test geometry:** the GravitySnapTestArena model in Place3; a simplified equivalent is generated on Play in fresh Studio builds.
- **Current prototype is not the live game:** Q still uses a 0.52-second cooldown. Player collisions, replicated movement, capture, roles, rounds, loadouts, persistence and competitive balance are not implemented.
- **Leading design choice:** start with one gravity shift every 5 seconds for hiders and around 4 seconds for seekers. Validate against shorter alternatives. This has not been implemented or tested.

## Next session — first achievable milestone

1. Preserve the accepted V0.2 prototype, including a saved local Studio place and version-control checkpoint.
2. Make Gravity Snap configuration explicit, with separate playground and match settings. Add a readable five-second recharge for match testing.
3. Stub a server-authorized player role and match state. Replace locally anchored character-only movement with a replicated, validated controller.
4. Test two real clients: wall-to-ceiling chase, snap cooldown, movement replication, basic tag and reset.
5. Add a simple round timer, head start, win conditions and fast rematch. Test with friends.

Stop adding content if the chase is not enjoyable yet. Use the roadmap's acceptance criteria before expanding.

## Design status vocabulary

- **Agreed direction:** aligns with explicit user preferences.
- **Proposed:** a sensible starting choice awaiting user/playtest validation.
- **Implemented:** exists in the project and is independently verifiable.
- **Deferred:** deliberately outside the next milestone.

Keep changes to game design, tuning and actual implementation distinguishable. When choices change, update the relevant documents alongside the code.
