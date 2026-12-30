---
tags: [moc, catalog, index]
---
# ETERNAFALL — Knowledge Catalog (On-Demand Context Router)

> **Context Discipline**: Read **this file first** instead of opening multiple vault docs. The vault holds **46 notes (337.0 KB)**, of which **8 `HEAVY` notes make up 222.5 KB (66%)**. Target **< 12–15 KB** of vault context per prompt: pull only the `TINY`/`MED` notes or exact `L<start>-L<end>` sections needed.
> Regenerate after editing vault docs: `python3 tools/generate_knowledge_catalog.py` (verify with `--check`).

## 1. Task → Context Routing (Pull Only What You Need)

| Task / Domain | Minimal Knowledge to Read First | Skip Unless Explicitly Needed |
|---|---|---|
| Wakeshore world / geography / POIs / Zone A–D | [[Wakeshore]] **specific section only** (see §3) | Other regions, Lore, full `Asset Catalog` |
| Placing or authoring 3D modular assets | [[Asset Catalog]] `§0–§1` (rules & recipes) + **only the 1 pack section needed** | Other asset packs, full `VISUAL_STYLE` |
| PSX shaders / textures / grass / particles / UI look | [[VISUAL_STYLE]] **specific section only** (see §3) | Lore, Regions, Combat |
| World-building rules / terrain / villages / fog | [[World Design Principles]] **specific section only** (see §3) | Non-Wakeshore regions, Combat |
| Dungeons / catacombs / traps / puzzles | [[Dungeon Design]] **specific section only** + [[Wakeshore]] `Zone C` | Overworld villages, Lore |
| Combat / Stamina / Acuity / Parry / Riposte / Weapons / Spells | [[Combat System]] **specific `###` subsection only** (see §3) | Full `Combat System`, Lore, Regions |
| Enemy AI / Damage Types / Boss moveset | [[Combat System]] `Enemy Roster` / `World-Space AI` + [[Shard Golem]] (if boss) | Weapon combos, Visual style |
| Character / combat animations & Mixamo timing | [[Animation Principles]] (9.0 KB) + `AGENTS.md` animation rule | Full `Combat System`, `ARCHITECTURE` |
| Movement / camera / 30 TPS physics / bindings | [[Controls & Movement]] (9.4 KB) | `ARCHITECTURE`, `Combat System` |
| Gear slots / inventory / loot / blacksmith / shops / HUD | [[Equipment & Inventory]] (9.2 KB) | Full `ARCHITECTURE`, `VISUAL_STYLE` |
| Stats / skill trees / Paths / Factions / Soul Shrines | Only the 1 target note: [[Core Stats]] · [[Path System]] · [[Faction System]] · [[Soul Shrine]] | Other system notes |
| Quests / NPC dialogue / world state | [[Quest Journal]] (6.6 KB) and/or [[Dialogue System]] (3.0 KB) | Combat, Visual style |
| Lore / story / characters / future regions | Only the 1–2 exact atomic notes from §2 (most are `0.6–4.3 KB`) | All `HEAVY` technical/system notes |
| Finding scripts, scenes, tests, or generator tools | Use §4 Codebase Quick Map below; read [[ARCHITECTURE]] **only target `###` block** | Full `ARCHITECTURE.md` (34 KB) |

## 2. Complete Vault Inventory (All Knowledge Nodes)

Tiers: `TINY` (<3.5 KB, read whole freely) · `MED` (3.5–10 KB, read when directly on-topic) · `HEAVY` (>=10 KB, **read by §3 line range only**).

