---
tags: [system, rpg, items]
---
# Equipment & Inventory

Carried forward and adapted from the legacy draft to deliver deep build variety (*Baldur's Gate 3* / *DOS2* / *Fallout: New Vegas* / *Elden Ring* — see [[GAME_DESIGN]]).

## Equipment Slots & Live 3D Armor Visuals (`InventorySystem`, `PlayerArmorVisuals`)
Implemented in `scripts/systems/inventory_system.gd`, rendered in real time on [[Eterna]]'s `GeneralSkeleton` via `scripts/player/player_armor_visuals.gd`, and managed via the unified **`Map` ↔ `Inventory` ↔ `Journal`** menu (`M` / `I` / `J`, `L2`/`R2` page switching) plus live quick-slots (`1–4` / D-Pad):
- **Armor (4 Visual 3D Slots — `Headgear`, `Chestpiece`, `Legging`, `Footwear`)**:
  - `Headgear` (`head`): `Weathered Pilgrim Hood`, `Old Shepherd's Cowl`, `Greymore Iron Helm`
  - `Chestpiece` (`chest`): `Witherfeld Drifter Coat`, `Old Shepherd's Cloak`, `Greymore Iron Cuirass`
  - `Legging` (`legs`): `Witherfeld Drifter Trousers`, `Old Shepherd's Legwraps`, `Ashen Iron Greaves`
  - `Footwear` (`feet`): `Witherfeld Leather Boots`, `Old Shepherd's Boots`, `Greymore Iron Sabatons`
  - Every equipped armor piece provides Defense/HP/Guard Stability/Arcane/Poise bonuses, contributes directly to **Total Mass** (`player_base_weight 65kg + equip_load`), and **renders live low-poly PSX Gouraud 3D meshes directly onto [[Eterna]] in both the real 3D world and the Inventory `Player Model` 3D preview SubViewport**.
- **Armament (`main_hand`, tall vertical slot in Inventory) — 12 Weapon Subclasses Across 4 Grip Categories (`scripts/weapons/weapon_mesh_builder.gd`)**:
  - **1H (`grip_type = "1h"`, `GroundSword1H`, Hip Sheath)**: `Iron Dagger` (Dagger, high `1.35x` riposte), `Curved Falchion` (Machete/Falchion), `Cavalry Saber` (Saber), `Needle Rapier` (Rapier, piercing thrusts & `1.28x` riposte).
  - **2H Melee (`grip_type = "2h"`, `GroundGS` + live 2H Left-Arm IK)**: `Regular Broadsword` *(default starter, medium, hip sheath)*, `Knight Longsword` (hip sheath), `Ashen Katana` (hip sheath, fast draws & `+10%` Acuity gain), `Flanged War Mace` (back sheath, high `44` poise break), `Bearded Greataxe` (back sheath, heavy cleave), `Dragonslayer Greatsword` (back sheath, colossal `18 kg` slab).
  - **Magic 1H (`grip_type = "1h_magic"`, `GroundSword1H`, Hip Sheath)**: `Crater Wand` (`+18%` Spell Power, `+15` Max Arcane; `R2` channels active spell).
  - **Magic 2H (`grip_type = "2h_magic"`, `GroundGS` + 2H IK, Back Sheath)**: `Elder Scepter` (`+35%` Spell Power, `-15%` Arcane cost, `+30` Max Arcane; `R2` channels active spell) & `Old Shepherd's Crook`.
  - Physical damage scales off [[Core Stats|Strength]] and **Blacksmith Upgrades** (`+0..+10`); magic catalysts scale off [[Core Stats|Magicka]] and upgrades.
- **Talisman (`talisman`, unified passive slot — inventory-only)**: Replaces the former separate Relic & Accessory slots (`Iron Shrine Talisman`, `Wyrm Fang Talisman`, `Ancient Shrine Sigil`, `Ashen Vow Band`). Talismans grant stat multipliers and build tradeoffs strictly as **inventory-only items** with **no physical 3D rendering** in the world or character preview.
- **Spell (`spell` slot in Inventory)**: Displays and swaps the active learned Arcane spell directly from the `Magic` or `All` category grid (`select_spell_by_id`).
- **Path Display Badge (`Path` below `Player Model`)**: Display-only indicator of [[Eterna]]'s currently sworn [[Path System|Path]] — cannot be swapped from Inventory (must commune at a [[Soul Shrine]]).
- **Diegetic Belt Socket (`BeltRelicPivot` on `HipSheathSocket`)**: Strictly mounts **`Wither Lantern`** once learned as a diegetic glowing belt lantern; Talismans are never rendered physically.

## Inventory Layout, 7 Categories, Dual Shard/Coin Values, Blacksmith & Merchant Economy
- **Unified 3-Page Menu Hub (`InventoryUI`, `L2` / `R2` or `Q` / `E`)**:
  - **`Map` (`M`, `WorldMapWidget`)**: Full-canvas weathered dark-parchment 2D top-down cartographic map of [[Wakeshore]] aligned 1:1 with the 3D island (`Left Stick` / Drag / `WASD` pan, `Right Stick` / Wheel / `+/-` zoom, `R3` / `Space` recenter) with live player chevron, [[Soul Shrine]] diamonds, landmarks, NPCs, bosses, and loot.
  - **`Inventory` (`I`)**: Left paperdoll (`Headgear`/`Chestpiece`/`Legging`/`Footwear` left, live 3D `Player Model` SubViewport + display-only `Path` center, `Talisman`/`Spell`/tall `Armament` right) above `Stats` + wallet; Right `L1`/`R1` 7-category filter bar (**`All`**, **`Weapon`**, **`Armory`**, **`Magic`**, **`Consumables`**, **`Materials`**, **`Key Items`**), scrollable **8×5 square icon grid**, and bottom **Hovered Item Detail** card with tall `Item Sprite`, `Item Name`, **`Shard Value`** (oxidized verdigris pill), **`Coin Value`** (antique gold pill), and `Item Information`.
  - **`Journal` (`J`)**: Left-edge scrollable list grouped into **`Main Quest`**, **`Side Quest`**, **`Completed`** (plus discovered chronicles & faction standing) paired with a full-height **`Mission Detail`** panel on the right.
- **Item Dual Values (`Shard Value` & `Coin Value`) & Quest Protection Rule**:
  - Every item and spell exposes both **`Coin Value`** (`get_item_value`, buy = `value`, sell = `floor(value × 0.55)`) and **`Shard Value`** (`get_item_shard_value`, with Essences reflecting their exact [[Withershards]] imbue value).
  - Every **quest item** (`is_quest: true` / `slot in ["key", "quest"]`) strictly keeps `value = 1` and is protected from accidental sale at shops.
- **Blacksmith Forge (`Bram`, `npc_blacksmith.tscn`, `BlacksmithUI`)**: Spend **Coins** (`35 + tier × 30`) to reinforce any owned weapon from **`+0` up to `+10`** (`+14%` weapon damage per tier; catalyst upgrades also amplify spell power).
- **Merchant Shop (`Vael`, `npc_merchant.tscn`, `ShopUI`)**: Full **BUY** & **SELL** tabs — purchase all 12 weapon classes, armor, relics, accessories, and consumables with **Coins**, or sell unwanted non-quest gear & consumables for Coins.
- **Dual Currency**:
  - **[[Withershards]]**: Earned from defeating enemies, consuming dropped Essences (`Wither Essence`, `Wraith Essence`, `Colossus Essence`, `Envoy's Withershard Remnant`), and world shard pickups; spent at [[Soul Shrine]] to level [[Core Stats]].
  - **Coin**: Standard world currency earned from kills, coin pouches, and selling mob/NPC loot at the **Merchant Shop** (`Vael`), spent at the **Blacksmith** (`Bram`) and shops (affected by [[Hearthshore]] [[Faction System|barter perks]]).

## Dedicated Mob, Boss & NPC Corpse Loot Pools (`scripts/systems/loot_table.gd`, `scripts/world/loot_drop.gd`, `scripts/ui/loot_popup_ui.gd`)
- Every slain mob, enemy, boss, and NPC rolls its own **dedicated randomized loot pool** (`LootTable.POOLS`) and attaches **one single corpse loot container** (`LootDrop` in corpse mode) anchored directly onto the slain body (with a subtle PSX beacon glint, `"Loot · <Name> (N)"` tag, and 1 gold diamond on `MinimapWidget`):
  - Interacting (`[E / Y]`) with the fallen body opens the centered PS1 **`LootPopupUI`** modal listing every rolled item & coin pouch with icons, counts, values, and descriptions: take items **individually** (`Click / Enter / A`), grab everything at once with **Take All** (`R / X`), or **Close** (`Esc / E / B`) to leave remaining items on the body. Once emptied, the popup auto-closes and the corpse marker disappears cleanly.
  - **Wither Hound (`wither_hound`)**: `2–3` **Hound Meat** (consumable `+16 HP`), `1–2` **Withered Leather**, `45%` **Wither Essence** (`+35` [[Withershards]]).
  - **Wraith (`wraith`)**: `1–2` **Wraith Essence** (`+55` [[Withershards]] + `20` Arcane), `1–2` **Tattered Shroud** (`85%`), chance of **Arcane Draught** / **Lucid Shard**.
  - **PSX Skeleton (`skeleton`) / Skeleton Dummy (`training_dummy`)**: **Weathered Bone Shards** (`2–4` / `1–2`), **Rusted Iron Scrap**, chance of **Wither Essence** & **Crimson Vial**.
  - **Arcane Acolyte (`arcane_acolyte`)**: `2–3` **Arcane Ash**, `1–2` **Arcane Draught**, **Wither Essence**, rare **Crater Wand** (converts to Coins if already owned).
  - **Iron Shield Knight (`shield_knight`)**: `2–3` **Tempered Plate Scrap**, `2–4` **Rusted Iron Scrap**, **Wither Essence**, **Crimson Vial**, rare **Greymore Iron Cuirass**.
  - **[[Shard Golem]] (`boss_shard_golem`)**: `2–3` **Colossus Essence** (`+180` [[Withershards]]), `3–5` **Living Stone Fragment**, `2–4` **Wither Essence**, `1–2` **Lucid Shard** (in addition to quest `Shard Golem Heart` on [[Wakeshore]]).
  - **NPCs / People (`npc_story`, `npc_island_keeper`, `npc_ambient`, `npc_blacksmith`, `npc_merchant`)**: Role-dedicated drops including **Traveler's Ration**, **Woven Linen Cloth**, **Tarnished Keepsake**, **Forged Iron Ingot**, **Merchant's Coin Purse**, **Envoy's Withershard Remnant**, Coin pouches, and an anti-softlock **Scroll of Conjure Light** if [[The Island Keeper]] is slain before teaching the spell.

## Four-Corner HD Battle-Worn HUD + Bottom-Center Boss Bar (`PlayerHUD`)
- **Top-Left (`MedievalVitalBars`)**: Borderless *Elden Ring* × *Dark Souls* HD octagonal hammered-iron & tarnished-bronze **Arcane Crest Medallion** united with 4 slim tarnished-bronze bars using pale war pigments — **Vitality** (dried arterial crimson + dusty bone-ochre damage trail + subtle-shadowed transient hit delta), **Stamina** (desaturated olive-moss), **Arcane** (cold storm-slate), and **Acuity** (tarnished pale ochre brightening softly to `Unbroken` at 100%) — zero outer box border and zero numeric/hint clutter.
- **Bottom-Left (*The Witcher 3* Quick-Slot Stack)**: Clean borderless 4-row vertical stack (`[Key]` forged-iron keycap + `64×64` mipmapped HD item/spell icon + count + subtle-shadowed `EB Garamond` title-case name) for Main-Hand Armament (with muted `(Hip)`/`(Back)` when sheathed), Active Arcane Spell, Quick Consumable (stack count ahead of name), and Off-Hand / Relic.
- **Bottom-Center (Boss Fight Mode — `MedievalBossBar`)**: Minimalist *Elden Ring* **Boss Health Bar** — subtle-shadowed `Cinzel` boss name (`Shard Golem`) top-left, cumulative hit damage top-right, and a razor-thin dried-blood bar with bone-ochre trail and tapered tarnished-brass diamond finials.
- **Bottom-Right (*Elden Ring* Currency Ribbons)**: Minimalist smoked-charcoal & hairline-bronze **[[Withershards]]** & **Coins** strips with `64×64` HD crystal/coin icons, tabular `Cinzel` numerals, and transient gain deltas.
- **Top-Right (*The Witcher 3* Circular Minimap — `MinimapWidget`)**: Live 30 TPS North-up circular weathered-parchment compass disc framed by a slim engraved tarnished-bronze bezel (cardinal studs + pale-brass North chevron, restrained ash camera cone, clamped [[Soul Shrine]] & boss markers, enemies, NPCs, loot) above floating subtle-shadowed serif Zone title, tapering bronze filigree rule, and Active Quest text.

## Narrative Constraint
- Per the Deliberate Meaning Rule in [[WORLD_LORE]], every unique item/relic should carry intentional narrative weight tied to [[Witherfeld]].
