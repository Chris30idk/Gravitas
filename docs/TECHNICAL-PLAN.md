# Gravitas — Technical architecture and development workflow

## Current project

| Path | Current responsibility |
| --- | --- |
| src/client/init.client.luau | Input, assisted surface targeting, avatar pose, local character motion integration, camera and lifecycle |
| src/client/SnapMotion.luau | Compatibility import for the playground |
| src/client/SnapView.luau | Eases changes in camera orientation including half-turns |
| src/client/Locomotion.luau | Drives existing avatar locomotion animations based on speed/state, with joint fallback |
| src/client/SnapDisplay.luau | Valid target display, recharge HUD, launch/impact audio and boot trails |
| src/server/init.server.luau | Generates a simplified test chamber in Studio Play when the hand-built model is absent |
| src/shared/Movement | Motion solver, World queries and validation, immutable Rules presets |
| tests/authority.project.json | Separate Studio build, Server Authority and automatic test entry points |
| tests/authority | Fixed simulation, input contexts, rollback state, TrialAnimation rig adapter and client presentation adapter |
| tests/TrialAnimationChecks.lua | Offline gait/track lifecycle checks with mock rig |
| tests/SharedChecks.luau | Rules, validation, buffer timing, speed and landing checks |
| tests/MovementChecks.luau | Client Command Bar regression suite for separate simulated movement body, collision and camera transitions |
| default.project.json | Rojo mapping for shared, server and client scripts and base place configuration |
| aftman.toml | Pins Rojo 7.8.1 |

Current run instructions and controls are in [../README.md](../README.md).

**Scope** - The default playground runs locally. Only the [trial](../README.md#multiplayer-trial) validates movement on the server. It expects the generated Studio chamber with 17 static solids and the spawn. Replace that count with explicit map readiness before changing arenas. Roles, matchmaking, captures, loadouts and mobile readiness remain open.

## Architecture direction

Use [MOVEMENT-ARCHITECTURE.md](MOVEMENT-ARCHITECTURE.md) for the shared solver, presets, input priority, authority trial and regression gates. Keep the existing Rojo roots. Add files only as a tested feature needs them.

- Shared code defines movement and rules. Client code handles intent, presentation and prediction integration. Server code owns player lifecycle, role assignment, match state and authoritative outcomes.
- Future capture checks use server positions, reach, line of sight and cooldown. Keep captures and rewards outside replayable effects. Validate loadouts, inventory, purchases and rewards on the server.
- For mobility and role selection see [MOVEMENT-AND-ABILITIES.md](MOVEMENT-AND-ABILITIES.md). Keep loadout eligibility and point costs separate from the physics of an action.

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

See [local Git instructions](../README.md#local-checkpoint). Aftman pins Rojo. Consider formatting, static checks and test automation as needed.

## Test matrix

### Air steering candidate on movement-sprint

- Studio SharedChecks passed. The scripted opening Snap now aims through
  the middle lane. From X=-13 through -17 the old left ray hit Step_1.
  Server checks compare settled heading and up to the solver, since Roblox
  can restore AutoRotate even on a stationary anchored rig.
- With 50 ms delay, 10 ms jitter and 0.5% loss each way, all three pair
  routes passed with 0.000 studs final error and clean respawns. Normal
  and slide corrections took 133–199 ms. Remote onset probes counted
  1–2 phase reversals, with no duplicate frames. Check motion visually.
- Prediction remains open. An initial early baseline attempt missed correction.
  The final early route passed with 67/733 ms baseline and 199/667 ms
  shaped corrections. A standard baseline client also missed the predicted
  launch with a 68 ms render gap. The unchanged retry passed at 66/67 ms.
  The baseline slide route passed at 66/68 ms. The render probe
  cannot distinguish a missed input from rollback between samples. Keep
  the 1.5 s threshold and check simulation timing alongside render timing.

### Studio pair observations, 2026-12-26

- Baseline (zero shaping) reached 2 and 3 ms peak ping. Under 50 ms delay, 10 ms jitter and 0.5% configured loss each way, both clients peaked at 112 ms. Both runs passed observed movement, clips, cooldown, final position agreement (0.000 studs reported) and replacement of one character.
- With 3 s warmup the two client-only snaps corrected in 132 and 135 ms under shaping. At 0.5 s after support, one earlier run missed the 1.5 s rollback check. A rerun timed from first input measured 597 and 1,417 ms. Investigate startup before enabling competitive play. The warmup belongs to the test only.
- These scripted checks exercise the simulation inputs. They cannot establish camera comfort, device controls, sustained server load or fairness in a real chase.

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

Follow [roadmap gates 1 and 2](ROADMAP.md): accept animation/prediction stability, then introduce foundational multiplayer parkour. Tagging is deferred on `chase-foundation`.