### Core MOCs (6 notes · 80.8 KB)
| Note | Path | Size | Tier | Knowledge Summary |
|---|---|---:|---|---|
| [[ARCHITECTURE]] | `docs/ARCHITECTURE.md` | 35.4 KB (122L) | `HEAVY` | Godot 4.8 GL Compat + 30 TPS engine settings, full asset/scene/script/test/tool layout & pipeline. |
| [[GAME_DESIGN]] | `docs/GAME_DESIGN.md` | 4.4 KB (37L) | `MED` | Core genre identity, middle-ground Soulslike-RPG pillars, reference games, playspace clarity rule. |
| [[INDEX]] | `docs/INDEX.md` | 4.1 KB (45L) | `MED` | Master Obsidian Graph MOC, active 1-month Chapter 1 scope lock, naming queue & deferred list. |
| [[SYSTEMS]] | `docs/SYSTEMS.md` | 2.6 KB (20L) | `TINY` | Top-level index of all 14 gameplay system notes. |
| [[VISUAL_STYLE]] | `docs/VISUAL_STYLE.md` | 31.7 KB (141L) | `HEAVY` | Locked PSX keywords, Gouraud/no-shadow pipeline, texture resolutions, grass, particles, region palettes, HD UI art. |
| [[WORLD_LORE]] | `docs/WORLD_LORE.md` | 2.6 KB (21L) | `TINY` | Narrative spine, writing principle (Deliberate Meaning), and top-level lore/character links. |

### Systems (15 notes · 167.3 KB)
| Note | Path | Size | Tier | Knowledge Summary |
|---|---|---:|---|---|
| [[Animation Principles]] | `docs/Systems/Animation Principles.md` | 8.8 KB (64L) | `MED` | Mandatory Mixamo-first sourcing, Sakurai 4-phase attack breakdown, ComboLib & 27 calibrated profiles. |
| [[Asset Catalog]] | `docs/Systems/Asset Catalog.md` | 52.4 KB (456L) | `HEAVY` | All reusable modular .tscn prefabs, copy-paste GDScript recipes, 162 nature / 33 camp / 8 house / 12 ruin / 19 graveyard IDs & texture keys. |
| [[Combat System]] | `docs/Systems/Combat System.md` | 24.1 KB (101L) | `HEAVY` | In-combat cones, Stamina, Acuity, 6 spell types, 12 weapon classes/combos, hit-stop/blood, Parry-Only Riposte, enemies & AI. |
| [[Controls & Movement]] | `docs/Systems/Controls & Movement.md` | 9.8 KB (48L) | `MED` | 30 TPS movement physics, analog curves, Elden Ring camera framing & controller/KB+M bindings. |
| [[Core Gameplay Loop]] | `docs/Systems/Core Gameplay Loop.md` | 2.0 KB (23L) | `TINY` | Unbound player-driven exploration/combat/upgrade loop & macro progression spine. |
| [[Core Stats]] | `docs/Systems/Core Stats.md` | 2.9 KB (35L) | `TINY` | 3-stat system + intersecting skill trees, learnable magic & Beating Heart upgrade economy. |
| [[Dialogue System]] | `docs/Systems/Dialogue System.md` | 3.0 KB (27L) | `TINY` | Two-tier NPC structure: Dedicated Story NPCs vs. Ambient/Minor NPCs. |
| [[Dungeon Design]] | `docs/Systems/Dungeon Design.md` | 13.6 KB (82L) | `HEAVY` | Global dungeon vibe, Bleak Falls Barrow pacing, Jaquaysed multi-loop topology & Skyrim/Hammet benchmarks. |
| [[Equipment & Inventory]] | `docs/Systems/Equipment & Inventory.md` | 10.8 KB (60L) | `HEAVY` | 6 gear slots, blacksmith/merchant economy, dedicated mob/boss/NPC loot pools & 4-corner HUD. |
| [[Faction System]] | `docs/Systems/Faction System.md` | 2.5 KB (23L) | `TINY` | 4 additive faction favor profiles (Hearthshore, Wyrmreach, Greymore, Solvar) without plot lockouts. |
| [[Path System]] | `docs/Systems/Path System.md` | 2.1 KB (24L) | `TINY` | 3 combat-altering build Paths (Shattered Edge, Iron Sentinel, Crater Conduit) swappable at Soul Shrines. |
| [[Quest Journal]] | `docs/Systems/Quest Journal.md` | 6.6 KB (45L) | `MED` | 3-layer QuestStateBank + Controller + Stage architecture, world-first principles & prototype notes. |
| [[Soul Shrine]] | `docs/Systems/Soul Shrine.md` | 6.5 KB (39L) | `MED` | Hokora checkpoint lore, placement discipline & unlit-by-default kindle/rest ritual (30 TPS). |
| [[World Design Principles]] | `docs/Systems/World Design Principles.md` | 15.5 KB (72L) | `HEAVY` | Small open-world pillars, terrain/water, zero-shadow PSX tricks, organic villages, 30-second density. |
| [[World Progression]] | `docs/Systems/World Progression.md` | 6.7 KB (55L) | `MED` | Master 34-node geographic progression route across all 6 macro acts (Chapter 1 = nodes 1-7). |

