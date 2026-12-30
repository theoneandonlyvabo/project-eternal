extends RefCounted
class_name PlayerArmorVisuals

# High-Detail (~280-520 tri per piece) Non-Boxy Skinned PSX Clothing & Armor Builder
# Shared identically by:
#   1. Real-world Player (Eterna in Wakeshore / SandboxGym)
#   2. Inventory 3D Player Model live preview SubViewport
#
# Architecture:
#   - Every garment & armor piece is sculpted conformally around PlayerEternaMesh's actual
#     anatomy (zero BoxMesh/CylinderMesh/SphereMesh primitives!) and GPU-skinned directly onto
#     GeneralSkeleton's 23 bones via PlayerEternaMesh's Skin resource.
#   - Starting clothing & pure cloth garments (spawn_cloth, homespun_shirt, homespun_trousers,
#     hoods, cloaks, coat tails) render as pure 1-layer double-sided flake cloth (psx_clothing.gdshader)
#     with automatically darkened interior faces.
#   - Every clothing & armor piece carries baked-in anatomical & crease shading (ketiak/armpits,
#     dada/chest, pinggang/waist, selangkangan/groin, knees, elbows, collar, folds & hems)
#     via per-vertex COLOR + painterly shadow tinting in psx_clothing.gdshader / psx_armor_solid.gdshader.
#   - Talismans remain strictly inventory-only and are NEVER rendered physically.

const Sculptor := preload("res://scripts/player/player_armor_sculptor.gd")
const CLOTH_SHADER_PATH := "res://assets/shaders/psx_clothing.gdshader"
const SOLID_SHADER_PATH := "res://assets/shaders/psx_armor_solid.gdshader"

const ARMOR_NODE_PREFIX := "EquippedArmor_"
const ARMOR_SLOTS := ["head", "chest", "legs", "feet"]

static var _body_ref_cache: Sculptor.BodySurfaceRef = null
static var _mesh_parts_cache: Dictionary = {} # item_id -> Array of {tag, mesh, mat_cfg}
static var _cloth_shader: Shader = null
static var _solid_shader: Shader = null


static func _get_cloth_shader() -> Shader:
	if _cloth_shader == null:
		_cloth_shader = load(CLOTH_SHADER_PATH) as Shader
	return _cloth_shader


static func _get_solid_shader() -> Shader:
	if _solid_shader == null:
		_solid_shader = load(SOLID_SHADER_PATH) as Shader
	return _solid_shader


