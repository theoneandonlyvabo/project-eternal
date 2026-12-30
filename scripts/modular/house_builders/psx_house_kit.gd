@tool
extends Object
class_name PsxHouseKit

# Shared Pure-PSX low-poly architecture & lived-in prop builder toolkit for all ETERNAFALL houses.
# Guarantees across all 8 house prefabs:
#   - 100% existing 64x64 / 64x128 Nearest textures via PsxTexturePalette (zero new texture files)
#   - Pure Gouraud per-vertex shading (SHADING_MODE_PER_VERTEX, SPECULAR_DISABLED, NEAREST)
#   - Zero real-time shadow maps (cast_shadow = OFF, light.shadow_enabled = false)
#   - Mandatory Sloped-Stair Rule (ModularStairs smooth sloped prisms, NEVER stacked box steps)
#   - Automatic lived_in vs. abandoned visual & prop-clutter adaptation

const DOOR_SCRIPT: Script = preload("res://scripts/world/interactable_door.gd")

static var _mat_cache: Dictionary = {}


static func clear_cache() -> void:
	_mat_cache.clear()


static func get_materials(abandoned: bool) -> Dictionary:
	var key := "abandoned" if abandoned else "lived_in"
	if _mat_cache.has(key):
		return _mat_cache[key] as Dictionary

	var d := 0.78 if abandoned else 1.0 # subtle weathering darkening when abandoned
	var mats := {
		# --- Masonry & Stone ---
		"cobble_base": PsxTexturePalette.make_psx_material(Color(1.06 * d, 1.04 * d, 1.00 * d), "cobblestone", 0.54),
		"stone_mossy": PsxTexturePalette.make_psx_material(Color(1.48 * d, 1.46 * d, 1.38 * d), "psx_mossy_cobble", 0.56),
		"stone_ashlar": PsxTexturePalette.make_psx_material(Color(1.44 * d, 1.42 * d, 1.36 * d), "psx_cracked_ashlar", 0.50),
		"stone_slate": PsxTexturePalette.make_psx_material(Color(1.22 * d, 1.24 * d, 1.28 * d), "psx_slate_bricks", 0.54),
		"brick_chimney": PsxTexturePalette.make_psx_material(Color(1.08 * d, 1.00 * d, 0.94 * d), "psx_dirty_brick", 0.56),
		"stone_flag": PsxTexturePalette.make_psx_material(Color(1.26 * d, 1.24 * d, 1.18 * d), "psx_mossy_flagstone", 0.50),

		# --- Plaster & Daub Walls ---
		"plaster_white": PsxTexturePalette.make_psx_material(Color(1.22 * d, 1.19 * d, 1.12 * d), "psx_damp_plaster", 0.44),
		"plaster_cracked": PsxTexturePalette.make_psx_material(Color(1.14 * d, 1.08 * d, 0.98 * d), "psx_cracked_plaster", 0.46),
		"daub_ochre": PsxTexturePalette.make_psx_material(Color(1.18 * d, 1.04 * d, 0.80 * d), "clay", 0.48),
		"daub_aged": PsxTexturePalette.make_psx_material(Color(1.08 * d, 0.98 * d, 0.78 * d), "psx_cracked_plaster", 0.46),

		# --- Timber, Planks & Bark ---
		"plank_weathered": PsxTexturePalette.make_psx_material(Color(1.08 * d, 1.02 * d, 0.94 * d), "psx_old_planks", 0.56),
		"plank_warm": PsxTexturePalette.make_psx_material(Color(0.96 * d, 0.88 * d, 0.78 * d), "wood_planks", 0.54),
		"plank_floor": PsxTexturePalette.make_psx_material(Color(0.94 * d, 0.86 * d, 0.76 * d), "psx_medieval_planks", 0.56),
		"plank_lake": PsxTexturePalette.make_psx_material(Color(1.02 * d, 0.92 * d, 0.78 * d), "psx_dirty_wood", 0.56),
		"plank_mossy": PsxTexturePalette.make_psx_material(Color(1.04 * d, 1.08 * d, 0.96 * d), "psx_mossy_wood", 0.54),
		"timber_dark": PsxTexturePalette.make_psx_material(Color(1.28 * d, 1.18 * d, 1.06 * d), "psx_dark_planks", 0.56),
		"timber_mid": PsxTexturePalette.make_psx_material(Color(1.12 * d, 1.02 * d, 0.92 * d), "psx_medieval_wood", 0.56),
		"timber_nordic": PsxTexturePalette.make_psx_material(Color(1.06 * d, 0.94 * d, 0.82 * d), "psx_derelict_wood", 0.56),
		"log_bark": PsxTexturePalette.make_psx_material(Color(1.02 * d, 0.94 * d, 0.84 * d), "ds_dark_bark", 0.58),

		# --- Roofs (Slate, Plank, Golden Thatch, Dried Grey Thatch) ---
		"roof_slate": PsxTexturePalette.make_psx_material(Color(0.88 * d, 0.90 * d, 0.94 * d), "roof", 0.54),
		"roof_plank": PsxTexturePalette.make_psx_material(Color(0.86 * d, 0.80 * d, 0.72 * d), "psx_old_planks", 0.48),
		"roof_plank_mossy": PsxTexturePalette.make_psx_material(Color(0.84 * d, 0.92 * d, 0.80 * d), "psx_mossy_wood", 0.48),
		"roof_thatch": PsxTexturePalette.make_psx_material(Color(1.06 * d, 0.98 * d, 0.84 * d), "psx_thatch", 0.52),
		"roof_thatch_dark": PsxTexturePalette.make_psx_material(Color(1.04 * d, 0.98 * d, 0.90 * d), "psx_thatch_dried", 0.52),

		# --- Stairs (Sloped-Stair Rule: uv1_triplanar = false!) ---
		"stair_stone": PsxTexturePalette.make_psx_stair_material(Color(0.92 * d, 0.92 * d, 0.88 * d), "psx_stair_stone"),
		"stair_wood": PsxTexturePalette.make_psx_stair_material(Color(0.76 * d, 0.62 * d, 0.46 * d), "psx_stair_stone"),
		"stair_brick": PsxTexturePalette.make_psx_stair_material(Color(0.92 * d, 0.86 * d, 0.80 * d), "psx_stair_bricks"),

		# --- Hero Props & Metals ---
		"door_medieval": PsxTexturePalette.make_psx_prop_material(Color(d, d, d), "door_medieval"),
		"crate": PsxTexturePalette.make_psx_prop_material(Color(0.96 * d, 0.94 * d, 0.90 * d), "crate_medieval"),
		"barrel": PsxTexturePalette.make_psx_prop_material(Color(0.96 * d, 0.94 * d, 0.90 * d), "barrel_medieval"),
		"chest": PsxTexturePalette.make_psx_prop_material(Color(0.96 * d, 0.94 * d, 0.90 * d), "chest_medieval"),
		"iron": PsxTexturePalette.make_psx_material(Color(1.28 * d, 1.32 * d, 1.40 * d), "psx_riveted_iron", 0.60),
		"brass": PsxTexturePalette.make_psx_material(Color(1.38 * d, 1.12 * d, 0.58 * d), "psx_riveted_iron", 0.62),
		"steel": PsxTexturePalette.make_psx_prop_material(Color(0.94 * d, 0.96 * d, 1.00 * d), "blade_steel"),
		"shield": PsxTexturePalette.make_psx_prop_material(Color(0.94 * d, 0.92 * d, 0.90 * d), "shield_kite"),
		"rope": PsxTexturePalette.make_psx_material(Color(1.06 * d, 0.98 * d, 0.84 * d), "cat_woven_rope", 0.72),

		# --- Cloth, Rugs, Sacks, Pottery, Books, Organic ---
		"rug_crimson": PsxTexturePalette.make_psx_material(Color(1.16 * d, 1.00 * d, 0.96 * d), "psx_ornate_rug", 0.52),
		"rug_woven": PsxTexturePalette.make_psx_material(Color(0.96 * d, 0.88 * d, 0.74 * d), "psx_jute", 0.65),
		"cloth_linen": PsxTexturePalette.make_psx_material(Color(1.02 * d, 0.98 * d, 0.90 * d), "psx_stained_linen", 0.62),
		"cloth_blue": PsxTexturePalette.make_psx_material(Color(0.84 * d, 0.92 * d, 1.10 * d), "psx_worn_curtain", 0.58),
		"cloth_red": PsxTexturePalette.make_psx_material(Color(1.18 * d, 0.58 * d, 0.54 * d), "tunic_cloth", 0.62),
		"cloth_green": PsxTexturePalette.make_psx_material(Color(0.68 * d, 0.88 * d, 0.68 * d), "tunic_cloth", 0.62),
		"cloth_hide": PsxTexturePalette.make_psx_material(Color(0.86 * d, 0.66 * d, 0.46 * d), "psx_jute", 0.60),
		"sack": PsxTexturePalette.make_psx_material(Color(1.02 * d, 0.92 * d, 0.76 * d), "psx_jute", 0.68),
		"terracotta": PsxTexturePalette.make_psx_material(Color(1.12 * d, 0.84 * d, 0.66 * d), "psx_terracotta", 0.64),
		"book_red": PsxTexturePalette.make_psx_material(Color(0.98 * d, 0.44 * d, 0.40 * d), "tunic_cloth", 0.80),
		"book_green": PsxTexturePalette.make_psx_material(Color(0.46 * d, 0.78 * d, 0.56 * d), "tunic_cloth", 0.80),
		"book_navy": PsxTexturePalette.make_psx_material(Color(0.48 * d, 0.56 * d, 0.88 * d), "tunic_cloth", 0.80),
		"paper": PsxTexturePalette.make_psx_material(Color(1.08 * d, 1.02 * d, 0.88 * d), "psx_stained_linen", 0.75),
		"foliage": PsxTexturePalette.make_psx_material(Color(0.76 * d, 0.92 * d, 0.66 * d), "leaves", 0.58),
		"dirt_mound": PsxTexturePalette.make_psx_material(Color(0.92 * d, 0.84 * d, 0.72 * d), "dirt", 0.50),
		"ash_dark": PsxTexturePalette.make_psx_material(Color(0.55, 0.55, 0.58), "psx_slate_bricks", 0.70),

		# --- Windows, Embers & Lantern Glow ---
		"window_pane": _make_window_mat(abandoned),
		"ember": _make_ember_mat(abandoned),
		"candle": _make_candle_mat(abandoned),
	}
	_mat_cache[key] = mats
	return mats


