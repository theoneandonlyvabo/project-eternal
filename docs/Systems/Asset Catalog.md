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
| `res://scenes/modular/architecture/modular_natural_rock_bridge.tscn` | `ModularNaturalRockBridge` | Natural karst rock land-bridge / hollowed canyon arch causeway w/ landscape-blended grass & dirt top + edge wooden safety fences | `span_length`, `deck_width`, `arch_clear_height`, `crown_thickness`, `arch_span_ratio`, `pier_depth`, `include_fences`, `bridge_seed`, `ModularNaturalRockBridge.create_between(...)` | Walkable trimesh + hollow arch + solid fence boxes |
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
| `res://scenes/modular/interactables/area_transition_portal.tscn` | `AreaTransitionPortal` | `portal_label`, `prompt_verb`, `destination_pos`, `destination_yaw_rad`, `destination_area_name`, `destination_subtitle`, `interact_range`, `required_world_event`, `locked_hint`, `show_shimmer_marker`, `marker_color` | Reusable non-Euclidean fade transition portal (`AreaTitleOverlay` fade-from-black + optional `WorldStateBank` event lock + PSX threshold shimmer beacon). Used for Hilltop Abbey ↔ Subterranean Catacombs & post-boss shortcut exits. |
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
| `DynamicGrassBubble` | `res://scripts/modular/dynamic_grass_bubble.gd` | Open-world player-centered moving grass rug (auto-scales via `PsxRenderPipeline` Fog & Render presets from `22m/52m` Low up to `34m/104m` Clear, 2 draw calls total). Call `configure(height_fn, slope_fn, valid_fn, target_node, initial_center)`. |
| `ChunkedForestLOD` | `res://scripts/modular/chunked_forest_lod.gd` | Rule-based `14×10` chunked forest (`LOD0` full 3D near player → species-accurate **DOOM-style Y-billboard 2D sprites** [`Pine`, `Broadleaf/Birch`, `Dead`, 2 tris/tree] + hard radius chunk culling + 64-slot trunk collider pool). |
| `WorldStreamOptimizer` | `res://scripts/world/world_stream_optimizer.gd` | Open-world radius culling, live Fog/Render preset sync, Overworld ↔ Subterranean sub-zone isolation, static collider cell bubble, and hysteresis entity sleep/freeze manager (`EnemyBase`, `NPCBase`, `ShardGolemBoss`, pickups, lights). |

---

## 7. Complete 162-Asset Solid PSX Low-Poly Nature Pack (`PsxNatureLibrary`)

- **Atomic Plug-and-Play Path Pattern:** `res://scenes/modular/nature/<category>/<asset_id>.tscn`
- **Root Script:** `PsxNatureProp` (`res://scripts/modular/psx_nature_prop.gd`) — exports `asset_id: String`, `prop_scale: float (0.25–4.0)`, `foliage_tint: Color`, `enable_collision: bool`.
- **Batch Mesh API:** `PsxNatureLibrary.build_mesh(asset_id, foliage_tint)` or `PsxNatureLibrary.build_multimesh_mesh(asset_id, "foliage")`.
- **Visual Studio Showcase:** Open `res://scenes/levels/nature_asset_showcase.tscn` to preview all 162 solid assets side by side.
- **Compliance:** Small props `<= 120` tris, env pieces `<= 250` tris, 100% solid PSX geometry (zero hollow logs/stumps; all wood ends & pine undersides closed), `64×64` Nearest textures (including seamless `psx_birch_bark.png`), verified via `tests/test_nature_pack.gd`.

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

### 7.3 Woodland Decay: Stumps, Logs & Branches (`wood/` — 19 solid assets)
- **Solid Cut & Snag Stumps (`solid: true`, cylinder collider):** `stump_post_01`, `stump_post_02`, `stump_post_tall`, `stump_med_01`, `stump_med_02`, `stump_med_tall`, `stump_large_01`, `stump_large_02`, `stump_large_tall`
- **Solid Fallen Logs (`solid: true`, box collider):** `log_med_plain`, `log_med_branched`, `log_large_plain`, `log_large_branched`
- **Walk-Through Twigs & Branches (`solid: false`, solid capped ends):** `branch_twig_bare`, `branch_twig_leafy`, `branch_med_bare`, `branch_large_bare`, `branch_med_leafy`, `branch_large_leafy`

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