static func make_psx_clothing_material(
	tex_key: String,
	tint: Color,
	shadow_tint: Color = Color(0.36, 0.31, 0.28),
	single_layer_cloth: bool = true,
	uv_scale: Vector2 = Vector2.ONE,
	bake_strength: float = 1.0,
	backface_darken: float = 0.56
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _get_cloth_shader() if single_layer_cloth else _get_solid_shader()
	var tex := PsxTexturePalette.get_texture(tex_key)
	if tex != null:
		mat.set_shader_parameter("albedo_texture", tex)
	mat.set_shader_parameter("albedo_color", tint)
	mat.set_shader_parameter("shadow_tint", Vector3(shadow_tint.r, shadow_tint.g, shadow_tint.b))
	mat.set_shader_parameter("uv_scale", uv_scale)
	mat.set_shader_parameter("bake_strength", bake_strength)
	if single_layer_cloth:
		mat.set_shader_parameter("backface_darken", backface_darken)
	return mat


# Legacy helper retained for callers/tools referencing make_psx_armor_material
static func make_psx_armor_material(tex_key: String, tint: Color, uv_scale: Vector3 = Vector3(1.5, 1.5, 1.5)) -> Material:
	return make_psx_clothing_material(tex_key, tint, Color(0.36, 0.34, 0.34), false, Vector2(uv_scale.x, uv_scale.y))


static func clear_slot_visuals(skeleton: Skeleton3D, slot: String) -> void:
	if skeleton == null or not is_instance_valid(skeleton):
		return
	var prefix := "%s%s_" % [ARMOR_NODE_PREFIX, slot]
	var to_remove: Array[Node] = []
	for ch in skeleton.get_children():
		if ch.name.begins_with(prefix):
			to_remove.append(ch)
	for node in to_remove:
		skeleton.remove_child(node)
		node.queue_free()


static func clear_all_armor_visuals(skeleton: Skeleton3D) -> void:
	for slot in ARMOR_SLOTS:
		clear_slot_visuals(skeleton, slot)


static func apply_equipped_armor(skeleton: Skeleton3D, equipped: Dictionary) -> void:
	if skeleton == null or not is_instance_valid(skeleton):
		return
	for slot in ARMOR_SLOTS:
		var item_id := str(equipped.get(slot, ""))
		apply_slot_visual(skeleton, slot, item_id)


static func get_active_armor_meshes(skeleton: Skeleton3D, slot: String = "") -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if skeleton == null or not is_instance_valid(skeleton):
		return out
	var prefix := ("%s%s_" % [ARMOR_NODE_PREFIX, slot]) if not slot.is_empty() else ARMOR_NODE_PREFIX
	for ch in skeleton.get_children():
		if ch.name.begins_with(prefix):
			if ch is MeshInstance3D:
				out.append(ch as MeshInstance3D)
			for sub in ch.find_children("*", "MeshInstance3D", true, false):
				if sub is MeshInstance3D:
					out.append(sub as MeshInstance3D)
	return out


static func get_active_armor_mesh_count(skeleton: Skeleton3D, slot: String = "") -> int:
	return get_active_armor_meshes(skeleton, slot).size()


static func get_active_armor_triangle_count(skeleton: Skeleton3D, slot: String = "") -> int:
	var total := 0
	for mi in get_active_armor_meshes(skeleton, slot):
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var arr := mi.mesh.surface_get_arrays(0)
			var idxs: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			if idxs.size() >= 3:
				total += idxs.size() / 3
			else:
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				total += verts.size() / 3
	return total


static func apply_slot_visual(skeleton: Skeleton3D, slot: String, item_id: String) -> void:
	if skeleton == null or not is_instance_valid(skeleton):
		return
	clear_slot_visuals(skeleton, slot)
	if item_id.is_empty():
		return

	var body_mi := Sculptor.find_body_mesh(skeleton)
	if body_mi == null or body_mi.skin == null:
		return

	if _body_ref_cache == null or not _body_ref_cache.valid:
		_body_ref_cache = Sculptor.BodySurfaceRef.extract_from_skeleton(skeleton)

	var cache_key := "%s:%s" % [slot, item_id]
	if not _mesh_parts_cache.has(cache_key):
		var bone_map := Sculptor.build_bone_map(skeleton)
		_mesh_parts_cache[cache_key] = _build_item_parts(slot, item_id, _body_ref_cache, bone_map)

	var parts: Array = _mesh_parts_cache.get(cache_key, [])
	for part_v in parts:
		var part: Dictionary = part_v
		var am: ArrayMesh = part["mesh"]
		if am == null or am.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "%s%s_%s_%s" % [ARMOR_NODE_PREFIX, slot, item_id, str(part["tag"])]
		mi.mesh = am
		mi.skin = body_mi.skin
		mi.skeleton = NodePath("..")
		mi.material_override = part["mat"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skeleton.add_child(mi)


static func _part(tag: String, g: Sculptor.GarmentMeshBuilder, mat: Material) -> Dictionary:
	return {"tag": tag, "mesh": g.commit(), "mat": mat}


static func _build_item_parts(slot: String, item_id: String, bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	match slot:
		"legs":
			return _build_leggings_parts(item_id, bref, bm)
		"chest":
			return _build_chestpiece_parts(item_id, bref, bm)
		"feet":
			return _build_footwear_parts(item_id, bref, bm)
		"head":
			return _build_headgear_parts(item_id, bref, bm)
	return []


# =============================================================================
# 1. LEGGINGS ("legs")
#    - spawn_cloth        : Pure 1-layer folded linen cloth wrap (Image #1, ~360 tris)
#    - homespun_trousers  : Pure 1-layer coarse woven trousers (Image #2, ~460 tris)
#    - drifter_trousers   : Tailored charcoal wool trousers + sculpted leather knee guards (~470 tris)
#    - shepherd_wraps     : Woven wool mountain trousers + spiral puttee legwraps (~470 tris)
#    - iron_greaves       : Under-chausses + anatomical steel cuisses, knee poleyns & shin greaves (~480 tris)
# =============================================================================
static func _build_leggings_parts(item_id: String, bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	if item_id == "spawn_cloth":
		return _build_spawn_cloth(bref, bm)
	elif item_id == "homespun_trousers":
		return _build_homespun_trousers(bref, bm)
	elif item_id == "iron_greaves":
		return _build_iron_greaves(bref, bm)
	elif item_id == "shepherd_wraps":
		return _build_shepherd_wraps(bref, bm)
	return _build_drifter_trousers(bref, bm)


static func _build_spawn_cloth(bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	# Pure 1-layer flake cloth wrap (Image #1: psx_spawn_cloth.png) — bare torso, barefoot castaway start!
	# Includes: diagonally-folded hip sash wrap + draped front/back cloth aprons + snug under-crotch sling
	# + knotted side cloth ties (~350 tris total, double-sided 1-layer cloth with baked waist/groin/fold shading!)
	var cloth_mat := make_psx_clothing_material(
		"spawn_cloth",
		Color(0.94, 0.91, 0.86), # Weathered unbleached bone-linen matching Reference #1
		Color(0.36, 0.32, 0.29),
		true,
		Vector2(1.0, 1.0),
		1.08,
		0.56
	)
	var g := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.26, "belt_crease_mult": 1.15})

	# A. Draped hip/waist cloth sash wrap (18 segs x 4 rings = 108 tris) — subtle organic diagonal fold drape!
	var sash_ys := PackedFloat32Array([0.845, 0.888, 0.938, 0.985])
	Sculptor.build_conformal_torso_shell(
		g, bref, sash_ys, 18,
		func(y: float, theta: float, vn: float) -> Vector3:
			var clr := 0.012
			# Subtle diagonal wrap gather thicker near left hip knot (theta ~ 1.35) + folded pleats
			var knot_bulge := 0.012 * exp(-pow(wrapf(theta - 1.35, -PI, PI) / 0.55, 2.0)) * sin(vn * PI)
			var pleat := sin(theta * 5.0 + vn * 2.4)
			var flare := knot_bulge + (0.006 * (1.0 - vn)) + pleat * 0.0055
			return Vector3(clr, flare, pleat * 0.85),
		func(_y: float, _theta: float, vn: float) -> float:
			# Deep crease tuck along top & bottom edges of the wrapped cloth sash
			return lerpf(0.84, 1.0, sin(vn * PI) * 0.65 + 0.35),
		Vector2(2.0, 0.65),
		false,
		0.0,
		Sculptor.REGION_TORSO
	)

	# B. Snug under-crotch cloth sling connecting front to back cleanly between thighs (40 tris)
	Sculptor.build_crotch_gusset(g, 0.068, 0.865, 0.778, 0.860, 0.104, -0.098, 4, 5, 0.72)

	# C. Draped 1-layer front cloth apron hanging loosely over upper thighs (72 tris)
	Sculptor.build_draped_cloth_flap(
		g, true,
		0.918, 0.545,   # waist to mid-thigh
		0.132, 0.108,   # gently tapered lower flap
		0.118, 0.128,   # clears thighs cleanly while hanging freely
		6, 6,
		0.013, 0.028,
		Vector2(0.05, 0.05), Vector2(0.90, 0.90)
	)

	# D. Draped 1-layer rear cloth flap covering back pelvis & upper hamstrings (72 tris)
	Sculptor.build_draped_cloth_flap(
		g, false,
		0.922, 0.565,
		0.138, 0.118,
		0.108, 0.122,
		6, 6,
		0.012, 0.026,
		Vector2(0.10, 0.08), Vector2(0.88, 0.88)
	)

	# E. Hanging knotted side sash ribbon on left hip (1-layer draped flake tail, 24 tris)
	var knot_grid: Array[PackedInt32Array] = []
	for r in range(7):
		var v := float(r) / 6.0
		var y := lerpf(0.925, 0.675, v)
		var hw := lerpf(0.022, 0.036, v)
		var x_c := 0.154 + 0.028 * pow(v, 1.1) + 0.008 * sin(v * PI * 2.0)
		var z_c := 0.036 + 0.022 * v
		var row := PackedInt32Array()
		row.resize(3)
		for c in range(3):
			var su := float(c - 1)
			var pos := Vector3(x_c + absf(su) * 0.004, y - absf(su) * 0.010 * v, z_c + su * hw)
			var fv := -0.45 if c == 1 else 0.40
			row[c] = g.add_vertex(pos, Vector2(0.3 + float(c) * 0.2, v * 0.8), Sculptor.REGION_DRAPE, fv, lerpf(0.82, 0.94, v), Vector3(1.0, -0.1, 0.2))
		knot_grid.append(row)
	for r in range(6):
		for c in range(2):
			g.add_quad(knot_grid[r][c], knot_grid[r + 1][c], knot_grid[r + 1][c + 1], knot_grid[r][c + 1], Vector3(1.0, 0.0, 0.2))

	return [_part("wrap", g, cloth_mat)]


static func _build_homespun_trousers(bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	# Halvard's Starter Pants ("celana") — pure 1-layer coarse woven cloth (Image #2: psx_woven_cloth.png)
	# Adjusted to weathered dark peat-umber / slate-taupe so it pairs crisply with the lighter oatmeal shirt!
	# ~460 triangles total, deep baked waist/crotch/inner-thigh/knee crease shading!
	var pants_mat := make_psx_clothing_material(
		"woven_cloth",
		Color(0.46, 0.41, 0.35), # Dark weathered earth-umber weave (contrasts cleanly with light shirt)
		Color(0.24, 0.20, 0.17),
		true,
		Vector2(2.0, 2.0),
		1.12,
		0.52
	)
	var g := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.24, "belt_crease_mult": 1.25})

	# A. Gathered drawstring waistband & contoured hip/pelvis shell (16 segs x 5 rings = 128 tris)
	var hip_ys := PackedFloat32Array([0.815, 0.865, 0.915, 0.968, 1.015])
	Sculptor.build_conformal_torso_shell(
		g, bref, hip_ys, 16,
		func(_y: float, theta: float, vn: float) -> Vector3:
			var gather := sin(theta * 8.0) * smoothstep(0.45, 1.0, vn)
			var clr := 0.014
			var flare := 0.008 * (1.0 - vn) + gather * 0.004
			return Vector3(clr, flare, gather * 0.72),
		func(_y: float, _theta: float, vn: float) -> float:
			# Deep drawstring waist tuck at top rim + crotch shadow below
			return lerpf(0.84, 1.0, smoothstep(0.0, 0.35, vn)) * lerpf(1.0, 0.80, smoothstep(0.78, 1.0, vn)),
		Vector2(2.2, 0.9),
		false,
		0.0,
		Sculptor.REGION_TORSO
	)

	# B. Sculpted crotch gusset saddle (deep baked selangkangan crease!) (32 tris)
	Sculptor.build_crotch_gusset(g, 0.072, 0.868, 0.784, 0.862, 0.104, -0.098, 4, 4, 0.72)

	# C. Left & Right relaxed-fit 1-layer woven pant legs (10 segs x 8 rings x 2 = 280 tris)
	var leg_ys := PackedFloat32Array([0.115, 0.215, 0.340, 0.460, 0.545, 0.655, 0.765, 0.860])
	for side_sign: float in [1.0, -1.0]:
		Sculptor.build_conformal_leg_tube(
			g, bref, side_sign, leg_ys, 10,
			func(y: float, theta: float, vn: float) -> Vector3:
				# Relaxed cloth ease around thigh & knee, slightly gathered toward ankle hem so it tucks smoothly in boots
				var ease := lerpf(0.012, 0.020, smoothstep(0.0, 0.55, vn)) * lerpf(1.0, 0.72, smoothstep(0.75, 1.0, vn))
				var knee_bend := exp(-pow((y - 0.495) / 0.065, 2.0))
				var fold := sin(theta * 3.0 + y * 9.0) * 0.55 - knee_bend * 0.48 * maxf(0.0, -cos(theta))
				return Vector3(0.013, ease + fold * 0.004, fold),
			func(y: float, theta: float, vn: float) -> float:
				var hem_ao := lerpf(0.80, 1.0, smoothstep(0.0, 0.16, vn))
				var back_knee := 1.0 - 0.22 * exp(-pow((y - 0.495) / 0.055, 2.0)) * maxf(0.0, -cos(theta))
				return hem_ao * back_knee,
			Vector2(1.4, 2.2)
		)

	return [_part("trousers", g, pants_mat)]


static func _build_drifter_trousers(bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	# Tailored dark charcoal-slate woven traveler's trousers + sculpted leather knee patches & shin wraps (~470 tris)
	var cloth_mat := make_psx_clothing_material("woven_cloth", Color(0.32, 0.31, 0.30), Color(0.18, 0.17, 0.17), true, Vector2(2.2, 2.2), 1.10, 0.52)
	var leather_mat := make_psx_clothing_material("hilt_wrapped", Color(0.30, 0.24, 0.19), Color(0.16, 0.12, 0.09), false, Vector2(1.8, 1.8), 1.08)

	var gc := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.24})
	var hip_ys := PackedFloat32Array([0.815, 0.880, 0.945, 1.015])
	Sculptor.build_conformal_torso_shell(
		gc, bref, hip_ys, 14,
		func(_y: float, theta: float, vn: float) -> Vector3:
			var f := sin(theta * 6.0) * 0.45
			return Vector3(0.014, 0.006 * (1.0 - vn), f),
		func(_y: float, _theta: float, vn: float) -> float:
			return lerpf(0.86, 0.96, vn),
		Vector2(2.0, 0.8), false, 0.0, Sculptor.REGION_TORSO
	)
	Sculptor.build_crotch_gusset(gc, 0.070, 0.868, 0.785, 0.862, 0.104, -0.096, 4, 4, 0.72)

	var leg_ys := PackedFloat32Array([0.115, 0.235, 0.375, 0.495, 0.625, 0.750, 0.860])
	for side_sign: float in [1.0, -1.0]:
		Sculptor.build_conformal_leg_tube(
			gc, bref, side_sign, leg_ys, 10,
			func(y: float, theta: float, vn: float) -> Vector3:
				var f := sin(theta * 3.0 + y * 10.0) * 0.50
				return Vector3(0.013, 0.012 * smoothstep(0.1, 0.65, vn), f),
			func(y: float, theta: float, _vn: float) -> float:
				return 1.0 - 0.20 * exp(-pow((y - 0.495) / 0.055, 2.0)) * maxf(0.0, -cos(theta)),
			Vector2(1.4, 2.2)
		)

	# Molded leather knee guards & shin wrap straps (~100 tris)
	var gl := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.20})
	for side_sign: float in [1.0, -1.0]:
		var knee_ys := PackedFloat32Array([0.445, 0.495, 0.545])
		Sculptor.build_conformal_leg_tube(
			gl, bref, side_sign, knee_ys, 8,
			func(_y: float, theta: float, vn: float) -> Vector3:
				var front := pow(maxf(0.0, cos(theta)), 1.6)
				return Vector3(0.022, 0.008 * front * sin(vn * PI), front * 0.55),
			func(_y: float, theta: float, _vn: float) -> float:
				return lerpf(0.78, 1.0, maxf(0.0, cos(theta))),
			Vector2(1.2, 0.6)
		)
		var strap_ys := PackedFloat32Array([0.235, 0.275])
		Sculptor.build_conformal_leg_tube(
			gl, bref, side_sign, strap_ys, 8,
			func(_y: float, _theta: float, _vn: float) -> Vector3:
				return Vector3(0.022, 0.004, 0.25),
			func(_y: float, _theta: float, _vn: float) -> float:
				return 0.90,
			Vector2(1.5, 0.4)
		)

	return [_part("cloth", gc, cloth_mat), _part("straps", gl, leather_mat)]


