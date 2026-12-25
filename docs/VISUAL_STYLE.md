---
tags: [moc, visual]
---
# VISUAL_STYLE

## Locked-In Keywords
**`constraint` · `low poly` · `psx style`**

- **Reference blend**: PSX-era low-poly & high-contrast visual readability (**ULTRAKILL**) applied to a **dark-medieval yet surreal, magical, otherworldly** open-world RPG (**Skyrim / The Witcher / Fallout** grounding + **The Lands Between** & **Studio Ghibli** [*Howl's Moving Castle*, *Spirited Away*] atmosphere for [[Witherfeld]]).
- **Renderer**: Godot 4.8 **GL Compatibility** (`gl_compatibility` — see [[ARCHITECTURE]]). No Forward+-only dependencies.
- **Workflow rule**: Greybox / flat low-poly first while locking [[GAME_DESIGN]] and [[SYSTEMS]]. Pixel texturing & full PSX shader pass come after gameplay works.

## PSX Style Pipeline Constraints (Godot 4)
- **Frame rate & animation lock**: **30 FPS** game loop (`application/run/max_fps = 30`, `physics_ticks_per_second = 30`) and **30 FPS** keyframed animations for authentic retro cadence and lightweight performance.
- **Downscaled 3D viewport**: Render 3D world at retro 16:9 resolution (`640×360` or `480×270`) via `SubViewportContainer` with `Nearest` filter and **MSAA/FXAA disabled**. Keep UI/HUD/dialogue crisp at native resolution on top.
- **Color depth & dithering**: Screen-space color quantization (`15-bit` / `16–32` levels per channel) + `4×4` Bayer dithering.
- **Vertex snapping (jitter)**: Subtle clip-space snapping (`160–240` virtual grid) or toggleable in settings — avoids eye strain during long RPG exploration.
- **Lighting model**: Prefer `vertex_lighting`, low/no specular (`specular_disabled` or high roughness `0.85–0.95`).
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