### Regions (9 notes · 51.0 KB)
| Note | Path | Size | Tier | Knowledge Summary |
|---|---|---:|---|---|
| [[Citadel of Solvar]] | `docs/Regions/Citadel of Solvar.md` | 1.0 KB (16L) | `TINY` | Center-east pure-white royal kingdom & Lucian's throne room. |
| [[Greyhold]] | `docs/Regions/Greyhold.md` | 1.6 KB (16L) | `TINY` | Eastern prison island stronghold & notable prisoners (Viscount Mordaunt). |
| [[Greymark]] | `docs/Regions/Greymark.md` | 0.7 KB (11L) | `TINY` | Southeast fractured rust-red warzone island split from Greymore/Greyhold. |
| [[Greymore]] | `docs/Regions/Greymore.md` | 2.0 KB (20L) | `TINY` | Central rust-red government/military mainland split by Citadel of Solvar. |
| [[Hearthshore]] | `docs/Regions/Hearthshore.md` | 2.8 KB (31L) | `TINY` | Mainland fertile heartland, Arc 2 entry beats, optional encounters & borders. |
| [[Oathspire]] | `docs/Regions/Oathspire.md` | 0.8 KB (14L) | `TINY` | Isolated northeast golden-ochre land of the gods behind Citadel of Solvar. |
| [[The Crater]] | `docs/Regions/The Crater.md` | 1.3 KB (20L) | `TINY` | Meteor impact site where power/Withershards originated; central-west exploration landmark. |
| [[Wakeshore]] | `docs/Regions/Wakeshore.md` | 39.1 KB (136L) | `HEAVY` | Active Chapter 1 vertical slice (1440x928m v3 geography, Zones A-D, 16 POIs, 4 shrines, rewards & storm handover). |
| [[Wyrmreach]] | `docs/Regions/Wyrmreach.md` | 1.6 KB (19L) | `TINY` | Northwest magic-steeped mountain region led by Drael. |