- **Wood & Timber:** `wood`, `wood_planks`, `ds_dark_bark`, `psx_old_planks`, `psx_medieval_wood`, `psx_medieval_planks`, `psx_dirty_wood`, `psx_dark_planks`, `psx_mossy_wood`, `psx_derelict_wood`, `psx_studded_planks`
- **Stone, Rock & Masonry:** `bedrock`, `cobblestone`, `psx_cliff_rock`, `ds_cliff_strata`, `ds_mossy_cliff`, `psx_cracked_ashlar`, `psx_weathered_ashlar`, `psx_slate_bricks`, `psx_brown_bricks`, `psx_terracotta`, `psx_mossy_teal_bricks`, `psx_mossy_ashlar`, `psx_mossy_cobble`, `psx_mossy_flagstone`, `ds_mossy_flagstone`, `ds_pebble_riverbed`, `psx_dirty_brick`, `ashlar_stone`, `flagstone_floor`
- **Ground, Thatch, Cloth, Rope & Plaster:** `grass`, `ds_limgrave_grass`, `ds_forest_moss`, `psx_moss_ground`, `dirt`, `ds_earth_path`, `ds_dark_loam`, `psx_sandstone_dirt`, `sand`, `ds_coastal_sand`, `clay`, `psx_damp_plaster`, `psx_cracked_plaster`, `psx_worn_concrete`, `psx_thatch`, `psx_thatch_dried`, `psx_jute`, `cat_woven_rope`, `psx_stained_linen`, `psx_worn_curtain`, `psx_ornate_rug`, `roof`, `leaves`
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

## 11. Complete 33-Asset PSX Medieval Wooden Camp & Palisade Pack (`PsxCampLibrary`)

- **Atomic Plug-and-Play Path Pattern:** `res://scenes/modular/camp/<category>/<asset_id>.tscn`
- **Root Script:** `PsxCampProp` (`res://scripts/modular/psx_camp_prop.gd`) — exports `asset_id: String`, `prop_scale: float (0.25–4.0)`, `wood_tint: Color`, `enable_collision: bool`.
- **Batch Mesh API:** `PsxCampLibrary.build_mesh(asset_id, wood_tint)` or `PsxCampLibrary.build_multimesh_mesh(asset_id)`.
- **Studio Showcase:** `res://scenes/levels/camp_asset_showcase.tscn` (all 33 prefabs laid out together for visual inspection).
- **Audit Test:** `res://tests/test_camp_pack.gd` (`33/33` assets verified, `3,973` total tris, avg `120.4` tris/asset, 100% Pure PSX Gouraud + 12 existing `64×64`/`64×128` Nearest textures, zero new PNGs, Sloped-Stair Rule compliant).

### Plug-and-Play Usage Snippet
```gdscript
# Option 1: Instantiate atomic .tscn prefab directly
var tower := preload("res://scenes/modular/camp/towers/big_tower.tscn").instantiate() as PsxCampProp
tower.position = Vector3(x, ground_y, z)
tower.rotation.y = yaw
parent.add_child(tower)

# Option 2: Spawn any Camp asset by ID via PsxCampProp
var prop := PsxCampProp.new()
prop.asset_id = "bonfire"
prop.prop_scale = 1.0
prop.position = Vector3(x, ground_y, z)
parent.add_child(prop)
```

### 11.1 Palisades, Fences & Barricade Wall (`palisades/` — 9 assets)
| `asset_id` | Prefab Path | Ref Code | Tris | Footprint (`W×H×D` m) | Collider | Placement / Snapping Notes |
|---|---|---|---:|---|---|---|
| `one_pillar` | `res://scenes/modular/camp/palisades/one_pillar.tscn` | `09_ONE_PILLAR` | 18 | `0.34 × 2.70 × 0.34` | `cylinder` | Single gap-filler or gatepost log. |
| `corner_post` | `res://scenes/modular/camp/palisades/corner_post.tscn` | `02_CORNER_POST` | 90 | `0.95 × 2.65 × 0.95` | `box` | 90° L-corner palisade junction (`+X` and `+Z` arms). |
| `cross_post` | `res://scenes/modular/camp/palisades/cross_post.tscn` | `03_CROSS_POST` | 135 | `1.15 × 2.68 × 1.15` | `box` | 4-way `+` intersection palisade cluster. |
| `low_pillars` | `res://scenes/modular/camp/palisades/low_pillars.tscn` | `08_LOW_PILLARS` | 138 | `2.30 × 2.40 × 0.42` | `box` | Straight 7-log palisade wall; tile every `~2.20m` along X. |
| `pillars_support_1` | `res://scenes/modular/camp/palisades/pillars_support_1.tscn` | `10_PILLARS_SUPPORT_1` | 177 | `2.45 × 2.90 × 1.45` | `box` | Tall 7-log wall with 3 interior angled buttresses (`+Z` = interior brace side). |
| `pillars_support_2` | `res://scenes/modular/camp/palisades/pillars_support_2.tscn` | `11_PILLARS_SUPPORT_2` | 79 | `1.05 × 2.90 × 1.45` | `box` | Short 3-log braced palisade segment (`+Z` = interior brace side). |
| `fence_1` | `res://scenes/modular/camp/palisades/fence_1.tscn` | `04_FENCE_1` | 44 | `2.25 × 1.02 × 0.24` | `box` | Low rustic 2-rail fence (weathered tilted rails); tile every `~2.0m`. |
| `fence_2` | `res://scenes/modular/camp/palisades/fence_2.tscn` | `05_FENCE_2` | 44 | `2.25 × 1.00 × 0.24` | `box` | Low rustic 2-rail fence (parallel rails); alternate with `fence_1`. |
| `wall` | `res://scenes/modular/camp/palisades/wall.tscn` | `13_WALL` | 96 | `2.35 × 2.15 × 0.90` | `box` | Plank shield barricade with rear A-frame braces (`-Z` = braced back). |

