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
1. **Path of the Shattered Edge** *(Attack Pillar)*: **Disables Parry** — `L2`/`F` transforms into **Shatter Burst** (explosive crimson AoE shockwave dealing heavy damage & stance break), paired with **`+30%` Physical Damage** and **`+35%` Poise Break**.
2. **Path of the Iron Sentinel** *(Defense Pillar)*: Defensive counter-specialist — **`+3` frames** added to active Parry window (`11` ticks @ 30 TPS), **`+40%` Riposte Critical multiplier**, and **`-25%` Guard Posture loss** when blocking.
3. **Path of the Crater Conduit** *(Arcane Pillar)*: Glass-cannon arcane channeler — **`-25%` Spell Arcane cost**, **`+28%` Spell Power**, and **`+3` bonus Acuity per spell hit**, in exchange for **`-15%` Max HP**.
*(Legacy prototype note: `scripts/systems/path_system.gd` currently still includes a 4th placeholder entry `Path of the Unbound` representing the neutral default state.)*

## Open Narrative Ties
- Future faction unlock gates and story quests tying Paths to [[Greymore]], [[Wyrmreach]], [[Lucian]], [[Drael]], and [[Orion]] *(pending supply)*.
