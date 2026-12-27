# Gravitas — Prioritized development roadmap

The immediate milestone is **fluid, stable multiplayer movement and foundational parkour**. Tagging and matches follow; the longer-term goal remains one fun match with a friend.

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
- [x] Local tester reported smooth run starts at `ff1244e`. See [animation notes](ANIMATION-CHECKS.md).
- [ ] Confirm the observer sees smooth starts under delay and loss, with no duplicate pose writer. Verify [diagonal turning](MOVEMENT-ARCHITECTURE.md#trial-avatar-turning) and mid-turn snaps on both clients.
- [ ] Check immediate spawn, buffered rollback, cue duplication, streaming boundaries, focus changes and disconnect cleanup. Compare camera and controls during manual two-player traversal.

**Gate:** both players traverse floor, walls and ceiling smoothly, independently and under delay/loss; invalid shifts cannot bypass recharge. Animation onset, correction and respawn regressions are resolved or explicitly characterized.

## 2 — Foundational multiplayer parkour (P0)

- [ ] Validate [hold-to-sprint controls](MOVEMENT-ARCHITECTURE.md#sprint-input) in GravitasTrial. Candidate implements progressive speed, braking, directional momentum and continuous run cadence. Check both players before accepting movement tuning.
- [x] Implement a [powerslide and slide jump candidate](MOVEMENT-ARCHITECTURE.md#slide-and-slide-jump) with buffered intent, bounded entry speed and gravity-relative clearance. Offline checks passed.
- [ ] Verify timing, low openings, blocked jumps, camera, snap exits and observer motion in Studio. Run `GravitasSlidePair` with and without delay/loss. The seated pose is temporary.
- [ ] Playtest [Q ground dash and right-click Snap](MOVEMENT-ARCHITECTURE.md#ground-dash) in both aim modes. Check dash-jump range and cooldown fairness against sprint and slide routes before accepting.
- [ ] Test stronger steerable dash, slide carving, same-tick Q+C, slide-to-dash clearance and a timed C before Snap contact, including during slide recovery. Compare with sprint on the same route. Verify that the reward for carrying speed leaves time to intercept. Check missed inputs, early jumps, observer motion and corrections under delay.
- [ ] Playtest [local movement feedback](MOVEMENT-ARCHITECTURE.md#local-movement-feedback). Check turn response, camera comfort, audio and cooldown readability during a chase. Replace the seated placeholder with an original slide animation before final polish.
- [ ] Add contextual vaulting, then wall kick, then landing roll, one transition at a time. Resolve action precedence, cancellation, and ordinary jump fallback. Compare universal vs specialized moves in traversal tests; do not finalize loadouts yet.
- [ ] Verify chained runs, jumps, slides, vaults and gravity transitions at 30/60/120 render FPS, with both aim modes, two clients and network shaping. Check animation, server validation, speed caps and no indefinite momentum loop.
- [ ] Only consider Air Brake, Gravity Rebound and additional candidates after the foundation is stable. See [movement candidate order](MOVEMENT-AND-ABILITIES.md#first-movement-additions-in-order).

**Gate:** movement is enjoyable without a match, accessible with base controls, readable to observers and stable under prediction. Use the same primary multiplayer trial project throughout; no separate place per mechanic.

## 3 — Tagging, first match loop and original graybox map (P0, after parkour)

- [ ] Revisit the isolated `chase-foundation` candidate (249b446); adapt or discard outdated assumptions rather than merging blindly. Basic server-authoritative tag needs configurable reach, LOS, cooldown, stale-life and duplicate prevention.
- [ ] Create a two-player chase, evaluate tags with the new movement, then add role assignment, head start, timer, capture status, victory, spectate/reset and rapid rematch.
- [ ] Build Orbital Station V0 with six traversable orientations, a central chamber, connected small rooms and alternate routes.
- [ ] Enforce valid target geometry and bounds. Validate paths using baseline movement and compare hider/seeker cooldowns. Fix camping, inescapable chase, stuck-camera and collision defects.
- [ ] Run repeated 1v1 then 1v2 sessions; collect player feedback before expanding content or roles.
- [ ] After the basic match is proven, test a limited data-driven loadout and role ability ecosystem. Validate slot/budget/role eligibility; start with Pulse and Decoy or Emergency Shift, one at a time.

**Gate:** repeated real-player matches are playable and both roles enjoyable; meaningful builds have strengths and weaknesses, no paid advantage. Record why each capture or escape happened and whether players want a rematch.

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