*(Note: `wall` is grouped under `palisades/`, giving 9 files in `palisades/` + 4 files in `structures/` = 13 total perimeter/structure pieces.)*

### 11.2 Tents & Gates (`structures/` — 4 assets)
| `asset_id` | Prefab Path | Ref Code | Tris | Footprint (`W×H×D` m) | Collider | Placement / Enterability Notes |
|---|---|---|---:|---|---|---|
| `big_tent` | `res://scenes/modular/camp/structures/big_tent.tscn` | `01_BIG_TENT` | 198 | `3.80 × 2.55 × 2.70` | `trimesh` | **Enterable open-front (`+Z`) pavilion tent** with double-sided canvas (`CULL_DISABLED`). |
| `tent` | `res://scenes/modular/camp/structures/tent.tscn` | `12_TENT` | 92 | `2.40 × 2.05 × 2.65` | `trimesh` | **Enterable small A-frame tent** open along `±Z` with double-sided canvas. |
| `gate` | `res://scenes/modular/camp/structures/gate.tscn` | `06_GATE` | 176 | `3.60 × 3.65 × 1.45` | `trimesh` | **Walk-through open canopied palisade arch** (`~2.5m` clear width × `~2.6m` height). |
| `gate_with_doors` | `res://scenes/modular/camp/structures/gate_with_doors.tscn` | `07_GATE_WITH_DOORS` | 276 | `3.60 × 3.65 × 1.45` | `box` | Closed canopied palisade gate with double `door_medieval` doors & iron ring pulls. |

### 11.3 Camp Props & Furniture (`props/` — 11 assets, all `<= 120` tris)
| `asset_id` | Prefab Path | Ref Code | Tris | Footprint (`W×H×D` m) | Collider | Notes |
|---|---|---|---:|---|---|---|
| `barrel` | `res://scenes/modular/camp/props/barrel.tscn` | `01_BARREL` | 70 | `0.68 × 0.90 × 0.68` | `cylinder` | 8-sided bulged oak stave barrel + 2 raised iron hoops. |
| `bench` | `res://scenes/modular/camp/props/bench.tscn` | `02_BENCH` | 100 | `1.86 × 0.46 × 0.46` | `box` | 6-legged wooden bench (`0.46m` seat height; pairs with `table`). |
| `bonfire` | `res://scenes/modular/camp/props/bonfire.tscn` | `05_BONFIRE` | 114 | `1.28 × 0.44 × 1.28` | `cylinder` | 7-stone campfire ring + crossed kindling + ash bed (pairs with `holder` + `pot`). |
| `chair` | `res://scenes/modular/camp/props/chair.tscn` | `06_CHAIR` | 96 | `0.54 × 0.94 × 0.52` | `box` | High-back rustic camp chair (`0.46m` seat). |
| `chair_2` | `res://scenes/modular/camp/props/chair_2.tscn` | `07_CHAIR_2` | 76 | `0.46 × 0.45 × 0.46` | `box` | 4-legged wooden camp stool. |
| `closed_chest` | `res://scenes/modular/camp/props/closed_chest.tscn` | `08_CLOSED_CHEST` | 72 | `0.96 × 0.56 × 0.58` | `box` | Static closed supply chest (`chest_medieval` + iron straps). |
| `open_chest` | `res://scenes/modular/camp/props/open_chest.tscn` | `11_OPEN_CHEST` | 76 | `0.96 × 0.50 × 0.58` | `box` | Hollow open-top wooden supply crate. |
| `firewood` | `res://scenes/modular/camp/props/firewood.tscn` | `09_FIREWOOD` | 120 | `1.56 × 0.78 × 0.80` | `box` | Stacked firewood logs inside slatted rack. |
| `holder` | `res://scenes/modular/camp/props/holder.tscn` | `10_HOLDER` | 70 | `1.78 × 1.18 × 0.72` | `box` | A-frame campfire cooking crossbar with center iron hook (straddles `bonfire`). |
| `pot` | `res://scenes/modular/camp/props/pot.tscn` | `12_POT` | 108 | `0.46 × 0.44 × 0.44` | `cylinder` | Cast-iron cooking cauldron with lid, ears & arch bail handle. |
| `table` | `res://scenes/modular/camp/props/table.tscn` | `15_TABLE` | 76 | `1.88 × 0.78 × 0.92` | `box` | Sturdy 4-legged wooden camp table (`0.78m` top). |

