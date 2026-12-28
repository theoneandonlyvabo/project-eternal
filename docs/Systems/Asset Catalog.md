---
tags: [system, catalog, world-building, assets, modular]
---
# Asset Catalog (AI & World-Builder Plug-and-Play Reference)

Single source of truth for **every reusable 3D asset, modular prefab, entity, and texture key** in **ETERNAFALL**. Designed so any AI agent or level designer can discover, instantiate, ground, and wire assets into [[Wakeshore]] or future [[Witherfeld]] regions without guessing paths, exports, or constraints.

Related docs: [[VISUAL_STYLE]] · [[ARCHITECTURE]] · [[World Design Principles]] · [[Dungeon Design]] · [[Wakeshore]]

---

## 0. Mandatory Placement & PSX Rules (Read Before Placing Anything)
1. **Scale (`1 unit = 1 meter`)**: Player ([[Eterna]]) = `1.78m` tall; doors = `~2.4m`; seats = `~0.46m`; lamp posts = `~3.5m`.
2. **Pure PSX Rendering (Auto-Enforced)**: Every mesh uses `SHADING_MODE_PER_VERTEX`, `SPECULAR_DISABLED`, `TEXTURE_FILTER_NEAREST`, `metallic = 0`, `roughness = 1`, `cast_shadow = SHADOW_CASTING_SETTING_OFF`. `PsxRenderPipeline` automatically adds architectural edge depth shadows (`psx_world_shape.gdshader`) to opaque lit meshes **except** meshes prefixed `Bark_` or `Foliage_` (use those prefixes for organic bark/leaves; omit them for stone, buildings, walls, crates, towers, furniture).
3. **Sloped-Stair Rule (NEVER Literal Step Boxes)**: Always build staircases with `ModularStairs` or `ModularStairs.build_sloped_stair_between(...)` (smooth sloped prism + slope-aligned UV stair texture + trimesh ramp collider). Never stack `BoxMesh` steps.
4. **Zero-Float Grounding on `8.0m` Faceted Terrain**:
   - On open-world heightfields like [[Wakeshore]], **never** sample smooth heightmap height alone for visual props — always use `get_faceted_terrain_height(x, z)` and sample footprint corners (`min` of center + 4 radius offsets), sinking solid rock/wall/post bases `0.04m–0.25m` into the ground so nothing floats on slopes.
   - Keep primary dirt pathways (`get_road_weight(x, z) > 0.14`) and POI aprons clear of blocking rocks/trees/tall grass.
5. **When to Use `.tscn` Plug-and-Play vs. `MultiMesh` Batching**:
   - **`1–30` Hero / POI / Interactive Placements** (villages, forts, bridges, shrines, doors, pickups, camp furniture): Instantiate the atomic `.tscn` prefab directly (`load("res://scenes/...").instantiate()`).
   - **`50+` Mass World Scattering** (forests, scree boulders, ferns, flowers, mushrooms): Call `PsxNatureLibrary.build_multimesh_mesh(asset_id)` (or `ModularNatureKit`) into a single `MultiMeshInstance3D` + matching `StaticBody3D` collider children if solid.
6. **Zero New Textures Unless Needed**: Reuse existing `64×64` `Nearest` textures via `PsxTexturePalette` (see Section 8).

---

## 1. Copy-Paste GDScript Recipes for AI World Assembly

### Recipe A — Atomic `.tscn` Prefab (Plug-and-Play)
```gdscript
const PREFAB := preload("res://scenes/modular/nature/trees/pine_large_01.tscn")

func place_prop(parent: Node3D, world_pos: Vector3, yaw_rad: float = 0.0, scale_f: float = 1.0) -> Node3D:
	var inst := PREFAB.instantiate() as Node3D
	inst.position = world_pos
	inst.rotation.y = yaw_rad
	if "prop_scale" in inst:
		inst.set("prop_scale", scale_f)
	else:
		inst.scale = Vector3.ONE * scale_f
	parent.add_child(inst)
	return inst
```

