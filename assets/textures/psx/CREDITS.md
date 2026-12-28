# PSX Texture Library (`assets/textures/psx/`)

Curated, context-tiered PSX texture library for **ETERNAFALL**, enforcing the **Single-Patch Readability Test** in `docs/VISUAL_STYLE.md` (`BaseMaterial3D.TEXTURE_FILTER_NEAREST`, Lossless `compress/mode=0`, `detect_3d/compress_to=0`, no mipmaps).

## Resolution & CLUT Tiers (Authentic PS1 Spec — max `256×256` POT texture page, enforced via `tools/enforce_psx_textures.gd`)
- **`64×64`** (PS1 repeating & focal detail tier): Repeating world & environmental surfaces (`stone_brick/`, `wood_planks/`, `metal_rust/`, `plaster_concrete/`, `ground_organic/` — `≤16`-color 4-bit RGB555 CLUT, zero baked dither, matching `assets/textures/nature/` `64×64`) and focal gothic detail tiles (`gothic_detail/`: crypt skulls, arch friezes, grates, portcullis, bars, doors, blood panels — `≤24`-color RGB555 CLUT).
- **`64×64` / `32×32`**: `ground_organic/medieval_jute.png` (`64`), `ground_organic/dark_soot_earth.png` (`32`), N64 stair examples (`stairs/examples/`, `32×32`–`64×64`, `≤16`-col RGB555) and `32px` stair shading overlays (`stairs/templates/`, `32×32` / `32×16` / `32×8`).
- **Multi-Surface UV Atlases (`atlases/`, POT only, 1-bit cutout alpha)**:
  - `medieval_bauerhaus_atlas.png` (`256×256` — capped at the PS1 texture page, `≤48`-color RGB555 CLUT, `11×11` grid).
  - `medieval_market_atlas.png` (`128×128` POT, `≤32`-color RGB555 CLUT, `4×3` grid).
  - `medieval_market_food_atlas.png` (`128×128`, `≤32`-color RGB555 CLUT) · `derelict_vase_sheet.png` (`128×128`, `≤32`-color RGB555 CLUT).

## Source Packs
- **PSX Horror Seamless Textures (Free Pack)** — KODO (KODOGEEK), 2026 — **CC0 1.0 Universal** (curated medieval/fortress/dungeon tiles kept at native `128×128`; `512` upscales, roughness/bump maps & modern tiles excluded).
- **Aquilarius Retro Textures** — curated dark-fantasy/crypt/fortress tiles (repeating tiles & focal reliefs/grates/skulls/doors kept at native `128×128`; sci-fi tiles excluded).
- **PSX Modular Medieval** — curated textures (`generic_wood`, `wood_planks`, `hay`, `hay_dried`, `jute`, `terracotta` → `128×128`; `bauerhaus` `704→256`; `market` `200`; `market_misc` `256→128`).
- **PSX Derelict Furniture (Standard)** — curated wood/cloth tiles (`128/256→128`) and `vase` UV sheet (`128×128`); modern `fridge` excluded.
- **N64 Stair Texture Template** — `Example Textures` (`64×64`) and `32px` stair shading overlays (`stairs/templates/`).
