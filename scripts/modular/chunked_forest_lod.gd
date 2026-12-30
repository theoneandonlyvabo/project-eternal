@tool
extends Node3D
class_name ChunkedForestLOD

# Reusable Rule-Based Multi-Species Forest & 2-Tier Spatial LOD System (3D -> DOOM 2D Y-Billboard!):
#   1. Grid Light-Competition Spacing: max 1 large tree per grid cell (zero trunk overlap!)
#   2. Hard Exclusion Masks: roads, water/river edges, steep cliffs, high alpine peaks
#   3. FastNoiseLite Forest Density Field: dense deep woods contrasted with natural open meadows
#   4. Soft Probabilistic Edge Thinning ("survival of the fittest"): gradual taper at borders & treelines
#   5. 12 distinct PSX low-poly 3D species silhouettes near the player (LOD0)
#   6. Fine spatial chunks (~95m x 90m) swapping cleanly to species-accurate DOOM-style Y-axis
#      camera-facing 2D sprite billboards (ONLY 2 tris/tree: Pine, Broadleaf/Birch, Dead!) in the
#      mid-far sweet spot before depth fog swallows them — plus hard radius chunk culling (`visible = false`)
#   7. Player-Centered Dynamic Trunk Physics Pool (64 colliders snapping smoothly within ~55m of player!)

@export var grid_cell_size: float = 7.4
@export var chunk_cols_x: int = 20
@export var chunk_cols_z: int = 14
@export var lod0_end: float = 48.0
@export var lod2_end: float = 192.0
@export var collider_pool_size: int = 64
@export var collider_update_step: float = 7.5

const BUCKET_SIZE: float = 36.0

# Species slot definitions: [slot_key, asset_id, node_name, use_foliage_colors, is_solid, billboard_kind]
const SPECIES_SLOTS := [
	["pine_a",       "pine_large_01",         "LOD0_PineCrowns",    true,  true,  "pine"],
	["pine_b",       "pine_large_02",         "LOD0_PineBroad",     true,  true,  "pine"],
	["frond",        "tree_frond_tall",       "LOD0_FrondConifers", true,  true,  "pine"],
	["oak_broad",    "tree_broadleaf_med_02", "LOD0_OakCrowns",     true,  true,  "oak"],
	["oak_cluster",  "tree_cluster_tall_02",  "LOD0_OakClusters",   true,  true,  "oak"],
	["oak_forked",   "tree_forked_01",        "LOD0_ForkedOaks",    true,  true,  "oak"],
	["oak_rugged",   "tree_rugged_tall",      "LOD0_RuggedOaks",    true,  true,  "oak"],
	["birch",        "tree_birch_01",         "LOD0_BirchCrowns",   true,  true,  "oak"],
	["dead_gnarled", "tree_dead_gnarled",     "LOD0_DeadGnarled",   false, true,  "dead"],
	["dead_tall",    "tree_dead_tall",        "LOD0_DeadTall",      false, true,  "dead"],
	["dead_forked",  "tree_dead_forked",      "LOD0_DeadForked",    false, true,  "dead"],
	["sapling",      "sapling_young_01",      "LOD0_Saplings",      true,  false, "none"],
]

