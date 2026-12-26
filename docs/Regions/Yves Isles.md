---
tags: [region, spawn, chapter-1]
---
# Yves Isles

*(Working name; bottom-left dark-green offshore archipelago on the [[Witherfeld]] map — **Active Focus: Chapter 1 Onboarding**, nodes `1`–`7` leading into coastal [[Hearthshore]] node `8` in [[World Progression]].)*

## Overview
- **Player spawn / Chapter 1 onboarding region** where the new-timeline [[Eterna]] awakens in a surreal **Wither Storm** summoning and learns [[Controls & Movement]], [[Combat System]], [[Dialogue System]], dungeon exploration, boss combat, and [[Soul Shrine]] loops.
- Mainlanders across the strait believe Yves Isles is **sacred, mysterious, and perilous**, so they sealed the **Sacred Bridge** (`7` → `8`) with mainland wards — leaving only ruins, wandering dead, and the crypt warden behind.
- **Visual Direction**: *Elden Ring* Limgrave / Stormveil golden-ochre & storm-jade sky, misty golden-sage horizon, jagged dark-slate coastal cliffs over misty sea water, golden-amber autumn oaks & dark olive pines, broken pointed-arch horizon viaducts, twin-towered cliffside gatehouse, leaning watchtowers, and swaying 1-triangle meadow grass with lavender wildflower accents (see [[VISUAL_STYLE]]).

## Full Chapter 1 Progression (`1` → `8`)
- **Starter Islet (`1` → `2`)**:
  - **`1` — Awakening Stone Altar**: Mystical, surreal carved stone dais surrounded by shattered & hovering glowing [[Withershards]], swirling Wither Storm mist cards, overhead storm light shaft, broken obelisks, first [[Soul Shrine]], and a starter Broadsword plinth overlooking the First-Step vista across the strait.
  - **`2` — Control Onboarding Trail**: Ruined coastal stone passage teaching core [[Controls & Movement]] sequentially through physical obstacles — Move/Sprint (`WASD / L3`, hold `Shift / B`), Jump (`0.82m` wall), Vault (`1.34m` 3/4-height wall), Roll (`Shift / B` tap), and Crouch (`1.44m` ruined stone crouch tunnel) emerging directly onto the Starter Strait Stone Arch Bridge (`2` → `3`).
- **Main Yves Isle (`3` → `7`)**:
  - **`3` — Ruined Hamlet, Gothic Chapel & Pillar Hallway**: Weathered cottage (`DarkFantasyHouse`), ruined stone cottage shell, iconic broken **Gothic Chapel & Stepped Belltower** (housing an optional treasure chest), stone pillar colonnade/hallway, crates & barrels, patrolling PSX Skeletons, and a grand brazier-lit stone stairway ascending to the hilltop.
  - **`4` — Hilltop Crossroads & Guide NPC**: Elevated overlook with second [[Soul Shrine]] and Story NPC **Vaelen the Warden** ([[Dialogue System]]), who introduces Yves Isles' sealed lore and informs the player that the **Sacred Bridge Key** (`yves_bridge_key`) needed to unseal the mainland crossing (`7`) was dragged into the western cliffside dungeon (`5`–`6`).
  - **`5` — Cliffside Gatehouse & Subterranean Crypt Dungeon** *(dashed complex)*: Entered via a **Twin-Towered Cliffside Gatehouse** carved beneath a ruined cliffside citadel silhouette. Enclosed dark-stone crypt corridors dressed with `64×64` gothic skull reliefs, iron grates, flickering wall sconces, patrolling PSX Skeletons, loot pedestals, and a lever-operated sliding portcullis gate.
  - **`6` — Sunken Shattered-Dome Boss Rotunda** *(dashed complex)*: Wide circular subterranean arena lit by a golden storm god-ray pouring through the broken skylight dome and rimmed with [[Withershards]] veins. Houses the **[[Shard Golem]]** boss — defeating it grants the **Sacred Bridge Key** (`yves_bridge_key`), activates a golden sky beacon above node `7`, and raises the eastern **Boss Shortcut Portcullis** looping along a northern coastal cliff trail straight back to `7`.
  - **`7` — Sacred Mainland Bridge & Locked Gatehouse**: Fortified twin-tower promontory housing a key-locked iron portcullis (`interactable_locked_gate.gd`) barred by a glowing golden Mainland Ward Seal. Using the **Sacred Bridge Key** raises the gate to cross the monumental 4-arch **Great Bridge** across the ocean strait.
- **Mainland Arrival (`8` — Chapter 1 End)**:
  - **`8` — [[Hearthshore]] Coastal Settlement** *(dashed settlement ring)*: Harbor archway, coastal plaza, warm houses, wooden pier jutting over a sea cove, third [[Soul Shrine]], and welcoming ambient villagers. Crossing the arrival gate announces **`HEARTHSHORE COAST · CHAPTER I COMPLETE (YVES ISLES)`** and completes the Chapter 1 vertical slice while allowing free exploration.

## Implementation Notes
- Active playable Chapter 1 scene: `scenes/levels/yves_isles.tscn` + `scripts/world/yves_isles.gd` (`@tool` deterministic 3-landmass heightfield, excavated dungeon basin with zero terrain bleed-through, modular prefabs, and runtime enemy/NPC/boss state machine — see [[ARCHITECTURE]]).
- Key progression logic: `yves_bridge_key` in `scripts/systems/inventory_system.gd` + `scripts/world/interactable_locked_gate.gd`.

## Connections
- Crosses from node `7` over the Great Bridge directly into southwest [[Hearthshore]] coastal settlement (node `8` — see [[World Progression]]).
