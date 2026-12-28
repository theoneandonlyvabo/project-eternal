---
tags: [moc, visual]
---
# VISUAL_STYLE

## Locked-In Keywords
**`constraint` · `low poly` · `psx style` · `mythical dark-fantasy surrealism`**

- **4-Way Visual Fusion (Soul vs. Craft Discipline)**:
  - **World Soul & Mood (Ghibli + *Elden Ring*)**: Painterly, melancholic, wondrous dark-medieval mythical surrealism (*Howl's Moving Castle*, *Spirited Away*, *Princess Mononoke* + *The Lands Between*) — rich painted twilight hues (deep mossy pine-indigo, slate-teal, warm candlelight amber, pale emerald spirit glow, impossible monumental landmarks on the horizon like [[Oathspire]] and [[The Crater]]). **Never** sterile cold cyber-industrial metal or pitch-black generic horror!
  - **Geometry, Texture & Combat Craft (*ULTRAKILL* + authentic PS1)**: Razor-sharp constrained low-poly silhouettes, `Nearest` PS1-spec pixel textures (**`32×32`–`64×64`** primary repeating surfaces & props, **`64×128`–`128×128`** tall doors / character sheets / small atlases, strict **`256×256`** max texture page — see [[#Authentic PS1 Texture & Render Spec]]), strong 1–2 hue biome identity, and unshaded high-saturation combat readability (blood paint, slash trails, telegraphs).
  - **Classic PS1/N64 Atmosphere & Lighting (*3xiled4ever* + *Legend 64*)**: Zero modern lighting crutches (no shadow maps, bloom, PBR specular, or volumetric raymarching); instead use **Gouraud per-vertex shading**, **fake 3D light-shaft meshes (`PsxLightShaft`)**, **layered drifting mist cards (`PsxMistCard`)**, **linear distance fog**, **PS1 blob drop shadows**, and **dramatic dark silhouettes framed against luminous painterly skies**.
- **Renderer**: Godot 4.8 **GL Compatibility** (`gl_compatibility` — see [[ARCHITECTURE]]). No Forward+-only dependencies.
- **Workflow rule**: Greybox / flat low-poly first while locking [[GAME_DESIGN]] and [[SYSTEMS]]. Pixel texturing & full asset art pass follow once gameplay is proven; the **Pure PSX Pipeline + Atmosphere Prefabs** run live on top of greybox & final assets alike.

## Visual Identity Pillars (6 Rules)
1. **Authentic PS1 Render + Strictly Constrained Low-Poly + `Nearest` PS1 Textures**: 3D renders by default through the **PS1 CRISP 360p** pass (`640×360`, 15-bit RGB555 + `4×4` Bayer dither + subtle GTE vertex snap). PSX identity comes from **strict low-poly faceted geometry** paired with **`Nearest` zero-mipmap PS1 textures** (**`64×64`** repeating world surfaces, curated library tiles, focal gothic reliefs, templates/fallbacks, and square props; **`32×32`** grass flakes & stair templates; **`64×128`–`128×128`** tall doors, rigged enemy sheets & compact atlases; **`256×256`** max multi-surface atlas page) quantized onto clean 15-bit RGB555 CLUT palettes (`≤16` colors for repeating world surfaces, `≤24–32` for props/gothic reliefs, `≤48` for `256×256` multi-surface atlases; zero baked dithering).
2. **Zero Modern Lighting — Classic PS1/N64 Lighting & Atmosphere Stack**:
   - **No real-time shadow maps** (`shadow_enabled = false` on all lights) — replaced by **classic PS1 Blob Drop Shadows** (`PsxBlobShadow`: pixelated `16×16` `Nearest` disc raycasted beneath every character, enemy, boss, and NPC).
   - **No per-pixel PBR / specular / normal maps / metallic gloss / multi-bounce GI / HDR bloom / Filmic-ACES tonemap / volumetric raymarching**.
   - **Pure PSX Lighting & Atmosphere Stack**:
     1. **Gouraud Per-Vertex Shading** (`SHADING_MODE_PER_VERTEX`, `DIFFUSE_LAMBERT`, `SPECULAR_DISABLED`, `TEXTURE_FILTER_NEAREST`).
     2. **Raw `LINEAR` Tonemap (`tonemap_mode = 0`) & Painted Twilight Ambient (`AMBIENT_SOURCE_COLOR`)** — shadows hold rich painted twilight hues (deep indigo/teal/umber, never muddy grey) so silhouettes carve cleanly against luminous skies.
     3. **Fake 3D Light-Shaft Meshes (`PsxLightShaft`)** (*3xiled4ever* PS1 light technique): extruded low-poly cone/frustum beams with linear alpha gradient (`SHADING_MODE_UNSHADED`, additive) + 30 TPS pixel dust motes for cottage windows, iron lamp posts, [[Soul Shrine]] emerald spirit beams, and moonlit ruins.
     4. **Layered Low-Lying Mist Cards (`PsxMistCard`)** (*Legend 64* / *Spirited Away* / *Liurnia* technique): translucent PSX-dithered mist ribbons drifting at 30 TPS around cliff bases, ruined aqueducts, shrines, and valleys on top of **Linear Distance Depth Fog (`FOG_MODE_DEPTH`)**.
     5. **Unshadowed Vertex Point Lights + Warm/Ethereal Unshaded Emissives** (warm cottage windows, iron lanterns, [[Soul Shrine]] emerald core, distant sky-wounds).
3. **Mythical Surreal Biome Palettes (Bold 1–2 Hue Dominance, Anti-Mud)**: Each region of [[Witherfeld]] owns an unmistakable painterly color mood & dramatic landmark silhouette (see Region Palettes below) so low-poly shapes feel poetic and grand rather than desaturated mud.
4. **Hard Separation: Gouraud Mythical World vs. Unshaded Pure-Saturation Combat**: Architecture and nature stay painterly & atmospheric; **blood (`#D80A10`), slash trails, parry/impact starbursts, enemy telegraphs, arcane spells, and key interactables** render **unshaded** with crisp high saturation for instant `0.1s` combat readability.
5. **Hard-Edged Pixel VFX & Persistent Battlefield Blood Paint**: Zero blurry modern smoke blobs. Use sharp `ALPHA_SCISSOR` pixel-art starbursts/streaks (`Nearest`), and **paint vivid unshaded crimson blood splats persistently onto both floors and walls** across encounters (`PsxBloodDecalPool`, capped FIFO ring buffer, washed clean behind the fog on [[Soul Shrine]] rest / death respawn).
6. **PS1 Display Pass ON by Default (`F6` / Pause Menu cyclable)**: Screen-space downscale + `4×4` Bayer dithering + 15-bit color quantization + live vertex snap, cycling `PS1 CRISP 360p` (default, snap `320`) → `PS1 CLASSIC 270p` (snap `220`) → `PS1 RAW 240p` (snap `160`) → `NATIVE · NO FILTER` (snap `0`), always keeping HUD/menus (`layer >= 8`) native crisp.

## PSX Style Pipeline Implementation (Godot 4.8 GL Compatibility)
- **Frame rate & animation lock**: **30 FPS** game loop (`application/run/max_fps = 30`, `physics_ticks_per_second = 30`) and **30 FPS** keyframed animations for authentic retro cadence and lightweight performance.
- **Global Pure-PSX Enforcer (`PsxRenderPipeline` autoload, `scripts/systems/psx_render_pipeline.gd`)**:
  - Automatically enforces pure PSX rendering on every loaded scene and spawned node: disables MSAA/Screen-Space AA, disables all real-time `Light3D` shadow maps, forces `TONE_MAPPER_LINEAR` / `glow_enabled = false` / `AMBIENT_SOURCE_COLOR` on `WorldEnvironment`, converts lit `StandardMaterial3D`s to `SHADING_MODE_PER_VERTEX` + `SPECULAR_DISABLED` + `TEXTURE_FILTER_NEAREST`, and applies **Automatic Non-Terrain Inner Edge & Corner Depth Shadow** (`assets/shaders/psx_world_shape.gdshader`, `edge_shadow_strength = 0.38`, adaptive border `<= 0.44m`) to every opaque lit non-terrain 3D shape (blocks, walls, ramps, stairs, houses, roofs, pillars, ruins, boulders, props — excluding terrain, floor grids, grass, skinned characters, and unshaded VFX) so every low-poly silhouette reads with authentic PS1 baked architectural depth without modern SSAO.
  - Houses the `F6` PS1 downscale/dither overlay (`CanvasLayer` `layer = 1`, `assets/shaders/psx_post_process.gdshader`, default `PS1 CRISP 360p`) and drives the project shader global `psx_vertex_snap` (`assets/shaders/psx_vertex_snap.gdshaderinc`) so every PSX shader (`psx_world_shape`, `psx_terrain_splat`, `psx_grass_flake`, `psx_surface`) snaps live per preset.
- **PSX Painterly Textures, Fake Light Shafts, Mist Cards & Blob Shadows**:
  - `PsxTexturePalette` (`scripts/vfx/psx_texture_palette.gd`): calm low-contrast `64×64` sampled & procedural-fallback `Nearest` dark-fantasy world & architecture pixel textures (`ashlar_stone` mossy masonry, `flagstone_floor` lichen-cracked slabs, `ribbed_tread` carved ancient stone/timber steps, plus all 10 sampled world/nature tiles) mapped at consistent world texel density (`~24–58` texels/m, `uv1_triplanar = true`).
  - `PsxLightShaft` (`scripts/vfx/psx_light_shaft.gd`, modular `scenes/modular/atmosphere/psx_light_shaft.tscn`): reusable fake 3D PS1 god-ray frustum/cone beam + 30 TPS pixel dust motes.
  - `PsxMistCard` (`scripts/vfx/psx_mist_card.gd`, modular `scenes/modular/atmosphere/psx_mist_card.tscn`): reusable layered drifting low-lying PSX mist planes.
  - `PsxBlobShadow` (`scripts/vfx/psx_blob_shadow.gd`): classic PS1 `16×16` `Nearest` raycasted ground shadow attached under Player, Enemies, Bosses, and NPCs.
  - `assets/shaders/psx_surface.gdshader`: reusable `vertex_lighting` / `specular_disabled` / `filter_nearest` spatial shader; follows the global `psx_vertex_snap` unless a per-material `vertex_snap_res > 1` override is set.

## Sampled PSX World & Nature Texture Library (`assets/textures/nature/`)
All **10** seamless **`64×64`** `Nearest` world textures + **`32×32`** 1-triangle jabrik grass flake are deterministically generated via `tools/generate_psx_nature_textures.gd` and enforced via `tools/enforce_psx_textures.gd`, illumination-flattened, tuned to **balanced moderate internal contrast** (anti-shimmer under `Nearest` + Zero AA), color-harmonized to the *Elden Ring* / Ghibli twilight palette, and quantized cleanly onto a `16`-color (4-bit) 15-bit RGB555 PS1 CLUT (**zero baked texture dithering**):
- `psx_grass.png` (`64×64`) — Limgrave/Stormveil olive-khaki meadow grass.
- `psx_cobblestone.png` (`64×64`) — Stormveil/Liurnia slate river cobbles with soft mortar.
- `psx_dirt.png` (`64×64`) — Earthy peat umber soil with gentle gravel pebbles.
- `psx_sand.png` (`64×64`) — Weathered coastal dusk-parchment wind ripples.
- `psx_clay.png` (`64×64`) — Aged troweled medieval plaster/clay.
- `psx_wood.png` (`64×64`) — Furrowed ancient oak tree bark.
- `psx_wood_planks.png` (`64×64`) — Warm weathered medieval vertical timber planks (cottages, doors, floors, crates).
- `psx_leaves.png` (`64×64`) — Painterly dark-shadowed foliage canopy (tints cleanly to golden autumn via `albedo_color`).
- `psx_bedrock.png` (`64×64`) — Fractured stratified slate-grey cliff bedrock & field boulders (terrain cliff splat).
- `psx_roof.png` (`64×64`) — Weathered grey-ish medieval barrel slate roof tiles (`4×4` exact-period grid, `16×16px` per tile, zero ghosting, wired into `TimberCottage`).
- `psx_grass_flake.png` (`32×32`) — Crisp `32×32` `RGBA8` `ALPHA_SCISSOR` wild jabrik straw card (`11` outward-fanning tapering `2px→1px` straws, `6`-color clean *Elden Ring* CLUT, zero dither — sharper & more organic than Minecraft `16×16`, still strictly within the `32×32` world budget!).

## 3D Swaying 1-Triangle Grass Spec (`psx_grass_flake.gdshader`, `PsxGrassPatch`, Ref: `ozHPii3C9AU`)
- **Geometry (Oversized 1-Triangle Bounding Trick)**: Strictly **1 vertical triangle (`3` vertices)** per flake (`MultiMesh` single draw call, `~72,000` flakes in [[Wakeshore]], `3,200` in the `SandboxGym` shrine meadow) with oversized bounding UVs `(-0.5,1), (1.5,1), (0.5,-1)` so the full `32×32` jabrik straw card renders **100% unclipped** without pyramid chopping!
- **Natural Dense Variation & Tall *Elden Ring* Look**: Height `0.34m–0.76m` (knee-to-mid-thigh wild meadow stalks), width `0.46m–1.12m`, varied forward curl/lean, `360°` yaw, dense organic tuft clumping (`65%` clusters + `35%` fill), desaturated *Elden Ring* per-instance tone shifts (dusty olive-khaki, dried golden-wheat, dark umber-moss, storm-sage — zero neon green).
- **Motion & Player Parting**: 30 TPS quantized rolling wind waves (`floor(TIME * 30.0) / 30.0`) + radial **player-parting bend** (`player_world_pos`, `1.05m` radius) so tall jabrik straws bend outward as [[Eterna]] walks/rolls through the meadow.

## Geometry & Poly Budget
- **Shading**: Flat/faceted low-poly silhouettes; sharp readable shapes over smooth subdivision.
- **Small props** (bench, lamp post, crates, weapons): `12–120` tris.
- **Environment pieces** (trees, rocks, ruins, modular walls): `20–250` tris.
- **Characters & enemies** ([[Eterna]], NPCs like [[Claude]], mobs): `300–900` tris.
- **Terrain**: Chunky low-poly grid (`2.0m–4.0m` cell size) with gentle rolling slopes.
- **Foliage / Grass**: **1-triangle** blades with clean UVs (`(0,1)→(1,1)→(0.5,0)`) rendered via dense single-draw-call `MultiMesh` (~`30,000` varied-size blades per plains zone), relying on future pixel-art alpha texture for detail.

## Authentic PS1 Texture & Render Spec
Sources: pwnisher — *How to Make 100% Accurate PS1 Graphics in Modern Software*; Jaybee — *Overview of PS1 Aesthetics*; Punga — *PS1 & VHS Graphics in Godot 4*.
- **Texture page**: hard max **`256×256`** (power-of-two only); primary repeating world surfaces & props **`32×32`–`64×64`**, tall doors / rigged character UV sheets / compact atlases **`64×128`–`128×128`**. Max dimension across `assets/textures/` & `assets/models/` = `256`.
- **Color depth**: 4-bit (`≤16`-color) 15-bit RGB555 CLUT baked into repeating world surfaces & rigged enemy albedo (`≤24–32` colors for hero props/gothic reliefs/small atlases, `≤48` for `256×256` multi-surface atlases; enforced via `tools/enforce_psx_textures.gd`); display output 15-bit RGB555 (`32` levels/channel) + `4×4` Bayer ordered dither.
- **Filtering**: `Nearest`, **zero mipmaps**, lossless import (`compress/mode=0`, `detect_3d/compress_to=0`, `mipmaps/generate=false` across every `.png.import`).
- **Shading**: Gouraud per-vertex (`vertex_lighting`), zero specular / PBR / shadow maps (see [[ARCHITECTURE]] `PsxRenderPipeline`).
- **Vertex snap**: GTE-style integer screen-space snap via global `psx_vertex_snap` (`320` / `220` / `160` / `0` per preset); vertices behind the camera are never snapped. Used on [[Wakeshore]] terrain, ruins and grass.
- **Display**: default `PS1 CRISP 360p`; `F6` cycles `270p` / `240p` / `NATIVE`.

## Context-Driven PSX Texture Resolution Rule ("Readability Test")
Texture resolution is **never** chosen blindly — always ask the **Single-Patch Readability Test**:
> *"If this object uses only ONE texture patch, can players immediately recognize what it is? If YES → keep it at the low end of the PS1 range. If NO → spend more texels (up to `128×128`, `256×256` max page for multi-component atlases) and paint the structural micro-details that define its identity."*

- **`8×8`–`16×16` (Micro VFX & Decals)**: Particles, blood decals, blob shadows, slash trails.
- **`64×64` (Repeating World & Environmental Surfaces, PS1 primary tier)**: Massive repeating surfaces where one tiled patch is immediately recognizable across an entire hillside or castle wall — `grass`, `dirt`, `sand`, `clay`, `cobblestone`, `bedrock`, `wood`, `wood_planks`, `leaves`, `roof`, procedural fallbacks (`ashlar_stone`, `flagstone_floor`, `ribbed_tread`), and repeating curated architecture tiles (`≤16`-color RGB555 CLUT); `grass_flake` stays `32×32`. Terrain splat `uv_scale = 0.46` (~`2.2m` tile, ~`29` texels/m ≈ 360p screen density); world walls, cottages, props, foliage & weapons calibrated uniformly within `~24–64` texels/m.
- **`64×64` – `64×128` (Identity-Critical Micro-Detail Props, Weapons, Faces & Clothing)**: Objects whose silhouette and identity depend on distinct real-life structural micro-components (`assets/textures/props/`, built via `tools/generate_psx_prop_textures.gd`):
  - `psx_door_medieval.png` (`64×128`): outer timber frame, bottom iron kick-plate/threshold, overlapping vertical planks, horizontal cross-ledges, diagonal Z-brace w/ cast shadow, iron hinge straps + rivets, keyhole & brass ring handle (`ModularHingedDoor`, `TimberCottage`).
  - `psx_chest_medieval.png` (`64×64`): oak chest planks, iron rim & vertical straps w/ rivets, tarnished brass lock plate & keyhole (`ModularTreasureChest`).
  - `psx_gate_portcullis.png` (`64×64`): forged riveted dungeon portcullis grid, weathered iron backing plate, bottom spikes (`ModularSlidingGate`).
  - `psx_shrine_carved.png` (`64×64`): stepped ancient *Hokora* stone frame, moss crevices, emerald-inlaid sacred rune relief (`SoulShrine`, `ModularPickupPedestal`).
  - `psx_crate_medieval.png` (`64×64`) & `psx_barrel_medieval.png` (`64×64`): framed Z-brace cargo crate w/ iron L-brackets & iron-hooped curved oak barrel (`Wakeshore`).
  - `psx_window_medieval.png` (`64×64`): warm candlelit leaded diamond-pane cottage window (`TimberCottage`).
  - `psx_blade_steel.png`, `psx_hilt_wrapped.png`, `psx_shield_kite.png`, `psx_armor_plate.png`, `psx_tunic_cloth.png` (`64×64`): forged fuller steel blades, diagonal leather-wrapped hilts, iron-rimmed crimson kite shields, riveted plate armor cuirasses, and woven medieval cloth tunics (wired live across all 12 weapons, Player armor swaps, NPCs, and Shield Knight / Arcane Acolyte enemies).
- **Curated External PSX Texture Library (`assets/textures/psx/`, `121` PNGs, see `CREDITS.md`)**: Enforced lossless (`compress/mode=0`, `detect_3d/compress_to=0`, no mipmaps) and quantized onto clean 15-bit RGB555 CLUT palettes via `tools/enforce_psx_textures.gd` — repeating architecture/ground/wood/rust/plaster tiles at **`64×64`** (`≤16` colors; `dark_soot_earth` `32×32`), focal gothic details at **`64×64`** (`≤24` colors, `gothic_detail/`), N64 stair textures at **`32×32`–`64×64`** (`stairs/examples/`), compact atlases at POT **`128×128`** (`≤32` colors), and `medieval_bauerhaus_atlas.png` capped at **`256×256`** (`≤48` colors).
- **Sloped-Stair Rule (Authentic PS1/N64 Ramp + Stair Texture — NEVER Literal Step Boxes)**: Never construct stairs out of stacked individual `BoxMesh`/`BoxShape3D` steps. Every outdoor and dungeon staircase MUST be built as a **single smooth sloped prism** (`ModularStairs` / `ModularStairs.build_sloped_stair_between`) with a smooth `trimesh` ramp collider, slope-aligned UV stair textures (`PsxTexturePalette.make_psx_stair_material`, `uv1_triplanar = false`, dark risers facing bottom climber, bright treads facing up), and solid cut-stone side surfaces (`Surface 1`).
- **True 4-Layer Geological Ground Splatting (`assets/shaders/psx_terrain_splat.gdshader`)**: Per-vertex interpolated weights (never flat per-triangle seams) stacking **Base Slate Rock (`bedrock`) → Mossy Grass (`grass`, `COLOR.g`) → Damp Dirt / Clay / Sand (`dirt`, `COLOR.r`) → Weathered Cobble Pavement (`psx_mossy_cobble`, `COLOR.a`)** with pixel-snapped PSX organic edge breakup, texture-height relief, and baked per-vertex crevice / cliff-foot / wet-shoreline AO (`COLOR.b`), paired with furrowed UV-mapped oak bark (`psx_wood.png`), weathered medieval planks (`psx_medieval_planks` / `psx_dirty_wood`), and layered faceted dark-fantasy tree canopies (skipping box-edge shadows on `Bark_` / `Foliage_` meshes).
- **Filtering (Clean `Nearest`, Zero Dither)**: `Nearest` only (no bilinear blur) with crisp 15-bit PS1 CLUT color bands and **zero texture/VFX dithering** across all world surfaces, hero props, mist cards, light shafts, blob shadows, shrine fog, and edge shadows.
- **Anti-Shimmer Rule (Balanced Moderate Texture Contrast)**: Because PSX renders with `TEXTURE_FILTER_NEAREST` and zero anti-aliasing, surface textures keep **balanced moderate internal contrast** (`contrast ~0.86–0.98`, gentle `sharpen ~0.04–0.09`, luminance compressed cleanly into `~0.11..0.82`) — enough tactile form for readable stones, planks, bark, and strata without pitch-black holes or blown-out spikes that shimmer like "pixel vomit" when moving. Put the strongest contrast in **macro composition** (silhouettes vs. sky, Gouraud lighting, mist cards, and unshaded combat VFX).
- **Painting**: Bake gentle grime, soft mortar crevices, and painterly hue shifts into albedo textures.

## Particle Rendering Spec (Minecraft / PSX Billboard Style)
- **Geometry**: Flat **2D camera-facing billboard quads** (`QuadMesh` with `BILLBOARD_PARTICLES`) in 3D space — no blurry modern soft-smoke blobs or heavy 3D particle meshes.
- **Sprites & Flipbooks**: Crisp `8×8` (or `16×16`) pixel-art sprite sheets with **`Nearest` texture filtering**, stepping through discrete flipbook UV frames over particle lifetime (`particles_anim_h_frames` / `particles_anim_v_frames`, stretched to lifetime).
- **Blend & Material Modes**:
  - **Alpha Cutout (`ALPHA_SCISSOR`)**: Hard-edged opaque pixels (`0` or `1` alpha) for smoke puffs, dust, footsteps, debris, leaves.
  - **Additive (`BLEND_MODE_ADD`, unshaded)**: Glowing magic, [[Soul Shrine]] green wisps, parry flashes, sparks, spells.
  - **Lighting Split**: Physical particles (smoke, dirt, debris) receive local world lighting; magical and [[Combat System]] telegraph particles stay unshaded/emissive for instant readability.
  - **Variation**: Per-particle color tinting/ramps and clean lifetime shrink curves.

## Readability & Region Palettes (*Elden Ring* × Ghibli World Mood Anchors)
- **Active Playspace Clarity vs. Peripheral Clutter (see [[GAME_DESIGN]])**: Keep primary player paths, combat arenas, stairways, and [[Soul Shrine]] / NPC aprons **visually clean and uncluttered** for effortless movement and telegraph readability; push dense `16×16` tall grass, boulders, shrubs, props, and mist ribbons into **non-primary peripheral margins** to naturally guide sightlines.
- **Combat separation**: [[Combat System]] telegraphs (parry flash, unblockable cues, magic, blood paint, hit sparks) use sharp, unshaded/emissive high-contrast colors so attacks stay readable over atmospheric twilight worlds.
- **[[Wakeshore]]** *(Storm-Lashed Pastoral Island — 30% Settled / 70% Untamed Wilderness)*: Heavy overcast dark grey-green storm sky with **PSX-style emerald-green lightning bolts**, **dense island-wide atmospheric fog** (far richer than open sunny fields), Pure PSX Gouraud lighting (zero unnatural modern lighting), jagged sunken storm spires & sea arches in surrounding instant-death waters, untamed overgrown dark forest, winding pale sandy footpath, humble weathered thatched huts & barns, towering St-Michael's-Mount-style hilltop stone abbey silhouette, rickety wooden-rope suspension bridge (Bridge 1) vs. sturdy British-style stone Great Bridge sealed by ghostly translucent emerald chains, warm isolated cottage lanterns, and [[Soul Shrine]] emerald spirit glow.
- **[[Hearthshore]]** *(Limgrave + Stormveil + Heartland Plains mood)*: Sweeping grassy plains, rolling hills, settled trade towns, golden-amber autumn oaks & dark olive pines, warm hearth/brazier light, and [[Soul Shrine]] emerald glow.
- **[[Greymore]] / [[Greymark]]** *(Altus Dusk + Jagged Peak mood)*: Burning copper-amber / bruised gold dusk skies behind dark jagged silhouettes, rusty autumn pines, desaturated stone, and overcast warzone ash.
- **[[Citadel of Solvar]]**: Spotless weathered clay/marble white, cult-like radiance, stark gold highlights, cold shadows ([[Lucian]]).
- **[[Wyrmreach]]** *(Northern Mountain Range — Liurnia mist × Jagged slate peaks mood)*: Dreamlike indigo-violet twilight sky, jagged dark slate mountain peaks and alpine ridges piercing thick pale lavender-blue mist, cold mountain & coastal winds, sharp rim light ([[Drael]] / [[Dragons]]).
- **[[The Crater]] / [[Oathspire]]** *(Jagged Peak + Erdtree colossal horizon scale)*: Pitch-black jagged monoliths and colossal ruined arches piercing blazing golden-ochre or bruised storm skies so distant landmarks dominate the skyline.
- **Subterranean Dungeons (All Regions — see [[Dungeon Design]])**: *Skyrim* ancient-ruin solitude (*Beneath the Ice* / *Silence Unbroken* mood) — dim slate-indigo & mossy-stone Gouraud shadows built for **`Conjure Light`**, punctuated by sparse warm amber braziers, cold emerald [[Withershards]] veins, fake 3D skylight shafts (`PsxLightShaft`), and low mist ribbons (`PsxMistCard`) over underground water.

## Camera & Scale
- **Perspective**: Centered third-person *Elden Ring*-style framing (`default_zoom = 3.35m`, vertical `FOV = 52°`, `camera_height = 1.58m`, `shoulder_offset = 0.0`, smooth follow, scroll zoom `2.2m–5.5m` — see [[ARCHITECTURE]]).
- **Scale**: `1 unit = 1 meter`. Humanoid ~`1.78m`, doors ~`2.4m`, bench seat ~`0.46m`, lamp post ~`3.5m`.

## Vintage PS1 Dark-Fantasy UI Art Direction (*Castlevania: SotN* × *Vagrant Story* × *King's Field* × *The Witcher 3* / *Elden Ring* Layout)
- **Core Rule (Old-School Vintage PS1, Zero Modern Blur, Zero Grunge)**: Every UI element renders on a crisp **`2×` integer `TEXTURE_FILTER_NEAREST`** pixel grid using clean 15-bit PS1 jewel/stone palettes — **zero anti-aliasing, zero grunge grain noise, zero modern translucent blur, zero neon**. Classic 32-bit carved gold/bronze pixel bevels (`#E8CE82` highlight → `#B89646` mid → `#745824` shade, `#08070C` ink outline) frame deep stepped twilight-slate windows (`#1C1A26` → `#14121B` → `#0C0A11`) and jewel-toned 3-band vital pigments (ruby crimson HP, royal sapphire Arcane, burnished gold Acuity, spirit-jade [[Soul Shrine]] / [[Withershards]]).
- **Typography (`assets/fonts/`)**: Bundled SIL OFL vintage medieval serifs imported with **crisp aliased bitmap rendering (`antialiasing=0`, `subpixel_positioning=0`)** and hard `(2, 2)` black drop shadows — **`Almendra-Bold`** / **`Almendra-Regular`** for headings, tabs, boss/zone titles, and numerals; aliased **`EB Garamond`** for readable body prose, stats, and dialogue.
- **Hand-Pixelled PS1 UI Art (`tools/generate_ui_assets.gd` → `assets/ui/`)**: Authored at native 1× pixel resolution and integer-scaled `2× Nearest` — `32×32` octagonal **Arcane Crest Medallion** (`hud_crest.png`), `84×84` circular *Witcher 3*-style brass compass bezel & `76×76` dark-parchment map disc (`minimap_bezel.png`, `minimap_parchment.png`), carved gold-bevel RPG windows (`frame_window.png`, `frame_subpanel.png`), recessed iron gear slots (`frame_slot.png`), raised stone tabs (`frame_tab_active.png`), stepped amber selection bars with golden pixel pointer arrow `▸` (`row_focus_wash.png`), and **28 hand-pixelled `16×16` retro RPG icons** (`assets/ui/icons/`).
- **HUD & Menu Layout Pillars (see [[Equipment & Inventory]] & [[ARCHITECTURE]])**:
  - **Top-Left**: Borderless pixel Arcane Crest Medallion united with 3 `2×`-snapped beveled jewel bars (Vitality, Arcane, Acuity) — zero outer card, zero numeric clutter.
  - **Top-Right**: Crisp pixel circular *Witcher 3* minimap (pixel-snapped markers) + floating borderless aliased serif zone title, pixel diamond divider, and active quest text.
  - **Bottom-Left**: Compact borderless *Witcher 3* quick-slot stack (`[Key]` pixel iron keycap + `16×16` `Nearest` pixel icon + count + item name).
  - **Bottom-Right**: Carved dark-slate & beveled-gold [[Withershards]] & Coins plaques.
  - **Menus**: Classic PS1 carved-gold RPG windows (`InventoryUI`, `BlacksmithUI`, `ShopUI`, `SoulShrineUI` sub-views, `DialogueUI` with attached nameplate plaque) and left-docked PS1 command windows (`PauseMenuUI`, `SoulShrineUI` hub) keeping [[Witherfeld]] visible on the right.