var _target_node: Node3D = null
var _spatial_buckets: Dictionary = {} # Vector2i -> Array[Dictionary{p: Vector3, r: float}]
var _collider_body: StaticBody3D = null
var _collider_pool: Array[CollisionShape3D] = []
var _last_col_center: Vector2 = Vector2(999999.0, 999999.0)
var _chunk_records: Array[Dictionary] = []
var _sap_end: float = 42.0
var total_tree_count: int = 0
var visible_chunk_count: int = 0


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
	_chunk_records.clear()
	total_tree_count = 0
	visible_chunk_count = 0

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

	var bb_pine_xf: Array = []; var bb_pine_col: Array = []
	var bb_oak_xf: Array = [];  var bb_oak_col: Array = []
	var bb_dead_xf: Array = []; var bb_dead_col: Array = []
	var sh_xf: Array = []
	for _i in range(chunk_count):
		bb_pine_xf.append([] as Array[Transform3D]); bb_pine_col.append([] as Array[Color])
		bb_oak_xf.append([] as Array[Transform3D]);  bb_oak_col.append([] as Array[Color])
		bb_dead_xf.append([] as Array[Transform3D]); bb_dead_col.append([] as Array[Color])
		sh_xf.append([] as Array[Transform3D])

	var world_w := max_x - min_x
	var world_d := max_z - min_z
	var chunk_w := world_w / float(chunk_cols_x)
	var chunk_d := world_d / float(chunk_cols_z)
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
			var yaw := rng.randf_range(0.0, TAU)
			var rot := Basis(Vector3.UP, yaw)
			var y_ground := y_min - 0.24
			var xf := Transform3D(rot.scaled_local(Vector3(sc, sy, sc)), Vector3(x, y_ground, z))

			var ci_x := clampi(int(((x - min_x) / world_w) * float(chunk_cols_x)), 0, chunk_cols_x - 1)
			var ci_z := clampi(int(((z - min_z) / world_d) * float(chunk_cols_z)), 0, chunk_cols_z - 1)
			var ci := ci_z * chunk_cols_x + ci_x

			var sp_n := species_noise.get_noise_2d(x, z) * 0.5 + 0.5
			var slot_key := "pine_a"
			var bb_kind := "pine"
			var tint := Color(0.82, 0.94, 0.70)
			var lod_tint := Color(0.32, 0.46, 0.30)
			var register_lod := true
			var register_col := true

			# Biome-driven species selection across Wakeshore's storm-lashed Limgrave terrain
			# + Southern Graveyard Zone (Z >= 108, X in [-240..480]): sparse dead gnarled trees & greyish foliage!
			var in_graveyard := (z >= 108.0 and x >= -240.0 and x <= 480.0)
			var storm_dead_chance := 0.56 if in_graveyard else (0.20 if (y > 38.0 or slope_y < 0.86) else 0.055)
			if rng.randf() < storm_dead_chance:
				var dr := rng.randf()
				slot_key = "dead_gnarled" if dr < 0.45 else ("dead_tall" if dr < 0.78 else "dead_forked")
				bb_kind = "dead"
				lod_tint = Color(0.46, 0.44, 0.40) if in_graveyard else Color(0.54, 0.46, 0.38)
			elif d_raw < 0.35 and rng.randf() < 0.26:
				slot_key = "sapling"
				bb_kind = "none"
				sc *= 0.95
				xf = Transform3D(rot.scaled_local(Vector3(sc, sy, sc)), Vector3(x, y_min - 0.12, z))
				tint = Color(0.98, 1.08, 0.72) if rng.randf() < 0.65 else Color(1.36, 1.06, 0.42)
				register_lod = false
				register_col = false
			elif d_raw < 0.46 and y < 34.0 and rng.randf() < 0.52:
				slot_key = "birch"
				bb_kind = "oak"
				if rng.randf() < 0.68:
					tint = Color(1.56, 1.24, 0.46)
					lod_tint = Color(0.96, 0.78, 0.30)
				else:
					tint = Color(1.18, 1.20, 0.68)
					lod_tint = Color(0.68, 0.72, 0.42)
			elif y < 32.0 and sp_n > 0.42:
				bb_kind = "oak"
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
					tint = Color(1.54, 1.20, 0.44)
					lod_tint = Color(0.92, 0.72, 0.28)
				elif ocol < 0.54:
					tint = Color(1.30, 0.86, 0.36)
					lod_tint = Color(0.76, 0.52, 0.24)
				elif ocol < 0.80:
					tint = Color(0.96, 1.02, 0.52)
					lod_tint = Color(0.58, 0.64, 0.32)
				else:
					tint = Color(0.68, 0.82, 0.56)
					lod_tint = Color(0.42, 0.52, 0.34)
			else:
				bb_kind = "pine"
				var proll := rng.randf()
				if y < 22.0 and proll < 0.26:
					slot_key = "frond"
					tint = Color(0.56, 0.82, 0.60)
					lod_tint = Color(0.32, 0.48, 0.34)
				elif proll < 0.64:
					slot_key = "pine_a"
					tint = Color(0.54, 0.72, 0.52) if rng.randf() < 0.60 else Color(0.68, 0.84, 0.56)
					lod_tint = Color(0.28, 0.42, 0.28)
				else:
					slot_key = "pine_b"
					tint = Color(0.58, 0.76, 0.54) if rng.randf() < 0.58 else Color(0.74, 0.88, 0.58)
					lod_tint = Color(0.32, 0.46, 0.30)

			(slot_xf[slot_key][ci] as Array[Transform3D]).append(xf)
			(slot_col[slot_key][ci] as Array[Color]).append(tint)

			if register_lod:
				# Upright unrotated transform carrying exact scale (sx, sy) for DOOM Y-billboard shader!
				var lod_xf := Transform3D(Basis.IDENTITY.scaled(Vector3(sc * 0.90, sy * 0.90, sc * 0.90)), Vector3(x, y_ground + 0.05, z))
				match bb_kind:
					"pine":
						(bb_pine_xf[ci] as Array[Transform3D]).append(lod_xf)
						(bb_pine_col[ci] as Array[Color]).append(lod_tint)
					"dead":
						(bb_dead_xf[ci] as Array[Transform3D]).append(lod_xf)
						(bb_dead_col[ci] as Array[Color]).append(lod_tint)
					_:
						(bb_oak_xf[ci] as Array[Transform3D]).append(lod_xf)
						(bb_oak_col[ci] as Array[Color]).append(lod_tint)
				# Slope-aligned PSX ground contact shadow hex beneath each 3D tree trunk
				# (Coding Quests "Why is this tree floating?" — roots trees with 0 dynamic lights!)
				var hx_d: float = float(height_fn.call(x + 1.4, z)) - float(height_fn.call(x - 1.4, z))
				var hz_d: float = float(height_fn.call(x, z + 1.4)) - float(height_fn.call(x, z - 1.4))
				var g_up := Vector3(-hx_d, 2.8, -hz_d).normalized()
				var g_fwd := Vector3(sin(yaw), 0.0, cos(yaw))
				var g_right := g_up.cross(g_fwd)
				g_right = g_right.normalized() if g_right.length_squared() > 0.001 else Vector3.RIGHT
				var g_z := g_right.cross(g_up).normalized()
				var sh_rad := sc * (0.95 if bb_kind == "dead" else 1.55)
				var sh_b := Basis(g_right * sh_rad, g_up, g_z * sh_rad)
				(sh_xf[ci] as Array[Transform3D]).append(Transform3D(sh_b, Vector3(x, y_ground + 0.05, z)))

			if register_col:
				var bkey := Vector2i(int(floor(x / BUCKET_SIZE)), int(floor(z / BUCKET_SIZE)))
				if not _spatial_buckets.has(bkey):
					_spatial_buckets[bkey] = []
				(_spatial_buckets[bkey] as Array).append({"p": Vector3(x, y + 2.2 * sy, z), "r": 0.44 * sc})
			total_tree_count += 1

	# Pre-build shared LOD0 3D meshes + 3 species-accurate DOOM 2D Y-billboard meshes (2 tris each!)
	var slot_meshes: Dictionary = {}
	for slot in SPECIES_SLOTS:
		var sk: String = str(slot[0])
		var aid: String = str(slot[1])
		var use_ic: bool = bool(slot[3])
		slot_meshes[sk] = PsxNatureLibrary.build_multimesh_mesh(aid, "foliage") if use_ic else PsxNatureLibrary.build_mesh(aid)

	var m_bb_pine := ModularNatureKit.build_doom_billboard_mesh("pine", 2.55, 8.2, -0.18)
	var m_bb_oak := ModularNatureKit.build_doom_billboard_mesh("oak", 2.85, 8.4, -0.18)
	var m_bb_dead := ModularNatureKit.build_doom_billboard_mesh("dead", 2.35, 7.6, -0.18)
	var m_tree_shadow := _build_tree_contact_shadow_mesh()

	_sap_end = clampf(lod0_end * 0.85, 32.0, 95.0)
	for ci in range(chunk_count):
		var px_arr: Array[Transform3D] = bb_pine_xf[ci]
		var ox_arr: Array[Transform3D] = bb_oak_xf[ci]
		var dx_arr: Array[Transform3D] = bb_dead_xf[ci]
		var sap_arr: Array[Transform3D] = slot_xf["sapling"][ci]
		if px_arr.is_empty() and ox_arr.is_empty() and dx_arr.is_empty() and sap_arr.is_empty():
			continue

		# Compute tight world-space XZ bounding box of actual trees in this chunk (+4.5m crown pad)
		# so point-to-box distance guarantees EVERY close tree stays in full 3D with ZERO blind-spot gaps!
		var b_min_x := INF
		var b_max_x := -INF
		var b_min_z := INF
		var b_max_z := -INF
		for arr_ref: Array[Transform3D] in [px_arr, ox_arr, dx_arr, sap_arr]:
			for xf_t: Transform3D in arr_ref:
				b_min_x = minf(b_min_x, xf_t.origin.x)
				b_max_x = maxf(b_max_x, xf_t.origin.x)
				b_min_z = minf(b_min_z, xf_t.origin.z)
				b_max_z = maxf(b_max_z, xf_t.origin.z)
		var c_center := Vector2((b_min_x + b_max_x) * 0.5, (b_min_z + b_max_z) * 0.5)
		var c_half_x := (b_max_x - b_min_x) * 0.5 + 4.5
		var c_half_z := (b_max_z - b_min_z) * 0.5 + 4.5

		var chunk_node := Node3D.new()
		chunk_node.name = "ForestChunk_%d" % ci
		add_child(chunk_node)

		var lod0_group := Node3D.new()
		lod0_group.name = "LOD0_3DTrees"
		chunk_node.add_child(lod0_group)

		var sapling_group := Node3D.new()
		sapling_group.name = "LOD0_SaplingsGroup"
		chunk_node.add_child(sapling_group)

		var lod0_mmis: Array[MultiMeshInstance3D] = []
		var sapling_mmis: Array[MultiMeshInstance3D] = []
		var lod2_mmis: Array[MultiMeshInstance3D] = []

		# ZERO per-MultiMesh visibility_range (Godot measures AABB center, which culls close corner trees & creates 3D<->2D gaps!).
		# Instead apply_radius_culling() switches lod0_group <-> bb_group atomically per chunk via exact point-to-box distance!
		for slot in SPECIES_SLOTS:
			var sk: String = str(slot[0])
			var node_name: String = str(slot[2])
			var use_ic: bool = bool(slot[3])
			var xfs: Array[Transform3D] = slot_xf[sk][ci]
			if xfs.is_empty():
				continue
			var cols: Array[Color] = slot_col[sk][ci] if use_ic else ([] as Array[Color])
			var is_sap := (sk == "sapling")
			var target_grp := sapling_group if is_sap else lod0_group
			var mmi := ModularNatureKit.create_multimesh_layer(target_grp, slot_meshes[sk], xfs, cols, node_name, 0.0, 0.0)
			if is_sap:
				sapling_mmis.append(mmi)
			else:
				lod0_mmis.append(mmi)

		# Baked PSX ground contact shadow discs under nearby 3D tree trunks (hidden outside tree_3d_end!)
		var sh_arr: Array[Transform3D] = sh_xf[ci]
		if not sh_arr.is_empty():
			lod0_mmis.append(ModularNatureKit.create_multimesh_layer(lod0_group, m_tree_shadow, sh_arr, [] as Array[Color], "LOD0_TreeShadows", 0.0, 0.0))

		# Species-accurate DOOM-style Y-billboard 2D sprites (2 triangles per tree!)
		var bb_group := Node3D.new()
		bb_group.name = "LOD2_BillboardTrees"
		bb_group.visible = false
		chunk_node.add_child(bb_group)
		if not px_arr.is_empty():
			lod2_mmis.append(ModularNatureKit.create_multimesh_layer(bb_group, m_bb_pine, px_arr, bb_pine_col[ci], "LOD2_DoomPine", 0.0, 0.0))
		if not ox_arr.is_empty():
			lod2_mmis.append(ModularNatureKit.create_multimesh_layer(bb_group, m_bb_oak, ox_arr, bb_oak_col[ci], "LOD2_DoomBroadleaf", 0.0, 0.0))
		if not dx_arr.is_empty():
			lod2_mmis.append(ModularNatureKit.create_multimesh_layer(bb_group, m_bb_dead, dx_arr, bb_dead_col[ci], "LOD2_DoomDead", 0.0, 0.0))

		_chunk_records.append({
			"node": chunk_node,
			"lod0_group": lod0_group,
			"sapling_group": sapling_group,
			"bb_group": bb_group,
			"center": c_center,
			"half_x": c_half_x,
			"half_z": c_half_z,
			"is_3d": true,
			"lod0": lod0_mmis,
			"saplings": sapling_mmis,
			"lod2": lod2_mmis,
		})

	visible_chunk_count = _chunk_records.size()

	if not Engine.is_editor_hint():
		_init_collider_pool()
		if _target_node != null and is_instance_valid(_target_node):
			_refresh_collider_pool(Vector2(_target_node.global_position.x, _target_node.global_position.z))