### Recipe B — Any Nature Pack Asset by ID (`PsxNatureProp` or Batched `MultiMesh`)
```gdscript
# Option 1: Single atomic node (auto-generates mesh + exact collider!)
var prop := PsxNatureProp.new()
prop.asset_id = "rock_moss_large_01"
prop.prop_scale = 1.35
prop.enable_collision = true
prop.position = Vector3(x, ground_y - 0.12, z)
parent.add_child(prop)

# Option 2: Batched MultiMesh (1 draw call for hundreds of instances)
var mesh := PsxNatureLibrary.build_multimesh_mesh("bush_berry_red_med", "foliage")
var mmi := ModularNatureKit.create_multimesh_layer(parent, "BerryBushes", mesh, transforms, colors)
```

### Recipe C — Connect Two Points (Bridges & Sloped Stairs)
```gdscript
# Wooden plank & rope suspension bridge (auto-computes yaw, span, catenary sag & collision)
ModularRopeBridge.create_between(parent, start_pos, end_pos, 2.8, 2.6, 101, "Bridge_Name", 0.03)

# Monumental multi-arch British stone bridge
ModularStoneBridge.create_between(parent, start_pos, end_pos, 6.6, 7, "StoneBridge_Name")

# Smooth sloped PS1/N64 staircase (auto-orients low->high so risers face bottom climber!)
var tread_mat := PsxTexturePalette.make_psx_stair_material(Color(0.86, 0.88, 0.84), "psx_stair_stone")
var side_mat := PsxTexturePalette.make_psx_material(Color(0.76, 0.78, 0.74), "psx_cracked_ashlar", 0.45)
ModularStairs.build_sloped_stair_between(parent, low_pos, high_pos, 3.2, 10, tread_mat, side_mat)
```

### Recipe D — Grounded Item Pickup & Persistent Shortcut
```gdscript
# Grounded weapon / spellbook / key pickup (auto-swaps 3D mesh & Area3D bounds)
var pk := preload("res://scenes/modular/interactables/universal_item_pickup.tscn").instantiate() as UniversalItemPickup
pk.item_preset = "rusted_broadsword"
pk.state_key = "wakeshore_rusted_broadsword"
pk.grounded_rest = true
pk.position = Vector3(x, ground_y, z)
parent.add_child(pk)

# Kick-down persistent cliff/wall shortcut ladder
var lad := preload("res://scenes/modular/architecture/shortcut_drop_ladder.tscn").instantiate() as ShortcutDropLadder
lad.state_key = "region_shortcut_ladder_01"
lad.segment_count = 7
lad.start_dropped = false
lad.position = top_edge_pos
lad.rotation.y = facing_yaw
parent.add_child(lad)
```

---

## 2. Architecture & Traversal Prefabs (`scenes/modular/architecture/`)

| Prefab Path | Class | Purpose | Key `@export` / Factory API | Collision |
|---|---|---|---|---|
| `res://scenes/modular/architecture/modular_block.tscn` | `ModularBlock` | Resizable stone/greybox structural block | `block_size: Vector3`, `anchor_bottom: bool`, `albedo_color` | Solid box |
| `res://scenes/modular/architecture/modular_wall.tscn` | `ModularWall` | Structural wall segment | `block_size` / wall dimensions, `albedo_color` | Solid box |
| `res://scenes/modular/architecture/modular_ramp.tscn` | `ModularRamp` | Smooth sloped architectural ramp | `width`, `height`, `length`, `albedo_color` | Smooth trimesh |
| `res://scenes/modular/architecture/modular_stairs.tscn` | `ModularStairs` | **Mandatory PS1/N64 sloped staircase** (never box steps) | `step_count`, `stair_width`, `step_height`, `step_depth`, `stair_pattern`, `ModularStairs.build_sloped_stair_between(...)` | Smooth sloped trimesh |
| `res://scenes/modular/architecture/modular_crouch_tunnel.tscn` | `ModularCrouchTunnel` | Low crouch-clearance passage | `clearance_height` (`1.44`), `opening_width`, `tunnel_length`, `total_height` | Side/lintel boxes |
| `res://scenes/modular/architecture/modular_rope_bridge.tscn` | `ModularRopeBridge` | Weathered plank & knotted rope suspension bridge | `span_length`, `bridge_width`, `sag_depth`, `end_height_offset`, `missing_plank_chance`, `ModularRopeBridge.create_between(...)` | Smooth segmented catenary |
| `res://scenes/modular/architecture/modular_stone_bridge.tscn` | `ModularStoneBridge` | Multi-arch British-style stone bridge + parapets | `span_length`, `bridge_width`, `arch_count`, `pier_depth`, `include_parapets`, `ModularStoneBridge.create_between(...)` | Solid deck + parapets |
| `res://scenes/modular/architecture/shortcut_drop_ladder.tscn` | `ShortcutDropLadder` | Persistent Souls-style kick-down / climbable ladder | `state_key`, `segment_count` (`2–20`), `segment_height`, `ladder_width`, `start_dropped`, `climb_speed_mps` | Interactable climb volume |

