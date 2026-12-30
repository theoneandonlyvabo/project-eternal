---
tags: [system, progression, world]
---
# World Progression

Master 34-node geographic progression route across [[Witherfeld]] (see [[Core Gameplay Loop]] and [[WORLD_LORE]]). **Every dashed circle/oval on the map marks a settlement, village, town, kingdom, or major enclosed dungeon complex** (e.g. `5`–`6` [[Wakeshore]] cliffside dungeon complex, `8` [[Hearthshore]] coastal settlement, `33` [[Citadel of Solvar]] capital).

![[witherfeld_progression_map.png]]

## Active Development Focus
- **Current Phase — Chapter 1 Vertical Slice (Onboarding)**: **[[Wakeshore]]** (Nodes **`1` → `7`**) ending upon crossing the Great Bridge into the coastal settlement at **[[Hearthshore]] (`8`)**, built greybox/low-poly first in Godot with curated PSX textures per [[ARCHITECTURE]] & [[VISUAL_STYLE]].

## Macro Progression Route (Nodes `1`–`34`)

### Chapter 1 — Onboarding: [[Wakeshore]] (`1`–`7`, 1-Month Active Vertical Slice — ~30 Min, Up to Level 4, Ends in Elevated North Great Bridge Storm)
- **Zone A — Underground Awakening Sanctum & Lakeside Overlook (`1` → `2`)**: Fade-in from black + centered `WAKESHORE` banner inside the non-Euclidean underground stone Altar Sanctum (`-104, -14` hill belly, unattributed narrator text — awake & death only) → **Shrine #1A**, grounded `starter_stick`, and a compact 4-chamber **core mechanics mini-tutorial** (`Move/Sprint`, `Crouch` beam, `Jump/Roll` plinth, weak fodder hound + training dummy, smooth sloped exit stairs) → step through the daylight fade portal onto **Lakeside Overlook** (**Shrine #1B**) directly facing Wakeshore's inland lake, pulling [[Eterna]] naturally East toward `Village D` (while leaving West open toward relocated `Village A`, `Village B`, and NW `Lookout A`).
- **Zone B — Main Wakeshore Island, Old Shepherd & Locked Southern Graveyard (`3` → `4`)**:
  - **Central Crossroads (`Village D`) & Old Shepherd**: Enterable abandoned pastoral hamlets + lone `"lived_in"` cottage of [[The Island Keeper]] (gives **`Conjure Light`** Spell Book → read → cast practice; hides secret underground basement with **`Wither Lantern`** AoE decay DPS) + baseline `Rusted Broadsword`.
  - **West Exploration → Locked Southern Graveyard & Seamless Grand Ruined Gothic Chapel**: Exploring West to **`Village B`** (`-133, -260`, barricades + `VillageBWraithWarden`) yields the **`Graveyard Gate Key`** unlocking **`GraveyardGateLockObject`** below `Mine D` (`262, 106`) into the weathered greyish Southern Graveyard Biome (**Gravekeeper Hamlet `Village E`**, shortened `Bridge_South_LookoutD` → optional `Lookout D` treasure chest, and the **100% seamless weathered Grand Ruined Gothic Chapel** starting empty until lifting `Ancient Steel Sword` triggers a 2-Wraith ambush).
  - **Hilltop Abbey → Subterranean Catacombs & [[Shard Golem]] (`5` → `6`)**: Ascend the carved switchback climb road from `Village D` (`35m`) up to **`Mine C · Hilltop Abbey`** (`64m`), descend via fade portal into weathered stone catacombs & mining-timber quarry corridors (sparse wall dart traps, hidden **`Fireball`** spell, **Sanctum Key**, **4-God Pantheon Symbol Lock**: [[Lucian]] · [[Drael]] · [[Orion]] · [[Eterna]]) → **Pre-Boss [[Soul Shrine]] #3** → **Emerald Boss Fog Wall** → **[[Shard Golem]]** dome dropping `golem_heart` → one-way shortcut exit back to the highland trail.
  - **Elevated North Great Bridge Storm Climax (`7` — Chapter 1 End)**: Climb the elevated **`35–36m` North Peninsula** (`Village C`, `Mine B`, `North Great Bridgehead` at `34, -400` — `Lookout B` removed) → shatter the ghostly emerald chains sealing the towering **Monumental `MainlandGreatBridge_North`** (`36m` above ocean) → Old Shepherd vanishes without a trace leaving his **full Armor Set & Weapon** → fight forward through blinding [[Wither Storm]] gale (`z <= -474`) → fade-out **`CHAPTER I COMPLETE`** (handover to [[Hearthshore]] in Chapter 2; NO mainland landmass built in `wakeshore.tscn`).