static func _build_shepherd_wraps(bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	# Rustic mossy-earth wool trousers + spiral criss-cross puttee leg wraps (~470 tris)
	var wool_mat := make_psx_clothing_material("woven_cloth", Color(0.46, 0.41, 0.32), Color(0.24, 0.21, 0.16), true, Vector2(2.0, 2.0), 1.12, 0.54)
	var wrap_mat := make_psx_clothing_material("psx_jute", Color(0.36, 0.30, 0.22), Color(0.18, 0.14, 0.10), true, Vector2(2.2, 2.2), 1.12, 0.56)

	var gc := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.26})
	var hip_ys := PackedFloat32Array([0.815, 0.880, 0.945, 1.015])
	Sculptor.build_conformal_torso_shell(
		gc, bref, hip_ys, 14,
		func(_y: float, theta: float, vn: float) -> Vector3:
			return Vector3(0.014, 0.009 * (1.0 - vn), sin(theta * 5.0) * 0.55),
		func(_y: float, _theta: float, _vn: float) -> float:
			return 0.92,
		Vector2(2.0, 0.8), false, 0.0, Sculptor.REGION_TORSO
	)
	Sculptor.build_crotch_gusset(gc, 0.072, 0.868, 0.785, 0.862, 0.104, -0.096, 4, 4, 0.72)
	var thigh_ys := PackedFloat32Array([0.420, 0.520, 0.640, 0.755, 0.860])
	for side_sign: float in [1.0, -1.0]:
		Sculptor.build_conformal_leg_tube(
			gc, bref, side_sign, thigh_ys, 10,
			func(y: float, theta: float, _vn: float) -> Vector3:
				return Vector3(0.015, 0.012, sin(theta * 3.0 + y * 9.0) * 0.55),
			func(_y: float, _theta: float, _vn: float) -> float:
				return 0.95,
			Vector2(1.4, 1.6)
		)

	# Spiral overlapped wool puttee calf wraps (y=0.11..0.44)
	var gw := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.30})
	var shin_ys := PackedFloat32Array([0.115, 0.175, 0.240, 0.305, 0.370, 0.435])
	for side_sign: float in [1.0, -1.0]:
		Sculptor.build_conformal_leg_tube(
			gw, bref, side_sign, shin_ys, 10,
			func(y: float, theta: float, _vn: float) -> Vector3:
				# Spiral puttee ridge waves wrapping around calf!
				var spiral := sin(y * 56.0 + theta * side_sign * 2.0)
				return Vector3(0.016, 0.008 + spiral * 0.0045, spiral * 0.88),
			func(_y: float, _theta: float, vn: float) -> float:
				return lerpf(0.82, 0.98, sin(vn * PI) * 0.5 + 0.5),
			Vector2(1.8, 2.0)
		)

	return [_part("wool", gc, wool_mat), _part("puttees", gw, wrap_mat)]


