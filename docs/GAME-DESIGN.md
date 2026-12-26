# Gravitas — Game design document

## 1. Product identity

**Pitch:** A competitive social game of hide-and-seek and pursuit inside enclosed sci-fi arenas, where personal gravity can be redirected and movement builds create distinct escape and hunting strategies.

**Audience:** Roblox players who enjoy a quick, accessible game with friends, expressive movement, satisfying encounters and the option to master a genuinely competitive game. PC, mobile and controller are eventual targets.

**Agreed direction**

- Hide-and-seek/pursuit is the primary genre; direct combat is secondary.
- Every playable plane is accessible with Gravity Snap, including ceilings. Roofs are designed as actual traversable game space.
- Movement is satisfying on its own, simple to learn and capable of high-skill execution.
- Two independent build layers: shared mobility choices, and asymmetric hider/seeker abilities.
- Seekers are more powerful in direct confrontations; hiders have meaningful escape, stealth and deception opportunities.
- Distinct nostalgic-leaning retro sci-fi style with modern polish. Build original maps, assets, code and animations.
- Monetization should preserve fair competition; no purchased movement or capture advantage.
- Long-term social play, tournaments and a sustainable content update pipeline.

**Core test:** Would a player voluntarily replay an undecorated match with friends? The novelty of walking on a ceiling must turn into tactical decisions and interesting pursuit.

## 2. Gameplay loop (proposed)

1. Join the social lobby, practice movement and choose mobility and role loadouts.
2. Select an arena, assign roles and explain the objective.
3. Hiders receive a short head start. Seekers are released into the same enclosed map.
4. Seekers locate and pursue hiders; both traverse walls, ceilings, platforms and alternate routes.
5. Hiders use cover, build synergies and role abilities to evade capture. Seekers use tracking, interception and brief counterplay effects.
6. Remaining hiders face increased pressure if stalemates or camping are a problem.
7. Resolve win conditions and rewards, briefly show highlights/results, then immediately offer a rematch.

Initial private tests should use a 1v1 or 1v2 setup; expand toward a 1–2 seeker / 6–10 hider match only once pacing and networking hold up. Candidate public round length: 3–5 minutes, with a roughly 15–20-second hiding period. Numbers are provisional.

### Capture and round rules

- First implementation: server-validated contact/tag with a short, readable reach and clear feedback. Compare instant tags to a mark-and-capture pursuit window; do not assume the latter is better until tested.
- Hiders win by surviving the timer (team or individual scoring is TBD); seekers win by capturing everyone.
- Elimination must not create several minutes of boredom. Test spectating, quick short rounds or limited rescue/infection variants.
- Seekers should have a small mobility advantage and stronger pursuit tools, but a clever hider can still escape. Both must have agency and readable counterplay.
- Camping mitigations, if needed: occasional location hints, optional objectives, map changes or sudden-death pressure. Prototype a baseline round before adding them.

## 3. Movement identity

Gravity Snap redirects individual gravity toward an aim-selected surface. It preserves a fraction of momentum, gives a launch impulse, lands with satisfying feedback and lets players walk normally in the new orientation.

See the [movement specification](MOVEMENT-ARCHITECTURE.md) for design references and rules, and [movement and abilities](MOVEMENT-AND-ABILITIES.md) for tuning and candidates.

- Universal Gravity Snap, running, directional movement, jumping and assisted targeting.
- Default to adjustable third person with free cursor and optional locked aim. Preserve smooth 180-degree transitions and camera collision handling. Test corner peeking during chases.
- Leading competitive setting: a single snap with 5s cooldown (hider), around 4s (seeker); compare actual chases before locking values.
- Candidate universal parkour foundation: sprinting, sliding, simple vaulting and landing rolls. The user has expressed interest in the responsiveness of Untitled Tag Game, but exact universal-versus-equipped membership remains open.
- Specialized, mutually exclusive build choices provide distinct playstyles and meaningful weaknesses. Avoid forcing beginners to learn every technique.

## 4. Arenas and level design

Maps are enclosed 3D playgrounds, not ordinary ground-only maps. Each wall, floor, ceiling and eligible platform underside is a potential traversable surface. Enclosed roofs must be interesting, navigable and visually distinct.

### Map design rules

- Provide multiple horizontal and vertical routes, clear landmarks, distinct surface palettes and readable orientation.
- Design cover and obstacles on ceilings and walls as deliberately as on the floor.
- Gravity Snap alone must permit access to every intended competitive zone. Special build moves can create shortcuts, not exclusive unreachable hiding spots.
- Test all routes with the long snap cooldown; players must be able to move around between shifts and leave a surface without being stranded.
- Avoid indefinite hiding pockets, unavoidable dead ends, extremely long sightlines, tiny unintentional collision ledges or hard-to-read visual clutter.
- Use geometry that serves several builds: open launch lanes, curved/angled ramps, close-range chambers, low obstacles, corners and varied elevation.
- Avoid a single optimal circuit that both roles can loop indefinitely.
- Verify camera clearance, targetability, escape paths, spawn protection, bounds and capture LOS/reach from every supported orientation.

