# Multiplayer run-onset animation — candidate from 2d3007c

**Status:** the tester reported the local run-start hitch resolved at
`ff1244e`. Observer and network-shaped checks remain pending. Keep
`main` at 2d3007c until accepted. `chase-foundation` is preserved and deferred.
Use the existing `tests/authority.project.json` multiplayer place.

## Run restart follow-up on movement-sprint

Run check #4 on the paused-stride candidate showed a loaded clip in 16 ms,
a 19 ms maximum frame gap, no gait exits or missing frames, one counted
track and 19 changes of track handle in 750 ms. Prediction was unavailable.
The old probe skipped rewind checks across those changes. Handle changes
alone cannot identify animation restarts or prove a correction.

Removed the paused loop. Idle now stops the previous gait again. The trial
server disables Humanoid auto-rotation and state evaluation at spawn to
match the owner. Previously only the client explicitly disabled them.
Default Animate remains present for idle. Roblox input replication can
restore AutoRotate during Play. The pair test checks the anchored root,
disabled Humanoid state evaluation and settled facing and up against the
solver at route end. Check for visible drift during the turn manually.

During driven runs the adapter rounds only playback rate to 1/8× steps,
with a 0.875× minimum. It reads Speed on the current track before adjusting
it. In the fake rig, increasing from 20 to 28 studs/s takes four speed
writes, followed by none at steady speed. Nineteen replacement tracks
already at target speed require no playback writes. Check for uneven
cadence while accelerating. These tests cannot establish a visual fix.

### Optional Practice readout

Hidden by default after local confirmation. For troubleshooting, set the
Workspace boolean attribute `GravitasRunCheck` to true before Play.

On open flat ground away from spawn, hold W for a second, release for a
second, then hold W again. Repeat with Shift held and toggle Shift mid-run. Capture **RUN CHECK** on a start that hitches.
It samples the first 750 ms of each grounded run request, stays visible for
12 seconds and only runs in manual Practice. The report stays on the client.

- Clip delay measures time until a loaded run track with positive target
  weight is observed. Max frame is the longest gap between samples.
- Gait exits count observed transitions out of run. Missing counts run
  frames without a loaded, active run clip. Peak tracks excludes Core,
  Idle and fading-out targets. More than one warrants checking overlap.
- Swaps count handle changes. Rewinds flag phase drops over 3% of a cycle
  between consecutive loaded samples, including across swaps. Wraps and
  jumps are ambiguous near the end of the loop. Rollbacks count client-wide
  RunService.Rollback events. The count cannot attribute a correction to
  a particular character. An unavailable signal shows n/a.

### Earlier candidates

At `3729365` the tester reached 28 studs/s but reported a whole-body hitch
on most restarts while travel felt continuous. This also happened after
spawn. There is no paired track or correction trace for that report.

At 60 Hz, full input from rest yields about 2.58 studs/s on tick one.
The old run rate started at 0.4× and the idle blend took 120 ms. The earlier
candidate used a 60 ms idle-to-run fade and a 0.85× minimum while requesting
run speed. Release, walking, airborne transitions and the 1.75× cap are
unchanged. Check for foot slip when pushing obliquely into obstacles.
The solver, live track lookup and controller ownership are unchanged.

Offline fake-track checks include five cycles each of braking then resuming
and stopping then restarting. The previous adapter failed the new initial
rate and fade assertion. Visual improvement, rollback and stock Animate
interference still need Studio verification. Repeat both restart patterns
locally and on the observer, comparing the speed readout and avatar motion.

## Investigation and focused changes

- **Transition:** the original speed-only animation decision played walk from
  0.8 to 12 studs/s, then stopped it while a 0.12 s fade was still in progress.
  At 155 studs/s², full input crosses that range within about 0.08 s. The candidate
  uses requested tangent speed to start run directly once actual motion begins.
  Analog low speed still selects walk; 10/13 studs/s hysteresis and retaining
  run during zero-input braking avoid unnecessary transitions.
- **Controller conflict:** previously, `Locomotion:update(simulated)` estimated
  gait separately from render displacement and independently wrote joint
  transforms in PreSimulation if its expected clip was absent/not loaded. This
  could overwrite correct Animator blending at onset or after reconciliation.
  The trial now uses only its simulation adapter for custom locomotion; no
  procedural pose writes. The original playground retains the exact fallback.
  Trial rigs with missing/unavailable clips now lack that fallback; validating
  custom-rig loading is deferred. Default Roblox Animate remains available for
  idle; ground gait tracks explicitly use Movement priority and loop. If an
  avatar's walk/run IDs match, gait changes do not stop that shared track.
- **Rollback:** the existing fixed-step integration and live track lookup are
  retained (Roblox can replace tracks during replay). No cached track handles,
  new network state, or physics changes. `MotionClip` stays a root attribute.
  A stopped/missing track is replayed/recovered; a live playing track is not
  restarted. Initial playback uses the selected cadence. Engine rollback
  could independently cause visual stutter, but has not been reproduced here.
  Stock Animate interference, asset loading and phase changes remain possible.

Roblox guidance: https://create.roblox.com/docs/projects/server-authority/techniques
(keep animation logic symmetric and resolve current track handles during replay).

## Validation

- PASS: actual `TrialAnimation` adapter executed with fake rig via
  `texlua tests/TrialAnimationChecks.lua` (onset, analog input, hysteresis,
  braking, jump/fall, same-ID gait transition, active/replaced/missing track,
  initial playback speed, loop and priority). This is Lua-compatible behavior
  testing, not Roblox API or visual validation.
- PASS: shared movement code and both Rojo project mappings match bb75bc5.
- Pending: Rojo build, Luau/Roblox runtime, manual and automated two-client
  tests (Studio, Rojo and Luau tooling unavailable in this workspace).

### Studio acceptance (existing multiplayer trial)

1. Rebuild `rojo build tests/authority.project.json -o Gravitas-Trial.rbxlx`.
   Open after saving/closing the old trial. Start Server & Clients (2). Hold W
   from rest several times; tap W, stop/restart, reverse, strafe; test analog
   movement if available. Check both local and observing clients. Repeat on
   wall/ceiling, after landing and respawn. No visible start hitch, no repeated
   gait restarts, no stuck animation, and idle/jump/fall still work.
2. Run from Edit Command Bar:
   `print(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "GravitasPair"))`.
   Run again under 50 ms delay in each direction, 10 ms jitter, 0.5% loss. Both
   clients must PASS including local and remote run, existing movement routes,
   correction and final error <= 0.1 studs. The server now rejects client MISS.
   Report local/remote gait transitions, walk/run sample counts, track handle
   replacements, phase reversals and duplicate active run frames. These are
   diagnostics, not proof of rollback or exact visual quality. A phase wrap,
   replication delay or engine handle replacement can be benign. If the hitch
   persists, compare local vs observer, zero vs shaped network, steady vs early
   spawn, and inspect stock Animate and Animator tracks in Studio.
3. Repeat with `GravitasPairEarly` (0.5 s after support vs normal 3 s). The
   correction check still enforces 1.5 s from first input and reports prediction
   status, input-to-launch, launch-to-recovery and max render gap. Earlier
   baseline stalls are documented in TECHNICAL-PLAN.md. Root cause/fix remains
   unverified; no artificial gameplay warmup or threshold relaxation.
4. Recheck default playground MovementChecks/SharedChecks, Q cooldown and both
   aim modes, jumps, reversals and camera. Once accepted, proceed to slide and
   slide jump in the existing movement project. No tagging until parkour gate.