static func _make_window_mat(abandoned: bool) -> StandardMaterial3D:
	if abandoned:
		# Dark boarded/unlit shuttered window (lit Gouraud, opaque so culled interior is never exposed)
		return PsxTexturePalette.make_psx_prop_material(Color(0.28, 0.25, 0.22), "psx_dark_planks")
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = Color(1.0, 0.94, 0.82)
	mat.albedo_texture = PsxTexturePalette.get_texture("window_medieval")
	return mat


static func _make_ember_mat(abandoned: bool) -> StandardMaterial3D:
	if abandoned:
		return PsxTexturePalette.make_psx_material(Color(0.36, 0.34, 0.34), "psx_slate_bricks", 0.75)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = Color(1.0, 0.54, 0.16)
	mat.albedo_texture = PsxTexturePalette.get_texture("psx_dirty_brick")
	return mat


static func _make_candle_mat(abandoned: bool) -> StandardMaterial3D:
	if abandoned:
		return PsxTexturePalette.make_psx_material(Color(0.76, 0.72, 0.64), "psx_stained_linen", 0.80)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_color = Color(1.0, 0.88, 0.52)
	mat.albedo_texture = PsxTexturePalette.get_texture("psx_stained_linen")
	return mat


# ===========================================================================
# CORE LOW-POLY PRIMITIVES (ALL cast_shadow = OFF)
# ===========================================================================

static func mesh_box(
	parent: Node3D,
	pos: Vector3,
	sz: Vector3,
	mat: Material,
	rot: Vector3 = Vector3.ZERO,
	node_name: String = ""
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not node_name.is_empty():
		mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func static_box(
	parent: Node3D,
	pos: Vector3,
	sz: Vector3,
	mat: Material,
	rot: Vector3 = Vector3.ZERO,
	node_name: String = ""
) -> StaticBody3D:
	var sb := StaticBody3D.new()
	if not node_name.is_empty():
		sb.name = node_name
	sb.position = pos
	sb.rotation = rot
	parent.add_child(sb)
	mesh_box(sb, Vector3.ZERO, sz, mat)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)
	return sb


const PSX_MIN_HOUSE_CYL_RADIUS: float = 0.065


static func mesh_cyl(
	parent: Node3D,
	pos: Vector3,
	r_top: float,
	r_bot: float,
	h: float,
	mat: Material,
	segs: int = 8,
	rot: Vector3 = Vector3.ZERO,
	node_name: String = ""
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if not node_name.is_empty():
		mi.name = node_name
	var cm := CylinderMesh.new()
	cm.top_radius = maxf(r_top * 1.12, PSX_MIN_HOUSE_CYL_RADIUS) if r_top >= 0.004 else r_top
	cm.bottom_radius = maxf(r_bot * 1.12, PSX_MIN_HOUSE_CYL_RADIUS) if r_bot >= 0.004 else r_bot
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func static_cyl(
	parent: Node3D,
	pos: Vector3,
	r_top: float,
	r_bot: float,
	h: float,
	mat: Material,
	segs: int = 8,
	rot: Vector3 = Vector3.ZERO,
	node_name: String = ""
) -> StaticBody3D:
	var sb := StaticBody3D.new()
	if not node_name.is_empty():
		sb.name = node_name
	sb.position = pos
	sb.rotation = rot
	parent.add_child(sb)
	var eff_rt := maxf(r_top * 1.12, PSX_MIN_HOUSE_CYL_RADIUS) if r_top >= 0.004 else r_top
	var eff_rb := maxf(r_bot * 1.12, PSX_MIN_HOUSE_CYL_RADIUS) if r_bot >= 0.004 else r_bot
	mesh_cyl(sb, Vector3.ZERO, r_top, r_bot, h, mat, segs)
	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = maxf(eff_rt, eff_rb)
	cs.height = h
	col.shape = cs
	sb.add_child(col)
	return sb


static func add_point_light(
	parent: Node3D,
	pos: Vector3,
	col: Color,
	energy: float,
	radius: float,
	enabled: bool = true
) -> OmniLight3D:
	if not enabled:
		return null
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = radius
	l.shadow_enabled = false
	parent.add_child(l)
	return l


# ===========================================================================
# ARCHITECTURAL COMPONENTS (REAL HOUSE ANATOMY)
# ===========================================================================

static func build_gable_prism(
	parent: Node3D,
	base_pos: Vector3,
	span: float,
	height: float,
	thick: float,
	along_z: bool,
	mat: Material,
	with_collision: bool = false
) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hs := span * 0.5
	var ht := thick * 0.5
	var pts_front: Array[Vector3]
	var pts_back: Array[Vector3]
	if along_z:
		pts_front = [Vector3(ht, 0.0, -hs), Vector3(ht, 0.0, hs), Vector3(ht, height, 0.0)]
		pts_back = [Vector3(-ht, 0.0, -hs), Vector3(-ht, 0.0, hs), Vector3(-ht, height, 0.0)]
	else:
		pts_front = [Vector3(-hs, 0.0, ht), Vector3(hs, 0.0, ht), Vector3(0.0, height, ht)]
		pts_back = [Vector3(-hs, 0.0, -ht), Vector3(hs, 0.0, -ht), Vector3(0.0, height, -ht)]

	_tri_uv(st, pts_front[0], Vector2(0.0, 1.0), pts_front[1], Vector2(1.0, 1.0), pts_front[2], Vector2(0.5, 0.0))
	_tri_uv(st, pts_back[0], Vector2(0.0, 1.0), pts_back[2], Vector2(0.5, 0.0), pts_back[1], Vector2(1.0, 1.0))
	for i in range(3):
		var j := (i + 1) % 3
		_tri_uv(st, pts_front[i], Vector2(0.0, 0.0), pts_back[i], Vector2(1.0, 0.0), pts_back[j], Vector2(1.0, 1.0))
		_tri_uv(st, pts_front[i], Vector2(0.0, 0.0), pts_back[j], Vector2(1.0, 1.0), pts_front[j], Vector2(0.0, 1.0))

	var mesh := st.commit()
	mesh.surface_set_material(0, mat)

	if with_collision:
		var sb := StaticBody3D.new()
		sb.position = base_pos
		parent.add_child(sb)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sb.add_child(mi)
		var col := CollisionShape3D.new()
		col.shape = mesh.create_convex_shape(true, true)
		sb.add_child(col)
		return sb

	var mi2 := MeshInstance3D.new()
	mi2.mesh = mesh
	mi2.position = base_pos
	mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi2)
	return mi2


static func _tri_uv(st: SurfaceTool, a: Vector3, ua: Vector2, b: Vector3, ub: Vector2, c: Vector3, uc: Vector2) -> void:
	var n := (c - a).cross(b - a).normalized()
	st.set_normal(n); st.set_uv(ua); st.add_vertex(a)
	st.set_normal(n); st.set_uv(ub); st.add_vertex(b)
	st.set_normal(n); st.set_uv(uc); st.add_vertex(c)


