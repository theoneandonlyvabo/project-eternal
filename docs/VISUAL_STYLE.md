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
1. **Bold 1–2 Hue Dominance per Region (Anti-Mud)**: Never wash regions into flat desaturated grey/brown. Each biome of [[Witherfeld]] owns 1–2 strong dominant hues paired with deep dark shadow pockets so low-poly silhouettes pop immediately.
2. **Hard Separation: Lit/Textured World vs. Unshaded Pure-Saturation Combat**: Architecture and terrain receive lighting and dark shadows; **blood (`#D80A10`), slash trails, parry/impact starbursts, enemy telegraphs, arcane spells, and key interactables** render **unshaded** with crisp high saturation for instant `0.1s` combat readability.
3. **Monumental Brutalist Low-Poly + Baked-Crevice `Nearest` Textures**: Keep meshes bold and geometric (chamfered arches, tall ribs, colossal silhouettes); bake grime, brick seams, and dark bevel crevices straight into `64×64`–`128×128` `Nearest` pixel textures rather than adding high poly counts or normal maps.
4. **High-Contrast Lighting & Monumental Silhouettes Against Glowing Skies**: Let room corners and cliffs fall into deep shadow pockets, carved by colored local light sources (lamps, altars, [[Soul Shrine]] green wisps, portals), and frame major landmarks ([[Godspire]], [[Citadel of Solvar]]) as stark silhouettes against dramatic luminous skies.
5. **Hard-Edged Pixel VFX & Persistent Battlefield Blood Paint**: Zero blurry modern smoke blobs. Use sharp `ALPHA_SCISSOR` pixel-art starbursts/streaks (`Nearest`), and **paint vivid unshaded crimson blood splats persistently onto both floors and walls** across encounters (`PsxBloodDecalPool`, capped FIFO ring buffer, washed clean behind the fog on [[Soul Shrine]] rest / death respawn).
6. **Crisp Retro, Never Eye-Strain Mud**: Emphasize razor-sharp virtual pixel grids, `4×4` Bayer dithering aligned to the downscaled pixel grid, and clean color quantization — **NOT** blurry CRT mush or nauseating extreme vertex warp — while keeping all HUD, reticles, and menus crisp at native resolution.

## PSX Style Pipeline Constraints (Godot 4.8 GL Compatibility)
- **Frame rate & animation lock**: **30 FPS** game loop (`application/run/max_fps = 30`, `physics_ticks_per_second = 30`) and **30 FPS** keyframed animations for authentic retro cadence and lightweight performance.
- **Crisp 3D Post-Process Pass (`PsxRenderPipeline` autoload at `CanvasLayer` `layer = 1`, `assets/shaders/psx_post_process.gdshader`)**:
  - Downscales the 3D scene buffer strictly below UI layers (`layer >= 8`) via aspect-aware nearest-center virtual pixel snapping (`640×360` default `CRISP 360p`, cyclable live with **`F6`**: `CRISP 360p` → `RETRO 270p` → `RAW 240p` → `NATIVE OFF`) with **MSAA and Screen-Space AA disabled**.
  - Applies ULTRAKILL-style contrast/shadow-crush grading, **15-bit / configurable color quantization**, and **4×4 Bayer ordered dithering anchored to virtual PSX pixels** (`v_px`).
  - Keeps **PlayerHUD, LockOnReticle, DialogueUI, InventoryUI, and Shrine/Shop menus 100% crisp at native resolution** without altering `Camera3D.unproject_position()` screen coordinates.
- **Reusable PSX Spatial Surface Shader (`assets/shaders/psx_surface.gdshader`)**: `vertex_lighting`, `specular_disabled`, `filter_nearest` albedo, optional toggleable subtle clip-space vertex snapping (`vertex_snap_res = 0.0` default off for RPG comfort, or `200–240` subtle).
- **Distance fog**: Hard/linear retro fog for open-world depth on low poly counts.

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
