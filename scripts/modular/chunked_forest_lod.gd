@tool
extends Node3D
class_name ChunkedForestLOD

# Reusable Rule-Based Multi-Species Forest & 3-Tier Spatial LOD System (upgraded with PsxNatureLibrary):
#   1. Grid Light-Competition Spacing: max 1 large tree per grid cell (zero trunk overlap!)
#   2. Hard Exclusion Masks: roads, water/river edges, steep cliffs, high alpine peaks
#   3. FastNoiseLite Forest Density Field: dense deep woods contrasted with natural open meadows
#   4. Soft Probabilistic Edge Thinning ("survival of the fittest"): gradual taper at borders & treelines
#   5. Rich Dark-Fantasy Biome Species Distribution (12 distinct PSX low-poly silhouettes!):
#        - Highland / Ridge Conifers: pine_large_01, pine_large_02, coastal tree_frond_tall
#        - Valley / Deep Woods Broadleafs: tree_broadleaf_med_02, tree_cluster_tall_02, tree_forked_01, tree_rugged_tall
#        - Meadow-Edge Wind Birches: white-striped tree_birch_01
#        - Storm-Blasted Ridges & Treeline: tree_dead_gnarled, tree_dead_tall, tree_dead_forked
#        - Organic Margin Feathering: sapling_young_01 along sparse clearings
#   6. 3-Tier Native Godot 4 `visibility_range` Spatial Chunks (LOD0 -> LOD1 -> LOD2 2D Billboard)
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

