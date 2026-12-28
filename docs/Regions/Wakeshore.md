---
tags: [region, spawn, chapter-1]
aliases: [Yves Isles]
---
# Wakeshore

*(Locked region name, formerly `Yves Isles`; bottom-left dark-green offshore island on the [[Witherfeld]] map — **1-Month Active Focus: Chapter 1 / Arc 1**, **extended full-scale mountainous island [`1440m × 928m`]** traced 1:1 from `ref_13_wakeshore_island_map_v2.jpg` — DO NOT shrink the island; extend Chapter 1 content & pacing to match the island's true scale, ending cleanly across the **Mainland Great Bridge at `B`** with NO mainland [[Hearthshore]] landmass built in this scene.)*

## World Building & Island Identity
- **Last Unswallowed Island**: [[Witherfeld]] is encircled by the [[Wither Storm]] born from [[The Crater]]'s impact wound. Surrounding outer islands have already been eaten by the storm; **Wakeshore is one of the last remaining outer islands not yet completely consumed** (ringed by sunken sea spires, sea arches, dense island-wide atmospheric fog, and **PSX-style emerald-green storm lightning**).
- **Realistic Settlement Density (`30%` Settled / `70%` Wild Nature)**: Only ~`30%` of the island was ever settled; the remaining ~`70%` is raw, untamed wilderness (overgrown forests, cliffs, rocky ridges, wind-beaten plains) that feels naturally uninhabited and genuinely explorable.
- **Pastoral & Gardening Settlement (Grounded Medieval Dark Fantasy)**: Humble rural settlement centered on **livestock herding (*menggembala / berternak*)** and **gardening (*berkebun*)** — **3–4 weathered/collapsed thatched-roof houses (*rumah jerami*)**, **1 barn**, **1 stone well**, **broken wooden carts**, **2–3 garden & pasture plots**, and simple wooden fences.
  - **100% Enterable Buildings**: Every house and barn can be entered. Abandoned structures have already-open/broken doors (non-interactable), collapsed/leaking roofs, overturned benches/tables, simple beds, optional wardrobe/mirror — **zero private bookshelves** (unrealistic for poor medieval shepherds).
- **Prophetic Withershard Hubris & Catacomb Tragedy**:
  - When **[[The Crater]]** fell, [[Withershards]] fragments rained across the world. Consuming and experimenting with fallen fragments granted villagers **prophetic future visions** of a colossal **[[Wither Storm]]** devouring the world.
  - Driven frantic by those visions, the humble religious, fiercely anti-government community (devoted to folk-leader [[Theron]], despising mainland royal authority) began quarrying the cliffside and building a **monumental stone Abbey & deep subterranean Catacombs (`5`–`6`)** (`ref_01`, `ref_10`, `ref_11`, `ref_12`) to prepare for the storm and push unguarded Withershard experiments.
  - One by one they succumbed — leaving behind abandoned carts, barrels, extinguished lanterns, sacks, scattered RPG world clutter (coins, bones, skulls, leather), **2–4 readable lore notes**, **Wraiths**, feral **Wither Hounds**, and the **[[Shard Golem]]** in the deepest chamber. By the time **[[Eterna]] awakens**, the prophecy has come true: the [[Wither Storm]] has devoured neighboring islands and closed in on Wakeshore.
- **The Sole Inhabitant ([[The Island Keeper]])**: A wise yet unmistakably elderly **shepherd (*penggembala tua*)** who stayed **anti-[[Withershards]]** and clung to his old faith while watching everyone else collapse. **Unaware that he died long ago and is now a [[Withershards]] spectral projection**, he believes he is simply the last living soul on the island.

## Visual Direction & Atmosphere Locks (`docs/assets/wakeshore_refs/`)
- **Atmosphere**: Heavy overcast dark grey-green storm sky + **PSX-style emerald-green lightning flashes**, **dense island-wide atmospheric fog** (far thicker than early prototype), Pure PSX Gouraud lighting (zero unnatural modern lighting), plus subtle retro atmospheric optics (subtle fog-bloom/depth-feel within PSX constraints).
- **Ocean Boundary**: Stepping/falling deep into the ocean causes **instant death** (respawning at last [[Soul Shrine]]).
- **Reference Board**:
  - **Locked Full-Scale Macro Island Map (`1440m × 928m`)** *(replaces older crescent sketch `ref_00`; features 4 alpine mountain massifs, deep western inland fjord, 7 shallow wadeable mountain streams, northern Sea Cave cliff cove, 5 Village sites `A–E`, 4 Lookout islets/capes `A–D`, 4 Mines `A–D`, NE `Fort`, southern `Ruined Temple ★`, Mainland Great Bridge launching from **`B`**, and reusable rope bridges connecting all offshore islets)*:
    ![[ref_13_wakeshore_island_map_v2.jpg]]
  - *Reusable Wooden Plank & Knotted Rope Suspension Bridges*: ![[bridges/bridge_ref_01.jpg]] ![[bridges/bridge_ref_04.jpg]] ![[bridges/bridge_ref_05.jpg]] ![[bridges/bridge_ref_08.jpg]]
  - *Hilltop Abbey & Coastal Terraces*: ![[ref_01_st_michaels_mount.png]] ![[ref_02_cliff_abbey_terraces.jpg]] ![[ref_05_terraced_gardens_cliff.jpg]] ![[ref_06_storm_island_silhouette.jpg]]
  - *Winding Sandy Footpath & Forest Containment*: ![[ref_03_island_sandy_path_layout.jpg]]
  - *Pastoral Gardens, Barns & Storm-Ruined Village*: ![[ref_04_pastoral_farming_area.jpg]] ![[ref_09_abandoned_pastoral_village.jpg]]
  - *Storm Sea Arches & Swallowed-Island Spires*: ![[ref_07_coastal_sea_arches.jpg]] ![[ref_08_wither_storm_spires.jpg]]
  - *Dungeon Stone Approach & Quarry/Catacomb Interior*: ![[ref_11_boletaria_stone_ruins.jpg]] ![[ref_12_stormveil_approach_gate.jpg]] ![[ref_10_subterranean_quarry_cavern.jpg]]

## Locked Full-Scale Wakeshore v2 Geography (`1440m × 928m`, Ref: `ref_13_wakeshore_island_map_v2.jpg`)
- **Scale, Limgrave Plateau Terracing & Untamed Natural PSX Textures**:
  - **Extended Full-Scale Island (`1440m × 928m`)**: Built as 24 frustum-culled **flat-faceted PS1 low-poly terrain chunks** (`6×4`, coarse `8.0m` cell resolution with alternating quad diagonals and per-triangle geometric normals → **`41,760` total terrain tris**, 4× leaner than modern heightfields; all props snap mathematically via `get_faceted_terrain_height()` so zero trees/rocks/logs float) from lossless 16-bit heightmap/feature masks (`assets/terrain/wakeshore_heightmap.png`, `wakeshore_features.png`).
  - **PS1 Tabletop Multi-Tier Plateaus & Flat Road Shelves (`tools/sculpt_ps1_plateaus.gd`)**: Sculpted into **6 crisp flat tabletop elevation tiers** (`4.5m` coastal lowlands → `14.0m` lower pastoral terrace → `26.0m` mid-island plateau → `35.0m` central Village D hub plateau → `46.0m` mountain mesas → `64.0m` summit crowns) with **~53% literally flat (`<4°`) playable tabletops** separated by **sheer angular PS1 cliff walls (`35–75°`)**; all 15 landmarks and bridge pairs sit at `0°` flat elevation, and main dirt footpaths carve flat `~22m` plateau ledges (`~73%` flat/gentle `<10°`) that climb ONLY at short dedicated `~11–15°` cliff-pass ramps between tiers.
  - **Clean Anti-Shimmer PSX Palette + 3-Scale Untamed Texture Blending**: Uses crisp single-axis cliff-wall projection (`psx_terrain_splat.gdshader`, zero triplanar ghosting) over our anti-shimmer PS1 palette (`bedrock`, `grass`, `dirt`, `ds_mossy_flagstone`, `ds_dark_bark`, `cat_woven_rope`), blended via **3-scale pixel-snapped organic noise** so wild grass reclaims abandoned footpath edges, bare soil/stone pokes through neglected meadows, and ragged turf overhangs cliff lips.
  - **Heavy Cliff Rock Formations & Coastal Sea Arches**: Sheer cliff walls are populated with hundreds of embedded angular **`CliffFaceButtresses`** (`ModularNatureKit.build_cliff_buttress_mesh()`), cliff feet & rocky shores are piled with fallen **`CliffBaseTalus`** scree boulder clusters, and **4 monumental `CoastalSeaArch_*` formations** (`SeaCaveGate`, `WesternFjord`, `SoutheastBay`, `SouthCove`) frame the island's coves & fjords.
  - **U-Shaped Concave Riverbeds & Water-Body Basins**: Every water body (the Western Inland Fjord, Sea Cave Bay, coastal coves, and all 7 shallow wadeable mountain rivers) is sculpted with a **concave U-shaped land profile** — riverbeds are carved `3.2m–3.8m` below flanking dry banks along exact Catmull-Rom splines, with `ModularNatureKit.build_shallow_rivers_node()` keeping the water surface strictly below both left/right U-bank crests and clipping ribbon edges solidly into the rising mud/cobble walls (zero flat shelves, zero spillover, zero floating edges). Deep ocean & fjord water (`y < -0.65m`) remains instant death.
  - **Sea Cave Bay**: Initially sculpted as a dramatic **sheer cliff cove (`teluk tebing`)** framed by `CoastalSeaArch_SeaCaveGate`; hollow cave overhang/interior deferred to the architecture pass.
- **Natural Open-World Scattering, Sightlines & Performance Bubbles** *(Coding Quests Godot 4 open-world architecture)*:
  - **`ChunkedForestLOD`** (`scripts/modular/chunked_forest_lod.gd`): Rule-based forest powered by **`PsxNatureLibrary`** with **grid light-competition spacing** (`7.4m` cells, max 1 big tree/cell), hard exclusions (roads, water edges, cliffs), `FastNoiseLite` density pockets, **soft probabilistic edge thinning** (no scissor-cut borders), **12 distinct PSX low-poly tree silhouettes** (*4/5-tier Pines*, *Coastal Frond Conifers*, *3-Lobe / Stacked-Cluster / Y-Forked / Rugged-Spiky Oaks*, *White-Striped Wind Birches*, *Storm-Blasted Gnarled / Tall / Forked Dead Trees*, and *Margin Saplings*), **3-tier `visibility_range` LODs** (`0–175m` full 3D → `165–435m` low-poly 3D → `420–1950m` crossed 2D billboard impostors), and a **64-slot player-centered trunk collider pool**.
  - **Layered PSX Understory, Woodland Decay & Ground Flora (`PsxNatureLibrary` batched `MultiMesh`es)**: Multi-lobe & round bushes, red/blue wild berry bushes, white-flowering bushes, dead shrubs & leafy brambles, notched ferns & ground rosettes, plain granite & 2-surface mossy boulders/clusters, slope-aligned flared/hollow/snag stumps, branched & hollow fallen logs, fallen twigs/branches, clumped meadow wildflowers & tall foxglove spires, 3D accent grass tufts, trail/riverside pebble clusters, and shaded woodland mushroom colonies (including rare spotted Amanita clusters).
  - **`DynamicGrassBubble`** (`scripts/modular/dynamic_grass_bubble.gd`): Player-centered **`68m` lush moving 3D grass rug** + **`104m` outer thinning ring** using quantized world-grid hashing (zero blade popping while walking), blending cleanly into painted grass at grazing angles.
  - **Terrain Collision Bubble**: Only chunks within `~285m` (`>130m` walkable radius in every direction) keep active trimesh physics collision; distant chunks render visual-only.
  - **Lighting & Ground-Bounce Underside Fill**: Low side-angled sun (`DirectionalLight3D`), upward shadowless PSX `GroundBounceLight` (`+Y` mossy earth fill compatible with `PsxRenderPipeline` Gouraud lighting) + mossy `ground_color` sky hemisphere, and horizon-matched fog (`95m–740m`) keeping distant landmarks visible.
  - **Natural Horizon Sightline Pulls & Retro Sky/Cave Polish** *(see [[World Design Principles]])*: **3 Ancient Giant Hero Trees** and **2 Standing Rock Crowns** capping prominent overlooks; **angular *Deku Tree*-style star-shaped foliage canopies** on Oak, Birch, Bush, and Giant Hero Trees; **squashed rotating storm skybox** paired with horizon-jumping camera-facing PSX **`StormLightningBolt`** planes; and **baked vertex-paint shadow darkening** inside the recessed Sea Cave cliff cove & deep fjord walls.
  - **Locked Wakeshore Structural Rules**: Static sea level (`y = 0`, no dynamic tide), **Hybrid Transitions** (100% seamless enterable village houses/church; fade-to-black / non-Euclidean interior transition for deep Catacombs), and **100% manual Souls-like camera**.
- **Reusable Modular Bridge & Nature Kit (`scripts/modular/`, `scenes/modular/`)**:
  - **`ModularRopeBridge`** (`modular_rope_bridge.tscn`): Weathered irregular wooden planks lashed to dual lower catenary cables, heavy timber anchor posts with double coiled rope wraps + diagonal guy-ropes & shore stakes, knotted vertical hanger ropes with dangling frayed tails, and smooth snag-free segmented catenary collision. Connects ALL three offshore islets to the main island:
    1. **`Bridge_NW_LookoutA`** (~80m): NW Offshore Islet (`▲ A`) ↔ NW Main Headland.
    2. **`Bridge_NE_LookoutB`** (~52m): Northern Peninsula ↔ NE Offshore Islet (`▲ B`).
    3. **`Bridge_South_LookoutD`** (~117m): South Main Cliff ↔ South Offshore Islet (`▲ D`).
  - **`ModularStoneBridge`** (`modular_stone_bridge.tscn`): Monumental British-style multi-arch stone bridge (`MainlandGreatBridge_B`) launching North from **`B`** into the [[Wither Storm]] toward [[Hearthshore]].
  - **`ModularNatureKit`** + `psx_pine_tree.tscn` / `psx_coastal_boulder.tscn`: Reusable PSX multi-species trees, LOD billboards, bushes, ferns, boulders, rock crowns, giant hero trees, sea spires, and shallow sloped rivers.
- **Map Landmarks & Wired Scalable RPG Systems (`scripts/world/wakeshore.gd`, ready on `landscape_only = false`)**:
  - **Villages (`● A`–`● E`)**, **Lookout Towers (`▲ A`–`▲ D`)**, **Mines (`⚒ A`–`⚒ D`)**, **NE Coastal `Fort`**, **Southern `Ruined Temple ★`**, and **Northern `Sea Cave` Cliff Cove** mapped directly to `Wakeshore.LANDMARKS`.
  - **[[The Island Keeper]] Physical Dialogue Choreography**: Wired with `voice_pitch_hz = 114.0`, `enable_voice_grunts = true`, inline `npc_anim` (`greet` / `offer` / `hand_off`), physical 3D `hold_item` & `hand_item` for `spellbook_conjure_light`, and persistent `WorldStateBank` events (`wakeshore_keeper_met`, `wakeshore_conjure_book_given`, `wakeshore_conjure_practiced`).
  - **Enemy Territory, Dormant Head-Snap Stalker & Fodder Quirk**: `StormwakeHound_1` & village hounds enable `can_stumble_fodder` (`0.22`); village, fort, and north-peninsula mobs enforce `use_territory_aggro`; `DormantChurchWraith` at the Southern Ruined Temple tracks [[Eterna]] in `dormant_statue_mode` and wakes via `wake_from_dormant(true)` alongside an ambush when `WakeshoreAncientSteelSword` is lifted.
  - **Unified Pickups & Persistent World Shortcuts**: Grounded `UniversalItemPickup` (`grounded_rest = true`) for all Wakeshore weapons (`starter_stick`, `rusted_broadsword`, `ancient_steel_sword`), spellbooks (`spellbook_wither_lantern`, `spellbook_fireball`), and `sanctum_key`; `WorldStateObject` for `MainlandBridgeSealObject` (requires `golem_heart`, shatters `MainlandEmeraldChains`) and `PlateauOneWayShortcutGate`; and a 7-segment kick-down `ShortcutDropLadder` (`PlateauCliffShortcutLadder`, `state_key = "wakeshore_plateau_cliff_ladder"`) mounted on the vertical cliff rim at `(160, 23.1, -40)`.

## Locked Chapter 1 Flow & Zone Blueprint (Ends at Great Bridge Storm Handover)

### Zone A — Outer Islet: Indoor Awakening & Controls Onboarding (`1` → `2`)
1. **Indoor Cold Open & Dramatic Reveal**: Screen **fades in from full black** with **`WAKESHORE`** centered on screen (*Elden Ring* / *Dark Souls* style). [[Eterna]] awakens **indoors** inside a small ancient stone altar chamber (clutching a glowing green [[Withershards|Withershard]], `0` spells). **Unattributed Narrator text** (zero speaker label; appears ONLY on initial awakening and death/respawn) speaks briefly. Stepping **outside the doorway** hits the player with a dramatic wide vista of dark mountains, untamed forest, green PSX lightning, and the raging [[Wither Storm]].
2. **Intuitive Starter Stick**: Immediately outside the awakening building lies **`Weathered Driftwood Stick`** (`starter_stick`) naturally and obviously on the ground (NEVER stuck vertically in stone).
3. **Input-Aware Controls Onboarding**: Subtle device-aware UI prompts (auto-switching between Controller icons vs. KB/M `WASD`) teach **ONLY** baseline movement & basic attack (`WASD`, `Shift`/Sprint, `Roll`, `Crouch`, `Attack`) through natural ruined obstacles & initial fodder mobs. **Do NOT tutorialize Lock-on, Guard, Parry, or Heal** — players discover those organically.
4. **Bridge 1 — Rickety Rope & Timber Suspension Bridge**: Connects Outer Islet to Main Wakeshore Island via a **weathered wooden plank & rope suspension bridge** (with iron nails, sagging and half-rotted from years of abandonment — **NOT** stone).

### Zone B — Main Wakeshore Island: Untamed Forest, Pastoral Ruins & Old Shepherd (`3` → `4`)
5. **Untamed Forest & Stone Gateway (`3`)**: Past the suspension bridge, [[Eterna]] enters an overgrown, neglected wild forest framed by a weathered **stone gateway**.
6. **Obvious Winding Sandy Footpath & Natural Containment**: One unmistakable **sandy/packed-dirt footpath** winds naturally inward, contained organically on both sides by dense woods, rocky ridges, boulders, or thick tall grass — guiding the player intuitively without a world map or invisible walls.
7. **Abandoned Pastoral Village & Off-Path Church**:
   - **Village**: 3–4 mostly collapsed enterable thatched-roof houses (open non-interactable doors, leaky roofs, overturned benches/tables/beds — zero bookshelves), 1 enterable barn, 1 stone well, broken carts, 2–3 fenced garden/livestock plots, barrels, dead lanterns, sacks, **2–4 placeholder lore notes**, and scattered RPG clutter/junk loot (coins, bones, skulls, leather). Baseline **`Rusted Broadsword`** sits along the main route.
   - **Hidden Abandoned Church/Chapel (Off Main Road)**: Tucked away off the main path to reward exploration; holds the optional **`Ancient Steel Sword`**, whose pickup triggers a **Wraith ambush**.
8. **The Old Shepherd's House & `Conjure Light` Practice Quest (`4`)**:
   - The lone intact house surrounded by a natural, generously sized garden/farming plot.
   - **Spell Book Acquisition & Cast Practice**: After explaining the dungeon and sealed bridge, the Old Shepherd warns Eterna cannot survive the darkness alone and **hands over a Spell Book**. The mission instructs Eterna to **open/read the book** to learn **`Conjure Light`**, then **cast/demonstrate it in front of him** before heading up to the dungeon.
   - **Secret Easter Egg — Underground Basement (`Wither Lantern`)**: Exploring inside the Old Shepherd's house uncovers a hidden **underground basement** containing a secret build-defining arcane spell: **`Wither Lantern`** (summons/activates a lantern aura inflicting continuous area **decay DPS** on nearby enemies).
   - **Organic Sequence-Break Penalty**: Players who deliberately skip the Old Shepherd's house **CAN** enter the hilltop dungeon early — but it is **pitch-dark / nearly unnavigable** without **`Conjure Light`**.

### Zone C — Hilltop Abbey → Subterranean Catacombs, Puzzles & [[Shard Golem]] (`5` → `6`)
9. **Top-to-Bottom Entry & Architecture**: Enter through the **hilltop Abbey stone gatehouse**, descend underground through **human-built stone catacombs** (mostly stone masonry weathered/messy over time, interspersed with rough mining timber & scaffolding), and exit at the mountain's lower flank back toward the Old Shepherd & Great Bridge.
   - **Abandoned Excavation Props & Loot**: Boring drills/tools, cargo lifts/pulleys, wooden walkways/bridges, worktables with left-behind tools/packs/bags, scattered RPG junk loot (coins, skulls, bones, leather), mobs, and a hidden **`Fireball`** spell tucked inside one dungeon room.
   - **Sparse Grounded Traps**: Minimal **wall-mounted shooting dart traps** only (no unrealistic giant swinging sky-axes).
10. **Locked Dungeon Puzzles**:
    - **Boss Sanctum Key (Zero Debuff)**: Explore interconnected rooms to unlock doors and recover the **Sanctum Key** (clean inventory key item — zero movement/combat penalty).
    - **4-God Pantheon Symbol Lock**: Carved wall clues across preceding rooms match a 4-symbol lock depicting [[Witherfeld]]'s four dominant gods:
      1. **[[Lucian]]** — **Crossed-Out Eye** *(False Hope / Illusion)*
      2. **[[Drael]]** — **Lightning / Dragon** *(Arcane & Dragon Blood)*
      3. **[[Orion]]** — **Flame / Iron Fist** *(Destruction & Brute Force)*
      4. **[[Eterna]]** — **Hourglass** *(Linear Time)*
11. **Pre-Boss [[Soul Shrine]] & Emerald Boss Fog Gate**:
    - Unlocking the boss sanctum door reveals/lights **Shrine #3** right outside the threshold for a clean pre-boss checkpoint.
    - Stepping through the open doorway into the boss chamber triggers the **Emerald-Green Boss Fog Wall** directly across that doorway — locking [[Eterna]] inside until [[Shard Golem]] falls or [[Eterna]] dies.
12. **[[Shard Golem]] Arena (`6`)**: Cracked subterranean dome with overhead skylight, scattered collapsed excavation rubble along the margins, and **2–3 stone pillars** for tactical cover. Defeating [[Shard Golem]] drops the **Shard Golem Heart** (`golem_heart`) and unlocks a **Souls-style one-way shortcut door** out the rear onto the cliff trail returning to the Old Shepherd & Great Bridge.

### Zone D — Sealed Great Bridge, Old Man Vanish & Storm Handover (`7` — Chapter 1 End)
13. **Return & Bridge Seal (Doctor Doom Ghostly Chains)**: Returning with `golem_heart` (`"I got it"` → `"Then break the seal"`), [[Eterna]] approaches the **Great Bridge** — a **sturdy, monumental British-style stone bridge** sealed by **ghostly translucent emerald-green energy chains** that materialize across the gate as the player draws near.
14. **Sudden Vanish & Lootable Gear**: Upon breaking the seal and turning back to thank [[The Island Keeper]], **he has already vanished without a trace**, leaving behind **his full lootable Armor Set & Weapon** where he stood (after delivering his testament pointing to `Person X` in [[Hearthshore]]).
15. **Fighting Through the Storm (Chapter 1 Complete Handover)**: The moment the seal breaks, roaring **[[Wither Storm]] winds and blinding fog** engulf the Great Bridge. [[Eterna]] pushes forward through the storm across the bridge until overwhelmed by the gale → fade-out to **`CHAPTER I COMPLETE`** (setting up Chapter 2 where [[Eterna]] wakes up washed ashore on [[Hearthshore]]). **No mainland landmass is built inside `wakeshore.tscn`.**

## Intentional [[Soul Shrine]] Placement (Zero Awkward Spots)
Strictly **3 purposeful POI checkpoints**:
1. **Shrine 1 — Awakening / Outer Islet Threshold** *(Zone A anchor)*.
2. **Shrine 2 — Village / Old Shepherd's Crossroads** *(Zone B central hub)*.
3. **Shrine 3 — Dungeon Boss Sanctum Doorway** *(directly outside the Emerald Boss Fog Gate)*.

## Chapter 1 Rewards & Spells Summary
- **Weapons**: `starter_stick` (outside Awakening Shrine) → `rusted_broadsword` (main village route) → `ancient_steel_sword` (hidden church + Wraith ambush) + **Old Shepherd's Weapon & Full Armor Set** (left on vanish at Great Bridge).
- **Spells (3)**: **`Conjure Light`** (Old Shepherd spell book → read → cast practice), **`Wither Lantern`** (Easter Egg in Old Shepherd's hidden basement — AoE decay DPS aura), **`Fireball`** (hidden dungeon room).
- **Leveling Target**: Reach up to **Level 4** (~1 level per 10 min across the ~30-minute Chapter 1 runtime).

## Connections
- Crosses from node `7` into the [[Wither Storm]] across the Great Bridge toward [[Hearthshore]] (`8` — deferred until Wakeshore is finalized; see [[World Progression]]).