### 11.4 Defensive Spikes (`defenses/` — 4 assets, all `<= 120` tris)
| `asset_id` | Prefab Path | Ref Code | Tris | Footprint (`W×H×D` m) | Collider | Notes |
|---|---|---|---:|---|---|---|
| `big_spike_1` | `res://scenes/modular/camp/defenses/big_spike_1.tscn` | `03_BIG_SPIKE_1` | 84 | `1.42 × 1.32 × 1.22` | `box` | Heavy cheval-de-frise X-spike barricade (6 crossed stakes). |
| `big_spike_2` | `res://scenes/modular/camp/defenses/big_spike_2.tscn` | `04_BIG_SPIKE_2` | 108 | `1.56 × 1.56 × 1.42` | `box` | Denser taller X-spike barricade (8 crossed stakes). |
| `spike_long` | `res://scenes/modular/camp/defenses/spike_long.tscn` | `13_SPIKE_LONG` | 112 | `2.85 × 1.22 × 1.12` | `box` | Long row of 7 angled sharpened stakes (`+Z` = threat/spike side). |
| `spike_short` | `res://scenes/modular/camp/defenses/spike_short.tscn` | `14_SPIKE_SHORT` | 88 | `1.75 × 1.22 × 1.12` | `box` | Short row of 5 angled sharpened stakes (`+Z` = threat/spike side). |

### 11.5 Watchtowers, Modular Platforms & Ladder (`towers/` — 5 assets)
| `asset_id` | Prefab Path | Ref Code | Tris | Footprint (`W×H×D` m) | Collider | Walkability & Snapping Rules |
|---|---|---|---:|---|---|---|
| `big_tower` | `res://scenes/modular/camp/towers/big_tower.tscn` | `01_BIG_TOWER` | 432 | `6.20 × 6.25 × 6.00` | `trimesh` | **100% Walkable** from `y=0.0m` → lower deck (`0.85m`) → mid landing (`1.80m`) → roofed lookout deck (`3.20m`) via 3 **smooth sloped plank ramps** (Sloped-Stair Rule compliant). Place on flat pad `>= 7m × 7m`. |
| `tall_tower` | `res://scenes/modular/camp/towers/tall_tower.tscn` | `03_TALL_TOWER` | 304 | `3.00 × 6.95 × 3.00` | `trimesh` | **Walkable** slender X-braced watchtower (`4.35m` deck height, rear parapet gap on `-Z` sized to pair with `stairs` or `ShortcutDropLadder`). |
| `tier_1` | `res://scenes/modular/camp/towers/tier_1.tscn` | `04_TIER_1` | 88 | `2.10 × 1.85 × 3.00` | `trimesh` | **Walkable** modular sloped plank ramp climbing `y=0.0m → 1.35m` along `-Z`. **Snaps flush to `tier_2` at `y=1.35m`!** |
| `tier_2` | `res://scenes/modular/camp/towers/tier_2.tscn` | `05_TIER_2` | 104 | `2.30 × 1.85 × 2.30` | `trimesh` | **Walkable** modular `2.2m × 2.2m` elevated platform deck at `y=1.35m` (exact match to `tier_1`; tile every `2.2m` for rampart walkways). |
| `stairs` | `res://scenes/modular/camp/towers/stairs.tscn` | `02_STAIRS` | 112 | `0.72 × 4.40 × 0.16` | `box` | Static `4.40m` tall wooden rung ladder grounded upright at `y=0` (matches `tall_tower` `4.35m` deck height; rotate `X` to lean or lay flat). |

---

## 12. Complete 8-Asset PSX Low-Poly Medieval House Pack (`PsxHouseLibrary`)

- **Atomic Plug-and-Play Path Pattern:** `res://scenes/modular/houses/<house_id>.tscn`
- **Root Script:** `PsxHouseProp` (`res://scripts/modular/psx_house_prop.gd`) — `@tool` node powered by `PsxHouseLibrary` (`res://scripts/modular/psx_house_library.gd` + `scripts/modular/house_builders/{psx_house_kit,psx_houses_rural,psx_houses_town}.gd`).
- **Key `@export` Parameters:**
  - `house_id: String` — one of the 8 unique house IDs below.
  - `occupancy_state: String` — `"lived_in"` *(default: warm candlelit windows, `PsxLightShaft`, glowing hearths, upright lived-in furniture)* or `"abandoned"` *(dark shuttered windows, zero lights, extinguished embers, toppled chairs/stools/barrels, weathered darker tints)*.
  - `start_doors_open: bool = false` — leave `false` so exterior doors start shut and interior stays unrendered until opened.
  - `cull_interior_when_closed: bool = true` — **Door-Gated Interior Culling**: `Interior` meshes & lights stay `visible = false` while exterior doors are closed, flip `visible = true` on frame 0 as soon as ANY exterior door opens (`InteractableDoor.door_state_changed`), and re-cull automatically once all exterior doors finish closing while [[Eterna]] is outside the house's local interior `AABB`s.
  - `enable_lights: bool = true` — toggles unshadowed vertex `OmniLight3D`s (always off in `"abandoned"`).
  - `editor_preview_interior: bool = false` — optional Godot Editor-only toggle to inspect interiors without opening doors (ignored at runtime).