---

## 3. Doors, Gates & Switches (`scenes/modular/doors/`)

| Prefab Path | Class | Purpose | Key `@export` |
|---|---|---|---|
| `res://scenes/modular/doors/door_hinged_wooden.tscn` | `ModularHingedDoor` | Swinging medieval wooden door (`64×128` door texture) | `include_wall_frame`, `open_angle_deg` (`96.0`), `wood_color`, `wall_color` |
| `res://scenes/modular/doors/door_sliding_gate.tscn` | `ModularSlidingGate` | Iron portcullis sliding gate (+ optional linked lever) | `include_lever`, `lever_offset`, `frame_color`, `gate_color` |
| `res://scenes/modular/doors/lever_switch.tscn` | `ModularLeverSwitch` | Pullable dungeon lever triggering a gate | `linked_gate_path: NodePath`, `gate_lift_height`, `interact_range` |

---

## 4. World Props & Landmarks (`scenes/props/`)

| Prefab Path | Script / Purpose | Scale & Usage Notes |
|---|---|---|
| `res://scenes/props/timber_cottage.tscn` | `timber_cottage.gd` — Fully enterable low-poly Tudor/medieval cottage with garden fence, hinged door, lit diamond-pane windows, barrel slate roof & furnished interior | Place on flat plateau pad (`>= 14m × 14m`). |
| `res://scenes/props/soul_shrine.tscn` | `soul_shrine.gd` — *Hokora*-style [[Soul Shrine]] checkpoint (`~1.38m` tall, breathing emerald lantern + `8×8` pixel wisps) | Exports: `interact_range`, `breath_speed`, `min/max_light_energy`. Keep apron clean of clutter. |
| `res://scenes/props/bench.tscn` | Low-poly wooden/iron bench (`~0.46m` seat height) | Solid collider; village / courtyard seating. |
| `res://scenes/props/lamp_post.tscn` | Low-poly iron street lantern (`~3.5m` tall) with warm unshadowed `OmniLight3D` & `PsxLightShaft` | Road junctions, village entrances, bridge heads. |

---

## 5. Interactables, Pickups & Dungeon Mechanics