# Species slot definitions: [slot_key, asset_id, node_name, use_foliage_colors, is_solid]
const SPECIES_SLOTS := [
	["pine_a",       "pine_large_01",         "LOD0_PineCrowns",    true,  true],
	["pine_b",       "pine_large_02",         "LOD0_PineBroad",     true,  true],
	["frond",        "tree_frond_tall",       "LOD0_FrondConifers", true,  true],
	["oak_broad",    "tree_broadleaf_med_02", "LOD0_OakCrowns",     true,  true],
	["oak_cluster",  "tree_cluster_tall_02",  "LOD0_OakClusters",   true,  true],
	["oak_forked",   "tree_forked_01",        "LOD0_ForkedOaks",    true,  true],
	["oak_rugged",   "tree_rugged_tall",      "LOD0_RuggedOaks",    true,  true],
	["birch",        "tree_birch_01",         "LOD0_BirchCrowns",   true,  true],
	["dead_gnarled", "tree_dead_gnarled",     "LOD0_DeadGnarled",   false, true],
	["dead_tall",    "tree_dead_tall",        "LOD0_DeadTall",      false, true],
	["dead_forked",  "tree_dead_forked",      "LOD0_DeadForked",    false, true],
	["sapling",      "sapling_young_01",      "LOD0_Saplings",      true,  false],
]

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
	target_node: Node3D = null,
	clear_fn: Callable = Callable()
) -> void:
	_target_node = target_node
	_spatial_buckets.clear()
	_collider_pool.clear()
	total_tree_count = 0

	for ch in get_children():
		remove_child(ch)
		ch.queue_free()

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

	var chunk_count := chunk_cols_x * chunk_cols_z
	var slot_xf: Dictionary = {}
	var slot_col: Dictionary = {}
	for slot in SPECIES_SLOTS:
		var sk: String = str(slot[0])
		var arr_x: Array = []
		var arr_c: Array = []
		for _i in range(chunk_count):
			arr_x.append([] as Array[Transform3D])
			arr_c.append([] as Array[Color])
		slot_xf[sk] = arr_x
		slot_col[sk] = arr_c

	var c_lod1_xf: Array = []
	var c_lod1_col: Array = []
	var c_lod2_xf: Array = []
	var c_lod2_col: Array = []
	for _i in range(chunk_count):
		c_lod1_xf.append([] as Array[Transform3D])
		c_lod1_col.append([] as Array[Color])
		c_lod2_xf.append([] as Array[Transform3D])
		c_lod2_col.append([] as Array[Color])

	var world_w := max_x - min_x
	var world_d := max_z - min_z
	var cells_x := int(floor(world_w / grid_cell_size))
	var cells_z := int(floor(world_d / grid_cell_size))

	for gx in range(cells_x):
		for gz in range(cells_z):
			var jx := rng.randf_range(0.14, 0.86)
			var jz := rng.randf_range(0.14, 0.86)
			var x := min_x + (float(gx) + jx) * grid_cell_size
			var z := min_z + (float(gz) + jz) * grid_cell_size

			if float(land_fn.call(x, z)) < 0.86:
				continue
			if float(road_fn.call(x, z)) > 0.14:
				continue
			if float(river_fn.call(x, z)) > 0.08:
				continue
			if clear_fn.is_valid() and bool(clear_fn.call(x, z)):
				continue
			var y: float = float(height_fn.call(x, z))
			if y < 3.0 or y > 56.0:
				continue
			var slope_y: float = float(slope_fn.call(x, z))
			if slope_y < 0.86:
				continue

			var d_raw := density_noise.get_noise_2d(x, z) * 0.5 + 0.5
			var density_prob := smoothstep(0.24, 0.62, d_raw)
			var slope_prob := smoothstep(0.86, 0.94, slope_y)
			var alt_prob := 1.0 - smoothstep(46.0, 56.0, y)
			var survive_prob := density_prob * slope_prob * alt_prob * 0.90
			if rng.randf() > survive_prob:
				continue

			var edge_scale := lerpf(0.78, 1.18, clampf(survive_prob, 0.0, 1.0))
			var sc := rng.randf_range(1.02, 1.56) * edge_scale
			var sy := sc * rng.randf_range(0.92, 1.22)
			# Multi-point trunk-foot grounding on actual 8m faceted terrain (ZERO floating cliff-rim trees!)
			var fr := maxf(1.1, sc * 0.95)
			var y_min := y
			var y_max := y
			var valid_foot := true
			for off: Vector2 in [Vector2(fr, 0.0), Vector2(-fr, 0.0), Vector2(0.0, fr), Vector2(0.0, -fr)]:
				var fx := x + off.x
				var fz := z + off.y
				if float(land_fn.call(fx, fz)) < 0.78 or float(road_fn.call(fx, fz)) > 0.22 or float(river_fn.call(fx, fz)) > 0.12:
					valid_foot = false
					break
				var fy: float = float(height_fn.call(fx, fz))
				y_min = minf(y_min, fy)
				y_max = maxf(y_max, fy)
			if not valid_foot or (y_max - y_min) > 0.52 or y_min < 2.6:
				continue
			var rot := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
			var y_ground := y_min - 0.24
			var xf := Transform3D(rot.scaled_local(Vector3(sc, sy, sc)), Vector3(x, y_ground, z))

			var ci_x := clampi(int(((x - min_x) / world_w) * float(chunk_cols_x)), 0, chunk_cols_x - 1)
			var ci_z := clampi(int(((z - min_z) / world_d) * float(chunk_cols_z)), 0, chunk_cols_z - 1)
			var ci := ci_z * chunk_cols_x + ci_x

			var sp_n := species_noise.get_noise_2d(x, z) * 0.5 + 0.5
			var slot_key := "pine_a"
			var tint := Color(0.82, 0.94, 0.70)
			var lod_tint := Color(0.26, 0.34, 0.22)
			var register_lod := true
			var register_col := true

			# Biome-driven species selection across Wakeshore's storm-lashed Limgrave terrain!
			var storm_dead_chance := 0.20 if (y > 38.0 or slope_y < 0.86) else 0.055
			if rng.randf() < storm_dead_chance:
				# Storm-blasted leafless dead trees along rocky ridges & windward bluffs!
				var dr := rng.randf()
				slot_key = "dead_gnarled" if dr < 0.45 else ("dead_tall" if dr < 0.78 else "dead_forked")
				lod_tint = Color(0.30, 0.24, 0.19)
			elif d_raw < 0.35 and rng.randf() < 0.26:
				# Young saplings feathering forest clearings organically
				slot_key = "sapling"
				sc *= 0.95
				xf = Transform3D(rot.scaled_local(Vector3(sc, sy, sc)), Vector3(x, y_min - 0.12, z))
				tint = Color(0.98, 1.08, 0.72) if rng.randf() < 0.65 else Color(1.36, 1.06, 0.42)
				register_lod = false
				register_col = false
			elif d_raw < 0.46 and y < 34.0 and rng.randf() < 0.52:
				# White-striped Pale Wind Birches along meadow borders & plateau overlooks
				slot_key = "birch"
				if rng.randf() < 0.68:
					tint = Color(1.56, 1.24, 0.46) # Limgrave radiant golden-ochre birch (#F2D06C / #DAB95C)
					lod_tint = Color(0.82, 0.66, 0.24)
				else:
					tint = Color(1.18, 1.20, 0.68) # Pale sage-khaki birch (#BCBE8C)
					lod_tint = Color(0.56, 0.60, 0.34)
			elif y < 32.0 and sp_n > 0.42:
				# Broadleaf Valley Oaks: strong Limgrave golden-ochre (#F2D06C/#B07943) & olive-sage (#A3A64B) mix!
				var oroll := rng.randf()
				if d_raw > 0.64 and oroll < 0.36:
					slot_key = "oak_cluster"
				elif d_raw > 0.54 and oroll < 0.62:
					slot_key = "oak_rugged"
				elif d_raw < 0.52 and oroll > 0.72:
					slot_key = "oak_forked"
				else:
					slot_key = "oak_broad"
				var ocol := rng.randf()
				if ocol < 0.36:
					tint = Color(1.54, 1.20, 0.44) # Harvest-gold oak (#DAB95C / #F2D06C)
					lod_tint = Color(0.78, 0.60, 0.22)
				elif ocol < 0.54:
					tint = Color(1.30, 0.86, 0.36) # Warm russet-ochre autumn oak (#B07943 / #816229)
					lod_tint = Color(0.62, 0.42, 0.18)
				elif ocol < 0.80:
					tint = Color(0.96, 1.02, 0.52) # Sunlit olive-yellow oak (#A3A64B)
					lod_tint = Color(0.46, 0.50, 0.24)
				else:
					tint = Color(0.68, 0.82, 0.56) # Muted sage-moss oak (#667357)
					lod_tint = Color(0.32, 0.40, 0.26)
			else:
				# Highland & coastal conifers: deep forest pine-green (#466748 / #2F402D) framing golden oaks!
				var proll := rng.randf()
				if y < 22.0 and proll < 0.26:
					slot_key = "frond"
					tint = Color(0.56, 0.82, 0.60)
					lod_tint = Color(0.24, 0.36, 0.26)
				elif proll < 0.64:
					slot_key = "pine_a"
					tint = Color(0.54, 0.72, 0.52) if rng.randf() < 0.60 else Color(0.68, 0.84, 0.56)
					lod_tint = Color(0.20, 0.30, 0.20)
				else:
					slot_key = "pine_b"
					tint = Color(0.58, 0.76, 0.54) if rng.randf() < 0.58 else Color(0.74, 0.88, 0.58)
					lod_tint = Color(0.24, 0.34, 0.22)

			(slot_xf[slot_key][ci] as Array[Transform3D]).append(xf)
			(slot_col[slot_key][ci] as Array[Color]).append(tint)

			if register_lod:
				var lod_xf := Transform3D(rot.scaled_local(Vector3(sc * 0.86, sy * 0.86, sc * 0.86)), Vector3(x, y - 0.20, z))
				(c_lod1_xf[ci] as Array[Transform3D]).append(lod_xf)
				(c_lod1_col[ci] as Array[Color]).append(lod_tint * Color(0.94, 0.96, 0.94))
				(c_lod2_xf[ci] as Array[Transform3D]).append(lod_xf)
				(c_lod2_col[ci] as Array[Color]).append(lod_tint * Color(0.90, 0.94, 0.92))

			if register_col:
				var bkey := Vector2i(int(floor(x / BUCKET_SIZE)), int(floor(z / BUCKET_SIZE)))
				if not _spatial_buckets.has(bkey):
					_spatial_buckets[bkey] = []
				(_spatial_buckets[bkey] as Array).append({"p": Vector3(x, y + 2.2 * sy, z), "r": 0.44 * sc})
			total_tree_count += 1

	# Pre-build shared MultiMesh meshes for all 12 LOD0 archetypes + LOD1 + LOD2!
	var slot_meshes: Dictionary = {}
	for slot in SPECIES_SLOTS:
		var sk: String = str(slot[0])
		var aid: String = str(slot[1])
		var use_ic: bool = bool(slot[3])
		slot_meshes[sk] = PsxNatureLibrary.build_multimesh_mesh(aid, "foliage") if use_ic else PsxNatureLibrary.build_mesh(aid)

	var m_lod1 := ModularNatureKit.build_tree_lod1_mesh()
	var m_lod2 := ModularNatureKit.build_tree_lod2_billboard_mesh()

	for ci in range(chunk_count):
		var lod1_x: Array[Transform3D] = c_lod1_xf[ci]
		if lod1_x.is_empty():
			continue
		var chunk_node := Node3D.new()
		chunk_node.name = "ForestChunk_%d" % ci
		add_child(chunk_node)

		for slot in SPECIES_SLOTS:
			var sk: String = str(slot[0])
			var node_name: String = str(slot[2])
			var use_ic: bool = bool(slot[3])
			var xfs: Array[Transform3D] = slot_xf[sk][ci]
			if xfs.is_empty():
				continue
			var cols: Array[Color] = slot_col[sk][ci] if use_ic else ([] as Array[Color])
			var vis_e := 115.0 if sk == "sapling" else lod0_end
			ModularNatureKit.create_multimesh_layer(chunk_node, slot_meshes[sk], xfs, cols, node_name, 0.0, vis_e)

		ModularNatureKit.create_multimesh_layer(chunk_node, m_lod1, lod1_x, c_lod1_col[ci], "LOD1_SimpleTrees", lod0_end - 10.0, lod1_end)
		ModularNatureKit.create_multimesh_layer(chunk_node, m_lod2, c_lod2_xf[ci], c_lod2_col[ci], "LOD2_BillboardTrees", lod1_end - 15.0, lod2_end)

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