static func build_gable_roof(
	parent: Node3D,
	center_eave: Vector3,
	length_along_ridge: float,
	span_across: float,
	ridge_height: float,
	eave_overhang: float,
	gable_overhang: float,
	roof_thick: float,
	ridge_along_x: bool,
	roof_mat: Material,
	trim_mat: Material,
	wall_gable_mat: Material,
	crossed_horns: bool = false,
	add_rafters: bool = true
) -> Node3D:
	# Builds a complete anatomically authentic pitched gable roof:
	#   - Both sloped roof planes with proper pitch angle & overhang
	#   - Gable triangular end walls
	#   - Ridge beam + bargeboards + optional crossed Nordic/medieval horn beams
	#   - Exposed underside rafters visible when inside!
	var rf := Node3D.new()
	rf.name = "GableRoof"
	rf.position = center_eave
	if not ridge_along_x:
		rf.rotation.y = PI * 0.5
	parent.add_child(rf)

	var half_span := span_across * 0.5
	var slope_angle := atan2(ridge_height, half_span)
	var slope_run := sqrt(half_span * half_span + ridge_height * ridge_height) + eave_overhang
	var total_len := length_along_ridge + gable_overhang * 2.0

	# Offset center of each roof slope so the upper edge meets cleanly at (0, ridge_height, 0)
	var slope_mid_dist := slope_run * 0.5 - (eave_overhang * 0.5)
	var z_off := (half_span + eave_overhang * cos(slope_angle)) * 0.5
	var y_off := ridge_height - (slope_run * 0.5) * sin(slope_angle) + roof_thick * 0.5 * cos(slope_angle)
	# Exact midpoint from ridge (0, ridge_height, 0) down along slope vector (0, -sin, +-cos)
	var mid_s := slope_run * 0.5
	var p_pos_z := Vector3(0.0, ridge_height - mid_s * sin(slope_angle) + roof_thick * 0.48, mid_s * cos(slope_angle))
	var p_neg_z := Vector3(0.0, ridge_height - mid_s * sin(slope_angle) + roof_thick * 0.48, -mid_s * cos(slope_angle))
	var _unused := slope_mid_dist + z_off + y_off

	static_box(rf, p_pos_z, Vector3(total_len, roof_thick, slope_run + 0.14), roof_mat, Vector3(slope_angle, 0.0, 0.0), "RoofSlopeFront")
	static_box(rf, p_neg_z, Vector3(total_len, roof_thick, slope_run + 0.14), roof_mat, Vector3(-slope_angle, 0.0, 0.0), "RoofSlopeBack")

	# Heavy timber ridge beam & cap
	mesh_box(rf, Vector3(0.0, ridge_height + roof_thick * 0.65, 0.0), Vector3(total_len + 0.24, 0.24, 0.26), trim_mat, Vector3.ZERO, "RidgeBeam")

	# Triangular gable walls closing both ends cleanly
	if wall_gable_mat != null:
		build_gable_prism(rf, Vector3(-length_along_ridge * 0.5, 0.0, 0.0), span_across, ridge_height, 0.26, true, wall_gable_mat, false)
		build_gable_prism(rf, Vector3(length_along_ridge * 0.5, 0.0, 0.0), span_across, ridge_height, 0.26, true, wall_gable_mat, false)

	# Gable bargeboards (angled fascia trim along both ends) + optional crossed Nordic horns
	for sx: float in [-1.0, 1.0]:
		var gx: float = sx * (total_len * 0.5 - 0.04)
		var horn_extra := 0.72 if crossed_horns else 0.0
		var b_len := slope_run + 0.22 + horn_extra
		var shift := (b_len * 0.5) - horn_extra
		var bf_pos := Vector3(gx, ridge_height - shift * sin(slope_angle) + roof_thick * 0.2, shift * cos(slope_angle))
		var bb_pos := Vector3(gx, ridge_height - shift * sin(slope_angle) + roof_thick * 0.2, -shift * cos(slope_angle))
		mesh_box(rf, bf_pos, Vector3(0.16, 0.24, b_len), trim_mat, Vector3(slope_angle, 0.0, 0.0))
		mesh_box(rf, bb_pos, Vector3(0.16, 0.24, b_len), trim_mat, Vector3(-slope_angle, 0.0, 0.0))

	# Underside exposed rafters / collar beams
	if add_rafters:
		var num_rafters := maxi(3, int(round(length_along_ridge / 1.9)))
		for ri in range(num_rafters):
			var t := float(ri) / float(maxi(1, num_rafters - 1))
			var rx := lerpf(-length_along_ridge * 0.44, length_along_ridge * 0.44, t)
			mesh_box(rf, Vector3(rx, 0.14, 0.0), Vector3(0.18, 0.20, span_across - 0.2), trim_mat)
			mesh_box(rf, Vector3(rx, ridge_height * 0.56, 0.0), Vector3(0.14, 0.16, span_across * 0.48), trim_mat)

	return rf


static func build_wall_segment(
	parent: Node3D,
	center: Vector3,
	length: float,
	height: float,
	thick: float,
	yaw: float,
	wall_mat: Material,
	openings: Array = []
) -> Node3D:
	# Builds a solid wall along local X in [-length/2, +length/2], Y in [0, height], thickness along Z.
	# Each opening in `openings` is a Dictionary: { "x": float, "w": float, "y0": float, "y1": float }
	# Automatically partitions wall strips & headers/sills with exact collision & zero z-fighting!
	var wnode := Node3D.new()
	wnode.position = center
	wnode.rotation.y = yaw
	parent.add_child(wnode)

	var sorted := openings.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["x"]) < float(b["x"]))

	var cursor := -length * 0.5
	var end_x := length * 0.5
	for op in sorted:
		var ox := float(op["x"])
		var ow := float(op["w"])
		var oy0 := clampf(float(op.get("y0", 0.0)), 0.0, height)
		var oy1 := clampf(float(op.get("y1", height)), oy0, height)
		var left_e := maxf(cursor, ox - ow * 0.5)
		var right_e := minf(end_x, ox + ow * 0.5)

		# Solid vertical strip before opening
		if left_e - cursor > 0.04:
			var sw := left_e - cursor
			static_box(wnode, Vector3(cursor + sw * 0.5, height * 0.5, 0.0), Vector3(sw, height, thick), wall_mat)

		# Sill below opening
		var actual_w := right_e - left_e
		if actual_w > 0.04:
			var mid_x := (left_e + right_e) * 0.5
			if oy0 > 0.04:
				static_box(wnode, Vector3(mid_x, oy0 * 0.5, 0.0), Vector3(actual_w, oy0, thick), wall_mat)
			# Header above opening
			var hdr_h := height - oy1
			if hdr_h > 0.04:
				static_box(wnode, Vector3(mid_x, oy1 + hdr_h * 0.5, 0.0), Vector3(actual_w, hdr_h, thick), wall_mat)

		cursor = maxf(cursor, right_e)

	if end_x - cursor > 0.04:
		var rem := end_x - cursor
		static_box(wnode, Vector3(cursor + rem * 0.5, height * 0.5, 0.0), Vector3(rem, height, thick), wall_mat)

	return wnode


static func build_window(
	parent: Node3D,
	pos: Vector3,
	yaw: float,
	w: float,
	h: float,
	m: Dictionary,
	abandoned: bool,
	with_shutters: bool = true,
	with_light_shaft: bool = true,
	with_hood: bool = false
) -> Node3D:
	# Recessed framed medieval window with opaque glass/shutter pane (hides culled interior cleanly!),
	# cross mullions, timber sill/lintel, optional hinged wooden shutters, optional dormer hood, and PsxLightShaft.
	var wf := Node3D.new()
	wf.name = "Window"
	wf.position = pos
	wf.rotation.y = yaw
	parent.add_child(wf)

	# Solid opaque pane (warm diamond-pane when lived_in, dark weathered wood when abandoned)
	mesh_box(wf, Vector3.ZERO, Vector3(w - 0.10, h - 0.10, 0.08), m["window_pane"])
	# Outer timber frame (lintel, proud sill, jambs)
	mesh_box(wf, Vector3(0.0, h * 0.5 + 0.05, 0.02), Vector3(w + 0.20, 0.14, 0.34), m["timber_dark"])
	mesh_box(wf, Vector3(0.0, -h * 0.5 - 0.05, 0.06), Vector3(w + 0.26, 0.14, 0.42), m["timber_dark"])
	mesh_box(wf, Vector3(-w * 0.5 - 0.04, 0.0, 0.02), Vector3(0.14, h + 0.06, 0.32), m["timber_dark"])
	mesh_box(wf, Vector3(w * 0.5 + 0.04, 0.0, 0.02), Vector3(0.14, h + 0.06, 0.32), m["timber_dark"])
	# Cross mullions
	mesh_box(wf, Vector3.ZERO, Vector3(0.065, h - 0.10, 0.15), m["timber_dark"])
	mesh_box(wf, Vector3(0.0, 0.06, 0.0), Vector3(w - 0.10, 0.065, 0.15), m["timber_dark"])

	if with_shutters:
		var sw := w * 0.46
		var sh := h - 0.08
		if abandoned:
			# One shutter slammed crooked/askew, one hanging ajar
			mesh_box(wf, Vector3(-w * 0.24, -0.02, 0.16), Vector3(sw, sh, 0.06), m["timber_mid"], Vector3(0.0, 0.12, -0.09))
			mesh_box(wf, Vector3(w * 0.5 + sw * 0.44, -0.04, 0.22), Vector3(sw, sh, 0.06), m["timber_mid"], Vector3(0.0, -0.58, 0.06))
		else:
			# Open wooden shutters flanking window neatly
			mesh_box(wf, Vector3(-w * 0.5 - sw * 0.52, 0.0, 0.16), Vector3(sw, sh, 0.06), m["timber_mid"], Vector3(0.0, 0.16, 0.0))
			mesh_box(wf, Vector3(w * 0.5 + sw * 0.52, 0.0, 0.16), Vector3(sw, sh, 0.06), m["timber_mid"], Vector3(0.0, -0.16, 0.0))

	if with_hood:
		# Projecting timber window rooflet / bay hood (signature of Medieval House #2, #10, #35)
		mesh_box(wf, Vector3(0.0, h * 0.5 + 0.34, 0.36), Vector3(w + 0.48, 0.12, 0.78), m["roof_plank"], Vector3(0.38, 0.0, 0.0))
		mesh_box(wf, Vector3(-w * 0.52, h * 0.5 - 0.14, 0.28), Vector3(0.10, 0.42, 0.10), m["timber_dark"], Vector3(0.55, 0.0, 0.0))
		mesh_box(wf, Vector3(w * 0.52, h * 0.5 - 0.14, 0.28), Vector3(0.10, 0.42, 0.10), m["timber_dark"], Vector3(0.55, 0.0, 0.0))

	if with_light_shaft and not abandoned:
		var beam := PsxLightShaft.new()
		beam.name = "WindowLightShaft"
		beam.shaft_shape = "frustum"
		beam.light_color = Color(1.0, 0.78, 0.42, 1.0)
		beam.beam_alpha = 0.14
		beam.length = 2.2
		beam.top_size = Vector2(w - 0.18, h - 0.20)
		beam.bottom_size = Vector2(w * 1.40, h * 1.25)
		beam.spawn_dust_motes = false
		beam.position = Vector3(0.0, 0.0, 0.12)
		beam.rotation = Vector3(-1.12, 0.0, 0.0)
		wf.add_child(beam)

	return wf


