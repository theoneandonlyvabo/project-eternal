@tool
extends Node3D
class_name ChunkedForestLOD

# Reusable Coding-Quests-style Rule-Based Forest & 3-Tier Spatial LOD System:
#   1. Grid Light-Competition Spacing: max 1 large tree per grid cell (zero trunk overlap!)
#   2. Hard Exclusion Masks: roads, water/river edges, steep cliffs, high alpine peaks
#   3. FastNoiseLite Forest Density Field: dense deep woods contrasted with natural open meadows
#   4. Soft Probabilistic Edge Thinning ("survival of the fittest"): gradual taper at borders & treelines
#   5. Multi-Species Distribution: Tall Coastal Pines (ridges), Broadleaf Oaks (valleys), Pale Birches (edges)
#   6. 3-Tier Native Godot 4 `visibility_range` Spatial Chunks:
#        - LOD0 (0m..170m):   Full 3D multi-species trunks & crowns
#        - LOD1 (165m..430m): Ultra-simple low-poly 3D silhouettes
#        - LOD2 (420m..1900m): 2D crossed billboard impostors (4 triangles/tree!)
#   7. Player-Centered Dynamic Trunk Physics Pool (64 colliders snapping smoothly within ~55m of player!)

@export var grid_cell_size: float = 7.4
@export var chunk_cols_x: int = 6
@export var chunk_cols_z: int = 4
@export var lod0_end: float = 175.0
@export var lod1_end: float = 435.0
@export var lod2_end: float = 1950.0
@export var collider_pool_size: int = 64
@export var collider_update_step: float = 7.5

const BUCKET_SIZE: float = 36.0

var _target_node: Node3D = null
var _spatial_buckets: Dictionary = {} # Vector2i -> Array[Dictionary{p: Vector3, r: float}]
var _collider_body: StaticBody3D = null
var _collider_pool: Array[CollisionShape3D] = []
var _last_col_center: Vector2 = Vector2(999999.0, 999999.0)
var total_tree_count: int = 0


