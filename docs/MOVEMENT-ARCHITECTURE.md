# Gravitas movement architecture

**Status** - shared solver and [Studio multiplayer trial](../README.md#multiplayer-trial). The accepted playground still runs locally. See [roadmap gates 0-3](ROADMAP.md) and [tuning](MOVEMENT-AND-ABILITIES.md#existing-prototype-and-intended-match-baseline).

## What should feel different in Gravitas?

A beginner can run, jump and snap in third person. A skilled player can turn a ceiling drop into a fast wall approach by choosing the right angle and timing. A seeker can read that trajectory and intercept it. Every required route remains accessible with the base kit.

| Reference | Design principle | Gravitas application |
| --- | --- | --- |
| Parkour Reborn | Context and approach speed matter | Later, use local up, obstacle clearance and incoming speed to choose a vault or jump. |
| Portal 2 | Falling speed can become traversal speed | Time C before a Snap landing to redirect some closing speed along the new surface. |
| Titanfall 2 | Chain movement without pauses | Keep tangential speed through transitions and allow a short input buffer. |
| Untitled Tag Game | A chase should be easy to read and control | Few buttons, clear landing and recharge cues, optional aim lock. |
| ULTRAKILL | Selective explosive impacts | Defer rebounds and slams until they have a cost and an interception window. |

Use original mechanics, animations, maps and feedback. The trial tests a subset of these goals. See the roadmap for verification status.

## One simulation owns movement

The solver lives in `src/shared/Movement`. The old SnapMotion import forwards to Motion. Both projects share the solver and use different input and state adapters.

| Luau boundary | Contract |
| --- | --- |
| `Rules.resolve(preset, role)` | Frozen rules shared by solver and HUD. Trial server sets Hider on spawn. Seeker awaits role assignment. |
| `Presentation:send` | Travel, Target (world point), Dash (heading), Leap, Slide and Sprint via scriptable InputBindings. Camera and device code stay local. |
| `World.ray / World.sweep -> Hit?` | Query the same static arena solids and spawn. Return distance, point, outward normal and eligibility. Untagged solids still block. |
| `PlayerMovement.step` | At 60 Hz reconstruct Motion from root attributes, request, consume, advance and commit. The solver stays independent of devices, network and presentation. |
| `Presentation:read` | Camera, effects and HUD consume predicted state. Trial rig tracks run in `TrialAnimation.step` inside the simulation adapter for replication. No client procedural joint override in the trial; the playground retains its fallback. Observers use replicated motion. |

**State per life** — position, velocity, unit up, tangent facing, supported and snap-flight flags, body dimensions, cooldown, grace, pending jump, queued snap point and expiry, previous button states. Keep life identity and rules version with each snapshot. Reset queues and cue history on replacement. Derive cosmetic state separately. The trial stores only its selected gait (`MotionClip`) on the root, not track handles. Resolve the live track on every simulation step; see [animation checks](ANIMATION-CHECKS.md).

**Presets** — Playground reproduces v0.2 and permits reset. Competitive uses the proposed Hider/Seeker overrides and disables reset. Manual Studio Practice takes Hider movement with the playground's 0.52 s recharge. The trial server selects Competitive for GravitasPair and GravitasPairEarly to preserve their 5 s rejection window. Each spawn carries TrialPreset alongside TrialRole so prediction and HUD resolve the same rules. One cooldown per snap, no charge inventory.

## Resolve one simulation tick

1. Apply server lifecycle and movement permissions first. Inactive characters cannot act. Reject nonfinite inputs before arithmetic, normalize bounded axes and project heading onto the personal tangent plane. Use prior facing for a degenerate projection. Menus suppress new input while physics continues.
2. Accept the latest valid snap press only within the configured buffer or when ready. Store the aimed point at press time. Keep jump intent and support grace on separate clocks. As in v0.2, check snap readiness before decrementing cooldown in integration. Readiness wins a tie with buffer expiry. The current render loop consumes once per frame, so compare boundary inputs explicitly before switching to simulation ticks.
3. Resolve a ready snap before jump, then continuous movement. Success clears jump and grace, sets up to the hit normal and starts cooldown. Failure consumes only the invalid snap. A buffered snap still waiting permits a legal jump. Reorient the movement basis on the same step using the existing stable half-turn rule.
4. Preserve the launch calculation. Relative to the new up, retain 78% of tangential velocity and 78% of closing speed, add the launch impulse and bounded aim assist, then cap the vector. Apply gravity along negative up. Preserve swept contacts, small steps, support probes and the speed cap through integration. Split long simulation intervals into equal slices no longer than 1/120 s. Consume edges once.
5. Emit launch, jump and impact cues. Smooth inversions from the visible camera frame, preserve free aim and center lock, and drive locomotion from tangent travel. Keep camera easing out of steering. Deduplicate replayed cues by life, action occurrence and kind.

For a later move, add an explicit ordered candidate with eligibility, priority, cost, cancellation and a bounded velocity change. Only the solver commits it. For example, a clear contextual vault can consume jump, otherwise ordinary jump remains available. Avoid an extensible plug-in framework until multiple moves need it.

## Trial avatar turning

The fixed step sends the original tangent input to movement immediately.
`FacingTarget` keeps the last requested heading on the predicted root,
including after key release. The root's actual heading eases toward it
about personal up, using the playground response of 16 per second and a
1080°/s cap for sharp reversals. An exact reversal uses a consistent side.
The camera and run cadence do not use the eased heading.

On a snap both headings rotate into the new plane immediately. A half-turn
uses the right vector of the requested heading, preserving the prior steering
basis even when the avatar is still turning. Test W → W+D → W, strafe taps,
reversals and a snap mid-turn on the floor, wall and ceiling. Check both
players' views. Run `texlua tests/GroundRunChecks.lua` for offline checks.

## Sprint input

The competitive preset adds 8 studs/s of continuous ground speed above base
run. The existing 155 studs/s² acceleration gets a Hider to 20, then speed gain
is limited to 14 studs/s² up to 28 (about 0.70 s total on open ground).
Analog input through 85% scales base speed only, then progressively adds sprint.
The unused Seeker setting uses the same bonus. Set SprintBonus to 0 to recover
the previous ground response, as in the playground.

`GroundRun` approaches a target velocity in the personal tangent plane. Gentle
steering retains speed. Sharp turns cost speed through the change of direction.
Release brakes at 180 studs/s² and opposing input at 210. Above sprint speed
plus one stud/s, existing landing braking takes precedence. A blocked player
cannot accumulate sprint. Carried momentum can return a player to sprint sooner.
Jump and snap launch reuse the current velocity. The run track keeps
playing during acceleration. Driven run cadence
uses 1/8x playback steps up to 1.75x. Physical velocity remains continuous.

In the trial, either Ctrl toggles local aim lock. C requests a slide at the
usual speed threshold, even without Shift. Either Shift requests sprint while
moving with WASD. Touch and controller sticks keep progressive sprint.
The bridge clears sprint when input is blocked. Both peers read the held
Sprint boolean each tick and derive speed from validated Travel, the preset
and the Velocity snapshot. Releasing Shift changes the ground target while
preserving airborne and slide carry. No sprint timer or extra root attribute
is needed. The scripted pair routes request sprint when moving.

Offline checks from repository root: `texlua tests/GroundRunChecks.lua` and
`texlua tests/TrialAnimationChecks.lua` exercise the actual ground function and
animation adapter with mocked vectors and tracks. Both passed. An additional
Lua-adapted solver check with planar mocks passed sprint jump, snap carry and
1,050 playground comparison frames against fbbaa72. Studio and Rojo remain
untested here. Run SharedChecks in Studio for isolated surface lanes and both
pair probes for movement regressions. The scripted opening run lasts 0.55 s,
so verify sustained full speed and observer animation manually with two clients
at zero shaping and again with delay/loss before accepting sprint tuning.

## Contextual vault

Trial candidate. A standing ground jump with forward intent and at least
18 studs/s probes up to 0.36 s ahead of the capsule. A near-square approach,
a level top on the same solid 1–8.25 studs high and a clear head arc allow
a height-dependent launch capped at 56 studs/s along personal up. The
solver sweeps normally throughout the jump. For a close approach, climb
along the face and restore approach speed at the lip. Holding sprint
against the face allows a base-speed exit from rest. VaultExit and
VaultHeight on the predicted root track this until clearance. HeldActions
stores the four prior action buttons as a bit mask. Release
forward, reverse, hit a roof or Snap to cancel the assisted exit.
Failed probes, slide jumps and grace jumps use ordinary jump lift. Moving
off line after launch can still cause contact. Check the left Low_Block
lane in SharedChecks and compare both aim modes manually.

## Air steering

Trial candidate for jumps and ledge departures. The previous projection
test blocked a 45° correction at 44 studs/s while a 90° strafe added speed.
Apply 53 studs/s² along input plus up to 37 studs/s² along its sideways
component, scaled down below base speed. Limit the result each substep to
the higher of current tangent speed and base speed. Releasing coasts,
opposing input brakes and faster entries take a wider line. Playground
and Snap flight retain the original projection rule.

In a clear Studio lane with 0.4 s of 45° input, a sprint jump turned
about 32° at 28 studs/s and a fast jump turned about 24° at 44 studs/s.
SharedChecks covers direction, analog input, braking and speed at 30/60/120
Hz. GravitasSlidePair checks both clients see the ceiling jump curve.
Manual feel and route balance are pending.

## Local movement feedback

Keep the trial HUD compact. Show Q and C recovery in the existing help line.
Avoid action banners, character highlights and extra surface graphics.
MoveFeel samples predicted movement each render. SnapDisplay owns the wind
sound alongside launch and impact audio. It fades between dash, slide and
flight and is destroyed with the HUD at respawn. The seated pose is temporary.

Camera roll stays within 3.5 degrees and applies after obstruction checks.
Free aim and Snap flight suppress it. The camera dips up to 0.38 extra studs
on a slide. Reduced motion disables the added camera response. Roll and FOV
leave the movement basis unchanged. Brief suppression windows limit repeated
camera pulses during prediction corrections.

Run `texlua tests/MoveFeelChecks.lua` for cue timing, roll bounds and
reduced motion at 30/60/120 Hz. In Studio check the [manual route](../README.md#movement-feedback-trial-candidate)
with and without delay, a ceiling reversal, free cursor and Ctrl lock, a
missed C, menu pause, death and respawn. Inspect the second client's view
and verify frame time and run onset. Visual and audio acceptance is pending.

## Ground dash

Trial candidate. Right-click snaps on press in both aim modes. Free aim
uses left-drag for orbit to avoid delaying Snap or firing one during a drag.
Q sends a short direction pulse sampled from camera-relative movement at press
time, falling back to camera yaw forward. Controller X and touch Dash share
the same action. The playground retains Q Snap and right-drag orbit.

- Both peers consume the rising edge once. HeldActions and DashLock live on the
  predicted root. Validate a finite bounded direction and project it onto
  personal up's tangent plane. Require standing support and a ready cooldown.
- A successful snap or pending jump takes priority. Q and C together dash
  into a slide on the same tick. A dash can exit an active slide when the
  standing capsule clears. Rejected dashes spend nothing. No midair dash.
- Set tangent speed to 56 studs/s, then ease to 44 over 0.166667 s. The
  first 0.05 s commit to the chosen direction. After that, side input steers
  up to roughly 26 degrees across the remainder. Opposing input brakes.
  The burst uses a decreasing ceiling, so collisions cannot refill it.
  A slide, jump, snap or ledge departure takes at most 44 tangent speed.
  The independent dash lock lasts 1.25 s.
- Reuse locomotion tracks, boot trails and a short camera FOV increase.
  The HUD countdown reads predicted state. No invulnerability or new clip.

Offline checks cover projection, rejection, cooldown, steering and recovery.
`texlua tests/DashChecks.lua` checks the actual module at 30/60/120 Hz.
`texlua tests/InputBridgeChecks.lua` checks hitches and pause cleanup.
Planar mocks also exercised replay, held input, obstacles and dash jumps.
Studio validation pending. Run SharedChecks, then test both aim modes on two
clients with and without delay/loss. Check idle and diagonal headings, a wall
stop, ceiling dash, quick jump, immediate snap, cooldown spam and respawn.
Compare the observer's motion with the owner's view before accepting tuning.

## Slide and slide jump

Trial candidate on `movement-sprint`. The playground sets SlideDuration to
zero. The multiplayer presets use the same parameters. There are no roles
or loadouts required to test this move.

- A Slide press buffers for 120 ms, including when the ground lock has
  less than 120 ms remaining. A queued C leaves the dash burst intact.
  The dash carry cap applies when the ground slide starts. Holding cannot
  retrigger. The lock lasts
  1.15 s from entry, including after a jump. A fresh C during Snap flight
  can catch a fast impact even while locked, without an extra ground boost.
- At 18 studs/s or more along a surface, add up to 9 studs/s along travel
  with a boost cap of 37. Faster entries keep their speed. Drag is 14
  studs/s² through 44, with stronger braking above 44 or against input.
  Exit after 0.60 s, below 9 studs/s or when support is lost. A held
  perpendicular direction carves toward a corner. Fast entries turn wider
  and hard carving spends up to an additional 14 studs/s². Backward input
  brakes instead of reversing instantly.
- On first supported contact during Snap flight, a pending slide can use
  half the incoming speed along gravity, capped at 44. Compare this with
  the ordinary slide entry and take the higher speed once. Keep the travel
  heading. Below 18 tangent speed, require a projected movement direction
  and a redirect of at least 18. An ordinary fall cannot trigger this bonus.
  The existing flight flag, input buffer and collision result determine
  eligibility on both peers. No new replicated state or input.
- In a 60 Hz planar mock starting at 28 studs/s, dash gains 5.43 studs
  over sprint in one second. Dash then slide gains 10.51. These are offline
  measurements, not evidence of competitive balance. Check repeated Q+C,
  interceptions, short routes and both clients under delay/loss.
- A valid snap clears slide and jump intents. Jump beats a simultaneous
  slide request. A jump during a slide restores standing height and applies
  the normal 48 studs/s jump while retaining current tangent momentum.
  Jumping early trades time under obstacles for range.
- The compact root sits 1.6 studs above the feet along personal up.
  A sphere sweep checks the full standing head path before standing,
  jumping or snapping. A blocked player stays low and can crawl out at
  9 studs/s after the timer expires. A blocked snap spends no recharge.
  Aim and validation use the same prospective standing origin.
- Each step restores Low, SlideTime, SlideBuffer, SlideLock and HeldActions
  from the predicted root. Standing height stays constant per life. Both
  peers derive posture, velocity and clearance locally. A small camera dip
  and the HUD read predicted state. The seated animation is temporary.

Run `texlua tests/GroundRunChecks.lua`, `texlua tests/DashChecks.lua`,
`texlua tests/InputBridgeChecks.lua` and `texlua tests/TrialAnimationChecks.lua`.
Offline tests include entry thresholds, expiry, steering, lockout, blocked
expansion and track transitions. Lua-adapted planar mocks also compared
3,150 no-slide frames against 7d8d343 and exercised mid-slide replay,
held input, six directions, inclined support, snap cancellation and respawn.

Studio verification pending. Run SharedChecks, then the [three pair
routes](../README.md#multiplayer-trial) at baseline and with 50 ms delay
each way, 10 ms jitter and 0.5% loss. Check early and late jumps, held C,
landing buffers, reversals and right-click during slides in both aim modes.
On open ground, slide without dashing, then press Q+C just before C recovers.
The avatar should start the dash standing and lower as soon as the slide is ready.
Compare with Q by itself at the same point in recovery. In a
test copy, try a collidable 3.5-stud opening under GravitySnapTestArena.
Check for blocked expansion and restore on exit. Check avatar clipping
and observer animation independently of the simulated clearance.

## Multiplayer decision and risks

The [Roblox Server Authority](https://create.roblox.com/docs/projects/server-authority) trial uses a separate project because it changes replication, input, simulation and signal settings. Preserve that separation.

- Run one shared fixed-step binding via `BindToSimulation`. Feed per-player InputActions, including computed aim. Persist changing simulation values on a predicted root using rollback-supported properties and attributes. Reconstruct step-local tables on replay. Ordinary Lua fields alone cannot preserve buffered actions across corrections.
- Predict the local body, let the engine reconcile and replay, and interpolate observer visuals. Verify prediction status on the anchored root in Play, explicitly enabling prediction if needed. Remove the competing render-loop root write in the trial. Test that the rig follows without double movement or animation conflicts.
- Server derives the hit from its body toward the requested point. Check bounds, range, first solid, point agreement, arena membership, GravitySurface tag, gap and same-plane rejection. Recheck queued targets at launch. Bound body distance by the 230-stud aim ray plus maximum camera boom and shoulder offset. Reject ambiguous edge hits if the server cannot confirm the intended face. Never accept a supplied normal, speed, position, elapsed time or cooldown. Gate repeated presses and ignore stale lives. Server alone determines captures later.
- Ensure static collision geometry is present before prediction. Missing streamed surfaces can produce different hits. Suspend speculative launches if geometry is incomplete. Compare both aim modes at edges and corners against the playground before adopting stricter validation.

**Go/no-go** — run the same floor, wall, ceiling, slope and reversal routes at 30/60/120 render FPS. Compare landing positions, retained speed and buffer boundaries to v0.2. Test two clients under delay and loss, including a rejected prediction, simultaneous shifts and respawn. Require convergence without repeated corrections, duplicate cues or illegal launches. If root prediction or replay fails, isolate that failure before migration. Keep the playground intact and revisit only the authority adapter. No second networking stack in parallel.
