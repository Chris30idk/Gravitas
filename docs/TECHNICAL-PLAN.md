# Gravitas — Technical architecture and development workflow

## Current project

| Path | Current responsibility |
| --- | --- |
| src/client/init.client.luau | Input, assisted surface targeting, avatar pose, local character motion integration, camera and lifecycle |
| src/client/SnapMotion.luau | Collision sweeps, local simulated position/velocity/gravity, movement state and snap logic |
| src/client/SnapView.luau | Eases changes in camera orientation including half-turns |
| src/client/Locomotion.luau | Drives existing avatar locomotion animations based on speed/state, with joint fallback |
| src/client/SnapDisplay.luau | Valid target display, recharge HUD, launch/impact audio and boot trails |
| src/server/init.server.luau | Generates a simplified test chamber in Studio Play when the hand-built model is absent |
| src/shared | Shared code; starter sample remains |
| tests/MovementChecks.luau | Client Command Bar regression suite for separate simulated movement body, collision and camera transitions |
| default.project.json | Rojo mapping for shared, server and client scripts and base place configuration |
| aftman.toml | Pins Rojo 7.8.1 |

Current run instructions and controls are in [../README.md](../README.md).

**Important limitations:** the client locally anchors/moves its character. The server does not own/validate movement, matchmaking, captures or loadouts. The test chamber and spawn are the current collision candidates. The server fallback arena runs in Studio only; building a fresh place from Rojo reproduces gameplay collision geometry on Play, not the hand-authored Studio model or a production map. The accepted PC prototype does not demonstrate mobile/controller or multiplayer readiness.

## Architecture direction (proposed; adapt to the implementation)

Separate the simulation from input, presentation, transport and gameplay rules. Migrate incrementally from existing modules to avoid breaking the accepted feel.

```text
src/
  shared/
    Config/         movement and map/match presets
    Movement/       shared types, simulation, collision and action definitions
    Loadouts/       validated definitions and requirements
    Networking/     request and state serialization schemas
  client/
    Input/          PC, touch, gamepad and action routing
    Movement/       prediction, local presentation, reconciliation
    Camera/         orientation, collision, aim modes and motion settings
    UI/             HUD, loadout, lobby and results
    Effects/        animation, VFX, audio and cosmetic presentation
  server/
    Movement/       authority, validation and replication
    Matches/        role assignment, state machine, timers, capture and score
    Loadouts/       ownership/equip validation, authoritative cooldowns
    Maps/           map selection, spawns, valid surface registry
    Data/           persistence, inventory, progression and purchases (later)
tests/              reproducible behavior and acceptance checks
docs/               design and roadmap reference
```

This is a direction, not a requirement to create empty directories immediately. Keep the current entry scripts as orchestrators when extracting modules. Do not rewrite the accepted controller from scratch unless profiling/testing requires a different approach.

### Simulation and networking

- Define one simulation contract with surface-relative up, position, velocity, support/air state, active move, timing/cooldowns, alive/role status and legal inputs. Share constants and state transitions.
- Investigate server authority with client prediction and reconciliation, or a Roblox-supported network-owned physics controller with strict server validation. Benchmark latency, collision correctness, LocalScript/player rig behaviors and security tradeoffs before choosing.
- Prefer bounded fixed simulation steps and swept collision; interpolation for observers. Visual feedback can be local; match outcomes are authoritative.
- Clients send input/target requests, not instructions to grant speed, award tags, activate cooldowns or change wins. Validate finite vectors, time/rate, legal targets, line of sight, surface/arena membership, plausible velocity/distance and state transitions.
- Use server-controlled timestamps and role/config. Determine capture from validated positions and line-of-sight checks; rate limit requests and test high latency without making seekers or hiders unfair.
- Avoid trusting client-selected ability, score, inventory, price or reward data. Treat resets, disconnects and respawns as first-class state transitions. Never expose private development reset in public competitive matches.
- Plan bandwidth and observer interpolation before adding high-frequency VFX. No per-frame reliable remotes for cosmetic effects. Keep physics and camera separate.

