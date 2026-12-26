---
tags: [region, spawn, chapter-1]
---
# Yves Isles

*(Working name; bottom-left dark-green offshore islands on the [[Witherfeld]] map — **Active Focus: Chapter 1 Onboarding**, nodes `1`–`7` in [[World Progression]].)*

## Overview
- **Player spawn / Chapter 1 onboarding region** where the new-timeline [[Eterna]] awakens and learns [[Controls & Movement]], [[Combat System]], and [[Soul Shrine]] loops.
- Remote, isolated two-island archipelago far from mainland settlements with minimal civilization or NPC presence.
- Environment consists mostly of **rocky hills, caves, and dungeons**, providing a quiet, mysterious opening before reaching [[Hearthshore]].

## Progression Layout (`1` → `7`)
- **Starter Islet (`1` → `2`)**:
  - `1` — Initial spawn point on the smaller southern islet.
  - `2` — North shore crossing to the main isle.
- **Main Isle (`3` → `7`)**:
  - `3` — Southeast landing shore.
  - `4` — East-central hill/path leading inward.
  - `5`–`6` — Large central-west **dashed zone** (primary onboarding dungeon/cave/encounter basin; exact beat breakdown & boss TBD).
  - `7` — Northeast headland departure point crossing into [[Hearthshore]] (`8`).

## Implementation Notes
- Active playable Chapter 1 prototype scene: `scenes/levels/yves_isles.tscn` (`scripts/world/yves_isles.gd`, repurposed from the earlier `hearthshore_plains` prototype — see [[ARCHITECTURE]]).
- Dressed with the curated `assets/textures/psx/` library (`32×32` mossy ground, sandstone dirt, cracked cliff rock, dark slate/mossy teal/cracked ashlar ruins, mossy cobble/flagstones, weathered wood/plaster/brick/iron, plus `64×64` gothic arch friezes & crypt skull reliefs — see [[VISUAL_STYLE]]).

## Connections
- Exits from node `7` directly into southwest [[Hearthshore]] (node `8` — see [[World Progression]]).
