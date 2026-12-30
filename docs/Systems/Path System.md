---
tags: [system, rpg, narrative]
---
# Path System

The bridge between **roleplay identity** and **mechanical build** for [[Eterna]] (see [[GAME_DESIGN]]).

## Core Concept
- Inspired by *Fallout: New Vegas*: the player's identity in [[Witherfeld]] is forged through faction choices and the **Path** they walk.
- Mechanically, a Path can fundamentally change how [[Combat System]] behaves (for example, disabling parry in exchange for burst damage potential).
- Works alongside [[Core Stats]] and [[Equipment & Inventory]] to maximize build expression.

## Locked 3-Path Structure (Aligned with the 3-Stat Identity)
*(Trimmed from earlier 4-entry prototype list so only 3 true Paths exist — one mirroring each pillar of [[Core Stats]]; walking no Path is simply the neutral baseline.)*
1. **Path of the Shattered Edge** *(Attack Pillar)*: **Disables Parry** — `L2`/`F` transforms into **Shatter Burst** (explosive crimson AoE shockwave dealing heavy damage & stagger), paired with **`+30%` Physical Damage** and **`+35%` Poise Stagger**.
2. **Path of the Iron Sentinel** *(Defense Pillar)*: Defensive counter-specialist — **`+3` frames** added to active Parry window (`11` ticks @ 30 TPS), **`+40%` Riposte Critical multiplier**, and **`-25%` Guard Stamina loss** when blocking.
3. **Path of the Crater Conduit** *(Arcane Pillar)*: Glass-cannon arcane channeler — **`-25%` Spell Arcane cost**, **`+28%` Spell Power**, and **`+1.5` bonus Acuity per spell hit**, in exchange for **`-15%` Max HP**.
*(In `scripts/systems/path_system.gd`, the `"unbound"` slot represents the neutral `None (No Path)` baseline so players can un-swear any Path at a [[Soul Shrine]].)*

## Early-Game Progression Gate
- **Locked on [[Wakeshore]]**: Neither the **Path System** nor **Core Skills** are available during Chapter 1 on [[Wakeshore]] (`paths_unlocked = false`, `skills_unlocked = false`, `Walk a Path` hidden in `SoulShrineUI`). Both unlock only after [[Eterna]] leaves the starting island for mainland [[Witherfeld]].

## Open Narrative Ties
- Future faction unlock gates and story quests tying Paths to [[Greymore]], [[Wyrmreach]], [[Lucian]], [[Drael]], and [[Orion]] *(pending supply)*.
