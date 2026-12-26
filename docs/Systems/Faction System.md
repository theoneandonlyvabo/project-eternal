---
tags: [system, rpg, faction]
---
# Faction System

A lightweight **Favor / Reputation → Build & World-Utility** system designed to deliver *Fallout: New Vegas*-style player identity without exploding main-plot branching scope (see [[GAME_DESIGN]]).

## Core Rules
- **No Plot Branching Lockouts**: Faction favors do **not** require branching core main-story plot points around [[Eterna]] and [[The Time Loop]].
- **No Negative Penalties**: Gaining favor with one faction (e.g., [[Wyrmreach]]) does **not** subtract favor from rival factions (e.g., [[Greymore]]). Players are free to engage with any or all factions.
- **Natural Build Opportunity Cost**: Investing time and favor into a faction pulls your gear, skills, and [[Core Stats]] progression toward that faction's identity (e.g., committing to [[Wyrmreach]] naturally pushes a magic/sorcery build rather than a Strength/knight build; spreading across all factions is allowed but dilutes specialization within stat caps).
- **Lived-In Reactivity via NPC Interactions**: Faction standing is felt primarily through **contextual NPC dialogue and reactions** (like [[Claude]] and regional NPCs commenting on your deeds/standing) rather than punitive mechanical lockouts.

## Faction Favor Profiles (`scripts/systems/faction_system.gd`)
Standing tiers progress strictly additively (`Stranger` `0` → `Known` `20` → `Trusted` `50` → `Sworn` `85`) with **zero negative rival penalties**:
- **[[Hearthshore]]** *(Hearthshore Compact — Populated Trade & Civilian Heartland)*:
  - Rewards trade/barter advantages and cheaper `ShopUI` prices (**`0%` / `10%` / `20%` / `30%`** buy discount across tiers, handling charisma/barter utility through reputation rather than bloating [[Core Stats]]).
- **[[Wyrmreach]]** *(Wyrmreach Arcanum — Mountain Sorcerers / [[Dragons]] Lineage; legacy code ID `dreadcoast` in `faction_system.gd`)*:
  - Rewards magic-oriented items, [[Dragons|dragon]] & arcane boons/stats (**`+0%` / `+6%` / `+12%` / `+18%`** Arcane Spell Power across tiers, tied to [[Core Stats|Magicka]] and [[Drael]]).
- **[[Greymore]]** *(Greymore Vanguard — Ironworks & Military Discipline)*:
  - Rewards heavy iron armaments (`Greymore Iron Cuirass`) and defensive fortification (**`+0` / `+3 DEF, +6 Poise` / `+6 DEF, +12 Poise` / `+10 DEF, +20 Poise`** across tiers).
- **[[Citadel of Solvar]] / [[Lucian]]** *(The False Shepherd)*:
  - Following [[Lucian]]'s way unlocks exclusive Citadel gear and combat endurance (**`+0` / `+10 HP, +6% Acuity` / `+20 HP, +12% Acuity` / `+35 HP, +18% Acuity`** across tiers).
