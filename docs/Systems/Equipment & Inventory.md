---
tags: [system, rpg, items]
---
# Equipment & Inventory

Carried forward and adapted from the legacy draft to deliver deep build variety (*Baldur's Gate 3* / *DOS2* / *Fallout: New Vegas* / *Elden Ring* — see [[GAME_DESIGN]]).

## 6 Equipment Slots
Implemented in `scripts/systems/inventory_system.gd` and managed via `InventoryUI` (`I` / `Start`) plus live quick-slots (`1–4` / D-Pad):
- **Armor (3 slots)**: `Headpiece`, `Chestpiece`, `Legpiece` — provides defense/HP/Guard Stability/Arcane/Poise bonuses and contributes directly to **Total Mass** (`player_base_weight 65kg + equip_load`) used by the [[Combat System]] weight-based pushback calculator, constrained by carry weight from [[Core Stats|Endurance]].
- **Armament (`MainHand`) — 12 Weapon Subclasses Across 4 Grip Categories (`scripts/weapons/weapon_mesh_builder.gd`)**:
  - **1H / Dual-Wield Ready (`grip_type = "1h"`, `GroundSword1H`, Hip Sheath)**: `Iron Dagger` (Dagger, high `1.35x` riposte), `Curved Falchion` (Machete/Falchion), `Cavalry Saber` (Saber), `Needle Rapier` (Rapier, piercing thrusts & `1.30x` riposte).
  - **2H Melee (`grip_type = "2h"`, `GroundGS` + live 2H Left-Arm IK)**: `Regular Broadsword` *(default starter, medium, hip sheath)*, `Knight Longsword` (hip sheath), `Ashen Katana` (hip sheath, fast draws & `+10%` Acuity gain), `Flanged War Mace` (back sheath, high `44` poise break), `Bearded Greataxe` (back sheath, heavy cleave), `Dragonslayer Greatsword` (back sheath, colossal `18 kg` slab).
  - **Magic 1H (`grip_type = "1h_magic"`, `GroundSword1H`, Hip Sheath)**: `Crater Wand` (`+18%` Spell Power, `+15` Max Arcane; `R2` channels active spell).
  - **Magic 2H (`grip_type = "2h_magic"`, `GroundGS` + 2H IK, Back Sheath)**: `Elder Scepter` (`+35%` Spell Power, `-15%` Arcane cost, `+30` Max Arcane; `R2` channels active spell).
  - Physical damage scales off [[Core Stats|Strength]] and **Blacksmith Upgrades** (`+0..+10`); magic catalysts scale off [[Core Stats|Magicka]] and upgrades.
- **Off-Hand (`Relic` OR 1H Dual Wield Weapon)**: Equips either a passive Relic (**Iron Shrine Relic**, **Cinder Fang Talisman**) OR any owned **1H weapon** (`Iron Dagger`, `Curved Falchion`, `Cavalry Saber`, `Needle Rapier`, `Crater Wand`) via `[X]`/`[RMB]`/`[F]` in `InventoryUI` or `D-Pad Left` (`4`) for **True 1H Dual Wield** (`[PAIR]` Powerstance for matched 1H class; `[DUAL]` off-hand left combo for mismatched 1H; auto-tucks onto Right Hip when sheathing or two-handing a 2H weapon).
- **Accessory**: Stat multipliers and build tradeoffs (e.g., **Ancient Shrine Sigil**, **Ashen Vow Band** trading HP for Attack Power & Acuity buildup).

## Inventory, Item Values, Blacksmith & Merchant Economy
- **Gear Inventory**: Stores Armors, Armaments, Relics, Accessories; equipping/unequipping recalculates derived stats immediately.
- **World Inventory**: Stores stackable Consumables (**Crimson Vial**, **Arcane Draught**, **Lucid Shard** `+18 Acuity` — shrine-bound vials automatically refill on [[Soul Shrine]] rest/respawn) and Quest/Key Items (e.g. **Shrine Bell**).
- **Item Value & Quest Protection Rule**:
  - Every **non-quest item** has a defined Coin `value` (buy price = `value`, sell price = `floor(value × 0.55)`).
  - Every **quest item** (`is_quest: true` / `slot == "key"`) strictly has **`value = 1`** and is protected from accidental sale at shops.
- **Blacksmith Forge (`Bram`, `npc_blacksmith.tscn`, `BlacksmithUI`)**: Spend **Coins** (`35 + tier × 30`) to reinforce any owned weapon from **`+0` up to `+10`** (`+14%` weapon damage per tier; catalyst upgrades also amplify spell power).
- **Merchant Shop (`Vael`, `npc_merchant.tscn`, `ShopUI`)**: Full **BUY** & **SELL** tabs — purchase all 12 weapon classes, armor, relics, accessories, and consumables with **Coins**, or sell unwanted non-quest gear & consumables for Coins.
- **Dual Currency**:
  - **[[Withershards]]**: Earned from defeating enemies and world shard pickups; spent at [[Soul Shrine]] to level [[Core Stats]].
  - **Coin**: Standard world currency spent at the **Blacksmith** (weapon upgrades) and **Merchant Shop** (buying/selling wares; affected by [[Hearthshore]] [[Faction System|barter perks]]).

## Four-Corner Medieval HUD + Bottom-Center Boss Bar (`PlayerHUD`)
- **Top-Left (`MedievalVitalBars`)**: Borderless *Elden Ring* × *Witcher 3* octagonal hammered-iron & brass **Arcane Crest Medallion** united with 3 sleek tapered metallic bars — **Vitality** (deep oxblood crimson + gold damage trail + transient hit delta), **Arcane** (deep twilight sapphire with subtle moonlit edge gleam), and **Acuity** (burnished ochre-gold brightening to `Unbroken` at 100%) — zero outer box border and zero numeric/hint clutter (medallion rune softly illuminates in combat).
- **Bottom-Left (*The Witcher 3* Quick-Slot Stack)**: Clean borderless 4-row vertical stack (`[Key]` + custom `32×32` medieval item/spell icon + count + title-case name) for Main-Hand Armament (with muted `(Hip)`/`(Back)` when sheathed), Active Arcane Spell, Quick Consumable (stack count ahead of name), and Off-Hand / Relic.
- **Bottom-Center (Boss Fight Mode — `MedievalBossBar`)**: Minimalist *Elden Ring* **Boss Health Bar** — shadowed `Cinzel` boss name (`Shard Golem`) top-left, cumulative hit damage top-right, and a razor-thin oxblood bar with gold trail and flared tarnished-brass diamond end-caps.
- **Bottom-Right (*Elden Ring* Currency Ribbons)**: Minimalist dark-ink hairline-brass **[[Withershards]]** & **Coins** strips with custom crystal/coin icons, tabular `Cinzel` numerals, and transient gain deltas.
- **Top-Right (*The Witcher 3* Circular Minimap — `MinimapWidget`)**: Live 30 TPS North-up circular aged-parchment compass disc framed by an engraved tarnished-brass bezel (cardinal rivets + golden North pointer, warm parchment camera cone, clamped [[Soul Shrine]] & boss markers, enemies, NPCs, loot) above floating borderless serif Zone title, filigree rule, and Active Quest text.

## Narrative Constraint
- Per the Deliberate Meaning Rule in [[WORLD_LORE]], every unique item/relic should carry intentional narrative weight tied to [[Witherfeld]].