static func _build_iron_greaves(bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	# Padded dark leather under-chausses + sculpted curved steel thigh cuisses, domed knee poleyns & shin greaves (~480 tris)
	var leather_mat := make_psx_clothing_material("hilt_wrapped", Color(0.28, 0.24, 0.20), Color(0.14, 0.12, 0.10), true, Vector2(2.0, 2.0), 1.12)
	var steel_mat := make_psx_clothing_material("armor_plate", Color(0.72, 0.74, 0.78), Color(0.32, 0.35, 0.42), false, Vector2(1.6, 1.8), 1.12)

	var gu := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.22})
	var hip_ys := PackedFloat32Array([0.810, 0.880, 0.950, 1.015])
	Sculptor.build_conformal_torso_shell(
		gu, bref, hip_ys, 12,
		func(_y: float, _theta: float, _vn: float) -> Vector3:
			return Vector3(0.014, 0.005, 0.0),
		func(_y: float, _theta: float, _vn: float) -> float:
			return 0.88,
		Vector2(1.8, 0.8), false, 0.0, Sculptor.REGION_TORSO
	)
	Sculptor.build_crotch_gusset(gu, 0.068, 0.865, 0.785, 0.860, 0.102, -0.095, 4, 3, 0.70)

	# Contoured forged steel thigh cuisses + sculpted domed knee poleyn + fluted shin greaves
	var gs := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.28})
	var armor_ys := PackedFloat32Array([0.135, 0.255, 0.385, 0.460, 0.505, 0.555, 0.680, 0.825])
	for side_sign: float in [1.0, -1.0]:
		Sculptor.build_conformal_leg_tube(
			gs, bref, side_sign, armor_ys, 10,
			func(y: float, theta: float, _vn: float) -> Vector3:
				var front := pow(maxf(0.0, cos(theta)), 2.2)
				# Sculpted anatomical knee poleyn dome + front shin ridge keel!
				var knee_dome := exp(-pow((y - 0.502) / 0.044, 2.0)) * front
				var shin_keel := (1.0 - smoothstep(0.42, 0.48, y)) * pow(maxf(0.0, cos(theta)), 4.0)
				var thigh_flute := smoothstep(0.56, 0.64, y) * pow(maxf(0.0, cos(theta)), 3.0)
				var flare := 0.010 + knee_dome * 0.022 + shin_keel * 0.012 + thigh_flute * 0.008
				var crease := -0.45 * exp(-pow((y - 0.458) / 0.018, 2.0)) - 0.40 * exp(-pow((y - 0.552) / 0.018, 2.0))
				var fold := knee_dome * 0.72 + shin_keel * 0.55 + crease
				return Vector3(0.018, flare, fold),
			func(y: float, theta: float, _vn: float) -> float:
				var back_cut := lerpf(0.76, 1.0, clampf(cos(theta) * 0.5 + 0.5, 0.0, 1.0))
				var joint_ao := 1.0 - 0.24 * exp(-pow((y - 0.458) / 0.022, 2.0))
				return back_cut * joint_ao,
			Vector2(1.4, 2.0)
		)

	return [_part("chausses", gu, leather_mat), _part("plate", gs, steel_mat)]


# =============================================================================
# 2. CHESTPIECE ("chest")
#    - homespun_shirt : Halvard's Starter Shirt ("kaos") — pure 1-layer coarse woven cloth (Image #2, ~480 tris)
#    - drifter_coat   : Layered traveler's coat + standing collar + flowing split coat tails (~490 tris)
#    - shepherd_cloak : Woven tunic + broad draped storm mantle + sweeping curved back cape (~490 tris)
#    - greymore_plate : Sculpted anatomical breastplate + gorget + pauldrons/arms + tassets (~500 tris)
# =============================================================================
static func _build_chestpiece_parts(item_id: String, bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	if item_id == "homespun_shirt":
		return _build_homespun_shirt(bref, bm)
	elif item_id == "greymore_plate":
		return _build_greymore_plate(bref, bm)
	elif item_id == "shepherd_cloak":
		return _build_shepherd_cloak(bref, bm)
	return _build_drifter_coat(bref, bm)


static func _build_homespun_shirt(bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	# Halvard's Starter Shirt ("kaos") — pure 1-layer flake woven cloth (Image #2: psx_woven_cloth.png)
	# Adjusted to weathered unbleached parchment-oatmeal linen with rich baked armpit (ketiak),
	# chest (dada), waist (pinggang), collar & cloth-drape shading (~480 tris total)!
	var shirt_mat := make_psx_clothing_material(
		"woven_cloth",
		Color(0.80, 0.76, 0.68), # Weathered warm oatmeal-parchment homespun linen
		Color(0.36, 0.31, 0.27),
		true,
		Vector2(2.2, 2.0),
		1.14,
		0.54
	)
	var g := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.26, "belt_crease_mult": 1.15})

	# A. Sculpted contoured 1-layer shirt torso with scooped neckline & relaxed lower hem drape (~300 tris)
	var torso_ys := PackedFloat32Array([0.885, 0.945, 1.015, 1.095, 1.180, 1.265, 1.345, 1.415, 1.468, 1.500])
	Sculptor.build_conformal_torso_shell(
		g, bref, torso_ys, 16,
		func(y: float, theta: float, vn: float) -> Vector3:
			# Relaxed shirt drape at waist & lower hem (doesn't vacuum-seal like spandex, never boxy!)
			var waist_ease := 0.014 * exp(-pow((y - 1.06) / 0.14, 2.0))
			var hem_flare := 0.020 * pow(1.0 - smoothstep(0.0, 0.28, vn), 1.4)
			var drape_fold := sin(theta * 5.0 + y * 6.5) * (0.35 + 0.65 * (1.0 - vn))
			# Subtle horizontal tension creases pulling from chest toward armpits
			var armpit_pull := sin((y - 1.32) * 34.0) * exp(-pow((y - 1.32) / 0.08, 2.0)) * absf(sin(theta)) * 0.45
			var fold := clampf(drape_fold * 0.65 + armpit_pull, -1.0, 1.0)
			var clr := 0.013
			var flare := waist_ease + hem_flare + fold * 0.0045
			return Vector3(clr, flare, fold),
		func(y: float, theta: float, vn: float) -> float:
			# Collar rim tuck shadow + lower hem edge soft grime + subtle henley front slit shadow
			var neck_ao := lerpf(1.0, 0.78, smoothstep(0.84, 1.0, vn))
			var hem_ao := lerpf(0.82, 1.0, smoothstep(0.0, 0.14, vn))
			var slit := 1.0 - 0.24 * exp(-pow(wrapf(theta, -PI, PI) / 0.22, 2.0)) * smoothstep(1.34, 1.44, y)
			return neck_ao * hem_ao * slit,
		Vector2(2.2, 1.8),
		true,   # Open clean armholes so sleeves join seamlessly
		0.052,  # Natural scooped front crew/henley neckline showing collarbone & throat!
		Sculptor.REGION_TORSO
	)

	# B. Left & Right sculpted short-sleeve cuffs ("kaos" sleeves: deltoid cap -> mid-bicep cuff, ~160 tris)
	var sleeve_xs := PackedFloat32Array([0.138, 0.195, 0.258, 0.320, 0.378])
	for side_sign: float in [1.0, -1.0]:
		Sculptor.build_conformal_arm_sleeve(
			g, bref, side_sign, sleeve_xs, 10,
			func(_xa: float, theta: float, vn: float) -> Vector3:
				# Loose 1-layer short-sleeve cuff flares softly outward around mid-bicep with drape folds!
				var cuff_ease := lerpf(0.008, 0.022, smoothstep(0.25, 1.0, vn))
				var underarm_hang := maxf(0.0, -sin(theta)) * 0.012 * (0.4 + 0.6 * vn)
				var fold := sin(theta * 4.0 + vn * 2.6) * (0.45 + 0.55 * vn)
				return Vector3(0.013, cuff_ease + underarm_hang + fold * 0.0035, fold),
			func(_xa: float, theta: float, vn: float) -> float:
				# Deep underarm ketiak crease shadow at sleeve root + subtle cuff lip shadow
				var under_ao := 1.0 - 0.30 * maxf(0.0, -sin(theta)) * (1.0 - vn * 0.45)
				var cuff_ao := lerpf(1.0, 0.84, smoothstep(0.80, 1.0, vn))
				return under_ao * cuff_ao,
			Vector2(1.4, 1.0)
		)

	return [_part("shirt", g, shirt_mat)]


