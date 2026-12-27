# Gravitas | Gravity Snap v0.2

For the full game plan, implementation roadmap and decision backlog, start with
[docs/START-HERE.md](docs/START-HERE.md). The documents distinguish the
current accepted playground prototype from proposed competitive settings.

Single-player Roblox Studio movement prototype. Open the Gravitas test place with Rojo connected
and press Play (F5). Move the cursor over the amber wall and press Q.
For a repeatable route, press V to center aim, R to reset, then tap Q
twice about 0.6 seconds apart to redirect toward the ceiling mid-flight.

| Input | Action |
| --- | --- |
| Mouse / wheel | Aim at the cursor by default / zoom |
| Hold right mouse and drag | Orbit in free aim |
| Q | Snap to a cyan target |
| WASD | Move relative to your new surface |
| Space | Jump away from your current surface |
| R | Reset position, orientation and momentum |
| Shift or V | Switch between cursor aim and locked center aim |

The reticle turns amber during cooldown. The cyan surface ring shows the aim
point. Existing velocity and obstacles can change the actual landing point.
Try aiming slightly against your direction of travel to compensate.

## Source and checks

- src/client/init.client.luau handles input, aim and the camera boom.
- src/client/SnapView.luau eases orientation changes from the current view.
- src/client/Locomotion.luau drives the avatar's existing animations using
  surface-relative travel and falls back to joint poses if clips are missing.
- src/shared/Movement/Motion.luau simulates motion and swept contacts.
  Tune Rules.luau alongside it. Carry is 0.78, cooldown is 0.52 s and
  the final 0.13 s accepts buffered input. Running speed is 20 studs/s
  and the flight speed limit is 106 studs/s.
- src/client/SnapDisplay.luau handles the reticle, status, sounds and trails.
- src/server/init.server.luau supplies a Studio-only fallback chamber for a
  fresh build where the hand-built arena is absent. It reproduces the 17
  collision surfaces with simplified decoration.
- To rerun the regression checks, paste tests/MovementChecks.luau into the
  client Command Bar during Play. It simulates a separate body in the arena.

Use `rojo serve` from this directory to sync scripts to the open place. Save
the place in Studio to keep the original arena. To test a separate local
build, run `rojo build -o Gravitas.rbxlx` and open that file in Studio.

The default playground anchors and moves the local character. It does not replicate
or validate movement on the server. Use a single Studio player. Only the
test arena and spawn are collision candidates. Target parts must have the
GravitySurface tag. Keyboard and mouse on R15 are the tested controls.
Touch and controller input are experimental.

## Multiplayer trial

Build from the project root with `rojo build tests/authority.project.json -o Gravitas-Trial.rbxlx`.
Open that local file separately in Studio. Keep the default Rojo server disconnected
from the trial. Start **Server & Clients** with two players for manual movement tests.
Manual Play and manual Server & Clients use Practice (Hider movement, 0.52 s
snap recharge, no R reset). The scripted multiplayer
tests retain the competitive 5 s recharge to check early snap rejection.
The server moves each root,
the owning client predicts, and observers see replicated motion. No tags or rounds yet.

In the trial, **right-click** to Gravity Snap. Hold the **left mouse button**
and drag to orbit in free aim. **Ctrl** toggles center aim, **Shift** sprints while held
and **C** slides. Either side of the keyboard works for Ctrl and Shift.
Controller and touch keep progressive sprint near full stick deflection.

### Contextual vault (trial candidate)

Sprint toward the left side of Low_Block from the center of the chamber.
Hold forward and tap **Space** about 2–6 studs before the front edge.
If already against it, hold **Shift + forward** and tap **Space** to climb.
The bottom-center controls show a persistent vault hint. It changes to
**VAULT** during the move and **VAULT triggered** for one second afterward.
The jump adapts to the obstacle and carries your approach speed onto the
top. Try a slower approach or release forward before jumping to compare
with an ordinary jump. The candidate uses the existing jump animation.

### Movement feedback (trial candidate)

Try a sideways Q, then C and Space. Check how the view follows the turn
and drops into the slide. A fresh C just before a fast Snap landing can
redirect you along the new surface, even during slide recovery. The counters
beside Q and C show their separate cooldowns.