- **Grounding & Placement Rules:**
  - Local `+Z` is always the primary front entrance.
  - Every foundation / pier / stilt piling extends cleanly below ground (`min_y = -0.65m` to `-1.80m` on `house_stilt_lakehouse`) so houses ground cleanly on terraced/sloped PS1 terrain without floating edges. Place on flat plateau pads sized to `footprint_xz + 2m`.
  - Every staircase (porch steps, pier ramp, exterior 2nd-floor stair, interior manor stair) strictly obeys the **Sloped-Stair Rule** (`ModularStairs.build_sloped_stair_between`).
- **Playable Studio Showcase:** `res://scenes/levels/house_asset_showcase.tscn` (all 8 houses in `"lived_in"` across a playable boulevard with [[Eterna]] spawned in the center + 2 `"abandoned"` comparison houses on the west flank).
- **Headless Audit Test:** `res://tests/test_house_pack.gd` (verifies all 8 prefabs in both `"lived_in"` & `"abandoned"`, door-gated interior culling on open/close/inside-close, sloped stairs, grounding `min_y <= -0.35m`, Pure PSX Gouraud + existing Nearest textures, and showcase load).

### Plug-and-Play Usage Snippet
```gdscript
# Option 1: Instantiate atomic .tscn prefab directly
var cottage := preload("res://scenes/modular/houses/house_stone_hearth_cottage.tscn").instantiate() as PsxHouseProp
cottage.occupancy_state = "abandoned" # or "lived_in"
cottage.position = Vector3(x, ground_y, z)
cottage.rotation.y = yaw
parent.add_child(cottage)

# Option 2: Query resident & biome metadata programmatically
var meta := PsxHouseLibrary.get_house_meta("house_archway_bridge_manor")
```

### 12.1 All 8 Unique Houses — Architecture, Footprint & Resident Profiles (`scenes/modular/houses/`)

| `house_id` | Prefab Path | Stories · Footprint (`W×D` m) · `MinY` | Doors / Stairs | Architecture & Lived-In Interior | Resident Profile (Pekerjaan · Personality · Kekayaan · Lingkungan [[Witherfeld]]) |
|---|---|---|---|---|---|
| `house_woodcutter_cabin` | `res://scenes/modular/houses/house_woodcutter_cabin.tscn` | `1F` · `12.2 × 9.6` · `-0.65m` | `1` / `1` | Vertical weathered planks, plank gable roof, attached left woodshed, rustic fence yard, chopping block & axe, stick drying screen. Interior: corner stone hearth, craft workbench, straw cot, firewood & sacks *(zero bookshelves)*. | **Penebang kayu / pemburu / peramu** · penyendiri, pragmatis, keras kepala · **Miskin–pas-pasan** · pinggir hutan liar [[Wakeshore]] & [[Hearthshore]]. |
| `house_stilt_lakehouse` | `res://scenes/modular/houses/house_stilt_lakehouse.tscn` | `1F` · `13.6 × 13.0` · `-1.80m` | `1` / `1` | Elevated pier deck on 16 stone-collared pilings, sloped dock ramp, mossy plank roof, open boathouse canopy, leaning ladder, mooring ropes. Interior: fish-gutting table, stove brazier w/ full iron flue, sailor bunk, sea chest, salt barrels *(zero bookshelves)*. | **Nelayan / tukang perahu / penyelundup** · sabar, waspada, irit bicara · **Pas-pasan–menengah bawah** · tepi danau, sungai, fjord [[Wakeshore]] & pesisir [[Hearthshore]]. |
| `house_stone_hearth_cottage` | `res://scenes/modular/houses/house_stone_hearth_cottage.tscn` | `1F` · `11.6 × 8.6` · `-0.65m` | `1` / `1` | Massive exterior cobblestone corner buttresses & door cheeks, dark timber walls, grey-brown thatch w/ crossed horns & sweeping side livestock shelter. Interior: stone fireplace, rustic meal table + benches, straw bed, jugs & grain sacks *(zero bookshelves)*. | **Penggembala / petani subsisten** · tabah, tradisional-religius, curiga penguasa luar *(ideal untuk desa & [[The Island Keeper]])* · **Miskin–sederhana** · padang pastoral berangin [[Wakeshore]] & pedalaman [[Hearthshore]]. |
| `house_nordic_longhouse` | `res://scenes/modular/houses/house_nordic_longhouse.tscn` | `1F` · `13.8 × 12.6` · `-0.70m` | `1` / `1` | Long dark northern timber hall, crossed gable horns, golden laced thatch sweeping down to ground on back slope, gable vestibule & open cart shed w/ 2-wheel cart. Interior: central firepit w/ suspended iron cauldron, banquet table, sword & shield rack, twin fur bunks. | **Tetua klan / pemburu gunung / penjaga batas utara** · tangguh, komunal, protektif · **Menengah (kaya pasokan & senjata)** · lereng dingin & pegunungan [[Wyrmreach]]. |
| `house_raised_daub_homestead` | `res://scenes/modular/houses/house_raised_daub_homestead.tscn` | `1F` · `12.8 × 11.4` · `-0.72m` | `2` / `1` | L-shaped ochre wattle-and-daub home elevated on stone piers & criss-cross lattice crawlspace, wrap-around deck, draped cloth, leaning ladder & farm cart. Interior: separated living/hearth bedroom wing + leather/craft workshop wing w/ hide tanning frame. | **Petani mapan / penyamak kulit / perajin desa** · pekerja keras, teliti, protektif · **Menengah** · lembah basah/bertingkat [[Hearthshore]] & desa utama [[Wakeshore]]. |
| `house_colonnade_thatch_hall` | `res://scenes/modular/houses/house_colonnade_thatch_hall.tscn` | `2F` · `13.6 × 11.4` · `-0.70m` | `2` / `2` | 2-story stone ground + open timber colonnade & thatch shop porch; jettied white plaster X-brace upper floor + chunky thatch roof + exterior sloped stair to balcony. Interior: Lt.1 merchant/apothecary counter, hearth & goods; Lt.2 private bedroom, ledger desk & bookshelf. | **Pedagang desa / tabib / pemilik kedai** · ramah, cermat baca situasi, oportunis · **Menengah-atas desa** · persimpangan jalan utama & pasar kecil [[Hearthshore]] / pinggiran [[Greymore]]. |
| `house_chimney_plaster_cottage` | `res://scenes/modular/houses/house_chimney_plaster_cottage.tscn` | `1F` · `12.2 × 10.6` · `-0.65m` | `1` / `1` | L-shaped town house on clean cobblestone plinth, weathered white plaster & orderly timber grid, slate shingle roofs, tall cobblestone chimney, covered picket veranda & planters. Interior: grand stone hearth, dining set, writing desk, bookshelf, wardrobe & tidy bedroom wing. | **Perajin kota / juru tulis / warga sipil mapan** · tertib, hati-hati, patuh aturan tapi cemas politik · **Menengah-mapan** · kota teratur [[Hearthshore]] & distrik sipil [[Greymore]]. |
| `house_archway_bridge_manor` | `res://scenes/modular/houses/house_archway_bridge_manor.tscn` | `2F` · `21.4 × 10.8` · `-0.75m` | `2` / `3` | Monumental twin-wing 2-story townhouse: stone ground masonry, hooded dormer windows w/ X-brace aprons, steep right tower gable, & **walkable elevated 2nd-floor bridge** spanning open cobble cart archway w/ 4-wheel wagon. Interior: Lt.1 guild hall + sloped stair + guard warehouse; Lt.2 study, crimson-runner archive bridge & noble canopy bedroom. | **Saudagar besar / kepala serikat / pejabat lokal / bangsawan minor** · ambisius, terstruktur, jaga gengsi · **Kaya / elit kota** · pusat dagang [[Hearthshore]], distrik administratif [[Greymore]], jalur dekat [[Citadel of Solvar]]. |