### Scene Prefabs (`scenes/modular/interactables/`)
| Prefab Path | Class | Key `@export` | Notes |
|---|---|---|---|
| `res://scenes/modular/interactables/universal_item_pickup.tscn` | `UniversalItemPickup` | `item_preset`, `custom_item_id`, `state_key`, `grant_amount`, `grant_withershards`, `grant_coins`, `grant_spell_id`, `grounded_rest`, `show_glint_beacon` | **Preferred pickup node.** Swaps 3D mesh & AABB live. Presets: `starter_stick`, `rusted_broadsword`, `ancient_steel_sword`, `broadsword`, `dragonslayer`, `iron_dagger`, `curved_falchion`, `duelist_saber`, `needle_rapier`, `knight_longsword`, `ashen_katana`, `iron_mace`, `greataxe`, `crater_wand`, `elder_staff`, `shepherd_crook`, `spellbook_conjure_light`, `spellbook_wither_lantern`, `spellbook_fireball`, `sanctum_key`, `golem_heart`, `crimson_vial`, `arcane_draught`, `lucid_shard`, `iron_relic`, `wyrm_talisman`, `wither_shard_cluster`, `coin_pouch`. |
| `res://scenes/modular/interactables/treasure_chest.tscn` | `ModularTreasureChest` | `loot_name`, `loot_item_id`, `bonus_coins`, `bonus_withershards`, `open_angle_deg` | Animated hinged lid chest (`psx_chest_medieval.png`). |
| `res://scenes/modular/interactables/item_pickup_pedestal.tscn` | `ModularPickupPedestal` | `item_name`, `item_id`, `grant_withershards`, `grant_coins`, `respawn_ticks`, `show_pedestal` | Shrine-style glowing stone pedestal pickup. |
| `res://scenes/modular/interactables/weapon_broadsword_pickup.tscn` | Legacy weapon pickup | Prefer `UniversalItemPickup` for new levels. | |
| `res://scenes/modular/interactables/weapon_dragonslayer_pickup.tscn` | Legacy weapon pickup | Prefer `UniversalItemPickup` for new levels. | |

### Code-Instantiated World & Dungeon Modules (`scripts/world/`)
| Script / Class | Purpose | Key `@export` |
|---|---|---|
| `WorldStateObject` (`world_state_object.gd`) | Universal persistent lock/shortcut/gate/barricade backed by `WorldStateBank` | `state_key`, `required_item_id`, `required_world_event`, `sets_world_event`, `one_way_side_local_z`, `move_offset`, `rotate_degrees_offset`, `hide_nodes_on_activate`, `disable_collision_on_activate` |
| `LoreNotePickup` (`lore_note_pickup.gd`) | Readable parchment lore note modal | `note_id`, `note_title`, `note_body`, `interact_range` |
| `EmeraldChainBarrier` (`emerald_chain_barrier.gd`) | Proximity-reactive ghostly translucent emerald seal chains | `span_width`, `span_height`, `reveal_far_dist`, `reveal_near_dist` |
| `DungeonBossFogGate` (`dungeon_boss_fog_gate.gd`) | Emerald boss fog doorway locking player inside arena | `fog_width`, `fog_height`, `arena_enter_dir`, `interact_range` |
| `DungeonDartTrap` (`dungeon_dart_trap.gd`) | Wall-mounted pressure-triggered shooting dart trap | `corridor_width`, `fire_dir`, `dart_damage`, `dart_speed`, `cooldown_ticks` |
| `DungeonSymbolLock` (`dungeon_symbol_lock.gd`) | 4-God Pantheon symbol lock (`LUCIAN · DRAEL · ORION · ETERNA`) | `solution`, `gate_lift_height`, `interact_range` |
| `DungeonAtmosphereZone` (`dungeon_atmosphere_zone.gd`) | Smooth indoor/outdoor lighting & fog volume trigger | `indoor_zone_name`, `outdoor_zone_name`, `indoor_ambient_*`, `indoor_fog_*`, `indoor_sun_energy` |
| `DungeonBarredDoor` / `DungeonSecretWall` | One-way barred dungeon door & illusory secret wall | Instantiate via script (`scripts/world/dungeon_barred_door.gd`, `dungeon_secret_wall.gd`). |

---

## 6. Atmosphere, Grass & Open-World Systems

