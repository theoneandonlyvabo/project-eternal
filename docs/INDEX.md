---
tags: [moc, index]
---
# ETERNAFALL — Obsidian Knowledge Vault

Master Map of Content (MOC). Open `docs/` as an Obsidian Vault to inspect Graph View and backlinks across lore, characters, regions, and systems.

## Core Pillars (MOCs)
- [[GAME_DESIGN]] — Core experience, middle-ground pacing, protagonist philosophy, reference pillars.
- [[WORLD_LORE]] — Master overview of [[Witherfeld]], [[The Time Loop]], pantheon, and regions.
- [[SYSTEMS]] — Master overview of RPG mechanics, stats, combat, and progression.
- [[VISUAL_STYLE]] — Locked keywords (`constraint`, `low poly`, `psx style`), GL Compatibility & PSX budgets.
- [[ARCHITECTURE]] — Godot 4.8 project layout, scenes, scripts, and input map.

## Lore Nodes
- [[Witherfeld]] · [[The Time Loop]] · [[Withershards]] · [[Wither Storm]] · [[Dragons]]

## Character & Deity Nodes
- [[Eterna]] *(Protagonist / Pure Timeweaver / Narrator / True Final Boss)*
- [[Theron]] *(First God / Myth / The Coward)*
- [[Lucian]] *(King of [[Citadel of Solvar]] / False Hope)*
- [[Drael]] *(Dragon Blood & Arcane)*
- [[Orion]] *(Recurring Rival / Destruction & Corrupted Red Time)*
- [[Claude]] *(Curator NPC)*
- [[The Island Keeper]] *(Unnamed Elderly Royal Envoy of [[Theron]] — Sole NPC on [[Wakeshore]], [[Withershards]] Projection)*
- [[Shard Golem]] *(First Boss / Stone & [[Withershards]] Heart Colossus)*
- [[Viscount Mordaunt]] *(Optional Vampire Boss / [[Greyhold]] Prisoner → Northern [[Hearthshore]])*

## Region Nodes
- [[Wakeshore]] → [[Hearthshore]] → [[The Crater]]
- [[Greymore]] ↔ [[Wyrmreach]]
- [[Citadel of Solvar]] → [[Oldspire]]
- [[Greyhold]] · [[Greymark]]

## System Nodes
- [[Core Gameplay Loop]] · [[World Progression]] · [[Controls & Movement]] · [[Core Stats]] · [[Combat System]] · [[Animation Principles]] · [[Equipment & Inventory]] · [[Path System]] · [[Faction System]] · [[Quest Journal]] · [[Soul Shrine]]

## Active Development Focus
- **Chapter 1 (Onboarding)**: [[Wakeshore]] (nodes `1`–`7` in [[World Progression]]) — define exact beats `1`–`7` and build greybox vertical slice in Godot before expanding to [[Hearthshore]] (`8`–`15`).

## Open Decisions
- Finalize names for Core Skill sub-currency (`[Placeholder: Aspect Core]` in [[Withershards]]), placeholder character names ([[Drael]], [[Orion]], [[The Island Keeper]], Hearthshore Contact `Person X`), and remaining working region names ([[The Crater]] `___ Hollow` rename without `Cinder`; [[Greyhold]] rename deferred, e.g. `Greygaol`; [[Oldspire]] vs. `Oathspire` variant).
- Resolve the 4 narrative continuity gaps (world anchor transfer from [[Theron]] to [[Eterna]], [[The Crater]] vs. [[Dragons]] magic timeline, [[Lucian]] co-opting [[Soul Shrine]] faith, and why [[Eterna|Older Eterna]] must be fought).
- Detail exact [[Core Stats]] cross-tree hybrid nodes (`Attack ↔ Defense`, `Defense ↔ Arcane`) later; finish remaining **Wakeshore** onboarding details (starter loot/weapon/spell pacing, Escort/Pattern puzzle specifics, Narrator opening voice) before rebuilding `yves_isles.gd`.
- Deferred until after [[Wakeshore]] vertical slice: Audio & Sound Design, Save/Load, Full World Map, [[Oldspire]] contents, and [[Hearthshore]] (`8`–`15`) regional questlines.