static func build_hinged_door(
	parent: Node3D,
	door_center_bottom: Vector3,
	yaw: float,
	door_w: float,
	door_h: float,
	m: Dictionary,
	open_angle_deg: float = 138.0,
	node_name: String = "ExteriorDoor"
) -> Node3D:
	# Builds a real framed doorway + InteractableDoor swinging cleanly from left jamb.
	# Facing +Z in local frame (outward); opens inward (-Z) with open_angle_deg > 0.
	var holder := Node3D.new()
	holder.name = node_name + "Frame"
	holder.position = door_center_bottom
	holder.rotation.y = yaw
	parent.add_child(holder)

	# Heavy timber jambs, lintel & threshold sill
	mesh_box(holder, Vector3(-door_w * 0.5 - 0.06, door_h * 0.5, 0.0), Vector3(0.14, door_h + 0.08, 0.36), m["timber_dark"])
	mesh_box(holder, Vector3(door_w * 0.5 + 0.06, door_h * 0.5, 0.0), Vector3(0.14, door_h + 0.08, 0.36), m["timber_dark"])
	mesh_box(holder, Vector3(0.0, door_h + 0.07, 0.0), Vector3(door_w + 0.32, 0.16, 0.38), m["timber_dark"])
	mesh_box(holder, Vector3(0.0, 0.03, 0.0), Vector3(door_w + 0.14, 0.06, 0.36), m["stone_ashlar"])

	# Hinged door pivot at left jamb (-door_w/2, 0, 0)
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = Vector3(-door_w * 0.5 + 0.02, 0.0, 0.0)
	pivot.set_script(DOOR_SCRIPT)
	pivot.set("open_angle_deg", open_angle_deg)
	pivot.set("interact_offset", Vector3(door_w * 0.5, door_h * 0.45, 0.0))
	holder.add_child(pivot)

	var body := StaticBody3D.new()
	body.name = "DoorPanelBody"
	body.position = Vector3(door_w * 0.5 - 0.02, door_h * 0.5, 0.0)
	pivot.add_child(body)

	var panel_w := door_w - 0.06
	var panel_h := door_h - 0.04
	mesh_box(body, Vector3.ZERO, Vector3(panel_w, panel_h, 0.10), m["door_medieval"])
	# Brass ring handles on both faces
	mesh_box(body, Vector3(panel_w * 0.30, -0.06, 0.08), Vector3(0.08, 0.11, 0.06), m["brass"])
	mesh_box(body, Vector3(panel_w * 0.30, -0.06, -0.08), Vector3(0.08, 0.11, 0.06), m["brass"])

	var dcol := CollisionShape3D.new()
	var dshape := BoxShape3D.new()
	dshape.size = Vector3(panel_w, panel_h, 0.14)
	dcol.shape = dshape
	body.add_child(dcol)

	return pivot


static func build_sloped_stair(
	parent: Node3D,
	low_pos: Vector3,
	high_pos: Vector3,
	width: float,
	visual_steps: int,
	tread_mat: Material,
	side_mat: Material,
	base_drop: float = 0.65,
	with_wood_rails: bool = false,
	rail_mat: Material = null,
	node_name: String = "SlopedStairs"
) -> StaticBody3D:
	# Mandatory Sloped-Stair Rule wrapper around ModularStairs.build_sloped_stair_between
	var sb := ModularStairs.build_sloped_stair_between(
		parent, low_pos, high_pos, width, visual_steps, tread_mat, side_mat, base_drop, 8.0, 1.0, node_name
	)
	if with_wood_rails and rail_mat != null:
		var delta := high_pos - low_pos
		var horiz := Vector2(delta.x, delta.z).length()
		var slope_len := sqrt(horiz * horiz + delta.y * delta.y)
		var pitch := atan2(delta.y, maxf(0.25, horiz))
		var hw := width * 0.5 + 0.06
		for sx in [-hw, hw]:
			# Bottom & top newel posts + angled handrail along -Z in sb's local frame
			mesh_box(sb, Vector3(sx, 0.55, 0.0), Vector3(0.12, 1.10, 0.12), rail_mat)
			mesh_box(sb, Vector3(sx, delta.y + 0.55, -horiz), Vector3(0.12, 1.10, 0.12), rail_mat)
			mesh_box(sb, Vector3(sx, delta.y * 0.5 + 0.98, -horiz * 0.5), Vector3(0.10, 0.10, slope_len + 0.14), rail_mat, Vector3(pitch, 0.0, 0.0))
			mesh_box(sb, Vector3(sx, delta.y * 0.5 + 0.52, -horiz * 0.5), Vector3(0.08, 0.08, slope_len + 0.10), rail_mat, Vector3(pitch, 0.0, 0.0))
	return sb


static func build_timber_frame_face(
	parent: Node3D,
	center_bottom: Vector3,
	width: float,
	height: float,
	yaw: float,
	mat: Material,
	bay_count: int = 3,
	with_mid_rail: bool = true,
	with_x_braces: bool = false,
	beam_thick: float = 0.16,
	relief: float = 0.06,
	openings: Array = [],
	apron_height: float = 1.02
) -> Node3D:
	# Opening-aware half-timber structural framing along a wall face centered at center_bottom, facing +Z.
	# Automatically skips/breaks studs, mid-rails, and X-braces around windows & doors so beams NEVER
	# cut across glass panes or doorways! When with_x_braces=true, places crisp Tudor X-braces in the
	# lower apron (y in [0, apron_height]) and in solid bays without openings (matching Refs #2, #5, #10, #25, #35).
	var fr := Node3D.new()
	fr.position = center_bottom
	fr.rotation.y = yaw
	parent.add_child(fr)

	var bt := beam_thick
	var z := relief * 0.5
	# Top wall-plate beam (always continuous)
	mesh_box(fr, Vector3(0.0, height - bt * 0.5, z), Vector3(width + bt, bt, relief + 0.06), mat)

	# Bottom sill beam (breaks cleanly around floor-level doorways where y0 <= 0.05)
	_add_broken_horizontal_rail(fr, width, bt * 0.5, bt, relief + 0.06, z, mat, openings, 0.0, bt)

	# Mid/sill rail at apron_height (or height * 0.5 when apron_height <= 0)
	var rail_y := apron_height if with_x_braces else (height * 0.48)
	if with_mid_rail:
		_add_broken_horizontal_rail(fr, width, rail_y, bt * 0.82, relief + 0.04, z, mat, openings, rail_y - bt * 0.5, rail_y + bt * 0.5)

	# Vertical studs (always keep corner posts; skip interior studs colliding with any opening!)
	var bays := maxi(1, bay_count)
	var step := width / float(bays)
	for i in range(bays + 1):
		var px := -width * 0.5 + float(i) * step
		var is_corner := (i == 0 or i == bays)
		if not is_corner and _x_hits_opening(px, openings, 0.14):
			continue
		mesh_box(fr, Vector3(px, height * 0.5, z), Vector3(bt, height, relief + 0.06), mat)

	# Diagonal X-braces in the lower apron band [0 .. apron_height] (never colliding with doors!)
	if with_x_braces:
		var diag_h := clampf(apron_height, 0.75, height * 0.5)
		var diag_y := diag_h * 0.5
		var diag_len := sqrt(step * step + diag_h * diag_h) * 0.90
		var ang := atan2(diag_h, step)
		for i in range(bays):
			var x0 := -width * 0.5 + float(i) * step
			var x1 := x0 + step
			var cx := (x0 + x1) * 0.5
			if _rect_hits_opening(x0 + 0.08, x1 - 0.08, 0.08, diag_h - 0.08, openings):
				continue
			mesh_box(fr, Vector3(cx, diag_y, z), Vector3(diag_len, bt * 0.62, relief + 0.02), mat, Vector3(0.0, 0.0, ang))
			mesh_box(fr, Vector3(cx, diag_y, z), Vector3(diag_len, bt * 0.62, relief + 0.02), mat, Vector3(0.0, 0.0, -ang))

	return fr


