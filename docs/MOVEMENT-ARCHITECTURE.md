# Gravitas movement architecture

**Status** — design for migration. The accepted [v0.2 playground](../README.md) still runs locally. For implementation order see [roadmap gates 0–3](ROADMAP.md). Keep tuning in [the movement table](MOVEMENT-AND-ABILITIES.md#existing-prototype-and-intended-match-baseline).

## What should feel different in Gravitas?

A beginner can run, jump and snap in third person. A skilled player can turn a ceiling drop into a fast wall approach by choosing the right angle and timing. A seeker can read that trajectory and intercept it. Every required route remains accessible with the base kit.

| Reference | Design principle | Gravitas application |
| --- | --- | --- |
| Parkour Reborn | Context and approach speed matter | Later, use local up, obstacle clearance and incoming speed to choose a vault or jump. |
| Portal 2 | Falling speed can become traversal speed | Preserve useful velocity across planes. Test a capped landing redirect later. |
| Titanfall 2 | Chain movement without pauses | Keep tangential speed through transitions and allow a short input buffer. |
| Untitled Tag Game | A chase should be easy to read and control | Few buttons, clear landing and recharge cues, optional aim lock. |
| ULTRAKILL | Selective explosive impacts | Defer rebounds and slams until they have a cost and an interception window. |

Use original mechanics, animations, maps and feedback. Treat the last column as design goals, with new moves deferred.

## One simulation owns movement

Extract the existing solver from `src/client/SnapMotion.luau` into `src/shared/Movement` via the existing ReplicatedStorage.Shared mapping. Preserve its public adapter until the playground and tests migrate. Keep entry scripts thin. Add modules when a second responsibility actually appears.

| Proposed Luau boundary | Contract |
| --- | --- |
| `resolveRules(preset, role) -> Rules` | Server selects an immutable preset and role override per spawn or round. Share the resolved version with prediction and HUD. Reject unknown combinations. |
| `readIntent() -> Intent` | Move axes, tangent heading, snap press and candidate world point, jump press. Camera and device code stay local. Record input for replay. |
| `World.ray / World.sweep -> Hit?` | Query the same static arena solids and spawn. Return distance, point, outward normal and eligibility. Untagged solids still block. |
| `step(state, intent, rules, world, dt) -> state, cues` | Sole writer of motion. Advance on simulation time. No render state, device calls, networking, yielding or presentation side effects inside the solver. |
| `render(previous, current, cues, dt)` | Local camera, rig, animation, effects and HUD consume snapshots. Remote avatars use replicated motion without running local controls. |

**State per life** — position, velocity, unit up, tangent facing, supported and snap-flight flags, body dimensions, cooldown, grace, pending jump, queued snap point and expiry, previous button states. Keep life identity and rules version with each snapshot. Reset queues and cue history on replacement. Derive cosmetic state separately.

**Presets** — Playground reproduces v0.2 and permits practice reset. Competitive starts from the same solver with only the proposed hider/seeker overrides and no manual reset. One cooldown per snap, no charge inventory. Keep timing, assist, acceleration and collision tolerances named. No duplicate client tuning or live balance service yet.

## Resolve one simulation tick

1. Apply server lifecycle and movement permissions first. Inactive characters cannot act. Reject nonfinite inputs before arithmetic, normalize bounded axes and project heading onto the personal tangent plane. Use prior facing for a degenerate projection. Menus suppress new input while physics continues.
2. Accept the latest valid snap press only within the configured buffer or when ready. Store the aimed point at press time. Keep jump intent and support grace on separate clocks. As in v0.2, check snap readiness before decrementing cooldown in integration. Readiness wins a tie with buffer expiry. The current render loop consumes once per frame, so compare boundary inputs explicitly before switching to simulation ticks.
3. Resolve a ready snap before jump, then continuous movement. Success clears jump and grace, sets up to the hit normal and starts cooldown. Failure consumes only the invalid snap. A buffered snap still waiting permits a legal jump. Reorient the movement basis on the same step using the existing stable half-turn rule.
4. Preserve the launch calculation. Relative to the new up, retain 78% of tangential velocity and 78% of closing speed, add the launch impulse and bounded aim assist, then cap the vector. Apply gravity along negative up. Preserve swept contacts, small steps, support probes and the speed cap through integration. Split long simulation intervals into equal slices no longer than 1/120 s. Consume edges once.
5. Emit launch, jump and impact cues. Smooth inversions from the visible camera frame, preserve free aim and Shift/V lock, and drive locomotion from tangent travel. Keep camera easing out of steering. Deduplicate replayed cues by life, action occurrence and kind.

For a later move, add an explicit ordered candidate with eligibility, priority, cost, cancellation and a bounded velocity change. Only the solver commits it. For example, a clear contextual vault can consume jump, otherwise ordinary jump remains available. Avoid an extensible plug-in framework until multiple moves need it.

## Multiplayer decision and risks

Trial [Roblox Server Authority](https://create.roblox.com/docs/projects/server-authority) in a **separate test copy**. The inspected place uses Automatic. Enabling Server changes replication, input, simulation and signal settings. Leave the accepted place intact.

- Run one shared fixed-step binding via `BindToSimulation`. Feed per-player InputActions, including computed aim. Persist changing simulation values on a predicted root using rollback-supported properties and attributes. Reconstruct step-local tables on replay. Ordinary Lua fields alone cannot preserve buffered actions across corrections.
- Predict the local body, let the engine reconcile and replay, and interpolate observer visuals. Verify prediction status on the anchored root in Play, explicitly enabling prediction if needed. Remove the competing render-loop root write in the trial. Test that the rig follows without double movement or animation conflicts.
- Server derives the hit from its body toward the requested point. Check bounds, range, first solid, point agreement, arena membership, GravitySurface tag, gap and same-plane rejection. Recheck queued targets at launch. Bound body distance by the 230-stud aim ray plus maximum camera boom and shoulder offset. Reject ambiguous edge hits if the server cannot confirm the intended face. Never accept a supplied normal, speed, position, elapsed time or cooldown. Gate repeated presses and ignore stale lives. Server alone determines captures later.
- Ensure static collision geometry is present before prediction. Missing streamed surfaces can produce different hits. Suspend speculative launches if geometry is incomplete. Compare both aim modes at edges and corners against the playground before adopting stricter validation.

**Go/no-go** — run the same floor, wall, ceiling, slope and reversal routes at 30/60/120 render FPS. Compare landing positions, retained speed and buffer boundaries to v0.2. Test two clients under delay and loss, including a rejected prediction, simultaneous shifts and respawn. Require convergence without repeated corrections, duplicate cues or illegal launches. If root prediction or replay fails, isolate that failure before migration. Keep the playground intact and revisit only the authority adapter. No second networking stack in parallel.
