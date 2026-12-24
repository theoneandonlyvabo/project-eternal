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

## Textures & Materials (Later Phase)
- **Resolution**: `64×64` (tiles/props), `128×128` (characters/weapons), max `256×256` (large architecture).
- **Filtering**: `Nearest` only — sharp pixels, no bilinear blur.
- **Painting**: Bake grime, edges, and ambient crevices directly into albedo textures.

## Readability & Region Palettes
- **Combat separation**: [[Combat System]] telegraphs (parry flash, unblockable cues, magic, hit sparks) use sharp, unshaded/emissive high-contrast colors so attacks stay readable at low resolution.
- **[[Hearthshore]]**: Olive greens, worn earth, warm late-afternoon sky, cozy lantern glow.
- **[[Greymore]] / [[Greymark]]**: Rusty earth, desaturated stone, overcast warzone ash.
- **[[Citadel of Solvar]]**: Spotless pure white, cult-like radiance, stark gold highlights, cold shadows ([[Lucian]]).
- **[[Dreadcoast]]**: Cold slate blue/navy, thick coastal fog, sharp rim light ([[Drael]] / [[Dragons]]).
- **[[The Crater]]**: Charcoal/obsidian terrain, high-contrast ominous surreal sky.

## Camera & Scale
- **Perspective**: Third-person RPG camera (shoulder offset, smooth follow, scroll zoom `2.6m–8.0m` — see [[ARCHITECTURE]]).
- **Scale**: `1 unit = 1 meter`. Humanoid ~`1.8m`, doors ~`2.4m`, bench seat ~`0.46m`, lamp post ~`3.5m`.