static func _x_hits_opening(x: float, openings: Array, margin: float) -> bool:
	for op in openings:
		var ox := float(op["x"])
		var hw := float(op["w"]) * 0.5 + margin
		if x > ox - hw and x < ox + hw:
			return true
	return false


static func _rect_hits_opening(x0: float, x1: float, y0: float, y1: float, openings: Array) -> bool:
	for op in openings:
		var ox := float(op["x"])
		var hw := float(op["w"]) * 0.5
		var oy0 := float(op.get("y0", 0.0))
		var oy1 := float(op.get("y1", 2.4))
		if x1 > ox - hw and x0 < ox + hw and y1 > oy0 and y0 < oy1:
			return true
	return false


static func _add_broken_horizontal_rail(
	parent: Node3D,
	width: float,
	rail_y: float,
	rail_h: float,
	depth: float,
	z: float,
	mat: Material,
	openings: Array,
	band_y0: float,
	band_y1: float
) -> void:
	var blocked: Array = []
	for op in openings:
		var oy0 := float(op.get("y0", 0.0))
		var oy1 := float(op.get("y1", 2.4))
		if oy1 > band_y0 + 0.04 and oy0 < band_y1 - 0.04:
			var ox := float(op["x"])
			var hw := float(op["w"]) * 0.5 + 0.06
			blocked.append([ox - hw, ox + hw])
	blocked.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var cursor := -width * 0.5
	var end_x := width * 0.5
	for b in blocked:
		var bx0 := maxf(cursor, float(b[0]))
		var bx1 := minf(end_x, float(b[1]))
		if bx0 - cursor > 0.08:
			var sw := bx0 - cursor
			mesh_box(parent, Vector3(cursor + sw * 0.5, rail_y, z), Vector3(sw, rail_h, depth), mat)
		cursor = maxf(cursor, bx1)
	if end_x - cursor > 0.08:
		var rem := end_x - cursor
		mesh_box(parent, Vector3(cursor + rem * 0.5, rail_y, z), Vector3(rem, rail_h, depth), mat)


static func build_fence_run(
	parent: Node3D,
	a: Vector3,
	b: Vector3,
	mat: Material,
	height: float = 1.05,
	style: String = "rustic",
	with_collision: bool = true
) -> Node3D:
	# styles: "rustic" (2-3 horizontal timber rails), "picket" (medieval vertical slats), "heavy_dock" (thick pier railing)
	var delta := b - a
	var length := delta.length()
	if length < 0.15:
		return null
	var mid := (a + b) * 0.5
	var yaw := atan2(delta.x, delta.z)
	var run := Node3D.new()
	run.position = mid
	run.rotation.y = yaw
	parent.add_child(run)

	var post_spacing := 1.75 if style == "heavy_dock" else 1.65
	var posts := maxi(2, int(ceil(length / post_spacing)) + 1)
	var pw := 0.18 if style == "heavy_dock" else 0.13
	for i in range(posts):
		var t := float(i) / float(posts - 1)
		var pz := lerpf(-length * 0.5, length * 0.5, t)
		mesh_box(run, Vector3(0.0, height * 0.5 - 0.15, pz), Vector3(pw, height + 0.30, pw), mat)

	if style == "picket":
		mesh_box(run, Vector3(0.0, height * 0.28, 0.0), Vector3(0.07, 0.09, length), mat)
		mesh_box(run, Vector3(0.0, height * 0.78, 0.0), Vector3(0.07, 0.09, length), mat)
		var slats := maxi(3, int(length / 0.24))
		for s in range(slats):
			var pz := -length * 0.5 + (float(s) + 0.5) * (length / float(slats))
			var h_var := height * (0.94 + float((s * 7) % 3) * 0.04)
			mesh_box(run, Vector3(0.04, h_var * 0.5, pz), Vector3(0.045, h_var, 0.13), mat)
	elif style == "heavy_dock":
		mesh_box(run, Vector3(0.0, height * 0.90, 0.0), Vector3(0.16, 0.14, length + 0.08), mat)
		mesh_box(run, Vector3(0.0, height * 0.48, 0.0), Vector3(0.11, 0.12, length), mat)
	else:
		mesh_box(run, Vector3(0.0, height * 0.84, 0.0), Vector3(0.08, 0.10, length), mat)
		mesh_box(run, Vector3(0.0, height * 0.48, 0.0), Vector3(0.08, 0.09, length), mat)
		mesh_box(run, Vector3(0.0, height * 0.20, 0.0), Vector3(0.08, 0.08, length), mat)

	if with_collision:
		var sb := StaticBody3D.new()
		sb.position = Vector3(0.0, height * 0.5, 0.0)
		run.add_child(sb)
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.20, height, length)
		col.shape = bs
		sb.add_child(col)

	return run


static func build_lattice_crawlspace(
	parent: Node3D,
	a: Vector3,
	b: Vector3,
	height: float,
	mat: Material
) -> Node3D:
	# Criss-cross wooden under-deck lattice (signature of Raised Wattle-and-Daub Houses #6, #8, #27, #28)
	var delta := b - a
	var length := delta.length()
	if length < 0.2:
		return null
	var mid := (a + b) * 0.5
	var yaw := atan2(delta.x, delta.z)
	var node := Node3D.new()
	node.position = mid
	node.rotation.y = yaw
	parent.add_child(node)

	mesh_box(node, Vector3(0.0, height - 0.06, 0.0), Vector3(0.12, 0.12, length), mat)
	mesh_box(node, Vector3(0.0, 0.06, 0.0), Vector3(0.12, 0.12, length), mat)
	var cells := maxi(2, int(round(length / 0.72)))
	var step := length / float(cells)
	var diag_len := sqrt(step * step + height * height) * 0.94
	var ang := atan2(height, step)
	for i in range(cells):
		var cz := -length * 0.5 + (float(i) + 0.5) * step
		mesh_box(node, Vector3(0.0, height * 0.5, cz), Vector3(0.06, 0.08, diag_len), mat, Vector3(ang, 0.0, 0.0))
		mesh_box(node, Vector3(0.0, height * 0.5, cz), Vector3(0.06, 0.08, diag_len), mat, Vector3(-ang, 0.0, 0.0))
	return node


static func build_stone_hearth(
	parent: Node3D,
	pos: Vector3,
	yaw: float,
	m: Dictionary,
	abandoned: bool,
	enable_lights: bool,
	scale_w: float = 1.0
) -> Node3D:
	# Interior stone fireplace / hearth facing +Z in local space
	var hr := Node3D.new()
	hr.name = "StoneHearth"
	hr.position = pos
	hr.rotation.y = yaw
	parent.add_child(hr)

	var w := 2.1 * scale_w
	static_box(hr, Vector3(0.0, 0.12, 0.0), Vector3(w, 0.24, 1.05), m["stone_mossy"])
	static_box(hr, Vector3(-w * 0.38, 0.88, -0.06), Vector3(0.46, 1.32, 0.82), m["stone_ashlar"])
	static_box(hr, Vector3(w * 0.38, 0.88, -0.06), Vector3(0.46, 1.32, 0.82), m["stone_ashlar"])
	static_box(hr, Vector3(0.0, 0.88, -0.40), Vector3(w * 0.65, 1.32, 0.18), m["stone_slate"])
	static_box(hr, Vector3(0.0, 1.66, 0.04), Vector3(w + 0.24, 0.24, 1.08), m["timber_dark"])
	static_box(hr, Vector3(0.0, 2.55, -0.14), Vector3(w * 0.78, 1.60, 0.72), m["stone_mossy"])
	# Firewood logs & embers/ash
	mesh_cyl(hr, Vector3(-0.14, 0.32, 0.04), 0.09, 0.09, 0.75, m["log_bark"], 6, Vector3(0.0, 0.3, PI * 0.5))
	mesh_cyl(hr, Vector3(0.14, 0.36, -0.04), 0.08, 0.08, 0.70, m["log_bark"], 6, Vector3(0.0, -0.35, PI * 0.5))
	mesh_box(hr, Vector3(0.0, 0.30, 0.0), Vector3(w * 0.42, 0.18, 0.46), m["ember"])
	# Iron kettle / pot hanging or resting by hearth
	mesh_cyl(hr, Vector3(-0.22, 0.52, 0.12), 0.16, 0.20, 0.26, m["iron"], 7)
	# Mantel clutter (mug + candle)
	mesh_cyl(hr, Vector3(w * 0.28, 1.86, 0.26), 0.06, 0.07, 0.16, m["terracotta"], 6)
	mesh_box(hr, Vector3(-w * 0.28, 1.88, 0.24), Vector3(0.06, 0.20, 0.06), m["candle"])

	if not abandoned and enable_lights:
		add_point_light(hr, Vector3(0.0, 0.78, 0.55), Color(1.0, 0.56, 0.20), 2.3, 7.2, true)

	return hr


# ===========================================================================
# LIVED-IN INTERIOR & EXTERIOR STORYTELLING PROPS ("BERISI DAN GA HAMPA")
# ===========================================================================

