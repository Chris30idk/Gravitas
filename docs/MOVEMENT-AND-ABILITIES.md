# Gravitas — Movement, loadouts and role abilities

## Existing prototype and intended match baseline

| Parameter | Accepted V0.2 playground | Proposed hider | Proposed seeker |
| --- | --- | --- | --- |
| Ground run | 20 studs/s | 20 | 22 |
| Full sprint (candidate) | Disabled | 28 | 30 (unused preset) |
| Maximum speed | 106 studs/s | 106 | 112 |
| Snap cooldown | 0.52s | 5s | 4s |
| Snap charges | No separate charge system | 1 | 1 |
| Momentum carry | 0.78 | 0.78 | 0.78 |
| Jump speed | 48 studs/s | Start same | Start same |
| Snap impulse / gravity | 34 / 98 | Start same | Start same |
| Ordinary gravity | 122 studs/s² | Start same | Start same |
| Snap buffer / jump buffer / grace | 0.13 / 0.14 / 0.10 s | Start same | Start same |

Both proposed presets exist in `src/shared/Movement/Rules.luau`. Only Hider runs in the multiplayer trial. Preserve the fast playground for chains. Compare 5 seconds to 3 seconds or rechargeable charges in real matches, varying one parameter at a time.

## Base movement

Keep personal gravity, directional running, jumping, free aim, optional locked aim, and a forgiving target selection available to every player.

The [movement specification](MOVEMENT-ARCHITECTURE.md) owns input priority, momentum and networking decisions. Test sprint acceleration, sliding, vaulting and landing rolls as possible shared actions. Keep basic routes open to beginners.

### Input design (proposed)

| Action | Current prototype | Candidate game mapping |
| --- | --- | --- |
| Move | WASD, hold Shift to sprint in multiplayer trial | WASD / left stick / touch stick |
| Aim | Left-drag in trial, right-drag in playground | Controller and touch equivalents |
| Snap | Right-click in trial, Q in playground | Controller R2 / touch Snap |
| Ground dash | Trial only. Q with WASD or camera forward | Controller X / touch Dash |
| Jump | Space | Space; contextual vault/wall kick if equipped and valid |
| Powerslide | Trial only. C, then Space for slide jump | Controller B / touch Slide. Landing roll deferred |
| Aim mode | Ctrl in trial, Shift or V in playground | Toggle free and locked aim. |
| Role abilities | Not implemented | Two clear rebindable buttons |
| Reset | R | Practice only. No exploitable instant reset in matches. |

Avoid many dedicated movement keys. Specify context precedence (e.g., landing roll vs slide and vault vs jump) and offer consistent input cues. Test mobile early, including using free aim with touch.

## Mobility builds (proposed)

Players equip a subset of specialized mobility options around Gravity Snap. The initial experiment is three slots and six points. Base actions should stay available to everyone; if a move below becomes universal, it costs no points and its specialized variant must offer a distinct tradeoff or be removed. No mandatory prerequisites to use basic navigation.

### Candidate pool and original scoring

Ratings are subjective initial estimates (1–10): fun, ease of balancing, implementation difficulty (10 = hard). Points are illustrative purchase-budget units for the loadout, not a price. Ranking heuristic is 40% fun + 35% balance + 25% ease (11 − difficulty). Evaluate through playtests. The candidate list deliberately includes overlaps, rather than promising 30 launch mechanics.