static func _build_drifter_coat(bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	# Layered charcoal-slate traveler's coat + contoured leather yoke/belt/cuffs + flowing split 1-layer coat tails (~490 tris)
	var coat_mat := make_psx_clothing_material("woven_cloth", Color(0.35, 0.38, 0.43), Color(0.16, 0.18, 0.22), true, Vector2(2.2, 2.0), 1.12, 0.54)
	var leather_mat := make_psx_clothing_material("hilt_wrapped", Color(0.32, 0.25, 0.20), Color(0.16, 0.12, 0.09), true, Vector2(2.0, 1.8), 1.10, 0.56)

	var gc := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.26, "belt_crease_mult": 1.35})
	# A. Fitted coat torso with lapel seam & high traveler's collar
	var torso_ys := PackedFloat32Array([0.920, 1.005, 1.105, 1.220, 1.340, 1.445, 1.525])
	Sculptor.build_conformal_torso_shell(
		gc, bref, torso_ys, 14,
		func(y: float, theta: float, vn: float) -> Vector3:
			var collar_flare := smoothstep(0.82, 1.0, vn) * 0.022
			var waist_cinch := -0.004 * exp(-pow((y - 1.01) / 0.06, 2.0))
			var fold := sin(theta * 5.0 + y * 5.5) * 0.52
			return Vector3(0.017, 0.010 + collar_flare + waist_cinch, fold),
		func(_y: float, theta: float, vn: float) -> float:
			var front_seam := 1.0 - 0.22 * exp(-pow(wrapf(theta, -PI, PI) / 0.22, 2.0))
			return front_seam * lerpf(0.86, 0.98, sin(vn * PI) * 0.4 + 0.6),
		Vector2(2.2, 1.8), true, 0.032, Sculptor.REGION_TORSO
	)
	# B. Flowing split coat tails (rear & flanking curved 1-layer panels hanging to mid-thigh, open in front!)
	Sculptor.build_draped_cloth_flap(gc, false, 0.955, 0.545, 0.165, 0.215, 0.118, 0.172, 5, 5, 0.016, 0.018, Vector2(0.0, 0.0), Vector2(1.2, 1.1))
	for side_sign: float in [1.0, -1.0]:
		var side_grid: Array[PackedInt32Array] = []
		for r in range(5):
			var v := float(r) / 4.0
			var y := lerpf(0.950, 0.575, v)
			var row := PackedInt32Array()
			row.resize(4)
			for c in range(4):
				var u := float(c) / 3.0
				var ang := lerpf(0.55, 2.45, u) * side_sign
				var rad := lerpf(0.155, 0.195, v) + sin(u * PI * 2.0 + v * 1.5) * 0.010
				var pos := Vector3(sin(ang) * rad, y, cos(ang) * rad * 0.84)
				var fv := sin(u * PI * 2.5 + v * 1.8) * 0.65
				row[c] = gc.add_vertex(pos, Vector2(u * 0.9, v * 1.0), Sculptor.REGION_DRAPE, fv, lerpf(0.82, 0.96, v), Vector3(sin(ang), -0.1, cos(ang)))
			side_grid.append(row)
		for r in range(4):
			for c in range(3):
				var out_v := Vector3(side_sign, 0.0, 0.0)
				gc.add_quad(side_grid[r][c], side_grid[r + 1][c], side_grid[r + 1][c + 1], side_grid[r][c + 1], out_v)
	# C. Long coat sleeves (deltoid -> forearm)
	var sleeve_xs := PackedFloat32Array([0.145, 0.255, 0.415, 0.575])
	for side_sign: float in [1.0, -1.0]:
		Sculptor.build_conformal_arm_sleeve(
			gc, bref, side_sign, sleeve_xs, 8,
			func(_xa: float, theta: float, vn: float) -> Vector3:
				return Vector3(0.015, 0.010 + 0.006 * (1.0 - vn), sin(theta * 3.0 + vn * 3.0) * 0.45),
			func(_xa: float, theta: float, _vn: float) -> float:
				return 1.0 - 0.25 * maxf(0.0, -sin(theta)),
			Vector2(1.4, 1.5)
		)

	# D. Leather waist belt & contoured leather bracer cuffs
	var gl := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.22})
	var belt_ys := PackedFloat32Array([0.968, 1.005, 1.042])
	Sculptor.build_conformal_torso_shell(
		gl, bref, belt_ys, 12,
		func(_y: float, _theta: float, vn: float) -> Vector3:
			return Vector3(0.025, 0.007 * sin(vn * PI), sin(vn * PI) * 0.45),
		func(_y: float, _theta: float, _vn: float) -> float:
			return 0.90,
		Vector2(2.4, 0.4), false, 0.0, Sculptor.REGION_TORSO
	)
	var cuff_xs := PackedFloat32Array([0.555, 0.650, 0.735])
	for side_sign: float in [1.0, -1.0]:
		Sculptor.build_conformal_arm_sleeve(
			gl, bref, side_sign, cuff_xs, 8,
			func(_xa: float, _theta: float, vn: float) -> Vector3:
				return Vector3(0.017, 0.006 * (1.0 - vn), 0.25),
			func(_xa: float, _theta: float, _vn: float) -> float:
				return 0.90,
			Vector2(1.2, 0.8)
		)

	return [_part("coat", gc, coat_mat), _part("leather", gl, leather_mat)]