static func prop_table(
	parent: Node3D,
	pos: Vector3,
	yaw: float,
	m: Dictionary,
	abandoned: bool,
	length: float = 1.85,
	width: float = 0.98,
	clutter: String = "meal"
) -> Node3D:
	var tb := Node3D.new()
	tb.position = pos
	tb.rotation.y = yaw
	if abandoned:
		tb.rotation.y += 0.14
	parent.add_child(tb)

	static_box(tb, Vector3(0.0, 0.78, 0.0), Vector3(length, 0.10, width), m["timber_mid"])
	var lx := length * 0.5 - 0.14
	var lz := width * 0.5 - 0.12
	for sx in [-lx, lx]:
		for sz in [-lz, lz]:
			mesh_box(tb, Vector3(sx, 0.38, sz), Vector3(0.10, 0.76, 0.10), m["timber_dark"])
	mesh_box(tb, Vector3(0.0, 0.24, 0.0), Vector3(length - 0.32, 0.08, 0.08), m["timber_dark"])

	if clutter == "meal":
		mesh_cyl(tb, Vector3(-0.36, 0.87, 0.12), 0.16, 0.12, 0.06, m["terracotta"], 7)
		mesh_cyl(tb, Vector3(0.22, 0.92, -0.14), 0.06, 0.07, 0.18, m["brass"], 6)
		mesh_box(tb, Vector3(0.44, 0.92, 0.10), Vector3(0.06, 0.18, 0.06), m["candle"])
		mesh_box(tb, Vector3(-0.08, 0.86, -0.16), Vector3(0.28, 0.07, 0.18), m["plank_warm"])
	elif clutter == "ledger":
		mesh_box(tb, Vector3(-0.24, 0.86, 0.05), Vector3(0.42, 0.05, 0.30), m["paper"])
		mesh_box(tb, Vector3(0.30, 0.88, -0.10), Vector3(0.26, 0.10, 0.20), m["book_red"])
		mesh_box(tb, Vector3(0.32, 0.96, -0.08), Vector3(0.22, 0.07, 0.18), m["book_navy"])
		mesh_box(tb, Vector3(-0.52, 0.93, -0.18), Vector3(0.06, 0.20, 0.06), m["candle"])
	elif clutter == "craft":
		mesh_box(tb, Vector3(-0.28, 0.85, 0.02), Vector3(0.56, 0.04, 0.42), m["cloth_hide"])
		mesh_box(tb, Vector3(0.38, 0.87, 0.10), Vector3(0.34, 0.04, 0.08), m["steel"], Vector3(0.0, 0.35, 0.0))
		mesh_cyl(tb, Vector3(0.44, 0.92, -0.18), 0.09, 0.10, 0.18, m["terracotta"], 6)
	elif clutter == "fish":
		mesh_box(tb, Vector3(-0.22, 0.86, 0.04), Vector3(0.62, 0.06, 0.36), m["plank_weathered"])
		mesh_box(tb, Vector3(0.32, 0.87, -0.08), Vector3(0.32, 0.04, 0.09), m["steel"], Vector3(0.0, -0.4, 0.0))
		mesh_cyl(tb, Vector3(0.45, 0.95, 0.16), 0.14, 0.12, 0.24, m["barrel"], 7)

	return tb


static func prop_chair(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary, abandoned: bool, topple: bool = false) -> Node3D:
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation.y = yaw
	if abandoned and topple:
		ch.position.y += 0.24
		ch.rotation.x = 1.48
		ch.rotation.y += 0.45
	parent.add_child(ch)

	static_box(ch, Vector3(0.0, 0.46, 0.0), Vector3(0.50, 0.08, 0.50), m["timber_mid"])
	static_box(ch, Vector3(0.0, 0.84, -0.21), Vector3(0.50, 0.68, 0.08), m["timber_mid"])
	for lx in [-0.19, 0.19]:
		for lz in [-0.19, 0.19]:
			mesh_box(ch, Vector3(lx, 0.22, lz), Vector3(0.07, 0.44, 0.07), m["timber_dark"])
	return ch


static func prop_bench(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary, length: float = 1.65, abandoned: bool = false) -> Node3D:
	var bn := Node3D.new()
	bn.position = pos
	bn.rotation.y = yaw + (0.12 if abandoned else 0.0)
	parent.add_child(bn)
	static_box(bn, Vector3(0.0, 0.44, 0.0), Vector3(length, 0.09, 0.44), m["timber_mid"])
	mesh_box(bn, Vector3(-length * 0.38, 0.21, 0.0), Vector3(0.10, 0.42, 0.36), m["timber_dark"])
	mesh_box(bn, Vector3(length * 0.38, 0.21, 0.0), Vector3(0.10, 0.42, 0.36), m["timber_dark"])
	return bn


static func prop_stool(parent: Node3D, pos: Vector3, m: Dictionary, abandoned: bool = false) -> Node3D:
	var st := Node3D.new()
	st.position = pos
	if abandoned:
		st.position.y += 0.18
		st.rotation = Vector3(1.52, 0.6, 0.2)
	parent.add_child(st)
	mesh_cyl(st, Vector3(0.0, 0.42, 0.0), 0.20, 0.20, 0.07, m["timber_mid"], 7)
	for a in [0.0, 2.094, 4.188]:
		mesh_box(st, Vector3(cos(a) * 0.12, 0.20, sin(a) * 0.12), Vector3(0.06, 0.40, 0.06), m["timber_dark"])
	return st


static func prop_bed(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary, tier: String = "timber") -> Node3D:
	# tiers: "straw" (humble cot), "timber" (standard peasant/town bed), "noble" (canopy/rich bed)
	var bd := Node3D.new()
	bd.position = pos
	bd.rotation.y = yaw
	parent.add_child(bd)

	var bw := 1.15 if tier == "straw" else (1.42 if tier == "timber" else 1.78)
	var bl := 2.05 if tier == "straw" else 2.22
	static_box(bd, Vector3(0.0, 0.24, 0.0), Vector3(bw, 0.28, bl), m["timber_dark"])
	if tier == "straw":
		mesh_box(bd, Vector3(0.0, 0.44, 0.04), Vector3(bw - 0.10, 0.18, bl - 0.14), m["roof_thatch"])
		mesh_box(bd, Vector3(0.0, 0.51, 0.28), Vector3(bw - 0.08, 0.12, bl * 0.56), m["cloth_hide"])
		mesh_box(bd, Vector3(0.0, 0.56, -bl * 0.34), Vector3(bw * 0.65, 0.14, 0.36), m["sack"])
	else:
		mesh_box(bd, Vector3(0.0, 0.46, 0.04), Vector3(bw - 0.10, 0.22, bl - 0.14), m["cloth_linen"])
		var blanket_mat: Material = m["cloth_red"] if tier == "noble" else m["cloth_blue"]
		mesh_box(bd, Vector3(0.0, 0.52, 0.28), Vector3(bw - 0.04, 0.20, bl * 0.62), blanket_mat)
		mesh_box(bd, Vector3(0.0, 0.64, -bl * 0.34), Vector3(bw * 0.70, 0.16, 0.40), m["cloth_linen"])
		static_box(bd, Vector3(0.0, 0.66, -bl * 0.5), Vector3(bw + 0.06, 1.10, 0.12), m["timber_mid"])
		mesh_box(bd, Vector3(0.0, 0.42, bl * 0.5), Vector3(bw + 0.06, 0.62, 0.10), m["timber_mid"])
	if tier == "noble":
		for px in [-bw * 0.5, bw * 0.5]:
			for pz in [-bl * 0.5, bl * 0.5]:
				mesh_box(bd, Vector3(px, 1.15, pz), Vector3(0.11, 2.28, 0.11), m["timber_dark"])
		mesh_box(bd, Vector3(0.0, 2.24, 0.0), Vector3(bw + 0.12, 0.10, bl + 0.12), m["cloth_red"])
	return bd


static func prop_bookshelf(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary, width: float = 1.65) -> Node3D:
	# ONLY use in literate/town/merchant/manor houses (never in poor shepherd/woodcutter huts!)
	var bs := Node3D.new()
	bs.position = pos
	bs.rotation.y = yaw
	parent.add_child(bs)
	static_box(bs, Vector3(0.0, 1.12, 0.0), Vector3(width, 2.24, 0.46), m["timber_mid"])
	var b_mats := [m["book_red"], m["book_green"], m["book_navy"]]
	var count := maxi(4, int((width - 0.26) / 0.22))
	for sy: float in [0.46, 1.00, 1.54, 2.00]:
		mesh_box(bs, Vector3(0.0, sy - 0.12, 0.05), Vector3(width - 0.12, 0.06, 0.38), m["timber_dark"])
		for bi in range(count):
			var bx := -(float(count - 1) * 0.5) * 0.20 + float(bi) * 0.20
			var bh := 0.24 + float((bi + int(sy * 3.0)) % 3) * 0.04
			mesh_box(bs, Vector3(bx, sy + bh * 0.5 - 0.09, 0.10), Vector3(0.13, bh, 0.24), b_mats[(bi + int(sy * 5.0)) % 3])
	return bs


