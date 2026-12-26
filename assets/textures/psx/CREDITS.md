# PSX Texture Library (`assets/textures/psx/`)

Curated, context-tiered PSX texture library for **ETERNAFALL**, enforcing the **Single-Patch Readability Test** in `docs/VISUAL_STYLE.md` (`BaseMaterial3D.TEXTURE_FILTER_NEAREST`, Lossless `compress/mode=0`, `detect_3d/compress_to=0`, no mipmaps).

## Resolution Tiers
- **`32×32`** *(plus `32×16` / `32×8` stair overlays)*: Repeating world & environmental surfaces (`stone_brick/`, `wood_planks/`, `metal_rust/`, `plaster_concrete/`, `ground_organic/`, `stairs/`) — matches `assets/textures/nature/` world texel density.
- **`64×64`**: Identity-critical focal architectural detail tiles (`gothic_detail/`: crypt skulls, gothic arch friezes, iron grates/portcullis/bars/doors, blood-stained panels) & small prop UV sheet (`atlases/derelict_vase_sheet.png`) — matches `assets/textures/props/`.
- **Multi-Surface UV Atlases (`atlases/`)**:
  - `medieval_bauerhaus_atlas.png` (`352×352`, exact `11×11` grid = **`32×32`** per individual wall/roof/door/window tile).
  - `medieval_market_atlas.png` (`128×128`, `4×3` grid = `~32×42` per stall item).
  - `medieval_market_food_atlas.png` (`128×128`, `~32×32` per small food item).

## Source Packs
- **PSX Horror Seamless Textures (Free Pack)** — KODO (KODOGEEK), 2026 — **CC0 1.0 Universal** (curated medieval/fortress/dungeon tiles downscaled `128→32`; `grate_industrial` `128→64`; `512` upscales, roughness/bump maps & modern tiles excluded).
- **Aquilarius Retro Textures** — curated dark-fantasy/crypt/fortress tiles (repeating tiles `128→32`; focal reliefs/grates/skulls/doors `128→64`; sci-fi tiles excluded).
- **PSX Modular Medieval** — curated textures (`generic_wood`, `wood_planks`, `hay`, `hay_dried`, `jute`, `terracotta` → `32×32`; `bauerhaus` `704→352`; `market` `200→128`; `market_misc` `256→128`).
- **PSX Derelict Furniture (Standard)** — curated wood/cloth tiles (`128/256→32`) and `vase` UV sheet (`128→64`); modern `fridge` excluded.
- **N64 Stair Texture Template** — `Example Textures` (`32×32`) and `32px` stair shading overlays (`stairs/templates/`).