static func _build_shepherd_cloak(bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	# Old Shepherd's storm-proof moss-grey tunic + sculpted sweeping shoulder mantle + flowing 1-layer back cape (~490 tris)
	var wool_mat := make_psx_clothing_material("woven_cloth", Color(0.44, 0.50, 0.42), Color(0.20, 0.24, 0.19), true, Vector2(2.2, 2.0), 1.12, 0.54)
	var mantle_mat := make_psx_clothing_material("psx_worn_curtain", Color(0.36, 0.42, 0.35), Color(0.16, 0.20, 0.16), true, Vector2(1.8, 1.8), 1.14, 0.52)

	var gt := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.24, "belt_crease_mult": 1.2})
	# Inner woven wool tunic & long sleeves
	var torso_ys := PackedFloat32Array([0.845, 0.955, 1.080, 1.220, 1.355, 1.465])
	Sculptor.build_conformal_torso_shell(
		gt, bref, torso_ys, 12,
		func(_y: float, theta: float, vn: float) -> Vector3:
			return Vector3(0.015, 0.014 * (1.0 - vn), sin(theta * 4.0) * 0.48),
		func(_y: float, _theta: float, vn: float) -> float:
			return lerpf(0.84, 0.96, vn),
		Vector2(2.0, 1.8), true, 0.028, Sculptor.REGION_TORSO
	)
	var sleeve_xs := PackedFloat32Array([0.150, 0.295, 0.480, 0.695])
	for side_sign: float in [1.0, -1.0]:
		Sculptor.build_conformal_arm_sleeve(
			gt, bref, side_sign, sleeve_xs, 8,
			func(_xa: float, theta: float, _vn: float) -> Vector3:
				return Vector3(0.014, 0.010, sin(theta * 3.0) * 0.40),
			func(_xa: float, theta: float, _vn: float) -> float:
				return 1.0 - 0.24 * maxf(0.0, -sin(theta)),
			Vector2(1.4, 1.6)
		)

	# Draped broad storm-mantle shawl over shoulders + sweeping 1-layer back cloak cape!
	var gm := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.30})
	var mantle_ys := PackedFloat32Array([1.265, 1.345, 1.425, 1.488])
	Sculptor.build_conformal_torso_shell(
		gm, bref, mantle_ys, 14,
		func(_y: float, theta: float, vn: float) -> Vector3:
			# Broad flared draped rain-mantle cascading over shoulders & upper chest!
			var bell := pow(1.0 - vn, 1.2) * 0.088
			var wave := sin(theta * 6.0 + vn * 1.5)
			return Vector3(0.024, bell + wave * 0.009, wave * 0.85),
		func(_y: float, _theta: float, vn: float) -> float:
			return lerpf(0.84, 0.98, vn),
		Vector2(2.2, 0.9), false, 0.036, Sculptor.REGION_TORSO
	)
	# Sweeping 1-layer back cape hanging gracefully down behind Eterna's legs!
	Sculptor.build_draped_cloth_flap(
		gm, false,
		1.435, 0.445,
		0.205, 0.310,
		0.125, 0.225,
		7, 7,
		0.022, 0.032,
		Vector2(0.0, 0.0), Vector2(1.4, 1.6)
	)

	return [_part("tunic", gt, wool_mat), _part("mantle_cape", gm, mantle_mat)]


static func _build_greymore_plate(bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	# Forged anatomical steel cuirass (fluted chest keel, pinched wasp waist, gorget, articulated fauld lames)
	# + layered curved steel pauldrons/arms + curved iron side/rear tassets (~500 tris)
	var steel_mat := make_psx_clothing_material("armor_plate", Color(0.76, 0.78, 0.82), Color(0.30, 0.34, 0.42), false, Vector2(1.6, 1.6), 1.12)
	var iron_mat := make_psx_clothing_material("psx_riveted_iron", Color(0.46, 0.48, 0.52), Color(0.20, 0.22, 0.28), false, Vector2(2.0, 2.0), 1.14)
	var mail_mat := make_psx_clothing_material("psx_diamond_grate", Color(0.40, 0.42, 0.45), Color(0.18, 0.19, 0.22), true, Vector2(3.0, 2.4), 1.10)

	# A. Sculpted steel breastplate & fluted sternum ridge + articulated fauld waist lames
	var gc := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.30, "belt_crease_mult": 1.35})
	var plate_ys := PackedFloat32Array([0.925, 0.995, 1.075, 1.175, 1.280, 1.385, 1.465, 1.525])
	Sculptor.build_conformal_torso_shell(
		gc, bref, plate_ys, 14,
		func(y: float, theta: float, vn: float) -> Vector3:
			var front := pow(maxf(0.0, cos(theta)), 3.2)
			var keel := front * smoothstep(1.06, 1.26, y) * (1.0 - smoothstep(1.40, 1.48, y))
			# Articulated fauld skirt flares slightly below pinched waist!
			var fauld := smoothstep(1.06, 0.92, y) * 0.022
			var gorget := smoothstep(0.84, 1.0, vn) * 0.014
			var lame := sin(y * 78.0) * smoothstep(1.08, 0.93, y) * 0.55
			return Vector3(0.020, 0.010 + keel * 0.026 + fauld + gorget, keel * 0.85 + lame),
		func(y: float, theta: float, vn: float) -> float:
			var waist_seam := 1.0 - 0.24 * exp(-pow((y - 1.02) / 0.026, 2.0))
			var collar_rim := lerpf(1.0, 0.82, smoothstep(0.88, 1.0, vn))
			var side_shade := lerpf(0.84, 1.0, absf(cos(theta)))
			return waist_seam * collar_rim * side_shade,
		Vector2(1.8, 1.5), true, 0.022, Sculptor.REGION_TORSO
	)

	# B. Layered curved steel pauldrons + anatomical vambraces on Left & Right arms
	var ga := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.28})
	var pauldron_xs := PackedFloat32Array([0.145, 0.205, 0.268, 0.325])
	var vamb_xs := PackedFloat32Array([0.485, 0.590, 0.710])
	for side_sign: float in [1.0, -1.0]:
		Sculptor.build_conformal_arm_sleeve(
			ga, bref, side_sign, pauldron_xs, 8,
			func(_xa: float, theta: float, vn: float) -> Vector3:
				# Domed overlapping shoulder pauldron cap arches highest on top (+Y)!
				var top_w := maxf(0.0, sin(theta))
				var dome := sin(vn * PI) * 0.026 * (0.45 + 0.55 * top_w)
				var lame := sin(vn * PI * 3.0) * 0.45
				return Vector3(0.020, dome + 0.010 * top_w, dome * 24.0 + lame),
			func(_xa: float, theta: float, _vn: float) -> float:
				return lerpf(0.66, 1.04, sin(theta) * 0.5 + 0.5),
			Vector2(1.2, 1.0)
		)
		Sculptor.build_conformal_arm_sleeve(
			ga, bref, side_sign, vamb_xs, 8,
			func(_xa: float, _theta: float, vn: float) -> Vector3:
				return Vector3(0.016, 0.008 * (1.0 - vn * 0.4), 0.30 * (1.0 - vn)),
			func(_xa: float, theta: float, _vn: float) -> float:
				return lerpf(0.76, 1.0, sin(theta) * 0.5 + 0.5),
			Vector2(1.2, 1.0)
		)

	# C. Curved dark-iron hip tassets (left, right, back) + chainmail under-sleeves
	var gt := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.25})
	Sculptor.build_draped_cloth_flap(gt, false, 0.945, 0.720, 0.145, 0.165, 0.122, 0.144, 4, 3, 0.006, 0.004, Vector2.ZERO, Vector2(1.0, 0.8))
	for side_sign: float in [1.0, -1.0]:
		var tg: Array[PackedInt32Array] = []
		for r in range(4):
			var v := float(r) / 3.0
			var y := lerpf(0.945, 0.715, v)
			var row := PackedInt32Array()
			row.resize(4)
			for c in range(4):
				var u := float(c) / 3.0
				var ang := lerpf(0.75, 2.35, u) * side_sign
				var rad := lerpf(0.165, 0.192, v)
				var pos := Vector3(sin(ang) * rad, y, cos(ang) * rad * 0.86)
				row[c] = gt.add_vertex(pos, Vector2(u, v), Sculptor.REGION_DRAPE, sin(v * PI * 3.0) * 0.55, lerpf(0.80, 0.96, v), Vector3(sin(ang), 0.0, cos(ang)))
			tg.append(row)
		for r in range(3):
			for c in range(3):
				gt.add_quad(tg[r][c], tg[r + 1][c], tg[r + 1][c + 1], tg[r][c + 1], Vector3(side_sign, 0.0, 0.0))

	# Chainmail elbow/upper-arm sleeves beneath pauldrons
	var gm := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.18})
	var mail_xs := PackedFloat32Array([0.305, 0.405, 0.500])
	for side_sign: float in [1.0, -1.0]:
		Sculptor.build_conformal_arm_sleeve(
			gm, bref, side_sign, mail_xs, 8,
			func(_xa: float, _theta: float, _vn: float) -> Vector3:
				return Vector3(0.012, 0.004, 0.0),
			func(_xa: float, theta: float, _vn: float) -> float:
				return 1.0 - 0.24 * maxf(0.0, -sin(theta)),
			Vector2(1.4, 1.0)
		)

	return [_part("cuirass", gc, steel_mat), _part("arms", ga, steel_mat), _part("tassets", gt, iron_mat), _part("mail", gm, mail_mat)]


