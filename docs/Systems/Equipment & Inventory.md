---
tags: [system, rpg, items]
---
# Equipment & Inventory

Carried forward and adapted from the legacy draft to deliver deep build variety (*Baldur's Gate 3* / *DOS2* / *Fallout: New Vegas* / *Elden Ring* — see [[GAME_DESIGN]]).

## 6 Equipment Slots
Implemented in `scripts/systems/inventory_system.gd` and managed via `InventoryUI` (`I` / `Start`) plus live quick-slots (`1–4` / D-Pad):
- **Armor (3 slots)**: `Headpiece`, `Chestpiece`, `Legpiece` — provides defense/HP/Stamina/Arcane/Poise bonuses and contributes directly to **Total Mass** (`player_base_weight 65kg + equip_load`) used by the [[Combat System]] weight-based pushback calculator, constrained by carry weight from [[Core Stats|Endurance]].
- **Armament (`MainHand`)**: `Straight Sword` (e.g. **Regular Broadsword**, `4.5 kg`, crisp 3-hit 1H slash combo & thrust `R2`), `Greatsword` (e.g. **Dragonslayer Greatsword**, `18.0 kg`, colossal iron slab with `Heavy*` overhead crush & horizontal cleave), `Katana`, `Dagger`, `Spear`, `Axe`, `Staff`. Physical damage scales off [[Core Stats|Strength]]; magic staves tie to [[Core Stats|Magicka]]. Each weapon class defines its own speed, hit-stop, mass, and moveset in [[Combat System]].
- **Relic (`OffHand`)**: Passive gameplay modifiers (e.g. **Iron Shrine Relic** for Stamina Regen + Rage Gain).
- **Accessory**: Stat multipliers and build tradeoffs (e.g., **Ancient Shrine Sigil**, **Ashen Vow Band** trading HP for Stamina).

## Inventory & Currency
- **Gear Inventory**: Stores Armors, Armaments, Relics, Accessories; equipping/unequipping recalculates derived stats immediately.
- **World Inventory**: Stores stackable Consumables (**Crimson Vial**, **Arcane Draught**, **Fury Shard** — shrine-bound vials automatically refill on [[Soul Shrine]] rest/respawn) and Key Items.
- **Dual Currency**:
  - **[[Withershards]]**: Earned from defeating enemies and world shard pickups; used for character/power progression.
  - **Coin**: Standard world currency for merchants and shops (affected by [[Hearthshore]] [[Faction System|barter perks]]).

## Four-Corner HUD Layout (`PlayerHUD`)
- **Top-Left**: `VITALITY` (HP + delayed drain trail + rolling `-XX`/`+XX`), `ARCANE` bar, `STAMINA` bar (exhaustion indicator), `RAGE` bar (`RAGE · ENHANCED` molten pulse when full), plus live `EXPLORING` vs. `⚔ IN COMBAT` stance indicator.
- **Bottom-Left**: 4-slot Equipment Cross HUD (Arcane Spell, Relic, Main-Hand Armament, Quick Consumable with stack counter) + Inventory shortcut hint.
- **Bottom-Right**: **[[Withershards]]** & **Coins** counters with rolling gain deltas.
- **Top-Right**: Live 30 TPS North-up **Minimap** (`MinimapWidget`) showing player heading, camera view cone, clamped [[Soul Shrine]] markers, alive enemies, NPCs, loot/chests, and zone name.

## Narrative Constraint
- Per the Deliberate Meaning Rule in [[WORLD_LORE]], every unique item/relic should carry intentional narrative weight tied to [[Witherfeld]].