---

## 13. Complete 12-Asset PSX Stone Ruin, Abbey, Quarry & Village Prop Kit (`PsxRuinLibrary`)

- **Atomic Plug-and-Play Path Pattern:** `res://scenes/modular/ruins/<category>/<asset_id>.tscn`
- **Root Script:** `PsxRuinProp` (`res://scripts/modular/psx_ruin_prop.gd`) — exports `asset_id: String`, `prop_scale: float (0.25–4.0)`, `stone_tint: Color`, `enable_collision: bool`.
- **Studio Showcase:** `res://scenes/levels/ruin_asset_showcase.tscn` · **Audit Test:** `res://tests/test_ruin_pack.gd` (`12/12` verified, `1,373` total tris, 100% existing `64×64` Nearest textures, Sloped-Stair Rule compliant, grounded foundations `-0.45m .. -1.60m`).
- **World Orchestrator:** `WakeshorePoiBuilder` (`res://scripts/world/wakeshore_poi_builder.gd`) assembles all 16 [[Wakeshore]] POIs plus automated **30-Second Rule** roadside (`<= 85m`) & wilderness (`<= 96m`) micro-vignettes using `PsxHouseLibrary`, `PsxCampLibrary`, `PsxRuinLibrary`, `SoulShrine`, and `LampPost`.

