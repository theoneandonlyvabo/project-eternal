---
tags: [moc, visual]
---
# VISUAL_STYLE

## Locked-In Keywords
**`constraint` · `low poly` · `psx style`**

- **Reference blend**: **ULTRAKILL**-disciplined crisp PSX low-poly & extreme combat readability applied to a **dark-medieval yet surreal, magical, otherworldly** open-world RPG (**Skyrim / The Witcher / Fallout** grounding + **The Lands Between** & **Studio Ghibli** [*Howl's Moving Castle*, *Spirited Away*] atmosphere for [[Witherfeld]]).
- **Renderer**: Godot 4.8 **GL Compatibility** (`gl_compatibility` — see [[ARCHITECTURE]]). No Forward+-only dependencies.
- **Workflow rule**: Greybox / flat low-poly first while locking [[GAME_DESIGN]] and [[SYSTEMS]]. Pixel texturing & full asset art pass follow once gameplay is proven; the **Crisp PSX Render Pass** runs live on top of greybox & final assets alike.

## ULTRAKILL-Derived Visual Identity Pillars (6 Rules)
1. **Native Resolution + Strictly Constrained Low-Poly + Crisp `Nearest` PSX Textures**: Like default **ULTRAKILL**, 3D renders at **native resolution** (sharp polygon edges, zero mandatory screen-blur/pixelate shader). Authentic PSX identity comes from **strict low-poly faceted geometry** paired with **low-res `Nearest` pixel textures (`32×32`–`128×128`)** with mortar, grime, and dark corner crevices baked straight into albedo.
2. **Zero Modern Lighting (Ditch PBR, Shadow Maps, Bloom & Filmic Tonemap)**:
   - **No real-time shadow maps** (`shadow_enabled = false` on all lights) — replaced by **classic PS1 Blob Drop Shadows** (`PsxBlobShadow`: pixelated `16×16` `Nearest` disc raycasted beneath every character, enemy, boss, and NPC).
   - **No per-pixel PBR / specular / normal maps / metallic gloss / multi-bounce GI / HDR bloom / Filmic-ACES tonemap**.
   - **Pure PSX Lighting Stack**:
     1. **Gouraud Per-Vertex Shading** (`SHADING_MODE_PER_VERTEX`, `DIFFUSE_LAMBERT`, `SPECULAR_DISABLED`, `TEXTURE_FILTER_NEAREST`).
     2. **Raw `LINEAR` Tonemap (`tonemap_mode = 0`) & Flat Constant PSX Ambient (`AMBIENT_SOURCE_COLOR`)** — preserves punchy unwashed hues and deep black shadow pockets.
     3. **Hard Linear Distance Depth Fog (`FOG_MODE_DEPTH`)** — authentic PS1 depth cueing without modern aerial-perspective or sun-scatter washout.
     4. **Unshadowed Vertex Point Lights + Flat Unshaded Emissives** (lamps, [[Soul Shrine]] green core, torches, magic, windows).
3. **Bold 1–2 Hue Dominance per Region (Anti-Mud)**: Never wash regions into flat desaturated grey/brown. Each biome of [[Witherfeld]] owns 1–2 strong dominant hues paired with deep dark shadow pockets so low-poly silhouettes pop immediately.
4. **Hard Separation: Gouraud Lit World vs. Unshaded Pure-Saturation Combat**: Architecture and terrain use Gouraud per-vertex shading and dark crevices; **blood (`#D80A10`), slash trails, parry/impact starbursts, enemy telegraphs, arcane spells, and key interactables** render **unshaded** with crisp high saturation for instant `0.1s` combat readability.
5. **Hard-Edged Pixel VFX & Persistent Battlefield Blood Paint**: Zero blurry modern smoke blobs. Use sharp `ALPHA_SCISSOR` pixel-art starbursts/streaks (`Nearest`), and **paint vivid unshaded crimson blood splats persistently onto both floors and walls** across encounters (`PsxBloodDecalPool`, capped FIFO ring buffer, washed clean behind the fog on [[Soul Shrine]] rest / death respawn).
6. **Optional Retro Downscale Toggle (Like ULTRAKILL Settings)**: Screen-space downscale + `4×4` Bayer dithering + 15-bit color quantization stays **OFF (`NATIVE`) by default** and is freely cyclable live with **`F6`** (`NATIVE` → `CRISP 360p` → `RETRO 270p` → `RAW 240p`), always keeping HUD/menus native crisp.

## PSX Style Pipeline Implementation (Godot 4.8 GL Compatibility)
- **Frame rate & animation lock**: **30 FPS** game loop (`application/run/max_fps = 30`, `physics_ticks_per_second = 30`) and **30 FPS** keyframed animations for authentic retro cadence and lightweight performance.
- **Global Pure-PSX Enforcer (`PsxRenderPipeline` autoload, `scripts/systems/psx_render_pipeline.gd`)**:
  - Automatically enforces pure PSX rendering on every loaded scene and spawned node: disables MSAA/Screen-Space AA, disables all real-time `Light3D` shadow maps, forces `TONE_MAPPER_LINEAR` / `glow_enabled = false` / `AMBIENT_SOURCE_COLOR` on `WorldEnvironment`, and converts all lit `StandardMaterial3D`s to `SHADING_MODE_PER_VERTEX` + `SPECULAR_DISABLED` + `TEXTURE_FILTER_NEAREST` (while leaving unshaded combat/VFX materials untouched).
  - Houses the optional `F6` retro downscale/dither overlay (`CanvasLayer` `layer = 1`, `assets/shaders/psx_post_process.gdshader`, default `NATIVE` OFF).
- **PSX Textures & Blob Shadows**:
  - `PsxTexturePalette` (`scripts/vfx/psx_texture_palette.gd`): crisp `64×64` `Nearest` baked-crevice stone, flagstone, and ribbed tread textures mapped at consistent world texel density (`uv1_triplanar = true`) onto modular architecture and test level geometry.
  - `PsxBlobShadow` (`scripts/vfx/psx_blob_shadow.gd`): classic PS1 `16×16` `Nearest` raycasted ground shadow attached under Player, Enemies, Bosses, and NPCs.
  - `assets/shaders/psx_surface.gdshader`: reusable `vertex_lighting` / `specular_disabled` / `filter_nearest` spatial shader with optional subtle clip-space vertex snap (`vertex_snap_res = 0.0` default off).

## Geometry & Poly Budget
- **Shading**: Flat/faceted low-poly silhouettes; sharp readable shapes over smooth subdivision.
- **Small props** (bench, lamp post, crates, weapons): `12–120` tris.
- **Environment pieces** (trees, rocks, ruins, modular walls): `20–250` tris.
- **Characters & enemies** ([[Eterna]], NPCs like [[Claude]], mobs): `300–900` tris.
- **Terrain**: Chunky low-poly grid (`2.0m–4.0m` cell size) with gentle rolling slopes.
- **Foliage / Grass**: **1-triangle** blades with clean UVs (`(0,1)→(1,1)→(0.5,0)`) rendered via dense single-draw-call `MultiMesh` (~`30,000` varied-size blades per plains zone), relying on future pixel-art alpha texture for detail.

## Textures & Materials (Later Phase)
- **Resolution**: `64×64` (tiles/props), `128×128` (characters/weapons), max `256×256` (large architecture).
- **Filtering**: `Nearest` only — sharp pixels, no bilinear blur.
- **Painting**: Bake grime, edges, and ambient crevices directly into albedo textures.

## Particle Rendering Spec (Minecraft / PSX Billboard Style)
- **Geometry**: Flat **2D camera-facing billboard quads** (`QuadMesh` with `BILLBOARD_PARTICLES`) in 3D space — no blurry modern soft-smoke blobs or heavy 3D particle meshes.
- **Sprites & Flipbooks**: Crisp `8×8` (or `16×16`) pixel-art sprite sheets with **`Nearest` texture filtering**, stepping through discrete flipbook UV frames over particle lifetime (`particles_anim_h_frames` / `particles_anim_v_frames`, stretched to lifetime).
- **Blend & Material Modes**:
  - **Alpha Cutout (`ALPHA_SCISSOR`)**: Hard-edged opaque pixels (`0` or `1` alpha) for smoke puffs, dust, footsteps, debris, leaves.
  - **Additive (`BLEND_MODE_ADD`, unshaded)**: Glowing magic, [[Soul Shrine]] green wisps, parry flashes, sparks, spells.
  - **Lighting Split**: Physical particles (smoke, dirt, debris) receive local world lighting; magical and [[Combat System]] telegraph particles stay unshaded/emissive for instant readability.
  - **Variation**: Per-particle color tinting/ramps and clean lifetime shrink curves.

## Readability & Region Palettes
- **Combat separation**: [[Combat System]] telegraphs (parry flash, unblockable cues, magic, hit sparks) use sharp, unshaded/emissive high-contrast colors so attacks stay readable at low resolution.
- **[[Hearthshore]]**: Oppressive gothic dark fantasy — heavy rolling dark-teal/midnight stormclouds (`ominous_cloud_sky.gdshader`), pale eerie moon veiled behind cloud breaks, deep indigo/cyan nebula & faint stars peeking through upper rifts, occasional distant sheet-lightning flickers, dense cold teal-slate horizon & low-lying ground fog, dark-pine/moss trees and dense 1-triangle grass, weathered ruins (broken aqueduct arches, leaning towers, stepped ruin courtyard), readable dirt/flagstone roads vs. dark wet-slate unwalkable cliffs, contrasted by warm cottage/lamp lights and the [[Soul Shrine]] glowing green lantern.
- **[[Greymore]] / [[Greymark]]**: Rusty earth, desaturated stone, overcast warzone ash.
- **[[Citadel of Solvar]]**: Spotless pure white, cult-like radiance, stark gold highlights, cold shadows ([[Lucian]]).
- **[[Dreadcoast]]**: Cold slate blue/navy, thick coastal fog, sharp rim light ([[Drael]] / [[Dragons]]).
- **[[The Crater]]**: Charcoal/obsidian terrain, high-contrast ominous surreal sky.

## Camera & Scale
- **Perspective**: Centered third-person *Elden Ring*-style framing (`default_zoom = 3.35m`, vertical `FOV = 52°`, `camera_height = 1.58m`, `shoulder_offset = 0.0`, smooth follow, scroll zoom `2.2m–5.5m` — see [[ARCHITECTURE]]).
- **Scale**: `1 unit = 1 meter`. Humanoid ~`1.78m`, doors ~`2.4m`, bench seat ~`0.46m`, lamp post ~`3.5m`.