### Mobility and abilities

Data-driven definition per ability/move: id, description, input/context, point cost, role eligibility, cooldown, charges if any, allowed state, execution and termination conditions, animation/audio/VFX hooks, and telemetry event if appropriate. Separate reusable logic from balance settings. Explicit movement action state machine and bounded speed/impulse stack; test transitions between slide, jump, support, snap, capture and role effects.

### Maps

Use tagged eligible parts (current tag: GravitySurface) and an arena-scoped registry. Decoration should not unexpectedly affect raycasts or collision. Keep map modules with meaningful names, bounding geometry, spawn sets, observer anchors and collision group decisions. Surface normals should work on rotated parts. Validate six cardinal orientations and sloped surfaces. Map authoring: create reusable structural components in Studio, keep source in the project's chosen versioned asset layout, and keep generated decoration separate from collision. Ensure the Studio map and Rojo mappings will not overwrite user-made content when syncing.

### Art, animation and sound

Use the platform's rig/animation infrastructure or original generated keyframes where justified. Build a reusable effect and material library with coherent naming and budget. Verify animation actually plays while gravity orientation changes; match stride/velocity and synchronize observers. Store original and authorized assets, keep evidence of rights/usage, and do not import protected game code, models, sounds, music or exact UI/art.

## Workflow and token efficiency

1. Identify the current milestone and read relevant design section/module only.
2. Inspect current code/Studio tree, then make a focused change in Rojo-managed source.
3. Use local file edits, search, and diffs for code; Studio MCP for world instances, runtime checks, playtesting and screenshots.
4. Run `rojo build -o Gravitas.rbxlx` or a separate temporary output; this verifies the Rojo build, not execution of the Luau scripts.
5. Start Studio Play and rerun relevant regression checks; verify console logs and representative input/visual behavior. For multiplayer run at least two clients.
6. Document what was actually verified, what is experimental, and any user feedback/decisions.
7. Commit small checkpoints once Git is configured. Save Studio map/place assets too, because they do not automatically flow back into Rojo source.

Proposed tooling: Git first, then StyLua, Selene, Luau language server with Studio API types, and testing automation as useful. Aftman already pins Rojo. Wally is optional when an actual dependency is needed. Keep third-party dependencies minimal. Do not claim lint/type/test tooling is installed until verified.

## Test matrix

| System | Checks |
| --- | --- |
| Gravity & collision | Floor/walls/ceiling/slope, opposite direction, short/long shift, low obstacle, corner, thin platform, no target, off-map |
| Momentum | Speed limits, preserving tangent velocity, direction changes, slide/jump/land interactions, recharge and input buffer |
| Camera & controls | Comfort on half turns, camera wall obstruction, focus/menu, sensitivity, lock/unlock, 30/60/120 FPS, touch and gamepad |
| Characters | Actual animation on R15, spawn/respawn, disconnect/death, observer animation/gravity, reset handling |
| Networking | 2+ clients, packet delay, out-of-order state, prediction correction, invalid/duplicate requests, movement and capture consistency |
| Matches | Role balancing, head start, timeout, tag, simultaneous end conditions, teammate disconnect, spectating, rematch |
| Builds | Budget, slots, ownership, valid role, move conflicts, cooldown stacking, deterministic cleanup |
| Maps | Surface reachability with base moves, no indefinite hiding pocket, alternate routes, visual clarity, out-of-bounds |
| Accessibility | Remappable controls as feasible, camera speed/reduced motion, readable target/cooldown cues, device-specific UX |
| Persistence/store | Save failure/retry, data migration, duplicate purchase receipts, server authority, no advantage from cosmetics |

When a test is automated, label which state or behavior it covers; automated physics checks do not prove subjective satisfaction or commercial readiness.

## Immediate handoff

Do not change the accepted 0.52-second playground baseline silently. First create a distinct competitive preset and a version checkpoint, then prioritize multiplayer movement and basic capture over extra content. The next release is V0.3 once there is an independently testable multiplayer chase; use the numbered gates in [ROADMAP.md](ROADMAP.md).