| Asset / Class | Path | Purpose & Key Params |
|---|---|---|
| `PsxLightShaft` | `res://scenes/modular/atmosphere/psx_light_shaft.tscn` | Fake 3D PS1 volumetric god-ray cone/frustum + 30 TPS dust motes (`shaft_shape`: `"cone"`/`"frustum"`, `light_color`, `beam_alpha`, `length`, `top_size`, `bottom_size`, `spawn_dust_motes`). |
| `PsxMistCard` | `res://scenes/modular/atmosphere/psx_mist_card.tscn` | Layered drifting low-lying twilight mist planes (`mist_color`, `mist_alpha`, `card_size`, `layer_count`, `drift_speed`, `additive_glow`). |
| `PsxGrassPatch` | `res://scenes/modular/nature/psx_grass_patch.tscn` | Static local swaying 1-triangle tall meadow grass patch (`patch_size`, `blade_count`, `min/max_height`, `clear_center_radius`). Use for small courtyards/arenas. |
| `DynamicGrassBubble` | `res://scripts/modular/dynamic_grass_bubble.gd` | Open-world player-centered moving grass rug (`68m` inner + `104m` outer, 2 draw calls total). Call `configure(height_fn, slope_fn, valid_fn, target_node, initial_center)`. |
| `ChunkedForestLOD` | `res://scripts/modular/chunked_forest_lod.gd` | Rule-based 3-tier LOD forest (`LOD0` full 3D → `LOD1` simple 3D → `LOD2` 2D billboards + 64-slot player-centered trunk collider pool). |

---

## 7. Complete 167-Asset PSX Low-Poly Nature Pack (`PsxNatureLibrary`)

- **Atomic Plug-and-Play Path Pattern:** `res://scenes/modular/nature/<category>/<asset_id>.tscn`
- **Root Script:** `PsxNatureProp` (`res://scripts/modular/psx_nature_prop.gd`) — exports `asset_id: String`, `prop_scale: float (0.25–4.0)`, `foliage_tint: Color`, `enable_collision: bool`.
- **Batch Mesh API:** `PsxNatureLibrary.build_mesh(asset_id, foliage_tint)` or `PsxNatureLibrary.build_multimesh_mesh(asset_id, "foliage")`.
- **Visual Studio Showcase:** Open `res://scenes/levels/nature_asset_showcase.tscn` to preview all 167 assets side by side.
- **Compliance:** Small props `<= 120` tris, env pieces `<= 250` tris, 100% existing `64×64` Nearest textures, verified via `tests/test_nature_pack.gd`.

### 7.1 Trees (`trees/` — 34 assets)
- **Solid Tall/Med Oaks & Broadleaf (`solid: true`, cylinder trunk collider):** `tree_cluster_tall_01`, `tree_cluster_tall_02`, `tree_broadleaf_med_01`, `tree_broadleaf_med_02`, `tree_broadleaf_med_03`, `tree_broadleaf_small_01`, `tree_broadleaf_small_02`, `tree_forked_01`, `tree_forked_02`, `tree_rugged_med`, `tree_rugged_tall`
- **Solid Pines & Coastal Conifers (`solid: true`):** `pine_small_01`, `pine_small_02`, `pine_med_01`, `pine_med_02`, `pine_large_01`, `pine_large_02`, `tree_frond_small`, `tree_frond_med`, `tree_frond_tall`
- **Solid Birch & Dead/Storm-Blasted Trees (`solid: true`):** `tree_birch_01`, `tree_birch_dead`, `tree_dead_tall`, `tree_dead_gnarled`, `tree_dead_med`, `tree_dead_small`, `tree_dead_forked`
- **Non-Solid Margin Saplings (`solid: false`, `<= 120` tris):** `sapling_bare_01`, `sapling_bare_02`, `sapling_bare_03`, `sapling_round`, `sapling_spire`, `sapling_young_01`, `sapling_young_02`
- **Legacy Standalone Tree Prefab:** `res://scenes/modular/nature/psx_pine_tree.tscn` (`ModularPineTree`: `foliage_tint`, `tree_scale`).