The extra camera bank only applies in locked aim. Roblox's reduced motion
setting disables the added bank, FOV changes and slide dip. The original
gravity rotation remains. The slide still uses the temporary seated
animation. See [testing notes](docs/MOVEMENT-ARCHITECTURE.md#local-movement-feedback).

### Ground dash (trial candidate)

Tap **Q** while standing on a floor, wall or ceiling. WASD or the movement
stick sets the direction. With no movement input you dash straight ahead
relative to the camera. Try a sideways dash, then dash forward and jump
as soon as the dash starts. Pressing both at once gives
you a normal jump. The HUD shows the separate 1.25 s dash cooldown.
Q commits to the chosen direction for 0.05 s, then allows a small steer.
Tap Q and C together or in quick succession to carry speed into a low turn.
If C is buffered just before slide recovery ends, the dash keeps its burst
until the slide actually starts.
Tap Q while sliding to stand and dash if there is headroom. Jump early
to extend your range, or stay low for clearance. Controller X and touch Dash are
experimental. See [dash checks](docs/MOVEMENT-ARCHITECTURE.md#ground-dash).

### Slide and slide jump (trial candidate)

After syncing, restart Play in your existing multiplayer place. Sprint on
open ground, tap **C** once, then press **Space** while
the HUD says **SLIDE**. Earlier jumps retain more speed. Try it again on a
wall or the ceiling. Controller B and a touch button are experimental.

Once airborne, hold **W+D** to bend a forward jump right, then release
to coast on the new line. Try the same turn from a sprint and from Q+C
into Space. A faster takeoff gives you a wider arc. Hold back to brake.

Try a **Snap landing** too. Right-click a distant wall, hold your exit
direction and tap C just before contact (within 0.12 s). A hard landing
can send you along the wall at up to 44 studs/s. If you're already moving
quickly along the wall, that trajectory sets the exit. Press Space once
the slide starts to leap off with the speed you carried in.

Ordinary slides require 18 studs/s and last up to 0.60 s. Steer into a
corner to carve, press backward to brake, or right-click to snap out with
standing clearance. Tight turns cost speed and fast slides take a wider line.
Under a low obstacle, **LOW** means the slide ended but you need to move
clear before standing. The camera eases down. The rig's existing sit clip
is a placeholder and may be absent on some avatars. See the
[mechanics and checks](docs/MOVEMENT-ARCHITECTURE.md#slide-and-slide-jump).

### Windows live updates

On `movement-sprint`, stop any old Rojo server on port 34873. Double-click
**Start Gravitas.cmd** in the checkout and keep the window open. In your
multiplayer place copy, connect Rojo to **GravitasTrial** at `localhost:34873`.
Wait for the watcher's commit number and let Rojo finish syncing before Play.
Restart Play after an update. Ctrl+C stops the session. No startup task is installed.

The launcher uses Git for Windows, existing GitHub credentials and Rojo on PATH.
It checks `origin/movement-sprint` every eight seconds plus fetch time. Only clean
fast-forwards are applied. The launcher accepts either `.git` or `.gravitas-git`.
Local edits, new non-ignored files or Git operations pause updates. Untracked
Studio saves and locks at the project root are fine. Git cannot see unsaved
Studio edits, so save the map separately. Stop the launcher before switching branches.

If paused, check Git status. Resolve local changes yourself, then the watcher
will retry. A diverged branch, launcher change or incoming place file requires
manual review. If fetching keeps failing, check your network and GitHub sign-in.
The launcher never commits, pushes or publishes. To test its Git behavior
in disposable checkouts, run `bash tests/LiveSyncChecks.sh` in Git Bash.

### Hold to sprint

For manual sync without the launcher, use `rojo serve tests/authority.project.json --port 34873`
and check that the plugin says **GravitasTrial**. The default **Gravitas**
session is the local playground. The Studio window title can differ from both.
Save your hand-built place separately before switching configurations. Check
the active place from the Studio Command Bar without changing anything.

```lua
print("Trial", workspace:GetAttribute("GravitasTrial"), "Authority", workspace.AuthorityMode,
    "Simulation present", game.ReplicatedStorage:FindFirstChild("Simulation") ~= nil)
```

Expect true, Server and true. Use the existing authority trial with its required
Workspace settings. Restart Play after syncing. Hold W on open ground to reach 20 studs/s.
Hold Shift to reach 28, then release Shift while moving to return to 20.
Toggle Ctrl during a sprint and check that aim changes without sliding.
Test brief stops, full stops, sharp turns, half-stick walking, wall/ceiling
running, jump, dash and right-click while sprinting. Watch for animation hitches on both clients.
The playground stays at 20 and keeps Shift/V for aim lock. See
[ground movement checks](docs/MOVEMENT-ARCHITECTURE.md#sprint-input).

For an automated run, use the trial's **Edit** Command Bar.

```lua
print(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "GravitasPair"))
```

Check both reports for PASS, final error at most 0.1 studs and a clean respawn.
The test waits 3 s after support before predicting a snap to a temporary
client-only wall. Use `"GravitasPairEarly"` instead for a 0.5 s startup stress
test. Use `"GravitasSlidePair"` to extend the normal route with a sprint,
slide, jump and diagonal air turn on the ceiling. Both players must see
the lowered stance, forward momentum, jump and change of heading. All three
include local/observer run-onset diagnostics. See
[animation checks and acceptance matrix](docs/ANIMATION-CHECKS.md).
For individual checks, run
`tests/SharedChecks.luau` in Play on either side or `tests/CorrectionCheck.luau`
in the trial client at rest on the spawn pad with full charge.

## Local checkpoint

`gravity-snap-v0.2` preserves the accepted Rojo source, checks and pre-migration docs.
The separate local backup is `Gravitas-v0.2-backup.rbxl` (outside Git). See the
[movement specification](docs/MOVEMENT-ARCHITECTURE.md) for planned changes.

This workspace denied creation of `.git`. From the project root, use the
alternate Git directory below while it exists. A regular clone uses ordinary Git commands.

```powershell
git --git-dir=.gravitas-git status
git --git-dir=.gravitas-git log --oneline --decorate
git --git-dir=.gravitas-git archive --format=zip -o "$env:TEMP\Gravitas-v0.2.zip" gravity-snap-v0.2
```

Extract the archive in an empty folder to test the baseline separately.
