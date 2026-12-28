<div align="center">

# ETERNAFALL

**A Third-Person Low-Poly PSX Open-World Action RPG**

*A lived-in, otherworldly medieval RPG with Soulslike combat enhancement — built under strict PS1 visual constraints, where exploration is unbound and the world's lore earns its weight.*

[![Godot](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![GDScript](https://img.shields.io/badge/Language-GDScript-355570?logo=godotengine&logoColor=white)](https://docs.godotengine.org/)
[![Renderer](https://img.shields.io/badge/Renderer-GL%20Compatibility-2E7D32)]()
[![Physics](https://img.shields.io/badge/Physics-Jolt-D84315)]()
[![Tickrate](https://img.shields.io/badge/Simulation-30%20TPS-455A64)]()
[![Style](https://img.shields.io/badge/Visual-Low%20Poly%20%7C%20PSX-6A1B9A)]()
[![Status](https://img.shields.io/badge/Status-Active%20Development-yellow)]()

</div>

---

## 🌑 About

Games have been the constant. Long before the code, before the design theory, before knowing what a game loop was — the love was already there.

**ETERNAFALL** evolved across iterations. The earliest attempt tried to chase a heavy 3D pipeline too early and stalled on assets instead of gameplay. The next chapter (`old` branch) went back to pure Java with zero engine — building a custom loop, renderer, collision, inventory, and dialogue system from scratch to prove the craft and systems thinking.

Now on **`main`**, those foundations live in **Godot 4.8** as a **third-person 3D open-world Action RPG** built with deliberate restraint: **strict authentic PS1 low-poly visual constraints**, deterministic **30 TPS** Soulslike combat, vintage pixel-art dark-fantasy UI, and an Obsidian design vault driving the **Chapter 1: Wakeshore** vertical slice.

---

## 🌍 What Remains of Witherfeld

> Witherfeld is what remains after godhood stopped being rhetorical. The Crater didn't end anything — it redistributed. Power scattered into shards, and everything that breathes has been reaching for them ever since.
>
> Beyond the storm-lashed shores of **Wakeshore**, **Hearthshore** still smells like a beginning — populated, trading, trying to live. To the north, **Greymore**'s iron authority clashes endlessly against the ancient mountain sorcerers of **Wyrmreach**. At the center rises the spotless white silence of the **Citadel of Solvar**, hiding the lone passage to **Oathspire**. Everywhere in between, common folk kneel before **Soul Shrines** in quiet prayer, whispering of a figure bound to destiny.
>
> *As long as all things persist, humanity will remain.*

---

## 🎮 Design Pillars & Influences

| Reference | What It Contributes |
| :--- | :--- |
| **The Witcher 3 · Skyrim · Fallout: New Vegas** | A lived-in world with relatable NPCs, *Skyrim*-style hushed subterranean dungeons (*Bleak Falls Barrow* pacing & Jaquaysed loops), and a protagonist whose identity is forged through faction favors and builds. |
| **Elden Ring · Dark Souls 3** | Unbound open-world discovery, Limgrave-style multi-tier plateaus, build flexibility, and native spatial exploration (*Dark Souls 3*-style Soul Shrine waypoint travel & area title cards — no full GPS world map). |
| **Studio Ghibli (*Howl's Moving Castle*, *Spirited Away*, *Princess Mononoke*)** | Mythical dark-fantasy surrealism layered over dark medieval roots — distinctly *not-on-Earth* atmosphere and horizon landmarks. |
| **Soulslike Combat · Masahiro Sakurai Pacing** | Combat enhancement layered on fluid RPG movement: weapon weight, 4-phase attack pacing (`Kamae → Kougeki → Follow-Through / IASA`), comfortable Stamina + Guard, neutral real-time parry, and parry-only 2-stage critical ripostes. |
| **ULTRAKILL · Authentic PS1/N64 (*3xiled4ever*, *Legend 64*)** | Strict low-poly PS1 constraints, zero modern lighting, high-contrast unshaded combat cues & persistent battlefield blood paint, and *Castlevania: SotN* / *Vagrant Story*-inspired `2× Nearest` pixel UI. |

---

## 🏝️ Active Focus — Chapter 1: Wakeshore

Development is currently locked onto completing **Chapter 1: Wakeshore** (`scenes/levels/wakeshore.tscn`) end-to-end before expanding to mainland regions:

- **Full-Scale Storm-Lashed Island (`1440m × 928m`)** — 24 frustum-culled terrain chunks with multi-tier playable plateaus, winding asymmetric footpaths, concave U-shaped riverbeds & 7 shallow wadeable mountain streams, embedded cliff buttresses, coastal sea arches, rule-based 3-tier LOD forests (`ChunkedForestLOD` with angular star canopies), player-centered `DynamicGrassBubble`, and a squashed rotating storm skybox with emerald PSX lightning.
- **Grounded Pastoral Ruins & Vertical Slice Flow (`30%` Settled / `70%` Wild Nature)** — Indoor Awakening Shrine → weathered wooden-rope suspension bridges (`ModularRopeBridge`) → enterable collapsed thatched village & hidden church → **The Island Keeper** (`Conjure Light` practice quest & secret basement) → top-down **Hilltop Abbey & Subterranean Catacombs** (4-God Pantheon lock, wall dart traps, Emerald Boss Fog Gate) → **Shard Golem** boss → sealed British-style stone **Great Bridge** (`ModularStoneBridge`) & **Wither Storm** handover.
- **Scalable World Tooling** — Persistent `WorldStateBank`, item-reactive `WorldStateObject` gates/seals, `@tool` kick-down `ShortcutDropLadder`, grounded `UniversalItemPickup`, NPC physical dialogue choreography (inline animations & held/handed 3D props), and territory-bound / dormant head-snap stalker AI.

---

## ⚔️ Core Systems

- **Movement & Controls (30 TPS)** — Centered *Elden Ring*-style third-person camera with dynamic boss zoom-out; tap Roll / hold Sprint (`0` Stamina out of combat), instant Crouch, ground & mid-air Vault/Ledge Mantle, directional lock-on footwork, and full Controller + KB/M support.
- **Soulslike Combat & Animation** — **Mixamo-first + Sakurai 4-Phase Attack Pacing** (`AnimationTree` cubic ping-pong crossfades) across **16 weapons (12 classes) & 4 grip categories** (`1H` + **True 1H Dual Wield / Powerstance**, `2H` with analytic 2-Bone IK, `Magic 1H` Wand, `Magic 2H` Staff), unique 2–6 hit combo chains with tight post-loop recovery, blade-aligned pill hitboxes, faceted PSX slash trails, **Comfortable Stamina + Guard Blocking**, **Acuity (`Unbroken`)** mini-stagger + attack hyper-armor, **Neutral Real-Time Parry → Parry-Only 2-Stage Critical Riposte**, **1–5f Dual Hit-Stop**, mass-based pushback, and flat damage-type resistances (`Slash / Blunt / Pierce / Arcane / True`).
- **Enemy Roster & Bosses** — 5 world enemy archetypes (`PSX Skeleton`, `Arcane Acolyte`, `Iron Shield Knight`, `Wither Hound`, `Wraith`) plus the first boss **Shard Golem** (`5×` scale, 3-parry stance break, telegraphed 30 TPS moveset). Every mob and NPC is damageable and drops dedicated corpse loot pools via `LootPopupUI`.
- **3 Core Stats & Intersecting Skill Trees** — Locked **`Attack`**, **`Defense`** *(HP, resistance, guard stability, carry weight)*, and **`Arcane`** progression with cross-tree hybrid bridge skills, escalating **Withershards** & **Coin** costs, and **`Beating Heart`** milestone sub-currency for Core Skills. Parry stays neutral and skill-based; weapon speed lives on weapon classes.
- **3 Paths, 8 Arcane Spells & Faction Favor** — **3 build-altering Paths** (`Shattered Edge`, `Iron Sentinel`, `Crater Conduit`) swappable at any Soul Shrine; **8 diegetically learned spells** across 6 archetypes (`Conjure Light`, `Wither Lantern`, `Fireball`, `Wither Bolt`, `Crater Nova`, `Soul Lance`, `Wither Wisp`, `Aegis of Ash`); 6 equipment slots + diegetic hip belt relic socket; Blacksmith (`+0..+10`) & Merchant economy; and additive 4-faction Favor rewards without main-plot lockouts.
- **Soul Shrines & Native Exploration** — Lore-integrated checkpoints with *Dark Souls 3*-style Shrine-to-Shrine waypoint fast travel, fade-in area title cards, and two-tier RPG dialogue (face-to-face *Fallout: New Vegas* / *Skyrim* framing for story NPCs + ambient barks).

---

## 🎨 Visual Constraints & Pure-PSX Pipeline

**Locked Keywords:** `constraint · low poly · psx style · mythical dark-fantasy surrealism`

- **Engine & Simulation** — Godot 4.8 on **GL Compatibility** (`gl_compatibility`) + **Jolt Physics**, locked to deterministic **30 FPS / 30 TPS** across physics, animations, particles, and sky shaders.
- **Live Pure-PSX Pipeline (`PsxRenderPipeline`)** — Active by default at **PS1 CRISP 360p** (`F6` cycles `360p` → `270p` → `240p` → `NATIVE`) with 15-bit RGB555 quantization, `4×4` Bayer ordered dithering, and global GTE screen-space vertex snap (`psx_vertex_snap`), keeping HUD/menus native crisp.
- **Zero Modern Lighting** — No real-time shadow maps (`PsxBlobShadow`), no PBR specular, normal maps, HDR bloom, or MSAA. Uses **Gouraud per-vertex shading**, raw `LINEAR` tonemap, fake 3D light shafts (`PsxLightShaft`), drifting mist cards (`PsxMistCard`), automatic non-terrain inner edge shadows, 4-layer terrain splatting, oversized 1-triangle swaying grass, **smooth sloped PS1/N64 stair ramps** (never literal step boxes), and persistent wall/floor blood decals (`PsxBloodDecalPool`).
- **Authentic PS1 Texture & Asset Spec** — Lossless, zero-mipmap `Nearest` textures quantized onto 15-bit RGB555 CLUT palettes (`32×32`–`64×64` repeating world surfaces, `64×64`–`128×128` hero props/doors/rigged enemies, `256×256` hard max atlas page) — spanning a curated 121-texture PSX library, 11 sampled/crafted world tiles (including `psx_birch_bark.png`), 12 micro-detail prop textures, and a **162-asset solid PSX low-poly nature pack** (`scenes/levels/nature_asset_showcase.tscn`).
- **Vintage PS1 Dark-Fantasy UI** — `2×` integer `Nearest` pixel-art HUD & carved-gold menus with aliased bitmap medieval serifs (`Almendra`, `EB Garamond`), 4 vital bars (`Vitality`, `Stamina`, `Arcane`, `Acuity`), circular minimap, Boss Health Bar, and a unified in-game **Debug Console** (`` ` ``).

---

## 🕹️ Controls & Dev Shortcuts

| Action | Keyboard / Mouse | Controller |
| :--- | :--- | :--- |
| **Move / Camera** | `WASD` / Mouse | `Left Stick` / `Right Stick` |
| **Roll (Tap) / Sprint (Hold)** | `Shift` | `B` |
| **Jump / Vault / Ledge Mantle** | `Space` | `A` |
| **Crouch / Lock-On** | `C` or `Ctrl` / `Tab` or `MMB` | `L3` / `R3` |
| **Attack / Power Attack** | `LMB` / `Q` | `R1` / `R2` |
| **Guard or Dual-Wield / Parry** | `RMB` / `F` | `L1` / `L2` |
| **Cast Spell / Cycle Spell** | `1` / `5` or `T` | `D-Pad Up` *(Tap / Hold)* |
| **Sheathe / Consumable / Interact** | `2` or `H` / `R` / `E` | `D-Pad Right` / `X` / `Y` |
| **Inventory & Journal / Pause** | `I` / `Esc` | `Start` |
| **PS1 Resolution Preset / Debug Console** | `F6` / `` ` `` *(Backtick)* | Pause Menu / `Select` |

---

## 🗂️ Repository Structure

```text
.
├── assets/                # 23-bone rigged GLBs, UAL/Mixamo animations, shaders, terrain maps, PSX textures & UI pixel art
├── docs/                  # Obsidian Knowledge Vault (INDEX, design, lore, characters, regions, systems, visual & dungeon specs)
├── resources/             # Shared Godot resources (eternafall_theme.tres)
├── scenes/
│   ├── entities/          # Bosses (Shard Golem), 5 enemy archetypes + dummy, and story/merchant/blacksmith/ambient NPCs
│   ├── levels/            # wakeshore.tscn (main), sandbox_gym.tscn, nature_asset_showcase.tscn
│   ├── modular/           # @tool prefabs: architecture, atmosphere, doors, interactables & 162-asset solid PSX nature pack
│   ├── player/            # Playable Eterna humanoid & third-person RPG camera rig
│   ├── props/             # World props (soul_shrine, timber_cottage, bench, lamp_post)
│   └── ui/                # Vintage PS1 HUD, inventory/journal, loot popup, dialogue, shrine, shop, blacksmith & overlays
├── scripts/               # GDScript modules: debug/, entities/, modular/, player/, systems/, ui/, vfx/, weapons/, world/
├── tests/                 # 7 headless Godot test suites (combat, AI/loot, UI layout, debug console, Wakeshore, world systems, nature pack)
├── tools/                 # Deterministic glTF rigging pipelines, PSX texture/CLUT enforcers, nature pack & UI asset generators
└── project.godot          # Godot 4.8 project configuration (GL Compatibility, Jolt, 30 TPS)
```

### Branches
- **`main`** *(Default)* — Current **Godot 4.8 3D** Action RPG + Pure-PSX pipeline + Obsidian design vault (`docs/`).
- **`old`** — Previous pure-Java 2D top-down RPG prototype (`v0.3.7`, zero dependencies).
- **`Legacy`** / **`feature/battle-flow`** — Archived earlier Java development branches.

---

## ☕ Support

Built solo with passion — proving indie open-world RPGs can carry genuine soul and weight.

<div align="center">

![Saweria](https://saweria.co/widgets/qr?streamKey=aac4bbd7609515e54b33a8977fd19bea)

**[saweria.co/support](https://saweria.co)**

</div>

---

<div align="center">

**Active Development** · Godot 4.8 Pure-PSX vertical slice (**Chapter 1: Wakeshore**), combat & RPG systems, and Obsidian vault live

</div>