| Move | Function | Points | Fun | Balance | Difficulty |
| --- | --- | ---: | ---: | ---: | ---: |
| Powerslide | Conserve speed along current plane | 2 | 10 | 9 | 3 |
| Slide Jump | Carry slide momentum into a jump | 1 | 10 | 9 | 3 |
| Wall Kick | Push off a wall without shifting gravity | 2 | 10 | 9 | 4 |
| Momentum Roll | Time a landing roll to conserve speed | 2 | 9 | 10 | 4 |
| Air Brake | Deliberately reduce flight speed | 1 | 8 | 10 | 2 |
| Magnetic Skid | Convert excess landing speed to controlled slide | 2 | 10 | 9 | 5 |
| Long Jump | Jump farther in a clear horizontal direction | 2 | 8 | 9 | 2 |
| Gravity Rebound | Push off a surface shortly after a landing | 3 | 10 | 8 | 5 |
| Wall Slide | Control descent against a surface | 1 | 9 | 9 | 5 |
| Dive | Directional downward launch relative to gravity | 2 | 9 | 8 | 4 |
| Ground Pound | Accelerate toward the current floor | 2 | 8 | 9 | 3 |
| Double Jump | Extra jump in the air | 2 | 8 | 8 | 2 |
| Ledge Vault | Assist crossing an obstacle | 1 | 9 | 10 | 7 |
| Dodge Roll | Brief directional evasion | 2 | 8 | 8 | 3 |
| Surface Surf | Control velocity along angled geometry | 2 | 10 | 8 | 7 |
| Wall Cling | Briefly hold to a surface without changing gravity | 1 | 8 | 8 | 4 |
| Air Dash | Bounded directional burst in flight | 3 | 10 | 6 | 3 |
| Gravity Drop | Detach and fall along the defined alternate gravity | 1 | 8 | 8 | 4 |
| Charged Jump | Charge a stronger jump | 2 | 8 | 8 | 4 |
| Burst Sprint | Short ground acceleration | 2 | 7 | 8 | 2 |
| Gravity Anchor | Resist environmental gravity changes briefly | 2 | 7 | 9 | 4 |
| Bunny Hop | Timed successive jumps conserve speed | 2 | 9 | 6 | 5 |
| Rail Grind | Travel along designated rails | 2 | 9 | 9 | 8 |
| Gravity Feint | Cancel a shift before completion under strict rules | 2 | 9 | 7 | 6 |
| Glide | Slow airborne descent | 2 | 8 | 7 | 5 |
| Gravity Slingshot | Reward well-timed redirection with a bounded benefit | 3 | 10 | 5 | 7 |
| Wall Run | Brief wall traversal without changing current gravity | 2 | 10 | 6 | 8 |
| Ledge Grab | Temporarily catch a ledge | 1 | 7 | 9 | 7 |
| Ceiling Crawl | Move while attached to ceiling under distinct conditions | 2 | 7 | 7 | 7 |
| Grapple | Pull or swing along a tether | 4 | 10 | 5 | 9 |

### First movement additions, in order

1. Powerslide and Slide Jump (test basic slide as universal, enhanced slide-jump as a specialization).
2. Simple contextual vaulting, then Wall Kick (wall kick and Gravity Rebound must have distinct triggers).
3. Landing Roll with a short input timing window (compare to automatic Magnetic Skid; merge if redundant).
4. Air Brake.
5. Gravity Rebound.
6. Dive and Double Jump only if the first additions prove fair.

This order optimizes fun and useful routes. Begin after the multiplayer movement/animation gate, before tagging or rounds. Validate each action with two clients and delay/loss. No full grapple, rail grind, special ceiling crawl, or high-speed slingshot until standard movement and collision are stable.

### Example builds to compare

| Build | Equip | Points | Strength and weakness |
| --- | --- | ---: | --- |
| Velocity | Powerslide, Slide Jump, Momentum Roll | 5 | Sustained efficient routes; harder to turn in tight spaces |
| Acrobat | Wall Kick, Double Jump, Air Brake | 5 | Precise changes of direction; less sustained speed |
| Gecko | Wall Cling, Wall Slide, Ledge Vault | 3 | Strong surface navigation; less airborne range |
| Orbiter | Grapple, Air Brake | 5 | Air trajectory control; limited ground options |
| Rebound | Gravity Rebound, Wall Kick, Air Brake | 6 | Fast surface redirects; timing-dependent |