| `asset_id` | Prefab Path | Tris | Footprint (`W×H×D` m) | Collider | Role / Notes |
|---|---|---:|---|---|---|
| `awakening_altar_chamber` | `res://scenes/modular/ruins/landmarks/awakening_altar_chamber.tscn` | 190 | `7.6 × 5.4 × 8.6` | `trimesh` | **Enterable** ancient stone awakening sanctuary (`+Z` doorway + sloped stone stair + skylight + central altar; Zone A spawn). |
| `hilltop_abbey_gatehouse` | `res://scenes/modular/ruins/landmarks/hilltop_abbey_gatehouse.tscn` | 200 | `16.0 × 16.0 × 14.2` | `trimesh` | **Walkable approach** twin-spire gothic Abbey & Catacomb portal (*Clock Tower* summit silhouette; grounded to `-1.60m`). |
| `ruined_gothic_chapel` | `res://scenes/modular/ruins/landmarks/ruined_gothic_chapel.tscn` | 210 | `10.6 × 8.0 × 14.2` | `trimesh` | **Enterable** roofless abandoned stone chapel w/ standing bell-gable facade & rear stone altar dais (`Ruined Temple ★`). |
| `mine_portal_timber` | `res://scenes/modular/ruins/quarry/mine_portal_timber.tscn` | 180 | `5.8 × 4.4 × 5.0` | `trimesh` | **Walk-in** timber-cribbed stone quarry / mine tunnel entrance w/ dark shadow throat (`Mines A–D`). |
| `stone_gateway_arch` | `res://scenes/modular/ruins/ruins/stone_gateway_arch.tscn` | 116 | `5.8 × 5.0 × 1.9` | `trimesh` | **Walk-through** weathered mossy road stone arch (`3.8m` clear road span). |
| `stone_village_well` | `res://scenes/modular/ruins/village/stone_village_well.tscn` | 132 | `1.9 × 2.8 × 1.9` | `cylinder` | Roofed 8-sided cobblestone medieval village well w/ rope windlass & hanging bucket. |
| `broken_wooden_cart` | `res://scenes/modular/ruins/village/broken_wooden_cart.tscn` | 130 | `2.5 × 1.15 × 1.6` | `box` | Abandoned tilted 2-wheel wooden farm/quarry cart w/ detached leaning wheel. |
| `ruined_pillar_tall` | `res://scenes/modular/ruins/ruins/ruined_pillar_tall.tscn` | 38 | `0.95 × 3.9 × 0.95` | `cylinder` | Tall fractured hexagonal weathered stone column. |
| `ruined_pillar_broken` | `res://scenes/modular/ruins/ruins/ruined_pillar_broken.tscn` | 46 | `2.1 × 1.55 × 1.2` | `box` | Short broken column stump + fallen stone drum. |
| `ruined_wall_corner` | `res://scenes/modular/ruins/ruins/ruined_wall_corner.tscn` | 50 | `3.6 × 2.15 × 2.8` | `box` | Crumbling L-shaped mossy stone foundation wall. |
| `waystone_cairn` | `res://scenes/modular/ruins/ruins/waystone_cairn.tscn` | 34 | `1.0 × 2.25 × 1.0` | `cylinder` | Carved ancient trail waystone obelisk marking junctions & passes. |
| `weathered_signpost` | `res://scenes/modular/ruins/village/weathered_signpost.tscn` | 47 | `1.3 × 2.65 × 1.1` | `cylinder` | Leaning rustic wooden crossroads signpost with 2 directional arrow boards. |

---

## 14. Complete 19-Asset PSX Graveyard & Grand Ruined Gothic Chapel Pack (`PsxGraveyardLibrary`)

- **Atomic Plug-and-Play Path Pattern:** `res://scenes/modular/graveyard/<category>/<asset_id>.tscn`
- **Root Script:** `PsxGraveyardProp` (`res://scripts/modular/psx_graveyard_prop.gd`) — `@tool` node backed by `PsxGraveyardLibrary` (`scripts/modular/psx_graveyard_library.gd` + `scripts/modular/graveyard_builders/{psx_graveyard_primitives,psx_graveyard_props_builder,psx_grand_chapel_builder}.gd`).
- **Key `@export` Parameters:** `asset_id: String`, `prop_scale: float (0.25–4.0)`, `stone_tint: Color`, `enable_collision: bool`.
- **Custom Stained Glass PSX Textures (`64×64` Nearest RGB555, registered in `PsxTexturePalette`):**
  - `"psx_stained_glass"` → `res://assets/textures/psx/gothic_detail/psx_stained_glass.png` (weathered leaded cobalt/gold/amber Gothic lancet window)
  - `"psx_rose_window"` → `res://assets/textures/psx/gothic_detail/psx_rose_window.png` (radial 12-petal rose window with cracked masonry halo)
- **Chunky Minimum Radius & Grounding:** Inherits `PsxCampPrimitives` PS1/N64 chunky minimum radii (`r >= 0.055m`, beams `>= 0.095m`) with deep ground plinths (`min_y <= -0.35m`; `grand_ruined_chapel` grounded to `-1.65m`) and Sloped-Stair Rule compliance.
- **Studio Showcase:** `res://scenes/levels/graveyard_asset_showcase.tscn` · **Audit Test:** `res://tests/test_graveyard_pack.gd` (`19/19` verified, `5,397` total tris, `21` PSX textures, `0` errors).
- **World Usage:** Powers [[Wakeshore]]'s locked Southern Graveyard Biome (`POI_GraveyardGateChokepoint` at `262, 106` with `GraveyardGateLockObject` swapping `cemetery_gate_closed` → `cemetery_gate_open`, `POI_VillageE_GravekeeperHamlet`, `POI_RuinedTemple_HiddenChapel`, and Graveyard roadside/wilderness vignettes).