### Heartland: [[Hearthshore]] (`8`–`15`)
- `8`: Southwest coastal landing (dashed zone, entry from [[Wakeshore]] `7`) → leads into the **wrecked carriage road conflict** (first organic glimpse of the royal regime).
- `9` & `12`: Large central dashed heartland hub (houses **Major City Contact `Person X`** from [[The Island Keeper]]'s testament, distinct from [[Claude]]).
- `10`: South-central dashed zone.
- `11`: Southeast coastal peninsula (dashed zone) — **[[Theron]] Seal Node #1** *(vertex 1 of the 3-node triangle seal; guarded by an ordinary strong soldier)*.
- `13`: West-central crossroads.
- `14`: Western dashed zone.
- `15`: Far-west peninsula.
- *(Northeast dashed border buffer south of `16` / northern [[Hearthshore]] — destination of escaped prisoner [[Viscount Mordaunt]] for his optional boss encounter after freeing him from [[Greyhold]].)*

### Central Borderlands, [[Greymore]] & [[The Crater]] (`16`–`20`)
- `16`: Southern neck/gate approach to [[Citadel of Solvar]] (chokepoint bordering [[Hearthshore]] & [[Greymore]]).
- `17`: Eastern [[Greymore]] approach.
- `18`: Central [[Greymore]] dashed zone (commanded by [[Lucian]]'s formidable "Holy Knight" military subordinate).
- `19`: Southwest [[Greymore]].
- `20`: **[[The Crater]]** basin (at the tri-border of [[Hearthshore]], [[Greymore]], and [[Wyrmreach]]) — compact surface lore landmark hiding a **deep, branching subterranean dungeon** (no mandatory main boss).

### Northern Mountains: [[Wyrmreach]] (`21`–`26`)
- `21`: Southeast mountain pass entry from [[Greymore]].
- `22`: Central [[Wyrmreach]] dashed mountain zone.
- `23`: West-central [[Wyrmreach]] highlands.
- `24`: Large western [[Wyrmreach]] dashed mountain complex (meeting [[Drael]] & northern sorcerers to learn how to reach [[Theron]] — while [[Eterna]] is up north, their longtime early ally is captured and taken to [[Greyhold]]).
- `25`: Northeast [[Wyrmreach]] cliffside ridge.
- `26`: Far-northeast headland dashed zone (adjacent to a small offshore islet).

### Eastern Front & Offshore Strongholds (`27`–`31`)
- `27`: Eastern [[Greymore]] (with an unnumbered dashed northeast peninsula) — **[[Theron]] Seal Node #2** *(vertex 2 of the 3-node triangle seal, spanning `27`–`28`; unguarded inside an active conflict/warzone area)*.
- `28`: Southeast [[Greymore]] dashed zone.
- `29` → `30`: **[[Greymark]]** (north landing `29` → central dashed stronghold `30`) — **[[Theron]] Seal Node #3** *(final vertex of the triangle)*, defended by **[[Vermillion]]** (*"You don't know what you're doing."*).
- `31`: **[[Greyhold]]** (eastern prison island, full dashed zone) — mandatory post-seal mission to **rescue [[Eterna]]'s longtime early ally** (captured while [[Eterna]] was up north in [[Wyrmreach]]) before returning to the mainland toward [[Citadel of Solvar]] (also holds optional prisoner **[[Viscount Mordaunt|Mordaunt]]**, whose release triggers his escape to northern [[Hearthshore]]).

### Endgame: [[Citadel of Solvar]] & [[Oathspire]] (`32`–`34`)
- `32`: Inner southern approach through [[Greymore]] into [[Citadel of Solvar]] (beyond `16`) — **[[Orion]] First Direct Boss Battle** upon returning to the mainland en route to [[Lucian]] ([[Eterna]] leaves Orion near-dead before his later rematch).
- `33`: Central [[Citadel of Solvar]] dashed throne zone — **[[Lucian]]** boss fight (*Morgott*-style conjured weapons → 50% HP hellscape; defeating him shatters the entire grand-kingdom illusion, revealing the hidden doorway to [[Oathspire]]).
- `34`: **[[Oathspire]]** (sealed northeast golden island — **[[Theron]]** pocket-dimension fight, [[Orion]]'s later return, & **[[Eterna|Older Eterna]]** true final boss).