static func prop_wardrobe(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary) -> Node3D:
	var wd := Node3D.new()
	wd.position = pos
	wd.rotation.y = yaw
	parent.add_child(wd)
	static_box(wd, Vector3(0.0, 1.04, 0.0), Vector3(1.22, 2.08, 0.62), m["timber_mid"])
	mesh_box(wd, Vector3(0.0, 2.12, 0.02), Vector3(1.32, 0.12, 0.68), m["timber_dark"])
	mesh_box(wd, Vector3(0.0, 1.04, 0.32), Vector3(0.06, 1.88, 0.04), m["timber_dark"])
	mesh_box(wd, Vector3(-0.12, 1.06, 0.34), Vector3(0.06, 0.10, 0.05), m["brass"])
	mesh_box(wd, Vector3(0.12, 1.06, 0.34), Vector3(0.06, 0.10, 0.05), m["brass"])
	return wd


static func prop_counter_stall(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary, length: float = 2.4) -> Node3D:
	var ct := Node3D.new()
	ct.position = pos
	ct.rotation.y = yaw
	parent.add_child(ct)
	static_box(ct, Vector3(0.0, 0.50, 0.0), Vector3(length, 1.00, 0.78), m["timber_mid"])
	mesh_box(ct, Vector3(0.0, 1.03, 0.02), Vector3(length + 0.16, 0.09, 0.90), m["plank_warm"])
	# Trade jars, scale/ledger, cloth pouch on counter
	mesh_cyl(ct, Vector3(-length * 0.32, 1.22, 0.08), 0.11, 0.14, 0.28, m["terracotta"], 7)
	mesh_cyl(ct, Vector3(-length * 0.16, 1.18, -0.10), 0.08, 0.10, 0.20, m["cloth_green"], 6)
	mesh_box(ct, Vector3(length * 0.14, 1.10, 0.04), Vector3(0.38, 0.05, 0.28), m["paper"])
	mesh_cyl(ct, Vector3(length * 0.34, 1.19, -0.06), 0.10, 0.12, 0.22, m["brass"], 6)
	return ct


static func prop_barrel(parent: Node3D, pos: Vector3, m: Dictionary, scale_f: float = 1.0, tipped: bool = false) -> Node3D:
	var br := Node3D.new()
	br.position = pos
	parent.add_child(br)
	var h := 0.88 * scale_f
	var r := 0.33 * scale_f
	if tipped:
		static_cyl(br, Vector3(0.0, r, 0.0), r * 0.92, r * 0.92, h, m["barrel"], 8, Vector3(0.0, 0.45, PI * 0.5))
	else:
		static_cyl(br, Vector3(0.0, h * 0.5, 0.0), r * 0.90, r * 0.95, h, m["barrel"], 8)
		mesh_cyl(br, Vector3(0.0, h * 0.22, 0.0), r * 0.98, r * 0.98, 0.06 * scale_f, m["iron"], 8)
		mesh_cyl(br, Vector3(0.0, h * 0.78, 0.0), r * 0.96, r * 0.96, 0.06 * scale_f, m["iron"], 8)
	return br


static func prop_crate(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary, sz: Vector3 = Vector3(0.76, 0.76, 0.76)) -> StaticBody3D:
	return static_box(parent, pos + Vector3(0.0, sz.y * 0.5, 0.0), sz, m["crate"], Vector3(0.0, yaw, 0.0))


static func prop_chest(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary) -> Node3D:
	var ch := Node3D.new()
	ch.name = "DecorativeInteriorChest"
	ch.position = pos
	ch.rotation.y = yaw
	parent.add_child(ch)
	static_box(ch, Vector3(0.0, 0.32, 0.0), Vector3(1.12, 0.64, 0.66), m["chest"])
	mesh_box(ch, Vector3(0.0, 0.67, 0.0), Vector3(1.16, 0.10, 0.70), m["timber_dark"])
	mesh_box(ch, Vector3(0.0, 0.52, 0.35), Vector3(0.14, 0.14, 0.05), m["brass"])
	return ch


static func prop_sack_cluster(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary, count: int = 3) -> Node3D:
	var sc := Node3D.new()
	sc.position = pos
	sc.rotation.y = yaw
	parent.add_child(sc)
	var offs := [Vector3(0.0, 0.28, 0.0), Vector3(0.42, 0.24, 0.18), Vector3(-0.34, 0.26, 0.24)]
	var rots := [Vector3(0.06, 0.2, -0.05), Vector3(-0.10, 0.8, 0.12), Vector3(0.08, -0.5, 0.08)]
	for i in range(mini(count, offs.size())):
		mesh_cyl(sc, offs[i], 0.18, 0.27, 0.54, m["sack"], 7, rots[i])
	return sc


static func prop_clay_pot(parent: Node3D, pos: Vector3, m: Dictionary, scale_f: float = 1.0) -> Node3D:
	var pt := Node3D.new()
	pt.position = pos
	parent.add_child(pt)
	mesh_cyl(pt, Vector3(0.0, 0.24 * scale_f, 0.0), 0.18 * scale_f, 0.24 * scale_f, 0.48 * scale_f, m["terracotta"], 7)
	mesh_cyl(pt, Vector3(0.0, 0.52 * scale_f, 0.0), 0.14 * scale_f, 0.12 * scale_f, 0.12 * scale_f, m["terracotta"], 7)
	return pt


static func prop_firewood_stack(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary) -> Node3D:
	var fw := Node3D.new()
	fw.position = pos
	fw.rotation.y = yaw
	parent.add_child(fw)
	static_box(fw, Vector3(0.0, 0.36, 0.0), Vector3(1.25, 0.72, 0.62), m["log_bark"])
	for row in range(3):
		var n_logs := 4 - row
		for i in range(n_logs):
			var lx := (float(i) - float(n_logs - 1) * 0.5) * 0.28
			mesh_cyl(fw, Vector3(lx, 0.14 + float(row) * 0.22, 0.0), 0.11, 0.11, 0.70, m["log_bark"], 6, Vector3(PI * 0.5, 0.0, 0.0))
	return fw


static func prop_chopping_block(parent: Node3D, pos: Vector3, m: Dictionary) -> Node3D:
	var cb := Node3D.new()
	cb.position = pos
	parent.add_child(cb)
	static_cyl(cb, Vector3(0.0, 0.32, 0.0), 0.30, 0.34, 0.64, m["log_bark"], 7)
	# Embedded woodcutter axe
	mesh_box(cb, Vector3(0.06, 0.72, 0.0), Vector3(0.22, 0.16, 0.05), m["steel"], Vector3(0.0, 0.3, -0.35))
	mesh_box(cb, Vector3(-0.18, 0.90, 0.08), Vector3(0.06, 0.72, 0.06), m["timber_mid"], Vector3(0.0, 0.3, 0.75))
	return cb


static func prop_wooden_cart(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary, four_wheel: bool = false) -> Node3D:
	# Classic medieval wooden handcart (2-wheel) or merchant wagon (4-wheel) seen across refs #2, #6, #8, #10, #11, #12, #27, #35!
	var ct := Node3D.new()
	ct.name = "WoodenCart"
	ct.position = pos
	ct.rotation.y = yaw
	parent.add_child(ct)

	var bl := 2.45 if four_wheel else 1.75
	var bw := 1.28 if four_wheel else 1.05
	var bed_y := 0.64 if four_wheel else 0.54
	static_box(ct, Vector3(0.0, bed_y, 0.0), Vector3(bw, 0.12, bl), m["plank_weathered"])
	# Side rails & endboards
	mesh_box(ct, Vector3(-bw * 0.48, bed_y + 0.30, 0.0), Vector3(0.09, 0.52, bl), m["timber_mid"])
	mesh_box(ct, Vector3(bw * 0.48, bed_y + 0.30, 0.0), Vector3(0.09, 0.52, bl), m["timber_mid"])
	mesh_box(ct, Vector3(0.0, bed_y + 0.28, -bl * 0.48), Vector3(bw, 0.48, 0.09), m["timber_mid"])
	mesh_box(ct, Vector3(0.0, bed_y + 0.24, bl * 0.48), Vector3(bw, 0.40, 0.09), m["timber_mid"])
	# Pulling shafts
	mesh_box(ct, Vector3(-bw * 0.36, bed_y - 0.12, bl * 0.5 + 0.68), Vector3(0.08, 0.08, 1.40), m["timber_dark"], Vector3(0.18, 0.0, 0.0))
	mesh_box(ct, Vector3(bw * 0.36, bed_y - 0.12, bl * 0.5 + 0.68), Vector3(0.08, 0.08, 1.40), m["timber_dark"], Vector3(0.18, 0.0, 0.0))
	# Octagonal low-poly spoked wheels
	var wheel_zs: Array[float] = []
	if four_wheel:
		wheel_zs.assign([-bl * 0.34, bl * 0.34])
	else:
		wheel_zs.assign([0.0])
	var wr := 0.52 if four_wheel else 0.48
	for wz in wheel_zs:
		mesh_cyl(ct, Vector3(0.0, wr, wz), 0.06, 0.06, bw + 0.34, m["timber_dark"], 6, Vector3(0.0, 0.0, PI * 0.5))
		for sx: float in [-bw * 0.5 - 0.10, bw * 0.5 + 0.10]:
			mesh_cyl(ct, Vector3(sx, wr, wz), wr, wr, 0.10, m["timber_dark"], 8, Vector3(0.0, 0.0, PI * 0.5))
			mesh_cyl(ct, Vector3(sx, wr, wz), wr * 0.24, wr * 0.24, 0.16, m["iron"], 6, Vector3(0.0, 0.0, PI * 0.5))
	# Cargo inside cart (sacks & crate so it feels purposeful)
	mesh_cyl(ct, Vector3(-0.20, bed_y + 0.28, -0.35), 0.18, 0.24, 0.48, m["sack"], 7, Vector3(0.1, 0.4, 0.0))
	mesh_box(ct, Vector3(0.22, bed_y + 0.30, 0.20), Vector3(0.54, 0.48, 0.54), m["crate"], Vector3(0.0, 0.18, 0.0))
	return ct