# =============================================================================
# 3. FOOTWEAR ("feet") — Contoured Anatomical Boots & Sabatons (~420-460 tris pair)
#    - drifter_boots     : Halvard's Starter Boots — curved medieval leather boots w/ flared cuff
#    - shepherd_boots    : Warm mud-worn coastal boots w/ thick woven gaiter cuffs
#    - greymore_sabatons : Articulated gothic steel war-boots w/ peaked toes & shin guards
# =============================================================================
static func _build_footwear_parts(item_id: String, bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	if item_id == "greymore_sabatons":
		var steel_mat := make_psx_clothing_material("armor_plate", Color(0.74, 0.76, 0.80), Color(0.28, 0.31, 0.38), false, Vector2(1.6, 1.6), 1.12)
		var g_l := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.28})
		var g_r := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.28})
		Sculptor.build_anatomical_boot(g_l, bref, 1.0, 0.295, 0.016, 0.022, true, Vector2(1.4, 1.5))
		Sculptor.build_anatomical_boot(g_r, bref, -1.0, 0.295, 0.016, 0.022, true, Vector2(1.4, 1.5))
		return [_part("boot_l", g_l, steel_mat), _part("boot_r", g_r, steel_mat)]

	var is_shepherd := (item_id == "shepherd_boots")
	var boot_col := Color(0.45, 0.35, 0.25) if is_shepherd else Color(0.32, 0.25, 0.19)
	var shadow_col := Color(0.20, 0.14, 0.10) if is_shepherd else Color(0.15, 0.11, 0.08)
	var boot_mat := make_psx_clothing_material("hilt_wrapped", boot_col, shadow_col, false, Vector2(1.8, 1.8), 1.12)

	var g_l := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.24})
	var g_r := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.24})
	var shaft_h := 0.285 if is_shepherd else 0.265
	var flare := 0.022 if is_shepherd else 0.018
	Sculptor.build_anatomical_boot(g_l, bref, 1.0, shaft_h, flare, 0.008, false, Vector2(1.5, 1.6))
	Sculptor.build_anatomical_boot(g_r, bref, -1.0, shaft_h, flare, 0.008, false, Vector2(1.5, 1.6))
	return [_part("boot_l", g_l, boot_mat), _part("boot_r", g_r, boot_mat)]


# =============================================================================
# 4. HEADGEAR ("head") — Sculpted Non-Boxy Hoods & Gothic Sallet Helm (~380-440 tris)
#    - weathered_hood : Pure 1-layer draped traveler's hood & shoulder cowl
#    - shepherd_hood  : Deeper moss-grey woven shepherd's cowl & capelet
#    - greymore_helm  : Curved gothic sallet dome, swept lobster-tail neck guard & visor ridge
# =============================================================================
static func _build_headgear_parts(item_id: String, bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	if item_id == "greymore_helm":
		return _build_greymore_helm(bref, bm)
	return _build_cloth_hood(item_id == "shepherd_hood", bref, bm)


static func _build_cloth_hood(is_shepherd: bool, bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	# Pure 1-layer sculpted cloth hood (frames face cleanly without hiding eyes!) + draped shoulder cowl (~400 tris)
	var main_col := Color(0.46, 0.52, 0.43) if is_shepherd else Color(0.38, 0.42, 0.46)
	var sh_col := Color(0.20, 0.24, 0.19) if is_shepherd else Color(0.16, 0.18, 0.22)
	var cloth_mat := make_psx_clothing_material("woven_cloth", main_col, sh_col, true, Vector2(2.0, 2.0), 1.14, 0.46)

	var gh := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.28})
	# A. Curved 1-layer hood shell arching over crown & framing cheekbones, tapering back into a soft medieval hood point!
	# Built as longitudinal ribs from front brow arch (v=0) sweeping back to hood point tail (v=1)
	var arc_segs := 12 # Around face opening: right jaw -> right temple -> brow crown -> left temple -> left jaw
	var depth_rings := 8
	var grid: Array[PackedInt32Array] = []
	for r in range(depth_rings + 1):
		var v := float(r) / float(depth_rings) # 0 = front face-framing brow rim, 1 = rear hanging hood point
		var row := PackedInt32Array()
		row.resize(arc_segs + 1)
		for c in range(arc_segs + 1):
			var u := float(c) / float(arc_segs)
			# phi goes from -0.78*PI (right lower cheek/neck) through 0 (top crown) to +0.78*PI (left lower cheek/neck)
			var phi := lerpf(-0.78 * PI, 0.78 * PI, u)
			var sp := sin(phi)
			var cp := cos(phi)
			# Taper smoothly toward a draped rear tail point at v -> 1!
			var open_scale := lerpf(1.04, 0.14, pow(v, 1.35))
			var rx := 0.128 * open_scale
			var ry := 0.142 * open_scale
			var arch_center_y := lerpf(1.668, 1.595, pow(v, 1.25)) - (0.015 if is_shepherd else 0.0) * v
			var z_pos := lerpf(0.095, -0.225, pow(v, 0.92)) + cp * 0.032 * (1.0 - v)
			# Organic subtle drapery folds along the hood crown & cheeks
			var fold := sin(u * PI * 4.0 + v * 2.2) * (0.35 + 0.65 * v)
			var x := sp * (rx + fold * 0.005)
			var y := arch_center_y + cp * (ry + fold * 0.005)
			# Ensure hood clears head cleanly at front/sides
			if v < 0.72:
				var d_head := Vector3(x, y - 1.665, z_pos - 0.002)
				var min_d := 0.122
				if d_head.length() < min_d and d_head.length() > 0.001:
					var pushed := d_head.normalized() * min_d
					x = pushed.x
					y = 1.665 + pushed.y
					z_pos = 0.002 + pushed.z
			var eao := lerpf(0.76, 1.0, smoothstep(0.0, 0.28, v)) * lerpf(1.0, 0.80, smoothstep(0.78, 1.0, v))
			var nrm := Vector3(sp, cp, -0.35 * v).normalized()
			row[c] = gh.add_vertex(Vector3(x, y, z_pos), Vector2(u * 1.4, v * 1.3), Sculptor.REGION_HEAD, fold * 0.78, eao, nrm)
		grid.append(row)
	for r in range(depth_rings):
		for c in range(arc_segs):
			var a := grid[r][c]
			var b := grid[r][c + 1]
			var cc := grid[r + 1][c + 1]
			var d := grid[r + 1][c]
			var mid := (gh.verts[a] + gh.verts[b] + gh.verts[cc] + gh.verts[d]) * 0.25
			var out_v := Vector3(mid.x, mid.y - 1.63, mid.z - 0.02)
			gh.add_quad(a, b, cc, d, out_v)

	# B. Draped shoulder-hugging cowl capelet seated over collarbone & upper back (~160 tris)
	var gc := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.26})
	var cowl_ys := PackedFloat32Array([1.345 if is_shepherd else 1.375, 1.425, 1.480, 1.535])
	Sculptor.build_conformal_torso_shell(
		gc, bref, cowl_ys, 14,
		func(_y: float, theta: float, vn: float) -> Vector3:
			var flare := pow(1.0 - vn, 1.15) * (0.068 if is_shepherd else 0.052)
			var wave := sin(theta * 6.0 + vn * 1.6)
			return Vector3(0.018, flare + wave * 0.006, wave * 0.75),
		func(_y: float, _theta: float, vn: float) -> float:
			return lerpf(0.84, 0.78, vn),
		Vector2(2.0, 0.8), false, 0.024, Sculptor.REGION_HEAD
	)

	return [_part("hood", gh, cloth_mat), _part("cowl", gc, cloth_mat)]


