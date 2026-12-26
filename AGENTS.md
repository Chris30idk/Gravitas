# Gravitas — Project guidance

- Read `docs/START-HERE.md` first and the relevant design/roadmap section before implementing a feature. Treat proposed choices as hypotheses, not locked requirements.
- Preserve the user's accepted Gravity Snap movement and use a separate match configuration for competitive balancing. Keep the playground preset for comparison.
- Work in Rojo-managed local Luau files for code and Roblox Studio MCP for world-building/runtime checks when connected. Do not overwrite unrelated Studio-created content or assume Studio-to-Rojo synchronization.
- Prioritize the next unfinished roadmap gate. Keep code modular where useful, reuse systems and avoid implementing entire backlogs at once.
- Verify functionality in Studio and report any untested behavior or limitations. A Rojo build alone is not a runtime test. Update the README or appropriate design documents when controls or decisions change.
- Use original game content and general game design principles. Do not copy the code, assets, exact animations, maps or unique presentation of other games. Untitled Tag Game is a benchmark for responsive movement, not a source to replicate.
- Maintain a fair skill curve, accessibility, server-side validation and cosmetic-only monetization direction. Avoid unbounded momentum, impossible-to-counter abilities, movement-based pay-to-win advantages and hidden competitive bonuses.
- Keep developer-facing files concise, use small reversible edits/checkpoints and distinguish current implementation from planned features.
