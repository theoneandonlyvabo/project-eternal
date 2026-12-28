---
tags: [system, dialogue, rpg]
---
# Dialogue System

Two-tier RPG conversation architecture designed to balance grounded, lived-in world immersion (*Fallout: New Vegas* / *Skyrim*) with fluid exploration across [[Witherfeld]] (see [[GAME_DESIGN]] and [[ARCHITECTURE]]).

## Two-Tier NPC Dialogue Structure

### 1. Dedicated Story / Lived-In NPCs (`is_dedicated_npc = true`)
Used for key characters, plot devices, faction representatives, merchants, and recurring personalities (e.g., [[Claude]], [[Orion]], [[Drael]]).
- **Camera & Framing**: Smoothly transitions to a face-to-face first-person portrait camera (`DialogueCamera`, FOV `40°`, ~`1.7m` directly in front of the NPC at upper-chest/eye level) while **hiding the 3rd-person player model & hurtbox**, so only the speaking NPC and the world behind them fill the screen (*Fallout: New Vegas* / *Skyrim* framing).
- **UI Layout** (`scenes/ui/dialogue_ui.tscn` / `scripts/ui/dialogue_ui.gd`):
  - **Top-Right Nameplate**: Displays the speaking NPC's name cleanly over the backdrop.
  - **Bottom-Center Speech & Branching Choices**: Translucent dark obsidian speech panel (30 TPS typewriter reveal) paired with a framed branching player response box supporting:
    - **Visited Topic Dimming**: Already-asked topics visually dim so players track exhausted threads effortlessly.
    - **Stat & Faction Check Tags**: Inline check prefixes (e.g., `[Magicka]`, `[Strength]`, `[[Faction System|Heartshore Favor]]`) hooked into [[Core Stats]] and [[Faction System]].
    - **Dual Input Support**: Full Mouse click/hover, Keyboard (`W/S`/`↑↓`, `E`/`Enter`/`Space`, `1–5`, `Esc`), and Controller (Left Stick/D-Pad, `A`/`Y` confirm, `B` leave), aligned with [[Controls & Movement]].
- **Physical In-Dialogue Choreography, Non-VO Hums & Persistent Topic Gating (`NPCBase` + `DialogueUI` + `WorldStateBank`)**:
  - Dialogue nodes directly drive live physical NPC actions on the speaking `NPCBase`: `npc_anim` (mapped onto `UAL`/`UAL2` gestures such as `greet`, `nod`, `offer`, `hand_off`, `fold_arms`), `hold_item` (spawns the real 3D PSX prop/weapon/spellbook via `UniversalItemPickup.build_prop_mesh_for_id` onto the NPC's `RightHand` bone socket), `hand_item` (plays hand-off gesture and glides the 3D prop physically toward [[Eterna]]), and `voice_grunt` (synthesized subtle PS1 non-VO vocal hum/grunt respecting ETERNAFALL's zero-voiceover rule).
  - Nodes & choices support persistent `WorldStateBank` gating (`requires_event`, `hide_if_event`, `requires_topic`) and mutations (`set_event`, `unlock_topic`).
  - **Modular Shop Toggle (`NPCBase.has_shop`)**: Any dedicated NPC can enable `has_shop = true` to automatically inject a `[Trade]` option opening `ShopUI` without requiring a separate merchant-only scene.

### 2. Ambient / Minor NPCs (`is_dedicated_npc = false`)
Used for background townsfolk, guards, and quick world flavor.
- Keeps standard 3rd-person camera and movement control.
- Displays a quick floating world-space bark bubble overhead on `[E / Y] Talk`.