### 7.2 Bushes, Ferns & Brambles (`bushes/` — 28 assets)
- **Walk-Through Ferns & Rosettes (`solid: false`):** `fern_small`, `fern_med`, `fern_large`, `rosette_small`, `rosette_med`, `rosette_large`
- **Walk-Through Dead Shrubs & Brambles (`solid: false`):** `shrub_dead_small`, `shrub_dead_med`, `shrub_dead_large`, `bramble_bare`, `bramble_leafy_01`, `bramble_leafy_02`, `bramble_flowering`
- **Round & Clumped Bushes (`small` non-solid; `med`/`large`/`double`/`triple` `solid: true`):** `bush_round_small`, `bush_round_med`, `bush_round_large`, `bush_clump_small`, `bush_clump_double`, `bush_clump_triple`
- **Berry & Flowering Bushes (`small` non-solid; `med`/`large` `solid: true`):** `bush_berry_blue_small`, `bush_berry_blue_med`, `bush_berry_blue_large`, `bush_berry_red_small`, `bush_berry_red_med`, `bush_berry_red_large`, `bush_flower_small`, `bush_flower_med`, `bush_flower_large`

### 7.3 Woodland Decay: Stumps, Logs & Branches (`wood/` — 24 assets)
- **Solid Cut/Hollow/Snag Stumps (`solid: true`, cylinder collider):** `stump_post_01`, `stump_post_02`, `stump_post_hollow`, `stump_post_tall`, `stump_med_01`, `stump_med_02`, `stump_med_hollow`, `stump_med_tall`, `stump_large_01`, `stump_large_02`, `stump_large_hollow`, `stump_large_tall`
- **Solid Fallen Logs (`solid: true`, box collider):** `log_med_plain`, `log_med_branched`, `log_med_hollow`, `log_large_plain`, `log_large_branched`, `log_large_hollow`
- **Walk-Through Twigs & Branches (`solid: false`):** `branch_twig_bare`, `branch_twig_leafy`, `branch_med_bare`, `branch_large_bare`, `branch_med_leafy`, `branch_large_leafy`

### 7.4 Rocks, Boulders & Clusters (`rocks/` — 24 assets)
*Uses world-space triplanar bedrock/moss (zero UV stretch at any scale) and exact-fit `ConvexPolygonShape3D` colliders when `solid: true`.*
- **Plain Granite (`med`/`large`/`cluster_med`/`cluster_large` `solid: true`; `small`/`cluster_small` `solid: false`):** `rock_large_01`, `rock_large_02`, `rock_large_03`, `rock_med_01`, `rock_med_02`, `rock_med_03`, `rock_small_01`, `rock_small_02`, `rock_small_03`, `rock_cluster_small`, `rock_cluster_med`, `rock_cluster_large`
- **Mossy Granite (same collider rules):** `rock_moss_large_01`, `rock_moss_large_02`, `rock_moss_large_03`, `rock_moss_med_01`, `rock_moss_med_02`, `rock_moss_med_03`, `rock_moss_small_01`, `rock_moss_small_02`, `rock_moss_small_03`, `rock_moss_cluster_small`, `rock_moss_cluster_med`, `rock_moss_cluster_large`
- **Legacy Standalone Boulder Prefab:** `res://scenes/modular/nature/psx_coastal_boulder.tscn` (`ModularBoulder`: `rock_tint`, `boulder_size`).

### 7.5 Ground Flora: Grass, Wildflowers & Mushrooms (`grass/` 8 · `flowers/` 15 · `mushrooms/` 34 — all `solid: false`, `<= 120` tris)
- **3D Grass Tufts & Strips (`grass/`):** `grass_tuft_tall_01`, `grass_tuft_tall_02`, `grass_tuft_wide_01`, `grass_tuft_wide_02`, `grass_patch_tall_01`, `grass_patch_tall_02`, `grass_patch_short_01`, `grass_patch_short_02`
- **Wildflowers (`flowers/` — 3 forms × 5 colors `red|blue|white|violet|yellow`):** `flower_clump_<color>`, `flower_spire_<color>`, `flower_sprout_<color>`
- **Woodland Mushrooms (`mushrooms/` — 4 shapes `round|flat|small|cone` × 4 colors `brown|red|yellow|white` × single/cluster + 2 Amanitas):** `mushroom_<shape>_<color>`, `mushroom_<shape>_cluster_<color>`, `mushroom_amanita_single`, `mushroom_amanita_cluster`

