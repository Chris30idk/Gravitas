# 1v1 chase trial — candidate on top of 2d3007c

**Status:** implemented, offline validation passed, Studio acceptance pending.
Do not treat this checkpoint as the accepted multiplayer build or start parkour
until the chase gate is tested. No changes to the shared motion solver, world
queries, presets, camera, animations, input bindings or default playground.

## Scope and decisions

- `tests/chase.project.json` reuses the fixed-step authority adapter and existing
  generated 17-solid chamber. No new map/parkour/round system. The original
  `tests/authority.project.json` retains both Hider roles, original spawn,
  scripted route and 3 s correction warmup.
- First two assigned players hold Seeker/Hider roles until they leave. The
  authority adapter reads the server's role once on life initialization only;
  the existing Competitive rules provide the already-proposed 4/5 s snap and
  22/20 run speeds. Third players are excluded from this Studio-only trial.
- Each role spawns at X = -12/+12 relative to the spawn pad. Movement stays
  enabled during waiting/protection/capture. When both server roots initialize,
  tag activation waits 1 s. A capture latches once for that pair of lives.
  Reset Character on either player opens a new protected attempt. Capture count
  is diagnostic session state only, not points, rewards or persistence.
- E sends an attempt containing only the server-replicated current epoch. The
  server chooses the opponent; no client target, coordinates, hit, gravity,
  timestamp or cooldown is accepted. At most one processed request per 0.1 s;
  legal attempts consume 0.6 s even when out of range or blocked.
- Tag reach is an initial inclusive **5 studs center-to-center**. A static-solid
  ray between current authoritative roots must be clear (arena + spawn pad,
  same filter as movement). No facing restriction or global-up assumption.
  Characters do not collide/occlude. Zero-distance valid overlap is taggable.
- `TagSession` owns epoch, protection, cooldown and capture latch. `StartChase`
  refreshes membership/lives before each request and on Heartbeat. Capture
  commits on the server, not in predicted/replayable movement. Only confirmed
  state is replicated. The HUD offers immediate attempt feedback, followed by
  the server's verdict, and both clients see the captured phase.

## Test / acceptance

| Check | Status |
| --- | --- |
| Verified baseline 31 blob hashes and full tree against GitHub 2d3007c | PASS |
| `texlua tests/chase/TagSessionChecks.lua` (pure policy/lifecycle) | PASS |
| `texlua tests/chase/ServerChecks.lua` (actual server handler with fake services/raycast) | PASS |
| `GravitasPair` baseline 2 clients with/without shaping | Pending after edits |
| `GravitasPairEarly` startup stress, status + timing telemetry | Pending |
| Static path/mapping validation of all 3 project JSONs and no changes to shared `src`, default/baseline mappings | PASS |
| `rojo build` all three project files; Luau/Studio runtime | Pending (tools unavailable in this environment) |
| `GravitasChasePair` actual two-client integration, zero/shaped network | Pending |
| Manual chase and all orientation/edge checks below | Pending |

The offline tests execute the real pure session and actual server handler with
Lua-compatible mocks. They do not establish engine behavior, Roblox replication,
client GUI/input, actual wall obstruction or solver timing. The Studio probe
exercises the real tagged geometry, movement inputs, roles, range, stale and
wrong-role attempts, duplicate prevention and hider replacement. Follow the
[README](../README.md#1v1-chase-trial-candidate-studio-acceptance-pending).

### Manual Studio matrix

1. Verify unchanged playground (Q, both aim modes, R, half-turn, jump, buffer,
   0.52 s cooldown) and rerun MovementChecks/SharedChecks. Run `GravitasPair`
   and `GravitasPairEarly` at zero shaping and 50 ms delay/10 ms jitter/0.5% loss
   per direction. Compare peak ping and prediction/correction metrics to 2d3007c.
2. In 1v1, verify distinct roles and spawn positions, 4/5 s recharge, role
   visibility, protection, only E from the Seeker, missed/blocked/confirmed
   feedback, and no duplicate capture when spamming E or holding it.
3. Approach on floor, wall, ceiling, differing up vectors, jumping and mid-snap;
   try near reach boundary and opposite sides of geometry. Verify no tag through
   walls and record apparent misses/hits under shaping; no perfect client/server
   agreement is expected on the exact reach boundary with current-time checks.
4. Respawn both roles separately; try stale epoch, immediate spawn attempt, death
   during request, and departure/rejoin. New life must reset protection/latch,
   preserve role, and never receive a delayed old-life capture.
5. Try focus changes, both aim modes, fast reversals, repeated snaps and observer
   readability. Compare pursuit enjoyment by restarting the trial with roles
   reversed. Record latency, capture distance/visibility and player feedback.

## Known limitations and startup investigation

- Current-time server position checks intentionally have **no rewind/lag
  compensation**, swept tag volume, predicted capture, hitboxes beyond root
  centers, or high-speed crossing detection. This avoids unverified late hits
  through walls; under latency, a seeker may see a nearby opponent who has
  already left server reach. Measure before choosing bounded lag compensation.
- Very small client/server cooldown timing differences can cause a rejected
  attempt; the server is authoritative. The UI is basic keyboard-only feedback.
- This is not a fair full round: no hide-time lock, timer, role swap, elimination,
  spectating, score/rewards, or anti-reset policy. Existing movement may continue
  while waiting or after capture, and the first player can preposition. Reset
  is only a test convenience. Do not ship as competitive gameplay.
- Early-spawn correction on the accepted movement trial occasionally approached
  its 1.5 s timeout. Existing evidence is consistent with startup/prediction
  readiness or render stalls, but cannot distinguish them. The new `GravitasPairEarly`
  mode preserves the acceptance threshold, logs initial prediction status,
  first-input-to-predicted-launch and predicted-launch-to-recovery times and max
  render gap. The gate now fails on a client MISS even when final positions agree.
  Compare early vs steady runs before changing prediction initialization; no solver
  fix, timeout relaxation or speculative networking stack was introduced.

Next: run Studio matrix, record results, fix measured defects, accept gate 1;
then add minimal match loop, followed by foundational parkour in roadmap order.
