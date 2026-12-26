# PSX Texture Library (`assets/textures/psx/`)

Curated, context-tiered PSX texture library for **ETERNAFALL**, enforcing the **Single-Patch Readability Test** in `docs/VISUAL_STYLE.md` (`BaseMaterial3D.TEXTURE_FILTER_NEAREST`, Lossless `compress/mode=0`, `detect_3d/compress_to=0`, no mipmaps).

## Resolution Tiers (Authentic PS1 Spec — max `256×256` texture page)
- **`128×128`** (PS1 primary tier): Repeating world & environmental surfaces (`stone_brick/`, `wood_planks/`, `metal_rust/`, `plaster_concrete/`, `ground_organic/`) and focal gothic detail tiles (`gothic_detail/`: crypt skulls, arch friezes, grates, portcullis, bars, doors, blood panels) — matches `assets/textures/nature/` (`128×128`).
- **`64×64` / `32×32`**: `ground_organic/medieval_jute.png` (`64`), `ground_organic/dark_soot_earth.png` (`32`), N64 stair examples (`stairs/examples/`, `64`) and `32px` stair shading overlays (`stairs/templates/`, `32×32` / `32×16` / `32×8`).
- **Multi-Surface UV Atlases (`atlases/`)**:
  - `medieval_bauerhaus_atlas.png` (`256×256` — capped at the PS1 texture page, `11×11` grid).
  - `medieval_market_atlas.png` (`200×200`, `4×3` grid).
  - `medieval_market_food_atlas.png` (`128×128`) · `derelict_vase_sheet.png` (`128×128`).

## Source Packs
- **PSX Horror Seamless Textures (Free Pack)** — KODO (KODOGEEK), 2026 — **CC0 1.0 Universal** (curated medieval/fortress/dungeon tiles kept at native `128×128`; `512` upscales, roughness/bump maps & modern tiles excluded).
- **Aquilarius Retro Textures** — curated dark-fantasy/crypt/fortress tiles (repeating tiles & focal reliefs/grates/skulls/doors kept at native `128×128`; sci-fi tiles excluded).
- **PSX Modular Medieval** — curated textures (`generic_wood`, `wood_planks`, `hay`, `hay_dried`, `jute`, `terracotta` → `128×128`; `bauerhaus` `704→256`; `market` `200`; `market_misc` `256→128`).
- **PSX Derelict Furniture (Standard)** — curated wood/cloth tiles (`128/256→128`) and `vase` UV sheet (`128×128`); modern `fridge` excluded.
- **N64 Stair Texture Template** — `Example Textures` (`64×64`) and `32px` stair shading overlays (`stairs/templates/`).