static func _build_greymore_helm(_bref: Sculptor.BodySurfaceRef, bm: Dictionary) -> Array:
	# Sculpted gothic sallet helmet: curved cranial dome + swept lobster-tail neck guard + bevelled brow visor & crest (~420 tris)
	var steel_mat := make_psx_clothing_material("armor_plate", Color(0.74, 0.76, 0.80), Color(0.28, 0.31, 0.38), false, Vector2(1.5, 1.5), 1.12)
	var trim_mat := make_psx_clothing_material("psx_riveted_iron", Color(0.46, 0.44, 0.42), Color(0.20, 0.20, 0.24), false, Vector2(2.0, 2.0), 1.12)

	var gd := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.28})
	# A. Smooth curved sallet dome + swept flared rear lobster-tail neck guard (16 segs x 7 lat rings)
	var segs := 16
	var lat_specs := [
		# [y_front, y_back, rx, rz_front, rz_back, fold, eao]
		[1.648, 1.535, 0.118, 0.126, 0.195, -0.35, 0.78], # Lower sallet brim & swept rear tail!
		[1.668, 1.588, 0.122, 0.132, 0.168,  0.30, 0.90], # Visor brow ridge & neck flare
		[1.695, 1.645, 0.120, 0.124, 0.138,  0.15, 0.96], # Upper brow / temples
		[1.732, 1.712, 0.112, 0.116, 0.124,  0.12, 1.00], # Upper parietal curve
		[1.768, 1.760, 0.088, 0.094, 0.098,  0.22, 1.02], # Crown slope
		[1.796, 1.794, 0.048, 0.056, 0.058,  0.35, 1.04], # High crown keel
		[1.812, 1.812, 0.008, 0.014, 0.014,  0.50, 1.06], # Apex peak
	]
	var rings: Array[PackedInt32Array] = []
	for li in range(lat_specs.size()):
		var ls: Array = lat_specs[li]
		var yf := float(ls[0])
		var yb := float(ls[1])
		var rx := float(ls[2])
		var rzf := float(ls[3])
		var rzb := float(ls[4])
		var fval := float(ls[5])
		var eao := float(ls[6])
		var vn := float(li) / float(lat_specs.size() - 1)
		var ring := PackedInt32Array()
		ring.resize(segs + 1)
		for si in range(segs + 1):
			var u := float(si) / float(segs)
			var theta := u * TAU # 0 = +Z front, PI = -Z back
			var st := sin(theta)
			var ct := cos(theta)
			var back_w := clampf(-ct * 0.5 + 0.5, 0.0, 1.0)
			# Cheek guards dip cleanly down on left/right sides (|st| > 0.65) on bottom ring!
			var cheek_dip := 0.042 * pow(absf(st), 2.4) * (1.0 - smoothstep(0.0, 0.35, vn))
			var y := lerpf(yf, yb, back_w) - cheek_dip
			var rz := rzf if ct >= 0.0 else rzb
			# Subtle central gothic medial crest keel running front-to-back across crown
			var crest := exp(-pow(st / 0.22, 2.0)) * smoothstep(0.35, 0.90, vn) * 0.014
			var pos := Vector3(st * rx, y + crest, ct * rz - 0.006)
			var nrm := Vector3(st, vn * 0.85, ct).normalized()
			ring[si] = gd.add_vertex(pos, Vector2(u * 1.6, (1.0 - vn) * 1.2), Sculptor.REGION_HEAD, fval + crest * 22.0, eao, nrm)
		rings.append(ring)
	for li in range(rings.size() - 1):
		var ra := rings[li]
		var rb := rings[li + 1]
		for si in range(segs):
			var a := ra[si]
			var b := ra[si + 1]
			var c := rb[si + 1]
			var d := rb[si]
			var mid := (gd.verts[a] + gd.verts[b] + gd.verts[c] + gd.verts[d]) * 0.25
			var out_v := Vector3(mid.x, mid.y - 1.66, mid.z)
			gd.add_quad(a, d, c, b, out_v)

	# B. Riveted dark-iron visor browband & central comb ridge (~96 tris)
	var gt := Sculptor.GarmentMeshBuilder.new(bm, {"fold_shade_amp": 0.24})
	var band_ys := [1.652, 1.682]
	var b_rings: Array[PackedInt32Array] = []
	for bi in range(2):
		var row := PackedInt32Array()
		row.resize(segs + 1)
		for si in range(segs + 1):
			var u := float(si) / float(segs)
			var theta := u * TAU
			var st := sin(theta)
			var ct := cos(theta)
			var back_w := clampf(-ct * 0.5 + 0.5, 0.0, 1.0)
			var y := lerpf(band_ys[bi], band_ys[bi] - 0.068, back_w)
			var rx := 0.128
			var rz := 0.140 if ct >= 0.0 else 0.172
			var pos := Vector3(st * rx, y, ct * rz - 0.006)
			row[si] = gt.add_vertex(pos, Vector2(u * 2.0, float(bi) * 0.4), Sculptor.REGION_HEAD, 0.35 if bi == 1 else -0.35, 0.86, Vector3(st, 0.1, ct))
		b_rings.append(row)
	for si in range(segs):
		var a := b_rings[0][si]
		var b := b_rings[0][si + 1]
		var c := b_rings[1][si + 1]
		var d := b_rings[1][si]
		var mid := (gt.verts[a] + gt.verts[b] + gt.verts[c] + gt.verts[d]) * 0.25
		gt.add_quad(a, d, c, b, Vector3(mid.x, 0.0, mid.z))

	return [_part("dome", gd, steel_mat), _part("brow_trim", gt, trim_mat)]
