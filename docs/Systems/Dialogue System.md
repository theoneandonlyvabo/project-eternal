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

### 2. Ambient / Minor NPCs (`is_dedicated_npc = false`)
Used for background townsfolk, guards, and quick world flavor.
- Keeps standard 3rd-person camera and movement control.
- Displays a quick floating world-space bark bubble overhead on `[E / Y] Talk`.