### 7.6 Macro Geological & Sightline Landmarks (`ModularNatureKit` static factories)
- `ModularNatureKit.build_giant_hero_tree(parent, pos, scale_val, seed_val, node_name)` — Horizon-scale lone ancient hero tree with solid trunk collider.
- `ModularNatureKit.build_rock_crown_landmark(parent, pos, radius, seed_val, node_name)` — Standing monolithic stone ring landmark.
- `ModularNatureKit.build_coastal_sea_arch(...)` — Dramatic offshore stone sea arch.
- `ModularNatureKit.build_cliff_buttress_mesh()` / `build_megalith_boulder_mesh(mossy)` / `build_sea_spire_mesh()` / `build_shallow_rivers_node(...)` — Macro geological `ArrayMesh` generators.

---

## 8. Entities: Enemies, Bosses & NPCs (`scenes/entities/`)

| Category | Prefab Path | Role / Key Notes |
|---|---|---|
| **Boss** | `res://scenes/entities/bosses/boss_shard_golem.tscn` | [[Shard Golem]] (`ShardGolemBoss`, `~5×` player height, 3-parry stance break, arena cover-pillar combat). |
| **Enemies** | `res://scenes/entities/enemies/enemy_skeleton.tscn` | Standard rigged PSX melee skeleton (`EnemyBase`, `use_territory_aggro` supported). |
| | `res://scenes/entities/enemies/enemy_wither_hound.tscn` | Fast feral quadruped (`can_stumble_fodder = true` for early-zone fodder quirk). |
| | `res://scenes/entities/enemies/enemy_wraith.tscn` | Floating hooded specter (`dormant_statue_mode` + `wake_from_dormant(true)` for ambush triggers). |
| | `res://scenes/entities/enemies/enemy_shield_knight.tscn` | Heavy guarded melee knight. |
| | `res://scenes/entities/enemies/enemy_arcane_acolyte.tscn` | Ranged arcane caster mob. |
| | `res://scenes/entities/enemies/enemy_training_dummy.tscn` | Stationary combat/hitbox test dummy. |
| **NPCs** | `res://scenes/entities/npcs/npc_story.tscn` | Story dialogue NPC (`NPCBase`: `body_variant`, `voice_pitch_hz`, `enable_voice_grunts`, inline `npc_anim` & physical `hold_item`/`hand_item` choreography). |
| | `res://scenes/entities/npcs/npc_ambient.tscn` | Ambient world villager/guard NPC. |
| | `res://scenes/entities/npcs/npc_blacksmith.tscn` | Blacksmith upgrade station NPC (`Bram`, `+0..+10` weapon forging). |
| | `res://scenes/entities/npcs/npc_merchant.tscn` | Shopkeeper NPC (`has_shop = true`, Buy/Sell UI). |

---

## 9. Existing PSX Texture Keys (`PsxTexturePalette.get_texture(key)`)

Always build materials via `PsxTexturePalette.make_psx_material(tint, key, triplanar_scale)` (architecture/world), `make_psx_uv_material(tint, key, uv_repeat)` (UV-mapped wood/cloth/cylinders), `make_psx_prop_material(tint, key)` (1:1 hero props), or `make_psx_stair_material(tint, key)` (sloped stairs).

