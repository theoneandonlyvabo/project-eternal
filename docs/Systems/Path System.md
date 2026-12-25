---
tags: [system, rpg, narrative]
---
# Path System

The bridge between **roleplay identity** and **mechanical build** for [[Eterna]] (see [[GAME_DESIGN]]).

## Core Concept
- Inspired by *Fallout: New Vegas*: the player's identity in [[Witherfeld]] is forged through faction choices and the **Path** they walk.
- Mechanically, a Path can fundamentally change how [[Combat System]] behaves (for example, disabling parry in exchange for burst damage potential).
- Works alongside [[Core Stats]] and [[Equipment & Inventory]] to maximize build expression.

## Implemented Paths (`scripts/systems/path_system.gd`, Sworn at Any [[Soul Shrine]])
1. **Path of the Unbound** *(Default)*: Balanced stance with full access to neutral parry, guard, weapons, and arcane spells without restrictions.
2. **Path of the Shattered Edge**: **Disables Parry** — `L2`/`F` transforms into **Shatter Burst** (explosive crimson AoE shockwave dealing heavy damage & stance break), paired with **`+30%` Physical Damage** and **`+35%` Poise Break**.
3. **Path of the Iron Sentinel**: Defensive counter-specialist — **`+3` frames** added to active Parry window (`11` ticks @ 30 TPS), **`+40%` Riposte Critical multiplier**, and **`-25%` Guard Posture loss** when blocking.
4. **Path of the Crater Conduit**: Glass-cannon arcane channeler — **`-25%` Spell Arcane cost**, **`+28%` Spell Power**, and **`+3` bonus Acuity per spell hit**, in exchange for **`-15%` Max HP**.

## Open Narrative Ties
- Future faction unlock gates and story quests tying Paths to [[Greymore]], [[Dreadcoast]], [[Lucian]], [[Drael]], and [[Orion]] *(pending supply)*.