func _build_tree_contact_shadow_mesh() -> Mesh:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.06
	cyl.height = 0.025
	cyl.radial_segments = 6
	cyl.rings = 0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.11, 0.14, 0.09)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	cyl.material = mat
	return cyl


func apply_graphics_preset(preset: Dictionary) -> void:
	lod0_end = float(preset.get("tree_3d_end", 48.0))
	lod2_end = float(preset.get("tree_2d_end", 192.0))
	_sap_end = clampf(lod0_end * 0.85, 32.0, 95.0)
	for rec: Dictionary in _chunk_records:
		rec["is_3d"] = true
		for mmi: MultiMeshInstance3D in rec["lod0"]:
			if is_instance_valid(mmi):
				mmi.visibility_range_begin = 0.0
				mmi.visibility_range_end = 0.0
		for mmi: MultiMeshInstance3D in rec["saplings"]:
			if is_instance_valid(mmi):
				mmi.visibility_range_begin = 0.0
				mmi.visibility_range_end = 0.0
		for mmi: MultiMeshInstance3D in rec["lod2"]:
			if is_instance_valid(mmi):
				mmi.visibility_range_begin = 0.0
				mmi.visibility_range_end = 0.0


func apply_radius_culling(center_xz: Vector2, render_radius: float) -> int:
	# Hard-cull entire forest chunks outside fog/render radius AND atomically swap LOD0 3D <-> LOD2 2D
	# using exact point-to-chunk-box distance with 6m hysteresis so close trees ALWAYS render in 3D,
	# distant trees ALWAYS render as 2-tri DOOM 2D sprites, and ZERO blind spots or overlap can ever occur!
	var max_r := minf(render_radius, lod2_end) + 12.0
	var r_sq := max_r * max_r
	var sap_r_sq := (_sap_end + 4.0) * (_sap_end + 4.0)
	var vis_n := 0
	for rec: Dictionary in _chunk_records:
		var ch_node: Node3D = rec["node"]
		if ch_node == null or not is_instance_valid(ch_node):
			continue
		var c: Vector2 = rec["center"]
		var hx: float = float(rec["half_x"])
		var hz: float = float(rec["half_z"])
		var dx := maxf(0.0, absf(center_xz.x - c.x) - hx)
		var dz := maxf(0.0, absf(center_xz.y - c.y) - hz)
		var d2 := dx * dx + dz * dz
		var show_chunk := d2 <= r_sq
		if ch_node.visible != show_chunk:
			ch_node.visible = show_chunk
		if show_chunk:
			vis_n += 1
			var was_3d := bool(rec.get("is_3d", true))
			var lim_3d := (lod0_end + 6.0) if was_3d else lod0_end
			var show_3d := d2 <= lim_3d * lim_3d
			rec["is_3d"] = show_3d
			var l0g: Node3D = rec["lod0_group"]
			if l0g != null and is_instance_valid(l0g) and l0g.visible != show_3d:
				l0g.visible = show_3d
			var bbg: Node3D = rec["bb_group"]
			var show_2d := not show_3d
			if bbg != null and is_instance_valid(bbg) and bbg.visible != show_2d:
				bbg.visible = show_2d
			var sapg: Node3D = rec.get("sapling_group", null) as Node3D
			var show_sap := d2 <= sap_r_sq
			if sapg != null and is_instance_valid(sapg) and sapg.visible != show_sap:
				sapg.visible = show_sap
	visible_chunk_count = vis_n
	return vis_n


func get_total_chunk_count() -> int:
	return _chunk_records.size()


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
