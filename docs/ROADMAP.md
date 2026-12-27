# Gravitas — Prioritized development roadmap

The next milestone is **one fun, stable match with a friend**, not a public release.

Status key: [x] completed or observed in the current prototype; [ ] remaining. Every item below the current checkpoint is planned work, not an accomplished feature.

## 0 — Preserve the accepted prototype

- [x] Gravity Snap single-player laboratory and original Studio test chamber.
- [x] Wall, floor, ceiling and angled surface movement and jump.
- [x] Momentum carry, cyan targeting, buffered snap and camera reversal easing.
- [x] R15 walk/run/jump/fall animation integration and fallback.
- [x] Optional locked/free aim, Shift or V toggle.
- [x] Repeatable movement regression script.
- [x] Local Git checkpoint `gravity-snap-v0.2`. Restored 18 files, compared text after newline normalization and built the restored project with Rojo. See [restore instructions](../README.md#local-checkpoint).
- [x] Save the hand-built place separately, check the backup file and rerun the client movement suite. Reopen the backup before relying on it for restoration.
- [x] Extract Playground and Competitive presets with 5s/4s experimental cooldowns. Trial HUD shows remaining seconds.

**Gate:** user can reproduce the accepted movement on demand, restore it safely, and change cooldown without modifying movement code.

## 1 — Multiplayer foundation (P0, deepest technical risk)

- [x] Define [movement contracts](MOVEMENT-ARCHITECTURE.md) and extract shared solver, world queries and presets. Compare to v0.2 (1,260 simulated frames). Keep MovementChecks and SharedChecks.
- [x] Trial server simulation, predicted anchored root, server time, snap rules, speed bounds and fixed Hider role.
- [x] [Studio pair test](../README.md#multiplayer-trial) for independent motion, observed orientation, run/jump clips, rejected prediction, early snap, final position agreement and character replacement under simulated delay and loss.
- [ ] Check immediate spawn, buffered rollback, cue duplication, streaming boundaries, focus changes and disconnect cleanup. `GravitasPairEarly` now exposes startup timing without changing the movement solver; root cause not yet demonstrated. Compare camera and controls in a manual chase before migration.
- [ ] Accept basic server-authoritative tag with configurable reach, LOS, cooldown and duplicate prevention. Implemented in the separate chase candidate; offline tests pass, Studio acceptance remains open. No rewards yet.
- [ ] Validate the implemented separate 1v1 chase scenario in Studio (see [matrix](CHASE-TRIAL.md)). Run the integration probe with/without shaping and verify manual play.

**Gate:** a friend can see and chase you across walls and ceiling; both clients agree on roles and captures; invalid shifts cannot bypass match cooldown. Do not use player-reported position as sole evidence for capture.

## 2 — First match loop and original graybox map (P0)

- [ ] Full match loop: build on the candidate fixed role assignment and capture status; add head start, timer, victory, spectate/reset and rapid rematch.
- [ ] Build Orbital Station V0 with a ceiling and all six traversable orientations. A central chamber, connected small rooms and multiple routes. Use reusable simple modules.
- [ ] Enforce valid target geometry and map bounds; check paths using only baseline movement with a five-second hider cooldown.
- [ ] Evaluate 1v1 then 1v2; compare 5/4-second hider/seeker cooldown versus a shorter preset; compare direct tags and marked pursuit if needed.
- [ ] Fix any camping, inescapable chase, stuck-camera or platform collision failures before adding moves.
- [ ] Set up invitation/private test sessions and a quick after-match feedback form or log (no unnecessary personal data).

**Gate:** at least several repeated real-player matches are playable and both roles are enjoyable. Record why each capture or escape happened, and whether the next match is wanted.

## 3 — Grounded parkour and limited ability ecosystem (P1)

- [ ] Follow the [movement candidate order](MOVEMENT-AND-ABILITIES.md#first-movement-additions-in-order). Test one transition at a time and decide universal vs build membership through chases.
- [ ] Improve camera collision, animation blending, coyote/buffer windows, input feedback, midair steering and motion settings.
- [ ] Build simple data-driven loadout selector. Validate three slots/six-point budget and legal moves server-side; use a beginner preset.
- [ ] Add Pulse (seeker) and Decoy/Emergency Shift (hider), test them separately, then add a second distinct option per role.
- [ ] Verify builds remain viable in several routes; reject degenerate momentum loops and always-optimal ability combinations.

**Gate:** the default build is accessible and wins sometimes; meaningful alternatives have identifiable strengths and weaknesses, no compulsory paid or rare mechanics. Limit the first pool to 6–8 proven moves and around 2–4 abilities per role.

## 4 — Alpha experience and quality (P1)

- [ ] Clear lobby/spawn, movement practice, basic onboarding with visible cooldown and role objective. Default controls and accessible settings.
- [ ] PC controls, mobile touch aim/jump/snap/abilities and controller equivalents. Test on real devices early.
- [ ] Improve network prediction, collision/edge cases, server performance and exploit resistance.
- [ ] Test performance with representative maximum player count and a full-enclosed map. Profile physics, render, replication and effects.
- [ ] Finalize simple visual palette, original environment kit, lighting, role readability, sound cues and consistent feedback.
- [ ] Spectator flow, error states, late joins, recovery, reconnect and fast rematches.
- [ ] Run invite-only repeated sessions with beginners and experienced players.

**Gate:** players can learn the basic controls quickly, play several matches without a blocker and remain oriented in full 3D. Performance is acceptable on supported platforms. Fix major bugs and fairness blockers before a public alpha.

## 5 — Launch essentials (P2)

- [ ] 2–3 well-tested original arenas, shared structural kit and one primary mode.
- [ ] Server-owned data, cosmetic inventory and progression; handle failed saves and migrations.
- [ ] Clear, fair rewards and cosmetics, readable store and receipt validation if monetization is enabled.
- [ ] Moderation-safe social design, reporting, platform policy checks and any required content questionnaire.
- [ ] Game icon, thumbnails, concise authentic gameplay trailer, description and first-session onboarding. Avoid promises of features not yet shipped.
- [ ] Basic analytics for session length, quit points, first snap success, role outcomes, loadout pick/win rate, reasons for failed inputs. Review metrics privately.
- [ ] Private beta, fix launch-blocking issues, snapshot release code/place/config and define rollback procedure.

## 6 — Post-launch (P3 / conditional)

- [ ] Additional gravity-aware arenas, modifiers, cosmetic sets and emotes from the established art kit.
- [ ] Infection or team modes only if the primary queue can sustain them.
- [ ] Party/private game rules, practice/time-trial modes, spectator polish.
- [ ] Ranked matchmaking and credible competitive integrity once sufficient population and balance are demonstrated.
- [ ] Tournament formats, private brackets, cumulative scores and replay/highlight support.
- [ ] Sustainable recurring content cadence based on actual effort. No weekly promise until the pipeline is proven.

## Playtest scoreboard (targets for investigation, not claims)

Record date, tested commit/version/config, map, player count, input device and roles.

| Question | Initial target or observation |
| --- | --- |
| Can a first-time player understand the objective? | Within 15 seconds of onboarding |
| Can they complete the first snap? | Within 30 seconds |
| Do they understand the visible cooldown? | Can explain when the next snap is available |
| Can they recover from a mistaken snap? | No unavoidable death or indefinite trap in ordinary navigable space |
| Are 180-degree shifts comfortable? | Ask players; test reduced motion and clarity |
| Is seeker stronger without being unfair? | Record capture times, escapes and reported agency for each role |
| Is camping dominant? | Observe stationary hiders and seeker's ability to locate them |
| Does the build matter fairly? | Track route choice and pick/win performance across skill levels |
| Is the game replayable? | Ask for voluntary rematch and reason; avoid treating small samples as proof |
| How costly is waiting? | Aim for a short lobby/rematch, roughly under 20 seconds once in a server |

Prioritize user-visible defects and follow measured outcomes. Preserve a working baseline before changing mechanics, and change one or two variables at once.
