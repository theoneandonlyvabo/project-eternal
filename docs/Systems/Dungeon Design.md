---
tags: [system, level-design, dungeon]
---
# Dungeon Design

Canonical dungeon atmosphere, pacing, and spatial topology standards for **ETERNAFALL** — governing Chapter 1's [[Wakeshore]] Mountain Dungeon (`5`–`6`) and **all future dungeons across [[Witherfeld]]** ([[The Crater]], [[Greyhold]], [[Wyrmreach]], [[Oathspire]]; see [[World Progression]] & [[GAME_DESIGN]]).

## Global Dungeon Vibe (Mandatory Across All Dungeons)
- **Primary Atmosphere Reference**: [*Skyrim — Music & Ambience — Dungeons*](https://youtu.be/K1JvqHnSHfc) (Jeremy Soule: *Beneath the Ice*, *Towers and Shadows*, *Silent Footsteps*, *Silence Unbroken*, *Shadows and Echoes*, *Shattered Shields*, *Into Darkness*, *Death in the Darkness*).
- **Mood & Sensory Identity**: Hushed, ancient, melancholic subterranean solitude — never arcade-bright, never loud action-score spam, and never pitch-black jumpscare horror. Rooms feel centuries old and undisturbed except for distant hollow wind drafts, dripping cavern water, echoing footsteps on wet flagstone, and low ominous stillness.
- **Pure PSX Lighting & `Conjure Light` Synergy (see [[VISUAL_STYLE]])**:
  - Dim, cool desaturated slate/indigo/mossy-stone Gouraud interiors (`AMBIENT_SOURCE_COLOR` lowered inside dungeon interiors) so the player's **`Conjure Light`** utility spell (taught by [[The Island Keeper]]) feels genuinely useful and atmospheric without making navigation blind.
  - Sparse **warm amber wall sconces & braziers** mark key thresholds, landmarks, and puzzle mechanisms; cold eerie **emerald [[Withershards]] veins** punctuate anomalous zones and boss approaches.
  - Anchor large chambers with **fake 3D skylight shafts (`PsxLightShaft`)** piercing down through broken ceilings and **low drifting subterranean mist ribbons (`PsxMistCard`)** pooling over underground water and cavern floors.
- **Audio Direction (Locked for Audio Pass)**: Sparse dark-ambient harmonic drones, deep subterranean stone reverb, occasional distant horns/strings, water drips, and wind gusts — preserving quiet tension between [[Combat System]] encounters.

## Macro Pacing Archetype (*Bleak Falls Barrow*)
- **Primary Structural Reference**: [*The Original Skyrim Dungeon (#3)* — Bleak Falls Barrow](https://youtu.be/9XEcvSJ77Ag).
- **6-Beat Dungeon Arc**:
  1. **Monumental Threshold**: Dramatic ancient stone facade carved directly into natural rock/mountainside, signaling transition from open world to enclosed ruin.
  2. **Carved Antechambers & Early Skirmish**: Worked stone entry halls establishing environmental history, baseline enemy tension, and immediate spatial sightlines.
  3. **Environmental Puzzle & Hazard Gauntlets**: Diegetic architectural puzzles (symbol/pattern locks, physical carry/key mechanisms) paired with readable mechanical corridor hazards (pressure plates, swinging blades, spike/arrow gauntlets).
  4. **Worked Stone Breaking Into Natural Cavern**: Masonry walls give way to raw subterranean caves, underground streams/waterfalls, collapsed vaults, and bridged chasms — breaking monotony and opening verticality.
  5. **Pre-Boss [[Soul Shrine]] & Interactive Emerald Boss Fog Gate (*Elden Ring* / *Dark Souls* Style)**:
     - Always place a dedicated **[[Soul Shrine]] directly outside the final boss doorway** (activating/accessible once unlocked) so players have a fair, short retry runback.
     - Once the boss sanctum door opens and [[Eterna]] steps through into the arena, a shimmering translucent **Emerald-Green Boss Fog Wall** (*Elden Ring* / *Dark Souls* fog gate mechanic, matching [[Withershards]] spirit mist) materializes across that doorway — **preventing exit until either defeating the boss or dying**.
  6. **Colossal Skylit Climax Chamber**: A dramatic, spacious high-ceiling vault or shattered-dome cavern housing the dungeon's centerpiece encounter (e.g. [[Shard Golem]] in [[Wakeshore]]) or lore revelation.
  7. **Loop-Back Shortcut Exit**: Every major dungeon opens a one-way shortcut gate/passage near its climax back toward the entrance or onward route (e.g. [[Wakeshore]]'s eastern Boss Shortcut Portcullis) — eliminating tedious empty backtracking.

## Spatial Topology & Layout Pillars (4 Reference Blueprints)

### 1. Jaquaysed Multi-Loop Graph (No Linear Tubes)
![[ref_01_jaquaysed_node_graph.jpg]]
- Dungeons are structured as **interconnected node graphs with multiple loops and alternate connectors**, never a single flat linear pipe.
- Provide **2+ ways through major wings** (e.g., upper carved gallery vs. lower flooded cavern/stream route), shortcuts that unlock back to earlier hubs, and optional side branches rewarding curious players.

### 2. Masonry ↔ Cavern Contrast, Traps & Secret Vaults
![[ref_02_spellzog_traps_loops.jpg]]
- Stitch **rectilinear worked-stone chambers** seamlessly into **jagged organic cave tunnels** so exploration alternates between architectural order and raw subterranean geology.
- Place **readable mechanical traps (`T`)** in chokepoints and puzzle rooms (giving observant players a way to time, disarm, or lure enemies into them).
- Hide **secret doors & optional side treasure vaults (`S`)** tucked slightly off main loops (rewarding exploration with extra [[Withershards]], consumables, lore fragments, or unique gear).

### 3. Underground Water, Elevation & Compact Density
![[ref_03_dyson_river_cavern.jpg]]
- Cut dungeons with **subterranean streams, flooded troughs, waterfalls, stairs, and stepped ledges** so even a compact footprint feels deep, organic, and memorable.
- Use elevation changes to reveal future or past chambers across chasms and riverbanks before the player can reach them.

### 4. Distinct Wing Silhouettes & True 3D Overpass/Underpass Sightlines
![[ref_04_tactical_vertical_loops.jpg]]
- Borrow **tactical multi-lane readability**: give each major hub/wing an unmistakable spatial silhouette (circular rotunda, curved bridge gallery, sunken flooded court, twin-pillar crypt) so players build a mental map effortlessly without staring at the minimap.
- Build **vertical overpass/underpass overlaps** (stone bridges crossing directly *over* lower canals or tunnels) to create rich flanking loops and dramatic 3D sightlines.
- **Active Playspace Clarity & Sloped Stairs (see [[GAME_DESIGN]], [[VISUAL_STYLE]])**: Keep primary dungeon combat floors, bridge decks, stairs, and puzzle aprons clean and snag-free; concentrate rubble, pillars, cobwebs, crates, and mist along room margins and corners. Always construct dungeon stairs as **smooth sloped ramps with UV-aligned PS1/N64 stair textures** (`ModularStairs.build_sloped_stair_between`), never literal step boxes.

## Application Across [[Witherfeld]] Dungeons
- **[[Wakeshore]] — Hilltop Abbey & Catacombs/Quarry (`5` → `6`, Chapter 1 Onboarding)**: Compact top-to-bottom dungeon entered through the hilltop Abbey gatehouse and descending into human-built weathered stone catacombs interspersed with rough mining timber, abandoned excavation tools (drills, cargo lifts, bridges, worktables, left-behind packs), scattered RPG clutter loot, a hidden **`Fireball`** spell, sparse **wall-mounted shooting dart traps** (no giant sky-axes), a **Boss Sanctum Key** (zero carry debuff), and a **4-God Pantheon Symbol Lock** ([[Lucian]] Crossed-Out Eye · [[Drael]] Dragon/Lightning · [[Orion]] Flame/Iron Fist · [[Eterna]] Hourglass) → **Pre-Boss [[Soul Shrine]] #3** → **Emerald Boss Fog Wall** across the boss doorway → cracked skylit **[[Shard Golem]]** dome (2–3 stone pillars) → Souls-style **one-way shortcut door** opening out onto the mountain cliff trail back toward [[The Island Keeper]] & the Great Bridge.
- **[[The Crater]] (`20`)**: Compact surface impact basin dropping downward into a **deep, heavily Jaquaysed multi-loop subterranean labyrinth** focused on environmental storytelling, vertical chasms, and anomaly discovery (no mandatory main boss).
- **[[Greyhold]] (`31`)**: Multi-level prison-fortress stronghold applying vertical cellblock overpasses, guard patrol loops, hidden escape ducts, and rescue routes for [[Eterna]]'s captured ally (and optional prisoner [[Viscount Mordaunt]]).
- **[[Wyrmreach]] (`24`) & [[Oathspire]] (`34`)**: High-verticality ancient dragon/god sanctuaries preserving the hushed, cold, skylit *Skyrim* dungeon mood at monumental endgame scale.

## Reverse-Engineered Engineering Benchmarks (*Skyrim: Dungeons — Revisited*, `DungeonsRevisited.esp`)
Quantitative structural patterns extracted directly from `DungeonsRevisited.esp`'s binary `CELL`/`XCLL`/`NAVM`/`XRMR`/`XPOD`/`XRDS`/`VMAD` records (specifically `BleakFallsBarrow01`, `BleakFallsBarrow03`, `Ustengrav01`/`02`, `HillgrundsTomb01`, and `EmbershardMine01`) and implemented as reusable Godot systems in [[ARCHITECTURE]]:
1. **High Loop Connectivity (`XPOD / XRMR` Ratio)**: Overhauled dungeons average `1.7–2.3` portals per room (`BleakFallsBarrow01`: 22 rooms / 39 portals; `Ustengrav01`: 7 rooms / 16 portals) — ensuring multiple independent cycles rather than a tree.
2. **True Multi-Tier Vertical Stacking (`ΔY = 4.0m`) & Compression-Release Ceilings**: `BleakFallsBarrow03` (`56m × 101m`, `1,551 m²` walkable) stacks **53 vertical overlap columns** — an upper perimeter balcony + crossing stone overpass bridge (`4.0m` above) spanning directly over a sunken circular undercroft and raised central island dais. Connectors compress to `4.5–5.5m` ceiling height while anchor chambers release to `10–22m`.
3. **One-Way Barred Loop Doors, Kick-Down Ladders & Generic Reactive Objects (`ER_barredDoorMessage` / `WorldStateBank`)**: Heavy barred doors teased early (`"Barred from the Other Side"`, `DungeonBarredDoor`), resizable `@tool` kick-down vertical shortcut ladders (`ShortcutDropLadder`, `scenes/modular/architecture/shortcut_drop_ladder.tscn`), and generalized item-reactive `WorldStateObject` mechanisms (water gates, rising pillars, toppling fallen-tree bridges) all persist unlocked state cleanly via `WorldStateBank`.
4. **Damp Teal-Slate Interior Fog & Low Stone Ambient (`XCLL`)**: `BleakFallsBarrow01`/`03` use low dusty-stone ambient (`RGB 66,60,40`) + cool damp teal-slate fog (`RGB 75,99,97`, `fog_near = 0`, `fog_pow = 0.55–0.70`) — implemented reusably via `DungeonAtmosphereZone` (`scripts/world/dungeon_atmosphere_zone.gd`) so entering any subterranean dungeon shifts the coastal sky mood into brooding Skyrim solitude where **`Conjure Light`** shines.
5. **Tight Selective Point-Light Pools (`XRDS`)**: Many small localized warm pools (`1.5–4.5m` radius sconces/braziers with 30 TPS subtle candle flicker) contrasted against rare massive hero skylights (`10–20m` `PsxLightShaft` beams), leaving dark unlit stone corners between pools.
6. **Readable Grounded Mechanical Traps & Measured Loot**: Use sparse, physically plausible traps (such as wall-mounted shooting dart traps rather than unrealistic giant swinging sky-axes) that punish carelessness and can hit lured enemies; pair hidden vaults with scattered low-value RPG clutter (coins, bones, skulls, leather) plus deliberate build rewards (e.g. `Fireball` spell).
7. **Paced Encounter Density (`~1 enemy per 200–350 m²`)**: `BleakFallsBarrow03` places `6` enemies across `1,551 m²` (`1 / 258 m²`), and `BleakFallsBarrow01` places `22` across `8,241 m²` — leaving quiet, atmospheric breathing corridors between deliberate ambushes and vertical patrols.

## Reverse-Engineered Benchmarks (*Hammet's Dungeon Pack 3 SE*, `HammetDungeon03.esm`)
Spatial, lighting, and prop-density benchmarks extracted from `HammetDungeon03.esm` (`34` interior dungeons, `NAVM`/`REFR`/`ACHR`/`XCLL`/`BOOK`) used strictly as architectural & pacing reference (zero mod assets copied):
1. **Top-to-Bottom Spiral Descent + Separate Flank Exit (`Skeldrun02`, `Dunrock01`)**:
   - `Skeldrun02` (*Skeldrun Sanctum*, `73×111m`, `1,673 m²`, real `ΔZ = 18.5m`) enters HIGH (`+14.6m`), spirals downward through tiered catacomb wings to a deep lower Sanctum/Boss basin (`-3.8m`), and exits via a dedicated one-way exit door (`D`) out the flank — directly matching [[Wakeshore]]'s Hilltop Abbey → Catacombs/Quarry → lower cliff exit flow.
   - `Dunrock01` (*Dunrock Mine*, `50×80m`, `722 m²`, real `ΔZ = 7.1m`, `8` enemies, `301` props) models a tight, punchy `8–10` minute quarry/mine loop entering high, branching into subterranean excavation loops, and exiting low.
2. **Dense Peripheral Clutter (`~42–58 refs / 100 m²` in Dungeons, `~140–208 refs / 100 m²` in Cottages)**:
   - Across all `34` Hammet interiors, median prop density is **`44` placed objects per `100 m²`** (floor rubble clusters, hanging roots, stone shelves, broken blocks, excavation tables, scattered pots/coffers, strongboxes) concentrated along margins and corners so rooms never read as bare greybox cubes.
   - Grounded medieval house interiors (`Jundral01`, `7×14m` = `75 m²`, `155` props, `Amb RGB(32,38,33)`, `Fog RGB(23,33,22)`, `fog_far = 64m`, `fog_pow = 0.6`) demonstrate tight, lived-in clutter density and dark moss-green gloom inside humble timber cottages.
3. **Environmental Expedition Storytelling (`16` Notes/Journals & Dead Adventurers)**:
   - Every major dig/catacomb opens with a visible **abandoned excavation camp** (carts, crates, worktable, field note/journal explaining why they dug there, etched stone tablets, and fallen bodies deeper in) — translating directly to [[Wakeshore]]'s frantic Withershard-prophecy dig sites and **2–4 placeholder notes**.
4. **Compact Chapter 1 Target (Combining *Dungeons Revisited* + *Hammet Pack 3*)**:
   - For [[Wakeshore]]'s ~30-minute total runtime (with ~`8–12 min` inside the dungeon), target a **`~900–1,400 m²`** walkable footprint (`ΔZ ≈ 12–16m` top-to-bottom descent), **`40–50` peripheral props per `100 m²`**, and **`~6–8` paced dungeon enemies** (`1 / 150–200 m²`) plus **[[Shard Golem]]** behind the **Emerald Boss Fog Wall**.

