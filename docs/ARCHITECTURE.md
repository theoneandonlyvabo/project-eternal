---
tags: [moc, tech]
---
# ARCHITECTURE

Technical implementation reference for **ETERNAFALL** in Godot 4.8, aligned with [[VISUAL_STYLE]] and [[SYSTEMS]].

## Engine & Settings
- **Engine**: Godot `4.8.stable`
- **Renderer**: `GL Compatibility` (`gl_compatibility`)
- **3D Physics**: `Jolt Physics`
- **Main Scene**: `res://scenes/levels/hearthshore_plains.tscn` (prototype for [[Hearthshore]])
- **World Scale**: `1 unit = 1 meter`

## Directory Layout
- `docs/` — Obsidian Knowledge Vault (start at [[INDEX]]).
- `scenes/levels/`
  - `hearthshore_plains.tscn` — Prototype rolling low-poly plains for [[Hearthshore]] (terrain, trees, grass, rocks, spawn clearing with bench & lamp post, player).
  - `test_level.tscn` — Early flat blockout arena.
- `scenes/player/`
  - `player.tscn` — Low-poly articulated humanoid (`CharacterBody3D`, `1.8m`) representing [[Eterna]] + decoupled yaw/pitch `SpringArm3D` third-person RPG camera.
- `scenes/props/`
  - `bench.tscn` — Low-poly wooden/iron bench with collision.
  - `lamp_post.tscn` — Low-poly iron lamp post with emissive lantern & warm `OmniLight3D`.
- `scripts/player/`
  - `player.gd` — RPG walk/jog/sprint/jump movement, scroll-zoom smooth third-person camera, procedural limb/cape animation (foundation for [[Combat System]]).
- `scripts/world/`
  - `hearthshore_plains.gd` — `@tool` deterministic low-poly plains generator (flat-shaded `ArrayMesh` + trimesh collision, `MultiMesh` grass, low-poly trees, rocks).

## Input Actions (`project.godot`)
- `move_forward` (`W` / `Up`), `move_backward` (`S` / `Down`), `move_left` (`A` / `Left`), `move_right` (`D` / `Right`)
- `jump` (`Space`), `sprint` (`Shift`), slow walk (`Alt`), zoom (`Mouse Wheel`), release/capture cursor (`Esc` / `LMB`)