### 14.1 Headstones & Crosses (`headstones/` — 8 assets)
| `asset_id` | Prefab Path | Tris | Collider | Notes |
|---|---|---:|---|---|
| `headstone_arched` | `res://scenes/modular/graveyard/headstones/headstone_arched.tscn` | 44 | `box` | Classic stepped-plinth arched weathered tombstone. |
| `headstone_gothic_spire` | `res://scenes/modular/graveyard/headstones/headstone_gothic_spire.tscn` | 36 | `box` | Pointed Gothic lancet tombstone. |
| `headstone_obelisk` | `res://scenes/modular/graveyard/headstones/headstone_obelisk.tscn` | 32 | `box` | Tall tapered graveyard stone obelisk on tiered plinth. |
| `headstone_cross_stone` | `res://scenes/modular/graveyard/headstones/headstone_cross_stone.tscn` | 42 | `box` | Chunky carved mossy stone cemetery cross. |
| `headstone_wide_tablet` | `res://scenes/modular/graveyard/headstones/headstone_wide_tablet.tscn` | 44 | `box` | Broad weathered family headstone slab. |
| `headstone_broken` | `res://scenes/modular/graveyard/headstones/headstone_broken.tscn` | 32 | `box` | Snapped half-slab with fallen masonry fragment beside base. |
| `headstone_tilted_mossy` | `res://scenes/modular/graveyard/headstones/headstone_tilted_mossy.tscn` | 32 | `box` | Sinking moss-covered leaning gravestone. |
| `wood_grave_cross` | `res://scenes/modular/graveyard/headstones/wood_grave_cross.tscn` | 34 | `box` | Chunky weathered timber pauper cross lashed with iron strap. |

### 14.2 Grave Mounds & Coffins (`graves/` — 4 assets)
| `asset_id` | Prefab Path | Tris | Collider | Notes |
|---|---|---:|---|---|
| `grave_mound_earth` | `res://scenes/modular/graveyard/graves/grave_mound_earth.tscn` | 60 | `none` | Walk-over stone-curbed dark-loam burial mound. |
| `grave_mound_open` | `res://scenes/modular/graveyard/graves/grave_mound_open.tscn` | 62 | `box` | Excavated/disturbed grave plot with side spoil heaps. |
| `wooden_coffin_plain` | `res://scenes/modular/graveyard/graves/wooden_coffin_plain.tscn` | 66 | `box` | Classic hexagonal dark-plank burial coffin. |
| `wooden_coffin_cross` | `res://scenes/modular/graveyard/graves/wooden_coffin_cross.tscn` | 90 | `box` | Heavy iron-banded wooden coffin with raised lid cross. |

### 14.3 Fences, Pillars, Gates & Candelabra (`fences/` — 6 assets)
| `asset_id` | Prefab Path | Tris | Collider | Notes |
|---|---|---:|---|---|
| `cemetery_fence_old` | `res://scenes/modular/graveyard/fences/cemetery_fence_old.tscn` | 188 | `box` | `3.6m` stone-plinth wrought-iron cemetery fence with chunky spear pickets. |
| `cemetery_fence_broken` | `res://scenes/modular/graveyard/fences/cemetery_fence_broken.tscn` | 198 | `box` | Breached/bent rusted cemetery fence with snapped pickets & fallen rail. |
| `cemetery_pillar` | `res://scenes/modular/graveyard/fences/cemetery_pillar.tscn` | 36 | `box` | Chunky capped brick/stone corner & gate pier. |
| `cemetery_gate_closed` | `res://scenes/modular/graveyard/fences/cemetery_gate_closed.tscn` | 328 | `box` | `5.2m` locked twin-leaf wrought-iron archway gate with cross finial & solid blocker collider. |
| `cemetery_gate_open` | `res://scenes/modular/graveyard/fences/cemetery_gate_open.tscn` | 316 | `trimesh` | `5.2m` walk-through open archway gate with swung-back iron leaves (pairs with `cemetery_gate_closed`). |
| `chapel_candelabra_fallen` | `res://scenes/modular/graveyard/fences/chapel_candelabra_fallen.tscn` | 86 | `none` | Toppled tarnished-brass 5-branch church candelabra for chapel floor & courtyard decay. |

### 14.4 Seamless Hero Landmark (`chapel/` — 1 asset)
| `asset_id` | Prefab Path | Tris | Footprint (`W×H×D` m) | Collider | Role / Notes |
|---|---|---:|---|---|---|
| `grand_ruined_chapel` | `res://scenes/modular/graveyard/chapel/grand_ruined_chapel.tscn` | 3,671 | `18.4 × 25.0 × 28.0` | `trimesh` | **100% Seamless Enterable Weathered Gothic Cathedral-Chapel**: towering front bell-tower spire, stepped buttresses + pinnacles, open doorless Gothic archway (`+Z`), smooth sloped entry & altar stairs, vaulted 3-aisle brick nave, chunky `r=0.48m` ringed columns, 3 rear stained-glass lancets + glowing rose window, auto-mounted diagonal `PsxLightShaft` god-rays, collapsed mid-right roof breach, climbing vines, overturned/broken pews, fallen candelabras & rubble. High Altar sword anchor: `PsxGrandChapelBuilder.ALTAR_SWORD_LOCAL_POS = Vector3(0, 2.12, -10.80)`. |




