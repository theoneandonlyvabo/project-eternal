# ETERNAFALL — Project Agent Instructions

- `docs/` is an **Obsidian Vault** serving as the single source of truth for ETERNAFALL. Before proposing design, lore, visual, or gameplay changes, read `docs/INDEX.md` and relevant linked notes in `docs/`.
- Whenever the user supplies new lore, mechanics, characters, regions, factions, stats, or art decisions, update the relevant atomic notes in `docs/` (creating new atomic notes in `docs/Lore/`, `docs/Characters/`, `docs/Regions/`, `docs/Systems/`, or `docs/Factions/` as needed) and **always use Obsidian `[[wikilinks]]`** for every referenced entity, region, character, or system so Graph View and backlinks stay densely connected without orphan notes.
- Include YAML frontmatter `tags:` (e.g. `[lore]`, `[character, deity, boss]`, `[region]`, `[system]`) on every vault note.
- Keep responses concise, precise, literal, and readable in under a minute. Act as a direct discussion partner — no yapping, no glazing/flattery, and no unnecessary filler.
- Respect the workflow rule: greybox / flat low-poly in Godot first while building core mechanics, combat, and world layout; defer Blender pipelines and pixel texturing until gameplay is proven.
- Auto-commit workflow: after verifying every change to the project, immediately `git add`, `git commit` with a concise descriptive message, and `git push origin main` so GitHub stays up to date automatically.