func build_forest(
	min_x: float, max_x: float,
	min_z: float, max_z: float,
	seed_val: int,
	height_fn: Callable,
	slope_fn: Callable,
	land_fn: Callable,
	road_fn: Callable,
	river_fn: Callable,
	target_node: Node3D = null
) -> void:
	_target_node = target_node
	_spatial_buckets.clear()
	_collider_pool.clear()
	total_tree_count = 0

	for ch in get_children():
		remove_child(ch)
		ch.queue_free()

	# FastNoiseLite density map for realistic woods vs open clearings + species clumping!
	var density_noise := FastNoiseLite.new()
	density_noise.seed = seed_val + 17
	density_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	density_noise.frequency = 0.0058
	density_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	density_noise.fractal_octaves = 3

	var species_noise := FastNoiseLite.new()
	species_noise.seed = seed_val + 91
	species_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	species_noise.frequency = 0.011

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 303

	# Prepare per-chunk arrays for LOD0 (3 species), LOD1, and LOD2!
	var chunk_count := chunk_cols_x * chunk_cols_z
	var c_pine_xf: Array = []
	var c_pine_col: Array = []
	var c_oak_xf: Array = []
	var c_oak_col: Array = []
	var c_birch_xf: Array = []
	var c_birch_col: Array = []
	var c_lod1_xf: Array = []
	var c_lod1_col: Array = []
	var c_lod2_xf: Array = []
	var c_lod2_col: Array = []
	for _i in range(chunk_count):
		c_pine_xf.append([] as Array[Transform3D])
		c_pine_col.append([] as Array[Color])
		c_oak_xf.append([] as Array[Transform3D])
		c_oak_col.append([] as Array[Color])
		c_birch_xf.append([] as Array[Transform3D])
		c_birch_col.append([] as Array[Color])
		c_lod1_xf.append([] as Array[Transform3D])
		c_lod1_col.append([] as Array[Color])
		c_lod2_xf.append([] as Array[Transform3D])
		c_lod2_col.append([] as Array[Color])

	var world_w := max_x - min_x
	var world_d := max_z - min_z
	var cells_x := int(floor(world_w / grid_cell_size))
	var cells_z := int(floor(world_d / grid_cell_size))

	# RULE 1: Grid-based light-competition pass (at most 1 large tree per grid_cell_size square!)
	for gx in range(cells_x):
		for gz in range(cells_z):
			var jx := rng.randf_range(0.14, 0.86)
			var jz := rng.randf_range(0.14, 0.86)
			var x := min_x + (float(gx) + jx) * grid_cell_size
			var z := min_z + (float(gz) + jz) * grid_cell_size

			# RULE 2: Hard exclusions (ocean, shore, roads, river edges, cliffs, high alpine)
			if float(land_fn.call(x, z)) < 0.86:
				continue
			if float(road_fn.call(x, z)) > 0.14:
				continue
			if float(river_fn.call(x, z)) > 0.14:
				continue
			var y: float = float(height_fn.call(x, z))
			if y < 3.0 or y > 56.0:
				continue
			var slope_y: float = float(slope_fn.call(x, z))
			if slope_y < 0.82:
				continue

			# RULE 3 + 4: Forest Density Noise + Soft Probabilistic Edge Thinning ("survival of the fittest"!)
			var d_raw := density_noise.get_noise_2d(x, z) * 0.5 + 0.5 # 0..1
			var density_prob := smoothstep(0.24, 0.62, d_raw)
			var slope_prob := smoothstep(0.82, 0.91, slope_y)
			var alt_prob := 1.0 - smoothstep(46.0, 56.0, y)
			var survive_prob := density_prob * slope_prob * alt_prob * 0.90
			if rng.randf() > survive_prob:
				continue

			# Subtle natural edge taper: border & treeline trees grow slightly smaller than deep-woods giants!
			var edge_scale := lerpf(0.76, 1.15, clampf(survive_prob, 0.0, 1.0))
			var sc := rng.randf_range(0.92, 1.55) * edge_scale
			var sy := sc * rng.randf_range(0.92, 1.24)
			var rot := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
			var xf := Transform3D(rot.scaled_local(Vector3(sc, sy, sc)), Vector3(x, y - 0.25, z))

			var ci_x := clampi(int(((x - min_x) / world_w) * float(chunk_cols_x)), 0, chunk_cols_x - 1)
			var ci_z := clampi(int(((z - min_z) / world_d) * float(chunk_cols_z)), 0, chunk_cols_z - 1)
			var ci := ci_z * chunk_cols_x + ci_x

			# RULE 5: Limgrave / Dark Fantasy Multi-Species Biome Selection:
			#   - Moody dark olive pines across highland terraces & dark woods
			#   - Broadleaf valley oaks mixing deep forest olive with Limgrave golden-amber trees!
			#   - Burnished ochre / golden wind birches accenting meadow edges & plateau rims!
			var sp_n := species_noise.get_noise_2d(x, z) * 0.5 + 0.5
			var tint: Color
			if d_raw < 0.45 and y < 34.0 and rng.randf() < 0.52:
				# Limgrave Golden-Amber / Ochre Wind Birch along meadow edges & plateau overlooks
				tint = Color(0.78, 0.58, 0.18) if rng.randf() < 0.62 else Color(0.64, 0.48, 0.16)
				(c_birch_xf[ci] as Array[Transform3D]).append(xf)
				(c_birch_col[ci] as Array[Color]).append(tint)
			elif y < 32.0 and sp_n > 0.42:
				# Broadleaf Valley Oak: moody dark olive-green punctuated by warm autumn-gold crowns
				if rng.randf() < 0.36:
					tint = Color(0.74, 0.54, 0.18) # Limgrave golden oak!
				else:
					tint = Color(0.28, 0.36, 0.22) if rng.randf() < 0.60 else Color(0.36, 0.42, 0.24)
				(c_oak_xf[ci] as Array[Transform3D]).append(xf)
				(c_oak_col[ci] as Array[Color]).append(tint)
			else:
				# Tall Coastal Pine: deep desaturated Stormveil / Limgrave spruce-olive
				tint = Color(0.21, 0.29, 0.21) if rng.randf() < 0.62 else Color(0.28, 0.36, 0.24)
				(c_pine_xf[ci] as Array[Transform3D]).append(xf)
				(c_pine_col[ci] as Array[Color]).append(tint)

			(c_lod1_xf[ci] as Array[Transform3D]).append(xf)
			(c_lod1_col[ci] as Array[Color]).append(tint * Color(0.92, 0.94, 0.92))
			(c_lod2_xf[ci] as Array[Transform3D]).append(xf)
			(c_lod2_col[ci] as Array[Color]).append(tint * Color(0.88, 0.92, 0.90))

			# Register trunk into spatial hash bucket for player-centered runtime physics collision pool!
			var bkey := Vector2i(int(floor(x / BUCKET_SIZE)), int(floor(z / BUCKET_SIZE)))
			if not _spatial_buckets.has(bkey):
				_spatial_buckets[bkey] = []
			(_spatial_buckets[bkey] as Array).append({"p": Vector3(x, y + 2.2 * sy, z), "r": 0.44 * sc})
			total_tree_count += 1

	# Shared reusable meshes across ALL 24 spatial chunks!
	var m_pine_t := ModularNatureKit.build_pine_trunk_mesh()
	var m_pine_c := ModularNatureKit.build_pine_crown_mesh()
	var m_oak_t := ModularNatureKit.build_oak_trunk_mesh()
	var m_oak_c := ModularNatureKit.build_oak_crown_mesh()
	var m_birch_t := ModularNatureKit.build_birch_trunk_mesh()
	var m_birch_c := ModularNatureKit.build_birch_crown_mesh()
	var m_lod1 := ModularNatureKit.build_tree_lod1_mesh()
	var m_lod2 := ModularNatureKit.build_tree_lod2_billboard_mesh()

	# Emit 24 spatial chunks with native Godot 4 distance LODs (LOD0 -> LOD1 -> LOD2 2D Billboard!)
	for ci in range(chunk_count):
		var lod1_x: Array[Transform3D] = c_lod1_xf[ci]
		if lod1_x.is_empty():
			continue
		var chunk_node := Node3D.new()
		chunk_node.name = "ForestChunk_%d" % ci
		add_child(chunk_node)

		var px: Array[Transform3D] = c_pine_xf[ci]
		if not px.is_empty():
			ModularNatureKit.create_multimesh_layer(chunk_node, m_pine_t, px, [], "LOD0_PineTrunks", 0.0, lod0_end)
			ModularNatureKit.create_multimesh_layer(chunk_node, m_pine_c, px, c_pine_col[ci], "LOD0_PineCrowns", 0.0, lod0_end)

		var ox: Array[Transform3D] = c_oak_xf[ci]
		if not ox.is_empty():
			ModularNatureKit.create_multimesh_layer(chunk_node, m_oak_t, ox, [], "LOD0_OakTrunks", 0.0, lod0_end)
			ModularNatureKit.create_multimesh_layer(chunk_node, m_oak_c, ox, c_oak_col[ci], "LOD0_OakCrowns", 0.0, lod0_end)

		var bx: Array[Transform3D] = c_birch_xf[ci]
		if not bx.is_empty():
			ModularNatureKit.create_multimesh_layer(chunk_node, m_birch_t, bx, [], "LOD0_BirchTrunks", 0.0, lod0_end)
			ModularNatureKit.create_multimesh_layer(chunk_node, m_birch_c, bx, c_birch_col[ci], "LOD0_BirchCrowns", 0.0, lod0_end)

		# LOD1: Simplified low-poly 3D trees (165m .. 435m)
		ModularNatureKit.create_multimesh_layer(chunk_node, m_lod1, lod1_x, c_lod1_col[ci], "LOD1_SimpleTrees", lod0_end - 10.0, lod1_end)
		# LOD2: Single-texture 2D billboard impostors (420m .. 1950m)
		ModularNatureKit.create_multimesh_layer(chunk_node, m_lod2, c_lod2_xf[ci], c_lod2_col[ci], "LOD2_BillboardTrees", lod1_end - 15.0, lod2_end)

	# Build lightweight pooled tree trunk physics colliders (runtime only — zero editor overhead!)
	if not Engine.is_editor_hint():
		_init_collider_pool()
		if _target_node != null and is_instance_valid(_target_node):
			_refresh_collider_pool(Vector2(_target_node.global_position.x, _target_node.global_position.z))