### Content plan

| Priority | Arena | Purpose |
| --- | --- | --- |
| Existing | Gravity Snap movement laboratory | Mechanics and regression tests |
| First playable map | Orbital Station | Compact enclosed station with a central atrium, intersecting corridors, elevated walkways and maintenance alcoves |
| Later | Reactor Core | Tall containment chamber with alternate vertical routes |
| Later | Excavation Site | Enclosed lunar mining facility with irregular but clear traversable surfaces |
| Later | Biosphere | Traversable dome enclosing geometric architecture |
| Later | The Anomaly | Facility constructed in conflicting orientations |

Reusable map kit: wall/floor/roof panels, corridors, junctions, corner pieces, shafts, chambers, platforms, slopes, rails, low obstacles, doors and orientation-independent lights. Start with 10–15 primitives before investing in a custom map authoring tool. Author a small original graybox map first, then create decorative meshes and textures around proven traversal routes.

## 5. Presentation and identity

Retro-orbital futurism: muted navy, cream, steel blue, amber and teal; chunky stylized geometry, analog terminals, expressive silhouettes, industrial orbital structures and restrained lighting/particles. Reference older games' clarity and character rather than copying their assets or visually degrading the game.

- UI hierarchy: clear reticle, snap availability, role abilities, timer, team/remaining players, capture feedback.
- Camera: smooth transitions, sensitivity, optional lock, reduced motion, FOV and effect settings; test disorientation on opposite-gravity snaps.
- Audio: distinctive original launch, impact, detection and capture cues that convey useful game state. Use original or authorized assets.
- Character art: stylized astronaut/retro robot suits and expressive helmets are concept directions, not a finalized character system. R15 is the current prototype rig.
- Cosmetics: gravity trails, magnetic boots/effects, helmet and suit variants, emotes, unique finish/victory animations. Ensure cosmetics cannot make players harder to see, disguise a role or obscure cues.
- Existing AI-generated vision concepts are in the conversation; they are aesthetic references, not production assets.

## 6. Progression and monetization (after core fun is proven)

- Make all gameplay-affecting moves and role abilities fairly accessible. Prefer all competitive choices being unlocked in ranked/private competitive matches. Avoid paid advantage, randomized competitive power and paid cooldown/speed upgrades.
- Cosmetic shop with clear direct prices; cosmetics may also be earned from gameplay. Seasonal cosmetic rewards, achievement cosmetics and private-lobby customization can be revisited later.
- Rewards: participation, team/role accomplishments, successful chases and escapes, achievements. Avoid incentives that reward camping, abandoning games or farming inexperienced players.
- Avoid building complex economies or retention systems until the core match loop is validated.
- Keep entitlements server-authoritative; verify MarketplaceService receipts and persistence before selling anything.

## 7. Later competitive and social features

Casual public queues, friend parties, private/server-hosted games, customizable match settings, spectating, time trials and practice challenges. Once balance and a player base warrant them: ranked matchmaking, tournaments, brackets, leaderboards, replay/highlight tools. Modes under consideration: classic hunt (first), infection, team hunt and small competitive duels. Avoid fragmenting a small player population across too many queues.

## 8. Competitive landscape

Benchmarks, not content to recreate:

- [Untitled Tag Game](https://www.roblox.com/games/14044547200/untitled-tag-game): responsive parkour, clear movement controls, nostalgic social identity (closest established mechanic/feel benchmark).
- [Tag Rivals](https://www.roblox.com/games/83111192909298/TAG-RIVALS): competitive tag modes and social/ranked structure.
- [Don't Get Tagged!](https://www.roblox.com/games/99960605242095/DONT-GET-TAGGED): pursuit with movement abilities.
- [Hide and Seek Extreme](https://www.roblox.com/games/205224386/Hide-and-Seek-Extreme): accessibility and asymmetric roles.
- [Flee the Facility](https://www.roblox.com/games/893973440/Flee-the-Facility): empowered seeker and shared survivor tension.
- [Evade](https://www.roblox.com/games/9872472334/Evade): movement-based social survival.
- [Blade Ball](https://www.roblox.com/games/13772394625/Blade-Ball): short, understandable rounds and a cosmetic content strategy.
- [Gravity Tag](https://www.roblox.com/games/92292476665074/Gravity-Tag): was unavailable when checked; its gameplay and failure/success cannot be established from that listing.

Gravitas stands out if personal gravity changes the decisions and routes of a chase, the builds feel meaningfully different, and the competitive role system remains fair. The combination is a hypothesis, not proof of an uncontested market or future revenue.

## 9. Open decisions

- Classic tag vs marked pursuit; rescue/captured-player handling; scoring, hiding phase and round size.
- Match gravity cooldown and whether one charge is enough; minimum mobility if a shift is on cooldown.
- Universal moves vs specialized loadout moves (avoid duplicating the same action).
- How many slots/points and role abilities; whether builds may change between rounds.
- R15 vs custom astronaut rigs for release.
- Actual launch maps, style, progression pacing, monetization, tournament format and update frequency.

Resolve these via small playtests. Do not freeze untested proposals into production code or marketing claims.