- **Wood & Timber:** `wood`, `wood_planks`, `ds_dark_bark`, `psx_old_planks`, `psx_medieval_wood`, `psx_medieval_planks`, `psx_dirty_wood`, `psx_dark_planks`, `psx_mossy_wood`
- **Stone, Rock & Masonry:** `bedrock`, `cobblestone`, `psx_cliff_rock`, `ds_cliff_strata`, `ds_mossy_cliff`, `psx_cracked_ashlar`, `psx_slate_bricks`, `psx_mossy_teal_bricks`, `psx_mossy_ashlar`, `psx_mossy_cobble`, `psx_mossy_flagstone`, `ds_mossy_flagstone`, `ds_pebble_riverbed`, `psx_dirty_brick`, `ashlar_stone`, `flagstone_floor`
- **Ground, Cloth, Rope & Plaster:** `grass`, `ds_limgrave_grass`, `ds_forest_moss`, `psx_moss_ground`, `dirt`, `ds_earth_path`, `ds_dark_loam`, `psx_sandstone_dirt`, `sand`, `ds_coastal_sand`, `clay`, `psx_damp_plaster`, `psx_cracked_plaster`, `cat_woven_rope`, `psx_stained_linen`, `psx_worn_curtain`, `psx_ornate_rug`, `roof`, `leaves`
- **Metal & Gothic Detail:** `psx_riveted_iron`, `psx_iron_door`, `psx_diamond_grate`, `psx_rust_grate`, `psx_prison_bars`, `psx_gothic_frieze`, `psx_crypt_skull`, `psx_crypt_chevron`, `psx_blood_wall`
- **Sloped Stairs (`uv1_triplanar = false`):** `psx_stair_stone`, `psx_stair_stone_02`, `psx_stair_bricks`, `psx_stair_carpet_red`, `ribbed_tread`
- **Identity-Critical Hero Props (`64×64` / `64×128`):** `door_medieval`, `chest_medieval`, `gate_portcullis`, `shrine_carved`, `crate_medieval`, `barrel_medieval`, `window_medieval`, `blade_steel`, `hilt_wrapped`, `shield_kite`, `armor_plate`, `tunic_cloth`

---

## 10. Contract for Adding New Atomic Asset Packs (For All Agents)

Whenever any agent builds a new 3D asset pack (e.g. Medieval Houses, Wooden Camp/Palisade Pack, Dungeon Props, Ruins):
1. **Atomic Prefabs (`1 asset = 1 .tscn`)**: Export each piece as a standalone drag-and-drop scene under `res://scenes/modular/<pack>/<category>/<asset_id>.tscn` (or `res://scenes/props/<asset_id>.tscn`) with built-in Pure PSX Gouraud materials, `cast_shadow = OFF`, and accurate solid/walkable colliders (trimesh for enterable interiors/ramps/towers; box/cylinder/convex for solid props).
2. **Library + Showcase + Audit**: Follow the `PsxNatureLibrary` / `PsxNatureProp` pattern (`scripts/modular/psx_<pack>_library.gd`, `scripts/modular/psx_<pack>_prop.gd`, `scenes/levels/<pack>_asset_showcase.tscn`, and `tests/test_<pack>_pack.gd`) verifying poly budgets, PSX Gouraud compliance, Nearest textures, valid AABBs, and colliders.
3. **Register Here Immediately**: Append the pack's exact `res://` paths, `asset_id` list, dimensions/footprint, enterability/interactivity flags, `@export` parameters, and grounding rules to this file (`docs/Systems/Asset Catalog.md`), then commit and push to `origin main`.

---

## 11. Active / Queued Packs

### Queued — Medieval Wooden Camp & Palisade Pack (33 Atomic Assets — Pending Confirmation)

Will follow the **exact same atomic plug-and-play pattern** as `PsxNatureLibrary` (`PsxCampLibrary` + `PsxCampProp` + `res://scenes/modular/camp/<category>/<asset_id>.tscn` + `scenes/levels/camp_asset_showcase.tscn` + `tests/test_camp_pack.gd`) once design decisions are confirmed:
- **Palisades, Gates, Fences & Tents (13):** `big_tent`, `tent`, `gate`, `gate_with_doors`, `wall`, `fence_1`, `fence_2`, `one_pillar`, `low_pillars`, `corner_post`, `cross_post`, `pillars_support_1`, `pillars_support_2`
- **Camp Props, Furniture & Spikes (15):** `barrel`, `bench`, `chair`, `chair_2`, `table`, `closed_chest`, `open_chest`, `bonfire`, `holder`, `pot`, `firewood`, `big_spike_1`, `big_spike_2`, `spike_long`, `spike_short`
- **Towers, Platforms & Ladder (5):** `big_tower` *(using sloped ramp stairs per Sloped-Stair Rule)*, `tall_tower`, `tier_1` *(sloped ramp)*, `tier_2` *(platform deck)*, `stairs` *(wooden ladder)*