func _init_collider_pool() -> void:
	_collider_body = StaticBody3D.new()
	_collider_body.name = "DynamicTreeColliderPool"
	add_child(_collider_body)
	var shared_cyl := CylinderShape3D.new()
	shared_cyl.radius = 0.50
	shared_cyl.height = 4.8
	for i in range(collider_pool_size):
		var cs := CollisionShape3D.new()
		cs.name = "TreeCol_%d" % i
		cs.shape = shared_cyl
		cs.disabled = true
		_collider_body.add_child(cs)
		_collider_pool.append(cs)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _collider_pool.is_empty():
		return
	if _target_node == null or not is_instance_valid(_target_node):
		return
	var p2 := Vector2(_target_node.global_position.x, _target_node.global_position.z)
	if p2.distance_squared_to(_last_col_center) >= collider_update_step * collider_update_step:
		_refresh_collider_pool(p2)


func _refresh_collider_pool(center: Vector2) -> void:
	_last_col_center = center
	var bc := Vector2i(int(floor(center.x / BUCKET_SIZE)), int(floor(center.y / BUCKET_SIZE)))
	var nearby: Array = []
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var key := Vector2i(bc.x + dx, bc.y + dz)
			if not _spatial_buckets.has(key):
				continue
			for entry in _spatial_buckets[key]:
				var pos: Vector3 = entry["p"]
				var d2 := Vector2(pos.x, pos.z).distance_squared_to(center)
				if d2 <= 58.0 * 58.0:
					nearby.append({"d2": d2, "p": pos})

	nearby.sort_custom(func(a, b): return float(a["d2"]) < float(b["d2"]))
	var active_n := mini(nearby.size(), _collider_pool.size())
	for i in range(_collider_pool.size()):
		var cs := _collider_pool[i]
		if i < active_n:
			cs.position = nearby[i]["p"]
			cs.disabled = false
		else:
			cs.disabled = true