### Characters (11 notes · 27.3 KB)
| Note | Path | Size | Tier | Knowledge Summary |
|---|---|---:|---|---|
| [[Claude]] | `docs/Characters/Claude.md` | 0.6 KB (11L) | `TINY` | Grounded human curator/lorekeeper NPC exemplifying lived-in conversational tone. |
| [[Drael]] | `docs/Characters/Drael.md` | 1.5 KB (17L) | `TINY` | Wyrmreach sorcerer leader, preserved dragon-blooded wife's heart, vengeance ideology. |
| [[Eterna]] | `docs/Characters/Eterna.md` | 3.9 KB (28L) | `MED` | Playable amnesiac protagonist vs. Older Eterna (Narrator & true final boss) + writing rules. |
| [[Grim]] | `docs/Characters/Grim.md` | 2.6 KB (16L) | `TINY` | [[The Island Keeper|Old Man Halvard]]'s loyal **Anatolian Kangal Shepherd Dog** (*Karabaş*) on [[Wakeshore]] — actually a permanent **C... |
| [[Lucian]] | `docs/Characters/Lucian.md` | 2.3 KB (22L) | `TINY` | King of Citadel of Solvar (False Hope / False Shepherd), Morgott-inspired boss identity. |
| [[Orion]] | `docs/Characters/Orion.md` | 2.5 KB (26L) | `TINY` | Unseen rival until boss battle, corrupted red time / destruction ideology, writing rule. |
| [[Shard Golem]] | `docs/Characters/Shard Golem.md` | 4.1 KB (29L) | `MED` | Chapter 1 boss — basalt & Withershard heart colossus, scale, Boss Mode & 4-attack 30 TPS moveset. |
| [[The Island Keeper]] | `docs/Characters/The Island Keeper.md` | 4.7 KB (26L) | `MED` | Sole NPC on Wakeshore (old shepherd / Theron's Withershard projection), Chapter 1 role & cellar secret. |
| [[Theron]] | `docs/Characters/Theron.md` | 2.3 KB (22L) | `TINY` | Theron the Forsworn Blade — first god, folk-leader myth vs. coward truth, 3-node seal. |
| [[Vermillion]] | `docs/Characters/Vermillion.md` | 1.5 KB (13L) | `TINY` | Orion's principled right-hand man, early ally trust & moral tragedy arc. |
| [[Viscount Mordaunt]] | `docs/Characters/Viscount Mordaunt.md` | 1.5 KB (20L) | `TINY` | Optional vampire boss, Greyhold prisoner reveal & northern Hearthshore questline. |

### Lore (5 notes · 10.6 KB)
| Note | Path | Size | Tier | Knowledge Summary |
|---|---|---:|---|---|
| [[Dragons]] | `docs/Lore/Dragons.md` | 1.0 KB (12L) | `TINY` | Pre-Crater ancient origin of magic and dragon-blood timeline. |
| [[The Time Loop]] | `docs/Lore/The Time Loop.md` | 1.8 KB (22L) | `TINY` | How the loop formed, infinite attempts twist, and open narrative questions. |
| [[Wither Storm]] | `docs/Lore/Wither Storm.md` | 1.4 KB (15L) | `TINY` | Perpetual boundary storm surrounding Witherfeld & Legend of the Storm-Born. |
| [[Witherfeld]] | `docs/Lore/Witherfeld.md` | 2.7 KB (38L) | `TINY` | World overview, atmosphere, pantheon power structure, region summary & theme anchor. |
| [[Withershards]] | `docs/Lore/Withershards.md` | 3.7 KB (21L) | `MED` | Reality-enchanting green stones lore, leveling currency role & Beating Heart sub-currency. |

## 3. Heavy Notes — Exact Section Line-Range Index (`StartLine`–`EndLine`)

Use `read_file(Path, StartLine, EndLine)` with the ranges below instead of reading any `HEAVY` file in full.

### [[Asset Catalog]] — `docs/Systems/Asset Catalog.md` (52.4 KB, 456 lines)
| Lines | Size | Section |
|---|---:|---|
| `L12–L25` | 2.1 KB | 0. Mandatory Placement & PSX Rules (Read Before Placing Anything) |
| `L26–L94` | 2.7 KB | 1. Copy-Paste GDScript Recipes for AI World Assembly |
| `L95–L110` | 2.5 KB | 2. Architecture & Traversal Prefabs (`scenes/modular/architecture/`) |
| `L111–L120` | 0.7 KB | 3. Doors, Gates & Switches (`scenes/modular/doors/`) |
| `L121–L131` | 1.0 KB | 4. World Props & Landmarks (`scenes/props/`) |
| `L132–L157` | 3.9 KB | 5. Interactables, Pickups & Dungeon Mechanics |
| `L158–L170` | 1.7 KB | 6. Atmosphere, Grass & Open-World Systems |
| `L171–L178` | 0.9 KB | **7. Complete 162-Asset Solid PSX Low-Poly Nature Pack (`PsxNatureLibrary`)** *(intro)* |
| `L179–L185` | 1.1 KB | ↳ 7.1 Trees (`trees/` — 34 assets) |
| `L186–L191` | 0.9 KB | ↳ 7.2 Bushes, Ferns & Brambles (`bushes/` — 28 assets) |
| `L192–L196` | 0.6 KB | ↳ 7.3 Woodland Decay: Stumps, Logs & Branches (`wood/` — 19 solid assets) |
| `L197–L202` | 1.0 KB | ↳ 7.4 Rocks, Boulders & Clusters (`rocks/` — 24 assets) |
| `L203–L207` | 0.8 KB | ↳ 7.5 Ground Flora: Grass, Wildflowers & Mushrooms (`grass/` 8 · `flowers/` 15 · `mushrooms/` 34 — all `solid: false`, `<= 120` tris) |
| `L208–L215` | 0.6 KB | ↳ 7.6 Macro Geological & Sightline Landmarks (`ModularNatureKit` static factories) |
| `L216–L233` | 1.5 KB | 8. Entities: Enemies, Bosses & NPCs (`scenes/entities/`) |
| `L234–L246` | 2.0 KB | 9. Existing PSX Texture Keys (`PsxTexturePalette.get_texture(key)`) |
| `L247–L255` | 1.2 KB | 10. Contract for Adding New Atomic Asset Packs (For All Agents) |
| `L256–L263` | 0.8 KB | **11. Complete 33-Asset PSX Medieval Wooden Camp & Palisade Pack (`PsxCampLibrary`)** *(intro)* |
| `L264–L279` | 0.5 KB | ↳ Plug-and-Play Usage Snippet |
| `L280–L294` | 2.1 KB | ↳ 11.1 Palisades, Fences & Barricade Wall (`palisades/` — 9 assets) |
| `L295–L302` | 1.0 KB | ↳ 11.2 Tents & Gates (`structures/` — 4 assets) |
| `L303–L317` | 2.1 KB | ↳ 11.3 Camp Props & Furniture (`props/` — 11 assets, all `<= 120` tris) |
| `L318–L325` | 0.9 KB | ↳ 11.4 Defensive Spikes (`defenses/` — 4 assets, all `<= 120` tris) |
| `L326–L336` | 1.6 KB | ↳ 11.5 Watchtowers, Modular Platforms & Ladder (`towers/` — 5 assets) |
| `L337–L354` | 2.6 KB | **12. Complete 8-Asset PSX Low-Poly Medieval House Pack (`PsxHouseLibrary`)** *(intro)* |
| `L355–L367` | 0.5 KB | ↳ Plug-and-Play Usage Snippet |
| `L368–L382` | 5.1 KB | ↳ 12.1 All 8 Unique Houses — Architecture, Footprint & Resident Profiles (`scenes/modular/houses/`) |
| `L383–L406` | 3.6 KB | 13. Complete 12-Asset PSX Stone Ruin, Abbey, Quarry & Village Prop Kit (`PsxRuinLibrary`) |
| `L407–L418` | 1.8 KB | **14. Complete 19-Asset PSX Graveyard & Grand Ruined Gothic Chapel Pack (`PsxGraveyardLibrary`)** *(intro)* |
| `L419–L430` | 1.4 KB | ↳ 14.1 Headstones & Crosses (`headstones/` — 8 assets) |
| `L431–L438` | 0.7 KB | ↳ 14.2 Grave Mounds & Coffins (`graves/` — 4 assets) |
| `L439–L448` | 1.3 KB | ↳ 14.3 Fences, Pillars, Gates & Candelabra (`fences/` — 6 assets) |
| `L449–L456` | 0.9 KB | ↳ 14.4 Seamless Hero Landmark (`chapel/` — 1 asset) |

### [[Wakeshore]] — `docs/Regions/Wakeshore.md` (39.1 KB, 136 lines)
| Lines | Size | Section |
|---|---:|---|
| `L9–L19` | 3.0 KB | World Building & Island Identity |
| `L20–L36` | 2.8 KB | Visual Direction & Atmosphere Locks (`docs/assets/wakeshore_refs/`) |
| `L37–L91` | 24.3 KB | **Locked Full-Scale Wakeshore v3 Geography (`1440m × 928m`, Audit Map: `docs/assets/wakeshore_top_view_audit.png`)** *(pick subsection below)* |
| `L39–L53` | 6.7 KB | ↳ Terrain, v3 Overhaul, Plateaus, Roads, Cliffs & Rivers |
| `L54–L62` | 3.1 KB | ↳ Forest Scattering, Grass Bubble, Sightlines & Performance |
| `L63–L71` | 2.7 KB | ↳ Modular Bridges & Nature Kit |
| `L72–L91` | 11.8 KB | ↳ 16 POIs, Villages, Catacombs, Island Keeper & Pickups |
| `L92–L96` | 0.9 KB | **Locked Chapter 1 Flow & Area Blueprint (Active Focus: Areas 1–3 First)** *(intro)* |
| `L97–L103` | 1.8 KB | ↳ Area 1 — Spawn Cave: Ritual Henge, Parkour & Core Mechanics Onboarding (`1`) |
| `L104–L108` | 1.1 KB | ↳ Area 2 — Lakeside: Grim, Forest, Stone Statue & Natural Encounters (`2` → `3`) |
| `L109–L119` | 2.2 KB | ↳ Area 3 — Central Wakeshore Village: First [[Soul Shrine]] & [[The Island Keeper\|Old Man Halvard]] (`4`) |
| `L120–L123` | 0.7 KB | ↳ Area 4+ (Deferred Detail — High-Level Chapter 1 Backbone Preserved) |
| `L124–L128` | 0.6 KB | Intentional [[Soul Shrine]] Placement (2 Purposeful Checkpoints on Wakeshore) |
| `L129–L134` | 0.8 KB | Chapter 1 Rewards & Spells Summary |
| `L135–L136` | 0.2 KB | Connections |

### [[ARCHITECTURE]] — `docs/ARCHITECTURE.md` (35.4 KB, 122 lines)
| Lines | Size | Section |
|---|---:|---|
| `L8–L16` | 1.0 KB | Engine & Settings |
| `L17–L116` | 33.3 KB | **Directory Layout** *(pick subsection below)* |
| `L19–L39` | 5.7 KB | ↳ Vault, Textures, Models, Animations & Tools |
| `L40–L63` | 7.8 KB | ↳ Levels, Player, Entities, Modular Prefabs & Props |
| `L64–L78` | 5.3 KB | ↳ UI, Fonts, Theme & Debug Console |
| `L79–L81` | 1.3 KB | ↳ Automated Tests |
| `L82–L101` | 7.8 KB | ↳ Core Entities, Systems, VFX & Shaders |
| `L102–L116` | 5.5 KB | ↳ Player, Weapons & World Builders |
| `L117–L120` | 0.7 KB | Asset Pipeline (No Blender MCP) |
| `L121–L122` | 0.1 KB | Input Actions (`project.godot` — Controller + KB/M) |

### [[VISUAL_STYLE]] — `docs/VISUAL_STYLE.md` (31.7 KB, 141 lines)
| Lines | Size | Section |
|---|---:|---|
| `L6–L15` | 1.9 KB | Locked-In Keywords |
| `L16–L31` | 5.1 KB | Visual Identity Pillars (6 Rules) |
| `L32–L43` | 2.8 KB | PSX Style Pipeline Implementation (Godot 4.8 GL Compatibility) |
| `L44–L57` | 1.9 KB | Sampled PSX World & Nature Texture Library (`assets/textures/nature/`) |
| `L58–L62` | 1.1 KB | 3D Swaying 1-Triangle Grass Spec (`psx_grass_flake.gdshader`, `PsxGrassPatch`, Ref: `ozHPii3C9AU`) |
| `L63–L71` | 1.6 KB | Geometry & Poly Budget |
| `L72–L80` | 1.4 KB | Authentic PS1 Texture & Render Spec |
| `L81–L101` | 5.9 KB | Context-Driven PSX Texture Resolution Rule ("Readability Test") |
| `L102–L110` | 1.0 KB | Particle Rendering Spec (Minecraft / PSX Billboard Style) |
| `L111–L121` | 3.2 KB | Readability & Region Palettes (*Elden Ring* × Ghibli World Mood Anchors) |
| `L122–L125` | 0.4 KB | Camera & Scale |
| `L126–L141` | 5.4 KB | HD Battle-Worn Dark-Fantasy UI Art Direction (*Elden Ring* × *Dark Souls 1–3* Palette & Polish) |

### [[Combat System]] — `docs/Systems/Combat System.md` (24.1 KB, 101 lines)
| Lines | Size | Section |
|---|---:|---|
| `L8–L101` | 23.9 KB | **Core Pillars** *(pick subsection below)* |
| `L10–L24` | 3.4 KB | ↳ In-Combat Detection, Stamina & Acuity |
| `L25–L32` | 1.6 KB | ↳ Arcane Pool & Spell Archetypes |
| `L33–L64` | 7.9 KB | ↳ Weapon Arsenal, Grips, Combos & Animation |
| `L65–L70` | 2.3 KB | ↳ Impact Hit-Stop, Weight Pushback, Hitstun & Blood VFX |
| `L71–L79` | 2.6 KB | ↳ Neutral Parry & Parry-Only 2-Stage Critical Riposte |
| `L80–L89` | 2.2 KB | ↳ Enemy Roster Archetypes |
| `L90–L98` | 3.1 KB | ↳ World-Space AI, Damage Types, Territory & Quirks |
| `L99–L101` | 0.8 KB | ↳ Visual Readability, Debug Hit Areas & Build Interplay |

### [[World Design Principles]] — `docs/Systems/World Design Principles.md` (15.5 KB, 72 lines)
| Lines | Size | Section |
|---|---:|---|
| `L8–L14` | 2.0 KB | Small Open World Pillars (*Game Design with Gara*) |
| `L15–L22` | 1.9 KB | Open-World Systems Engineering (*Coding Quests*) |
| `L23–L29` | 1.1 KB | Locked Structural Decisions |
| `L30–L36` | 1.7 KB | Terrain, Water & Natural Landscape Rules |
| `L37–L43` | 1.5 KB | Retro PSX/N64 Atmosphere & Zero-Dynamic-Shadow Tricks |
| `L44–L56` | 3.0 KB | Organic Fantasy Village & Settlement Layout Principles *(Niklas Wistedt & Classic Tabletop Cartography)* |
| `L57–L70` | 3.8 KB | Spatial Composition, Dungeons & Quest Integration |
| `L71–L72` | 0.1 KB | Related Notes |

### [[Dungeon Design]] — `docs/Systems/Dungeon Design.md` (13.6 KB, 82 lines)
| Lines | Size | Section |
|---|---:|---|
| `L8–L16` | 1.7 KB | Global Dungeon Vibe (Mandatory Across All Dungeons) |
| `L17–L29` | 2.0 KB | Macro Pacing Archetype (*Bleak Falls Barrow*) |
| `L30–L53` | 2.4 KB | Spatial Topology & Layout Pillars (4 Reference Blueprints) |
| `L54–L59` | 1.7 KB | Application Across [[Witherfeld]] Dungeons |
| `L60–L69` | 3.0 KB | Reverse-Engineered Engineering Benchmarks (*Skyrim: Dungeons — Revisited*, `DungeonsRevisited.esp`) |
| `L70–L82` | 2.5 KB | Reverse-Engineered Benchmarks (*Hammet's Dungeon Pack 3 SE*, `HammetDungeon03.esm`) |

### [[Equipment & Inventory]] — `docs/Systems/Equipment & Inventory.md` (10.8 KB, 60 lines)
| Lines | Size | Section |
|---|---:|---|
| `L8–L26` | 3.4 KB | Equipment Slots & Live 3D Armor Visuals (`InventorySystem`, `PlayerArmorVisuals`) |
| `L27–L40` | 2.7 KB | Inventory Layout, 7 Categories, Dual Shard/Coin Values, Blacksmith & Merchant Economy |
| `L41–L51` | 2.4 KB | Dedicated Mob, Boss & NPC Corpse Loot Pools (`scripts/systems/loot_table.gd`, `scripts/world/loot_drop.gd`, `scripts/ui/loot_popup_ui.gd`) |
| `L52–L58` | 1.9 KB | Four-Corner HD Battle-Worn HUD + Bottom-Center Boss Bar (`PlayerHUD`) |
| `L59–L60` | 0.2 KB | Narrative Constraint |

## 4. Codebase & Tooling Quick Map (Skip Full `ARCHITECTURE.md`)

| Directory | Contents |
|---|---|
| `scripts/player/` | `player.gd`, `player_anim_controller.gd`, `two_hand_grip_modifier.gd` |
| `scripts/entities/` | `enemy_base.gd`, `npc_base.gd`, `shard_golem_boss.gd`, `shard_golem_builder.gd`, conjured spells |
| `scripts/systems/` | `inventory_system.gd`, `combat_impact_calculator.gd`, `psx_render_pipeline.gd`, `quest_system.gd`, `faction_system.gd`, `path_system.gd`, `world_state_bank.gd`, `delta_save_manager.gd`, `loot_table.gd` |
| `scripts/weapons/` | `weapon_mesh_builder.gd`, `broadsword_builder.gd`, `dragonslayer_builder.gd`, `spell_system.gd`, `arcane_bolt.gd` |
| `scripts/world/` | `wakeshore.gd`, `wakeshore_poi_builder.gd`, `wakeshore_barrow_builder.gd`, `wakeshore_house_interiors.gd`, `world_stream_optimizer.gd`, `soul_shrine.gd`, dungeon modules & interactables |
| `scripts/modular/` | Libraries & `@tool` props for `nature_builders/`, `camp_builders/`, `house_builders/`, `ruin_builders/`, `graveyard_builders/`, `ModularStairs` |
| `scripts/vfx/` & `assets/shaders/` | `psx_texture_palette.gd`, `psx_grass_patch.gd`, `weapon_slash_trail.gd`, `psx_blood_*`, `psx_beacon_plume.gd`, `psx_blob_shadow.gd`, PSX `.gdshader`s |
| `scripts/ui/` & `scenes/ui/` | `player_hud.gd`, `inventory_ui.gd`, `dialogue_ui.gd`, `soul_shrine_ui.gd`, `pause_menu_ui.gd`, `area_title_overlay.gd`, `medieval_ui_style.gd` |
| `scripts/debug/` | `debug_console.gd` (`DebugConsole` autoload, backtick `` ` ``) & `hitbox_debug.gd` |
| `scenes/` | `levels/` (`wakeshore.tscn`, `sandbox_gym.tscn`, `*_asset_showcase.tscn`), `player/`, `entities/`, `modular/`, `props/`, `ui/` |
| `tests/` | Headless Godot verification suites (`test_wakeshore_world.gd`, `test_combat_mechanics.gd`, `test_ui_layout.gd`, `test_ai_and_loot.gd`, `test_*_pack.gd`, `test_gods_tears_systems.gd`, `test_debug_console.gd`) |
| `tools/` | Headless scene/texture/UI generators, GLB riggers, Wakeshore sculpt/capture scripts, and `generate_knowledge_catalog.py` |
