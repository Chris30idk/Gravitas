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
from the trial. Start **Server & Clients** with two players for a manual chase.
Both use Hider settings (5 s recharge, no R reset). The server moves each root,
the owning client predicts, and observers see replicated motion. No tags or rounds yet.

For an automated run, use the trial's **Edit** Command Bar.

```lua
print(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "GravitasPair"))
```

Check both reports for PASS, final error at most 0.1 studs and a clean respawn.
Only this test argument enables scripted input. It waits 3 s after support
before predicting a snap to a temporary client-only wall. For an early-spawn
stress test, use `"GravitasPairEarly"` instead of `"GravitasPair"`. This runs
the same check at 0.5 s after support without editing source. The report includes
prediction status at first pulse, input-to-prediction delay, prediction-to-recovery
delay and largest render-frame gap. A client MISS now fails the server test.
For individual checks, run
`tests/SharedChecks.luau` in Play on either side or `tests/CorrectionCheck.luau`
in the trial client at rest on the spawn pad with full charge.

## 1v1 chase trial (candidate; Studio acceptance pending)

Build `rojo build tests/chase.project.json -o Gravitas-Chase.rbxlx` and open
that output separately in Studio. Start **Server & Clients** with two players.
The first assigned player is Seeker (22 studs/s run, 112 max, 4 s snap); the
second is Hider (20, 106, 5 s). They spawn 24 studs apart in the existing chamber.
WASD, Q, Space, Shift/V and the camera are unchanged. The Seeker presses **E**
within 5 studs of the Hider to attempt a tag; walls and other collision solids
block tags. Misses and successful attempts consume a 0.6 s attack cooldown;
both players see the confirmed result. One second of protection starts when
both server lives are ready. One confirmed tag ends the attempt (movement
continues). Use Studio's Reset Character on either player to start a fresh
attempt; stop/restart to swap roles. This is intentionally not a round system.

Use the trial's Edit Command Bar for the automated integration probe:

```lua
print(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "GravitasChasePair"))
```

Check the PASS/FAIL result at zero shaping and again under the earlier 50 ms
per direction, 10 ms jitter and 0.5% loss settings. It tests server geometry,
far/near requests, roles, stale requests, duplicate captures and a respawn
using actual chase clients. The independent offline checks run from repository
root with Lua 5.3+ (or `texlua`):

```sh
texlua tests/chase/TagSessionChecks.lua
texlua tests/chase/ServerChecks.lua
```

See [Chase trial](docs/CHASE-TRIAL.md) for controls, security boundaries,
limitations and the manual acceptance matrix. The original default playground
and fixed-Hider authority build remain the baseline comparison.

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
