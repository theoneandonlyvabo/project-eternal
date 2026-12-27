---
tags: [system, progression, world]
---
# World Progression

Master 34-node geographic progression route across [[Witherfeld]] (see [[Core Gameplay Loop]] and [[WORLD_LORE]]). **Every dashed circle/oval on the map marks a settlement, village, town, kingdom, or major enclosed dungeon complex** (e.g. `5`–`6` [[Wakeshore]] cliffside dungeon complex, `8` [[Hearthshore]] coastal settlement, `33` [[Citadel of Solvar]] capital).

![[witherfeld_progression_map.png]]

## Active Development Focus
- **Current Phase — Chapter 1 Vertical Slice (Onboarding)**: **[[Wakeshore]]** (Nodes **`1` → `7`**) ending upon crossing the Great Bridge into the coastal settlement at **[[Hearthshore]] (`8`)**, built greybox/low-poly first in Godot with curated PSX textures per [[ARCHITECTURE]] & [[VISUAL_STYLE]].

## Macro Progression Route (Nodes `1`–`34`)

### Chapter 1 — Onboarding: [[Wakeshore]] (`1`–`7`, 1-Month Active Vertical Slice — Ends at Great Bridge)
- **Island 1 — Awakening Islet (`1` → `2`)**: Fade-in from black + centered `WAKESHORE` banner at the [[Wither Storm]] Altar clutching a glowing green [[Withershards|Withershard]] (`1`) → natural grounded starter stick pickup (lying by fallen wood/fencing — NEVER jammed upright in a stone) + organic **Controls Onboarding** (`WASD`, `Shift` sprint, `Roll`, `Crouch`, `Attack`) against early **feral Wither Hounds** & **Wraiths** (`2`) → bridge crossing onto Main Wakeshore Island.
- **Island 2 — Main Wakeshore Island (`3` → `7`, Abandoned Pastoral & Religious Island)**:
  - **Forest Entry & Stone Gateway (`3`)**: Crossing Bridge 1 greets [[Eterna]] with a dense forest and weathered stone gateway; a single unmistakable **sandy/packed-dirt human footpath** winds inward, naturally contained on both sides by dense trees, cliff ridges, boulders, or waist-high overgrown thickets (keeping players organically on-route without invisible walls or a world map).
  - **Abandoned Pastoral Settlement, Church/Shrines & Old Shepherd's House (`4`)**: Deeper along the trail emerge overgrown **gardens (kebun)**, wooden livestock pens, **barns**, rustic **thatched-roof cottages (*rumah jerami*)**, a stone well, dead trees, and religious ruins (church/shrines) — culminating at the **sole inhabited house** of [[The Island Keeper]] (an anti-government **old shepherd**), who teaches **`Conjure Light`** and points to the sealed mainland bridge and dungeon key.
  - **Hilltop Ruin / Subterranean Dungeon (`5` → `6`)**: Looming St-Michael's-Mount-style cliffside stone abbey/ruin & quarry-crypt complex (`5`): explore interconnected rooms to unlock doors, solve the **Symbol/Pattern Lock** + **Escort/Carry object** to unseal the boss route → dedicated **Pre-Boss [[Soul Shrine]]** → interactive **Boss Fog Gate** (*Elden Ring* / *Dark Souls* style — locks player inside until defeat or death) → **[[Shard Golem]]** arena (`6`) dropping the **Shard Golem Heart** (`golem_heart`) + loop-back shortcut.
  - **Sealed Great Bridge (`7` — Chapter 1 End)**: Unlocking the bridge seal with `golem_heart` triggers [[The Island Keeper]]'s final testament (*wasiat* pointing to `[Person X]` in [[Hearthshore]]) and emerald-mist vanish. **Chapter 1 scope ends at the Great Bridge** *(no mainland [[Hearthshore]] landmass built inside `wakeshore.tscn`)*.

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