static func prop_drying_rack(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary, style: String = "linen") -> Node3D:
	# style: "linen" (hanging laundry), "hide" (stretched leather pelt), "sticks" (woodcutter drying rack)
	var dr := Node3D.new()
	dr.position = pos
	dr.rotation.y = yaw
	parent.add_child(dr)
	static_box(dr, Vector3(-0.88, 0.90, 0.0), Vector3(0.11, 1.80, 0.11), m["timber_dark"])
	static_box(dr, Vector3(0.88, 0.90, 0.0), Vector3(0.11, 1.80, 0.11), m["timber_dark"])
	mesh_box(dr, Vector3(0.0, 1.66, 0.0), Vector3(1.96, 0.09, 0.09), m["timber_mid"])
	if style == "hide":
		mesh_box(dr, Vector3(0.0, 0.36, 0.0), Vector3(1.80, 0.08, 0.08), m["timber_mid"])
		mesh_box(dr, Vector3(0.0, 1.02, 0.0), Vector3(1.36, 1.02, 0.05), m["cloth_hide"])
	elif style == "sticks":
		for sy in [0.42, 0.72, 1.02, 1.32]:
			mesh_box(dr, Vector3(0.0, sy, 0.0), Vector3(1.88, 0.06, 0.06), m["plank_weathered"])
	else:
		mesh_box(dr, Vector3(-0.34, 1.18, 0.03), Vector3(0.62, 0.88, 0.04), m["cloth_linen"], Vector3(0.04, 0.0, 0.0))
		mesh_box(dr, Vector3(0.36, 1.24, -0.02), Vector3(0.56, 0.76, 0.04), m["cloth_blue"], Vector3(-0.04, 0.0, 0.0))
	return dr


static func prop_weapon_rack(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary) -> Node3D:
	var wr := Node3D.new()
	wr.position = pos
	wr.rotation.y = yaw
	parent.add_child(wr)
	# Open timber frame rack (side posts + base trough + top notched rail)
	static_box(wr, Vector3(0.0, 0.14, 0.0), Vector3(1.42, 0.28, 0.36), m["timber_dark"])
	mesh_box(wr, Vector3(-0.66, 0.70, 0.0), Vector3(0.11, 1.36, 0.14), m["timber_dark"])
	mesh_box(wr, Vector3(0.66, 0.70, 0.0), Vector3(0.11, 1.36, 0.14), m["timber_dark"])
	mesh_box(wr, Vector3(0.0, 1.18, -0.06), Vector3(1.42, 0.11, 0.12), m["timber_mid"])
	# Two medieval swords with crossguards & leather-wrapped hilts leaning cleanly in rack
	for s_info in [[-0.42, 1.12], [-0.10, 1.24]]:
		var sx: float = float(s_info[0])
		var blen: float = float(s_info[1])
		mesh_box(wr, Vector3(sx, 0.28 + blen * 0.42, 0.02), Vector3(0.08, blen * 0.84, 0.03), m["steel"], Vector3(-0.10, 0.0, 0.0))
		mesh_box(wr, Vector3(sx, 0.28 + blen * 0.85, -0.02), Vector3(0.28, 0.055, 0.06), m["iron"])
		mesh_box(wr, Vector3(sx, 0.28 + blen * 0.98, -0.03), Vector3(0.055, 0.24, 0.055), m["timber_mid"])
		mesh_box(wr, Vector3(sx, 0.28 + blen * 1.10, -0.03), Vector3(0.09, 0.08, 0.09), m["brass"])
	# Kite shield resting on right half of rack
	mesh_box(wr, Vector3(0.36, 0.72, 0.10), Vector3(0.54, 0.76, 0.07), m["shield"], Vector3(-0.14, 0.0, 0.0))
	return wr


static func prop_rope_coil(parent: Node3D, pos: Vector3, m: Dictionary) -> Node3D:
	var rc := Node3D.new()
	rc.position = pos
	parent.add_child(rc)
	mesh_cyl(rc, Vector3(0.0, 0.09, 0.0), 0.32, 0.34, 0.18, m["rope"], 8)
	mesh_cyl(rc, Vector3(0.02, 0.24, 0.0), 0.24, 0.28, 0.14, m["rope"], 8)
	return rc


static func prop_leaning_ladder(parent: Node3D, pos: Vector3, yaw: float, height: float, m: Dictionary) -> Node3D:
	var ld := Node3D.new()
	ld.position = pos
	ld.rotation.y = yaw
	ld.rotation.x = -0.22
	parent.add_child(ld)
	mesh_box(ld, Vector3(-0.24, height * 0.5, 0.0), Vector3(0.07, height, 0.07), m["timber_mid"])
	mesh_box(ld, Vector3(0.24, height * 0.5, 0.0), Vector3(0.07, height, 0.07), m["timber_mid"])
	var rungs := maxi(4, int(height / 0.38))
	for i in range(rungs):
		var ry := 0.28 + float(i) * ((height - 0.50) / float(maxi(1, rungs - 1)))
		mesh_box(ld, Vector3(0.0, ry, 0.0), Vector3(0.46, 0.055, 0.055), m["timber_dark"])
	return ld


static func prop_chandelier(parent: Node3D, ceiling_pos: Vector3, m: Dictionary, abandoned: bool, enable_lights: bool) -> Node3D:
	var ch := Node3D.new()
	ch.position = ceiling_pos
	parent.add_child(ch)
	mesh_box(ch, Vector3(0.0, -0.34, 0.0), Vector3(0.05, 0.68, 0.05), m["iron"])
	mesh_box(ch, Vector3(0.0, -0.68, 0.0), Vector3(1.10, 0.06, 0.10), m["iron"])
	mesh_box(ch, Vector3(0.0, -0.68, 0.0), Vector3(0.10, 0.06, 1.10), m["iron"])
	for cp in [Vector3(0.48, -0.58, 0.0), Vector3(-0.48, -0.58, 0.0), Vector3(0.0, -0.58, 0.48), Vector3(0.0, -0.58, -0.48)]:
		mesh_box(ch, cp, Vector3(0.06, 0.15, 0.06), m["candle"])
	if not abandoned and enable_lights:
		add_point_light(ch, Vector3(0.0, -0.90, 0.0), Color(1.0, 0.80, 0.48), 1.9, 9.5, true)
	return ch


static func prop_wall_lantern(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary, abandoned: bool, enable_lights: bool) -> Node3D:
	var ln := Node3D.new()
	ln.position = pos
	ln.rotation.y = yaw
	parent.add_child(ln)
	mesh_box(ln, Vector3(0.0, 0.18, -0.08), Vector3(0.06, 0.06, 0.24), m["iron"])
	mesh_box(ln, Vector3(0.0, 0.0, 0.02), Vector3(0.18, 0.26, 0.18), m["candle"])
	mesh_box(ln, Vector3(0.0, 0.16, 0.02), Vector3(0.24, 0.06, 0.24), m["iron"])
	if not abandoned and enable_lights:
		add_point_light(ln, Vector3(0.0, -0.05, 0.35), Color(1.0, 0.76, 0.42), 1.5, 6.8, true)
	return ln


static func prop_planter_box(parent: Node3D, pos: Vector3, yaw: float, m: Dictionary) -> Node3D:
	var pb := Node3D.new()
	pb.position = pos
	pb.rotation.y = yaw
	parent.add_child(pb)
	static_box(pb, Vector3(0.0, 0.22, 0.0), Vector3(1.15, 0.44, 0.52), m["timber_mid"])
	mesh_box(pb, Vector3(0.0, 0.42, 0.0), Vector3(1.04, 0.06, 0.42), m["dirt_mound"])
	var sp := SphereMesh.new()
	sp.radius = 0.24
	sp.height = 0.36
	sp.radial_segments = 6
	sp.rings = 2
	for bx in [-0.32, 0.0, 0.32]:
		var mi := MeshInstance3D.new()
		mi.name = "Foliage_Planter"
		mi.mesh = sp
		mi.material_override = m["foliage"]
		mi.position = Vector3(bx, 0.54, 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pb.add_child(mi)
	return pb


static func prop_rug(parent: Node3D, pos: Vector3, sz_xz: Vector2, m: Dictionary, ornate: bool = true) -> MeshInstance3D:
	return mesh_box(parent, pos + Vector3(0.0, 0.015, 0.0), Vector3(sz_xz.x, 0.03, sz_xz.y), m["rug_crimson"] if ornate else m["rug_woven"])
