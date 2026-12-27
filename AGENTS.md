# Gravitas — Project guidance

- Start with `docs/START-HERE.md` and the current gate in `docs/ROADMAP.md`. For movement read `docs/MOVEMENT-ARCHITECTURE.md` and only the relevant tuning table or module. Keep untested proposals labeled.
- If this checkout has `.gravitas-git` and no `.git`, use `git --git-dir=.gravitas-git` from the project root. The baseline tag is `gravity-snap-v0.2`. Keep repository metadata out of commits.
- Preserve the user's accepted Gravity Snap movement and use a separate match configuration for competitive balancing. Keep the playground preset for comparison.
- One gravity-relative simulation owns motion. Keep input, camera, animation and effects separate. Test authority changes in a place copy. Check buffer timing, half-turns, both aim modes and observer motion before migration.
- Build the Studio authority trial with `tests/authority.project.json`. Use the [README pair tests](README.md#multiplayer-trial) for network changes. Reuse the same authority project for movement iterations; keep the default project local. Tagging stays deferred on `chase-foundation`.
- Work in Rojo-managed local Luau files for code and Roblox Studio MCP for world-building/runtime checks when connected. Do not overwrite unrelated Studio-created content or assume Studio-to-Rojo synchronization.
- Prioritize animation/prediction stability, then foundational multiplayer parkour, before tagging or rounds. Follow the next unfinished roadmap gate. Keep code modular where useful, reuse systems and avoid implementing entire backlogs at once.
- Verify functionality in Studio and report any untested behavior or limitations. A Rojo build alone is not a runtime test. Update the README or appropriate design documents when controls or decisions change.
- Use original game content and general game design principles. Do not copy the code, assets, exact animations, maps or unique presentation of other games. Untitled Tag Game is a benchmark for responsive movement, not a source to replicate.
- Maintain a fair skill curve, accessibility, server-side validation and cosmetic-only monetization direction. Avoid unbounded momentum, impossible-to-counter abilities, movement-based pay-to-win advantages and hidden competitive bonuses.
- Keep developer-facing files concise, use small reversible edits/checkpoints and distinguish current implementation from planned features.