If the points system penalizes a player for picking complementary moves, consider including a preset with the lowest-complexity move bundle or simplifying to fixed category slots. A build must not make another player's essential traversal path inaccessible. Do not award stats that stack without a speed cap.

### Balance rules

- Cooldowns and recovery windows must be readable to both roles.
- Reward skillful timing, geometry and route choice. Do not allow a combo to remove all recovery or stack unbounded speed.
- Add moves as composable actions with explicit activation checks, costs, cooldowns, state transitions and interruption/cleanup rules.
- Establish how moves interact with snaps, impulses, jumps, capture, reset, disconnect, stun and airborne states.
- Preserve a common movement speed floor, intuitive controls and a beginner-friendly default build.
- Do not sell access to stronger mechanics.

## Role abilities

Role-specific loadouts are separate from the universal and mobility builds. The leading proposal is two equipped abilities per role, auto-selected by assignment. Seekers get stronger hunting/capture tools; hiders get escape/misdirection. Keep cooldowns, telegraphs and effective range visible and testable. Not all candidates will be implemented.

### Hider pool

| Ability | Intended effect | Counterplay / risk |
| --- | --- | --- |
| Decoy | Spawn visible, temporary false movement signature | Observant seekers recognize behavior or inspect |
| Phase Trail | Hide recent movement trail briefly | Still visible in line of sight |
| Ghost Step | Mute footsteps temporarily | No immunity to direct sight |
| Repulsion | Limited impulse away from current surface | Predictable path and speed cap |
| Gravity Mine | Telegraph temporary field affecting a pursuer | Detect and avoid; no permanent trap |
| Emergency Shift | Restore a snap under strict recharge rules | Long role-ability cooldown; no infinite loops |
| False Signature | Generate misleading detection signal | Distinguishable information when checked |
| Momentum Theft | Brief speed transfer within limited range | Risky balance, visible telegraph; defer |
| Afterimage | Leave a fake version of previous trajectory | Time-limited and recognizable |
| Distortion | Short, visible concealment effect | Must not be impossible to detect |
| Rescue Pulse | Free a nearby captured teammate if capture permits it | Only if rescue mechanic is chosen |
| Gravity Swap | Consensual teammate orientation swap | Complex positional fairness; defer |

### Seeker pool

| Ability | Intended effect | Counterplay / risk |
| --- | --- | --- |
| Gravitational Pulse | Indicate nearby hider positions briefly | Range/cooldown/clear warning; do not permanently reveal |
| Singularity | Pull toward a telegraphed point | Escape before activation or stay outside field |
| Gravity Lock | Briefly deny target's snap | Visible onset, short duration, immunity window; avoid helplessness |
| Hunter's Mark | Intermittent location information on a spotted hider | Break line of sight, limited duration |
| Overdrive | Temporary bounded acceleration or cooldown benefit | Telegraph, timed power window |
| Shockwave | Brief impulse away from surfaces | Range cap, safe collision response |
| Tether | Limited capture or movement restriction | Breakable, range and line-of-sight requirements |
| Echo Vision | See recent movement traces | Trails expire; concealment tools interact |
| Interception | Directional launch toward marked target | Avoid auto-win pursuit, capped speed and target prediction |
| Null Field | Temporarily disable special role abilities inside area | Bounded area, obvious effect, maintain basic movement |
| Gravity Trap | Alter travel orientation in visible temporary zone | Avoid involuntary camera snaps; warn before trigger |
| Overload | Temporary environmental gravity disturbance | Clear warning, predictable rules; defer |

### First role abilities to build

Begin with no abilities to calibrate the core chase. Add one per role: a limited Pulse for detection and a Decoy or Emergency Shift for hider decision-making. Add a second per role only after the first pair improves gameplay. Test whether a modest seeker movement advantage actually matters at match size. Capture must remain fair, readable and validated.
