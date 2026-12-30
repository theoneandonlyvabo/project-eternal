class_name KangalDogMesh
extends RefCounted

# Authentic PS1/PSX Textured Low-Poly Anatolian Kangal Shepherd Dog (FCI No. 331 / *Karabas*)
# Built as ONE UV-mapped, Gouraud-shaded ArrayMesh bound to a 15-bone Skeleton3D:
#   - 128x128 Nearest-filtered 15-bit RGB555 CLUT fur & collar atlas (`kangal_albedo.png`)
#     matching ETERNAFALL's Elden Ring / PS1 character texturing pipeline (same tier as player_eterna_albedo.png)
#   - Authentic FCI Kangal proportions: rectangular athletic frame (length ~12% > withers height 0.78m),
#     deep chest to elbows, strong sloped shoulders, muscular heavy-boned legs & hocks, broad flat skull,
#     moderate stop, blunt rectangular black *Karabas* muzzle, dark triangular hanging ears,
#     proud open-curled sickle tail, and traditional *civili tasma* spiked shepherd leather collar
#   - Smooth Gouraud per-vertex normals across organic fur loops + crisp facets on leather/iron collar spikes
#   - Subtle vertex-color baked AO + full solid & spectral Conjure Dog rendering support

const KANGAL_ALBEDO_TEX: Texture2D = preload("res://assets/models/characters/kangal_albedo.png")

const B_ROOT := 0
const B_PELVIS := 1
const B_CHEST := 2
const B_NECK := 3
const B_HEAD := 4
const B_TAIL_BASE := 5
const B_TAIL_TIP := 6
const B_FL_UPPER := 7
const B_FL_LOWER := 8
const B_FR_UPPER := 9
const B_FR_LOWER := 10
const B_HL_UPPER := 11
const B_HL_LOWER := 12
const B_HR_UPPER := 13
const B_HR_LOWER := 14
const BONE_COUNT := 15

# Local +Z = Forward, +Y = Up, +X = Left (mirrored across X = 0). Paws planted flush on Y = 0.0!
# FCI No. 331 Kangal scale: withers 0.78m, chest-to-rump 0.88m (1.13x height), chest depth 0.39m (elbow height).
const BONE_DEFS := [
	{"name": "Root",     "parent": -1,          "pos": Vector3( 0.00, 0.59,  0.00)},
	{"name": "Pelvis",   "parent": B_ROOT,      "pos": Vector3( 0.00, 0.61, -0.32)},
	{"name": "Chest",    "parent": B_ROOT,      "pos": Vector3( 0.00, 0.59,  0.24)},
	{"name": "Neck",     "parent": B_CHEST,     "pos": Vector3( 0.00, 0.70,  0.43)},
	{"name": "Head",     "parent": B_NECK,      "pos": Vector3( 0.00, 0.87,  0.58)},
	{"name": "TailBase", "parent": B_PELVIS,    "pos": Vector3( 0.00, 0.69, -0.52)},
	{"name": "TailTip",  "parent": B_TAIL_BASE, "pos": Vector3( 0.00, 0.87, -0.66)},
	{"name": "FL_Upper", "parent": B_CHEST,     "pos": Vector3(-0.118, 0.53,  0.295)},
	{"name": "FL_Lower", "parent": B_FL_UPPER,  "pos": Vector3(-0.116, 0.25,  0.305)},
	{"name": "FR_Upper", "parent": B_CHEST,     "pos": Vector3( 0.118, 0.53,  0.295)},
	{"name": "FR_Lower", "parent": B_FR_UPPER,  "pos": Vector3( 0.116, 0.25,  0.305)},
	{"name": "HL_Upper", "parent": B_PELVIS,    "pos": Vector3(-0.120, 0.55, -0.375)},
	{"name": "HL_Lower", "parent": B_HL_UPPER,  "pos": Vector3(-0.116, 0.24, -0.470)},
	{"name": "HR_Upper", "parent": B_PELVIS,    "pos": Vector3( 0.120, 0.55, -0.375)},
	{"name": "HR_Lower", "parent": B_HR_UPPER,  "pos": Vector3( 0.116, 0.24, -0.470)},
]

# Mirrored dorsal->ventral UV v-fractions for 8-vertex octagonal rings (indices 0..7 CW from +Z)
const TORSO_V_FRACS := [0.02, 0.28, 0.56, 0.80, 0.98, 0.80, 0.56, 0.28]
const HEAD_V_FRACS  := [0.03, 0.24, 0.50, 0.76, 0.97, 0.76, 0.50, 0.24]

static var _cached_solid_mesh: ArrayMesh = null
static var _cached_spectral_mesh: ArrayMesh = null


static func build_rig(parent: Node3D, spectral: bool = false) -> Dictionary:
	var root := Node3D.new()
	root.name = "KangalRig"
	parent.add_child(root)

	var skel := Skeleton3D.new()
	skel.name = "KangalSkeleton"
	root.add_child(skel)

	for i in range(BONE_COUNT):
		var def: Dictionary = BONE_DEFS[i]
		skel.add_bone(str(def["name"]))
	for i in range(BONE_COUNT):
		var def: Dictionary = BONE_DEFS[i]
		var p_idx: int = int(def["parent"])
		if p_idx >= 0:
			skel.set_bone_parent(i, p_idx)
		var world_p: Vector3 = def["pos"] as Vector3
		var parent_world_p := Vector3.ZERO if p_idx < 0 else (BONE_DEFS[p_idx]["pos"] as Vector3)
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, world_p - parent_world_p))
	skel.reset_bone_poses()

	var mi := MeshInstance3D.new()
	mi.name = "KangalLowPolyMesh"
	mi.mesh = _get_or_build_mesh(spectral)
	mi.material_override = _make_material(spectral)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = skel.create_skin_from_rest_transforms()

	var bone_eulers: Array[Vector3] = []
	bone_eulers.resize(BONE_COUNT)
	for i in range(BONE_COUNT):
		bone_eulers[i] = Vector3.ZERO

	return {
		"root": root,
		"skeleton": skel,
		"mesh": mi,
		"bone_eulers": bone_eulers,
		"root_offset": Vector3.ZERO,
	}


static func _make_material(spectral: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_texture = KANGAL_ALBEDO_TEX
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.metallic = 0.0
	if spectral:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.58, 1.0, 0.78, 0.84)
		mat.emission_enabled = true
		mat.emission = Color(0.24, 0.86, 0.56)
		mat.emission_texture = KANGAL_ALBEDO_TEX
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission_energy_multiplier = 0.75
	else:
		mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	return mat


# ---------------------------------------------------------------------------
# UV-MAPPED PSX LOW-POLY MESH BUILDER (Smooth Gouraud Groups + Outward Winding)
# ---------------------------------------------------------------------------

class _MeshAcc:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var smooth_groups := PackedInt32Array()

	# Godot front-face winding is CLOCKWISE from outside -> outward normal is (p2 - p0) x (p1 - p0).
	func add_tri(
		p0: Vector3, uv0: Vector2, c0: Color, b0: Array,
		p1: Vector3, uv1: Vector2, c1: Color, b1: Array,
		p2: Vector3, uv2: Vector2, c2: Color, b2: Array,
		smooth_group: int = 1
	) -> void:
		var cross_v := (p2 - p0).cross(p1 - p0)
		if cross_v.length_squared() < 1e-10:
			return
		var n := cross_v.normalized()
		verts.append(p0); verts.append(p1); verts.append(p2)
		norms.append(n);  norms.append(n);  norms.append(n)
		uvs.append(uv0);  uvs.append(uv1);  uvs.append(uv2)
		cols.append(c0);  cols.append(c1);  cols.append(c2)
		smooth_groups.append(smooth_group)
		smooth_groups.append(smooth_group)
		smooth_groups.append(smooth_group)
		for bdata: Array in [b0, b1, b2]:
			for k in range(4):
				bones.append(int(bdata[k * 2]))
				weights.append(float(bdata[k * 2 + 1]))

	func add_tri_outward(
		p0: Vector3, uv0: Vector2, c0: Color, b0: Array,
		p1: Vector3, uv1: Vector2, c1: Color, b1: Array,
		p2: Vector3, uv2: Vector2, c2: Color, b2: Array,
		interior_ref: Vector3,
		smooth_group: int = 1
	) -> void:
		var tri_c := (p0 + p1 + p2) / 3.0
		var n := (p2 - p0).cross(p1 - p0)
		if n.dot(tri_c - interior_ref) < 0.0:
			add_tri(p0, uv0, c0, b0, p2, uv2, c2, b2, p1, uv1, c1, b1, smooth_group)
		else:
			add_tri(p0, uv0, c0, b0, p1, uv1, c1, b1, p2, uv2, c2, b2, smooth_group)

	func add_quad_outward(
		p0: Vector3, uv0: Vector2, c0: Color, b0: Array,
		p1: Vector3, uv1: Vector2, c1: Color, b1: Array,
		p2: Vector3, uv2: Vector2, c2: Color, b2: Array,
		p3: Vector3, uv3: Vector2, c3: Color, b3: Array,
		interior_ref: Vector3,
		smooth_group: int = 1
	) -> void:
		add_tri_outward(p0, uv0, c0, b0, p1, uv1, c1, b1, p2, uv2, c2, b2, interior_ref, smooth_group)
		add_tri_outward(p0, uv0, c0, b0, p2, uv2, c2, b2, p3, uv3, c3, b3, interior_ref, smooth_group)

	func build() -> ArrayMesh:
		# Compute authentic PS1 Gouraud smooth vertex normals per smooth_group (group 0 keeps crisp flat facets!)
		var accum: Dictionary = {}
		var vcount := verts.size()
		for i in range(vcount):
			var sg := smooth_groups[i]
			if sg <= 0:
				continue
			var p := verts[i]
			var key := Vector4i(
				int(roundf(p.x * 1000.0)),
				int(roundf(p.y * 1000.0)),
				int(roundf(p.z * 1000.0)),
				sg
			)
			accum[key] = (accum.get(key, Vector3.ZERO) as Vector3) + norms[i]
		for i in range(vcount):
			var sg := smooth_groups[i]
			if sg <= 0:
				continue
			var p := verts[i]
			var key := Vector4i(
				int(roundf(p.x * 1000.0)),
				int(roundf(p.y * 1000.0)),
				int(roundf(p.z * 1000.0)),
				sg
			)
			var sn: Vector3 = accum[key] as Vector3
			if sn.length_squared() > 1e-8:
				norms[i] = sn.normalized()

		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return am


static func _bw(b0: int, w0: float = 1.0, b1: int = 0, w1: float = 0.0) -> Array:
	var s := w0 + w1
	if s <= 0.0001:
		return [b0, 1.0, 0, 0.0, 0, 0.0, 0, 0.0]
	return [b0, w0 / s, b1, w1 / s, 0, 0.0, 0, 0.0]


# Subtle baked PS1 vertex-color AO per dorsal->ventral ring position (multiplies cleanly with albedo_texture!)
static func _ao_color(v_frac: float, extra_dim: float = 1.0) -> Color:
	var shade := lerpf(1.0, 0.84, clampf((v_frac - 0.55) / 0.45, 0.0, 1.0)) * extra_dim
	return Color(shade, shade * 0.99, shade * 0.97, 1.0)


# 8-vertex mirror-symmetric beveled octagonal ring around X = 0 (indices 0..7 CW when viewed from +Z):
static func _make_octa_ring(
	z_top: float, z_mid: float, z_bot: float,
	y_top: float, y_bot: float,
	w_mid: float, w_top_ratio: float = 0.64, w_bot_ratio: float = 0.58,
	y_mid_ratio: float = 0.52,
	bdata: Array = []
) -> Dictionary:
	var h := y_top - y_bot
	var y_mid := y_bot + h * y_mid_ratio
	var y_ut := lerpf(y_mid, y_top, 0.72)
	var y_ub := lerpf(y_bot, y_mid, 0.30)
	var wt := w_mid * w_top_ratio
	var wb := w_mid * w_bot_ratio
	var pts: Array[Vector3] = [
		Vector3( 0.0, y_top, z_top),
		Vector3(  wt, y_ut,  lerpf(z_top, z_mid, 0.55)),
		Vector3( w_mid, y_mid, z_mid),
		Vector3(  wb, y_ub,  lerpf(z_mid, z_bot, 0.55)),
		Vector3( 0.0, y_bot, z_bot),
		Vector3( -wb, y_ub,  lerpf(z_mid, z_bot, 0.55)),
		Vector3(-w_mid, y_mid, z_mid),
		Vector3( -wt, y_ut,  lerpf(z_top, z_mid, 0.55)),
	]
	var center := Vector3(0.0, (y_top + y_bot) * 0.5, (z_top + z_mid + z_bot) / 3.0)
	var bw_use := bdata if not bdata.is_empty() else _bw(B_ROOT, 1.0)
	return {"pts": pts, "center": center, "bw": bw_use}


# 6-vertex hexagonal cross-section ring oriented cleanly around a tangent/axis (for legs!)
static func _make_hex_ring(
	center: Vector3,
	rx: float,
	rz: float,
	tilt_x_rad: float,
	bdata: Array
) -> Dictionary:
	var pts: Array[Vector3] = []
	var rot := Basis(Vector3.RIGHT, tilt_x_rad)
	for i in range(6):
		var a := float(i) * (TAU / 6.0)
		var local := Vector3(sin(a) * rx, 0.0, cos(a) * rz)
		pts.append(center + rot * local)
	return {"pts": pts, "center": center, "bw": bdata}


static func _stitch_octa_uv(
	acc: _MeshAcc,
	r_back: Dictionary,
	r_front: Dictionary,
	u_back: float,
	u_front: float,
	v_min: float,
	v_max: float,
	v_fracs: Array,
	smooth_group: int = 1,
	ao_back: float = 1.0,
	ao_front: float = 1.0
) -> void:
	var pb: Array[Vector3] = r_back["pts"]
	var pf: Array[Vector3] = r_front["pts"]
	var bb: Array = r_back["bw"]
	var bf: Array = r_front["bw"]
	var ref_c := ((r_back["center"] as Vector3) + (r_front["center"] as Vector3)) * 0.5
	var n := pb.size()
	for i in range(n):
		var j := (i + 1) % n
		var vf_i := float(v_fracs[i])
		var vf_j := float(v_fracs[j])
		var v_i := lerpf(v_min, v_max, vf_i)
		var v_j := lerpf(v_min, v_max, vf_j)
		var cb_i := _ao_color(vf_i, ao_back)
		var cb_j := _ao_color(vf_j, ao_back)
		var cf_i := _ao_color(vf_i, ao_front)
		var cf_j := _ao_color(vf_j, ao_front)
		acc.add_quad_outward(
			pb[i], Vector2(u_back, v_i), cb_i, bb,
			pb[j], Vector2(u_back, v_j), cb_j, bb,
			pf[j], Vector2(u_front, v_j), cf_j, bf,
			pf[i], Vector2(u_front, v_i), cf_i, bf,
			ref_c, smooth_group
		)


static func _stitch_hex_tube_uv(
	acc: _MeshAcc,
	rings: Array[Dictionary],
	v_coords: Array[float],
	u_min: float,
	u_max: float,
	smooth_group: int,
	cap_start: bool = false,
	cap_end: bool = true,
	side_sign: float = 1.0
) -> void:
	# Wraps cleanly 0..6 across u_min..u_max with seam duplication so textures NEVER streak backwards!
	for k in range(rings.size() - 1):
		var r0: Dictionary = rings[k]
		var r1: Dictionary = rings[k + 1]
		var p0: Array[Vector3] = r0["pts"]
		var p1: Array[Vector3] = r1["pts"]
		var b0: Array = r0["bw"]
		var b1: Array = r1["bw"]
		var ref_c := ((r0["center"] as Vector3) + (r1["center"] as Vector3)) * 0.5
		var v0 := v_coords[k]
		var v1 := v_coords[k + 1]
		for i in range(6):
			var j := (i + 1) % 6
			var f0 := float(i) / 6.0
			var f1 := float(i + 1) / 6.0
			# Mirror u across left/right legs so inner-leg AO (u ~ 0.75) always faces inward toward X = 0!
			var u0 := lerpf(u_min, u_max, f0 if side_sign >= 0.0 else (1.0 - f0))
			var u1 := lerpf(u_min, u_max, f1 if side_sign >= 0.0 else (1.0 - f1))
			# Subtle inward-facing vertex AO on the inner side of the leg
			var a0 := 0.90 if ((p0[i].x - ref_c.x) * side_sign < -0.01) else 1.0
			var a1 := 0.90 if ((p0[j].x - ref_c.x) * side_sign < -0.01) else 1.0
			var c0 := Color(a0, a0, a0, 1.0)
			var c1 := Color(a1, a1, a1, 1.0)
			acc.add_quad_outward(
				p0[i], Vector2(u0, v0), c0, b0,
				p0[j], Vector2(u1, v0), c1, b0,
				p1[j], Vector2(u1, v1), c1, b1,
				p1[i], Vector2(u0, v1), c0, b1,
				ref_c, smooth_group
			)
	if cap_start and rings.size() >= 2:
		var r0: Dictionary = rings[0]
		var pl: Array[Vector3] = r0["pts"]
		var bl: Array = r0["bw"]
		var c: Vector3 = r0["center"] as Vector3
		var inner_ref: Vector3 = rings[1]["center"] as Vector3
		var uc := (u_min + u_max) * 0.5
		var vc := v_coords[0]
		var col := Color(0.88, 0.88, 0.88, 1.0)
		for i in range(6):
			var j := (i + 1) % 6
			var u0 := lerpf(u_min, u_max, float(i) / 6.0)
			var u1 := lerpf(u_min, u_max, float(i + 1) / 6.0)
			acc.add_tri_outward(c, Vector2(uc, vc), col, bl, pl[i], Vector2(u0, vc), col, bl, pl[j], Vector2(u1, vc), col, bl, inner_ref, smooth_group)
	if cap_end and rings.size() >= 2:
		var last: Dictionary = rings[rings.size() - 1]
		var pl: Array[Vector3] = last["pts"]
		var bl: Array = last["bw"]
		var c: Vector3 = last["center"] as Vector3
		var inner_ref: Vector3 = rings[rings.size() - 2]["center"] as Vector3
		var uc := (u_min + u_max) * 0.5
		var vc := v_coords[v_coords.size() - 1]
		var col := Color(0.82, 0.82, 0.82, 1.0)
		for i in range(6):
			var j := (i + 1) % 6
			var u0 := lerpf(u_min, u_max, float(i) / 6.0)
			var u1 := lerpf(u_min, u_max, float(i + 1) / 6.0)
			acc.add_tri_outward(c, Vector2(uc, vc), col, bl, pl[i], Vector2(u0, vc), col, bl, pl[j], Vector2(u1, vc), col, bl, inner_ref, smooth_group)


static func _add_collar_spike(
	acc: _MeshAcc,
	base_pos: Vector3,
	out_dir: Vector3,
	length: float,
	base_radius: float,
	bw: Array
) -> void:
	# Chunky 4-sided PS1 forged-iron wolf-defense spike (*civili tasma*) -> mapped to Region F2 (u: 0.76..0.99, v: 0.76..0.99)
	var d := out_dir.normalized()
	var ref_v := Vector3.UP if absf(d.dot(Vector3.UP)) < 0.85 else Vector3.FORWARD
	var t1 := d.cross(ref_v).normalized()
	var t2 := d.cross(t1).normalized()
	var bpts: Array[Vector3] = [
		base_pos + t1 * base_radius,
		base_pos + t2 * base_radius,
		base_pos - t1 * base_radius,
		base_pos - t2 * base_radius,
	]
	var tip := base_pos + d * length
	var inner_ref := base_pos + d * (length * 0.25)
	var uv_tip := Vector2(0.875, 0.98)
	var col_b := Color(0.92, 0.92, 0.92, 1.0)
	var col_t := Color(1.0, 1.0, 1.0, 1.0)
	for i in range(4):
		var j := (i + 1) % 4
		var u0 := lerpf(0.77, 0.98, float(i) / 4.0)
		var u1 := lerpf(0.77, 0.98, float(i + 1) / 4.0)
		acc.add_tri_outward(
			bpts[i], Vector2(u0, 0.77), col_b, bw,
			bpts[j], Vector2(u1, 0.77), col_b, bw,
			tip, uv_tip, col_t, bw,
			inner_ref, 0
		)


static func _get_or_build_mesh(spectral: bool) -> ArrayMesh:
	if spectral and _cached_spectral_mesh != null:
		return _cached_spectral_mesh
	if not spectral and _cached_solid_mesh != null:
		return _cached_solid_mesh

	var acc := _MeshAcc.new()

	# =========================================================================
	# 1. CONTINUOUS MIRROR-EXTRUDED FCI KANGAL SPINE (Torso + Neck + Broad Skull + Blunt Karabas Muzzle)
	#    Rectangular athletic proportions: withers 0.78m, body length 0.88m (1.13x), chest depth 0.39m!
	# =========================================================================
	var spine_rings: Array[Dictionary] = [
		# 0: Rear Rump / Croup slope
		_make_octa_ring(-0.52, -0.55, -0.51,  0.695, 0.515,  0.122, 0.64, 0.62, 0.54, _bw(B_PELVIS, 1.0)),
		# 1: Pelvis / Muscular Haunches
		_make_octa_ring(-0.37, -0.37, -0.35,  0.750, 0.500,  0.174, 0.66, 0.62, 0.52, _bw(B_PELVIS, 1.0)),
		# 2: Athletic Tucked Loin / Waist (crisp guardian canine tuck-up!)
		_make_octa_ring(-0.14, -0.14, -0.12,  0.745, 0.510,  0.138, 0.64, 0.56, 0.52, _bw(B_PELVIS, 0.5, B_CHEST, 0.5)),
		# 3: Mid Ribcage (well-sprung deep barrel ribs)
		_make_octa_ring( 0.10,  0.11,  0.12,  0.760, 0.405,  0.180, 0.66, 0.58, 0.52, _bw(B_CHEST, 1.0)),
		# 4: Deep Chest / Withers / Broad Sloped Shoulders (depth 0.39m -> elbow height!)
		_make_octa_ring( 0.28,  0.31,  0.34,  0.780, 0.390,  0.192, 0.66, 0.58, 0.50, _bw(B_CHEST, 1.0)),
		# 5: Proud Forward Brisket & Thick Kangal Ruff Base
		_make_octa_ring( 0.41,  0.45,  0.46,  0.840, 0.485,  0.166, 0.66, 0.60, 0.50, _bw(B_CHEST, 0.45, B_NECK, 0.55)),
		# 6: Muscular Slightly-Arched Neck Mid (civili tasma collar rests cleanly here!)
		_make_octa_ring( 0.49,  0.53,  0.55,  0.935, 0.635,  0.142, 0.68, 0.62, 0.50, _bw(B_NECK, 1.0)),
		# 7: Upper Neck / Occiput & Throat
		_make_octa_ring( 0.55,  0.59,  0.61,  0.995, 0.735,  0.138, 0.70, 0.62, 0.52, _bw(B_NECK, 0.35, B_HEAD, 0.65)),
		# 8: Broad Flat-Crowned Kangal Skull & Powerful Cheeks
		_make_octa_ring( 0.65,  0.69,  0.68,  1.028, 0.748,  0.150, 0.74, 0.66, 0.52, _bw(B_HEAD, 1.0)),
		# 9: Moderate Forehead Stop / Brow Ridge / Deep-Set Eye Sockets (eye painted right ahead of Ring 8->9!)
		_make_octa_ring( 0.76,  0.78,  0.76,  0.970, 0.745,  0.122, 0.70, 0.64, 0.52, _bw(B_HEAD, 1.0)),
		# 10: Stout Blunt Black Muzzle (*Karabas* mask — strong molosser jaw, gently sloping straight bridge!)
		_make_octa_ring( 0.86,  0.86,  0.84,  0.902, 0.734,  0.092, 0.72, 0.66, 0.54, _bw(B_HEAD, 1.0)),
		# 11: Blunt Rectangular Snout Front & Tight Black Lips (NOT pointy or upturned!)
		_make_octa_ring( 0.942, 0.942, 0.922, 0.872, 0.742,  0.070, 0.74, 0.64, 0.56, _bw(B_HEAD, 1.0)),
		# 12: Heavy Matte Obsidian Nose Leather (level/slightly rounded downward tip)
		_make_octa_ring( 0.976, 0.968, 0.948, 0.862, 0.794,  0.048, 0.74, 0.58, 0.60, _bw(B_HEAD, 1.0)),
	]

	# Region A (Torso & Neck): Rings 0..7 -> u in [0.02..0.605], v in [0.02..0.48]
	var torso_us: Array[float] = [0.02, 0.10, 0.21, 0.325, 0.425, 0.500, 0.552, 0.605]
	for k in range(7):
		_stitch_octa_uv(
			acc, spine_rings[k], spine_rings[k + 1],
			torso_us[k], torso_us[k + 1],
			0.02, 0.48, TORSO_V_FRACS,
			1, 1.0, 1.0
		)

	# Region B (Head, Karabas Mask, Painted Almond Eye & Nose): Rings 7..12 -> u in [0.64..0.988], v in [0.02..0.48]
	# Eye in atlas sits at u_local = 0.435 (atlas u = 0.788), v_local = 0.340 -> falls dead-center on Ring 8->9 eye facet!
	var head_local_us: Array[float] = [0.04, 0.24, 0.47, 0.70, 0.87, 0.965]
	for k in range(5):
		var u0: float = 0.625 + head_local_us[k] * 0.375
		var u1: float = 0.625 + head_local_us[k + 1] * 0.375
		_stitch_octa_uv(
			acc, spine_rings[7 + k], spine_rings[8 + k],
			u0, u1,
			0.02, 0.48, HEAD_V_FRACS,
			1, 1.0, 1.0
		)

	# Solid outward rear rump cap (ring 0 -> Region A u = 0.015)
	var r0_pts: Array[Vector3] = spine_rings[0]["pts"]
	var r0_bw: Array = spine_rings[0]["bw"]
	var r0_ref: Vector3 = spine_rings[1]["center"] as Vector3
	var rump_tip := Vector3(0.0, 0.605, -0.575)
	var rump_uv := Vector2(0.015, 0.26)
	var col_w := Color(0.95, 0.95, 0.95, 1.0)
	for i in range(8):
		var j := (i + 1) % 8
		var vi := lerpf(0.02, 0.48, float(TORSO_V_FRACS[i]))
		var vj := lerpf(0.02, 0.48, float(TORSO_V_FRACS[j]))
		acc.add_tri_outward(
			rump_tip, rump_uv, col_w, r0_bw,
			r0_pts[i], Vector2(torso_us[0], vi), col_w, r0_bw,
			r0_pts[j], Vector2(torso_us[0], vj), col_w, r0_bw,
			r0_ref, 1
		)

	# Solid outward obsidian nose tip cap (ring 12 -> Region B u = 0.992)
	var rn_pts: Array[Vector3] = spine_rings[12]["pts"]
	var rn_bw: Array = spine_rings[12]["bw"]
	var rn_ref: Vector3 = spine_rings[11]["center"] as Vector3
	var nose_tip := Vector3(0.0, 0.834, 0.992)
	var nose_uv := Vector2(0.990, 0.22)
	for i in range(8):
		var j := (i + 1) % 8
		var vi := lerpf(0.02, 0.48, float(HEAD_V_FRACS[i]))
		var vj := lerpf(0.02, 0.48, float(HEAD_V_FRACS[j]))
		acc.add_tri_outward(
			nose_tip, nose_uv, col_w, rn_bw,
			rn_pts[i], Vector2(0.986, vi), col_w, rn_bw,
			rn_pts[j], Vector2(0.986, vj), col_w, rn_bw,
			rn_ref, 1
		)

	# =========================================================================
	# 2. TRADITIONAL SHEPHERD *CIVILI TASMA* LEATHER & FORGED-IRON SPIKED COLLAR
	#    Oiled leather strap (Region F1: u 0.76..0.99, v 0.51..0.74) + 7 chunky iron wolf-spikes (Region F2)
	# =========================================================================
	var col_bw_b := _bw(B_NECK, 0.85, B_CHEST, 0.15)
	var col_bw_f := _bw(B_NECK, 1.0)
	var col_in_b  := _make_octa_ring(0.468, 0.508, 0.526, 0.892, 0.592, 0.140, 0.68, 0.62, 0.50, col_bw_b)
	var col_out_b := _make_octa_ring(0.464, 0.504, 0.522, 0.922, 0.580, 0.168, 0.68, 0.62, 0.50, col_bw_b)
	var col_out_f := _make_octa_ring(0.514, 0.554, 0.570, 0.968, 0.638, 0.162, 0.68, 0.62, 0.50, col_bw_f)
	var col_in_f  := _make_octa_ring(0.518, 0.558, 0.574, 0.946, 0.652, 0.136, 0.68, 0.62, 0.50, col_bw_f)
	var col_ref := ((col_out_b["center"] as Vector3) + (col_out_f["center"] as Vector3)) * 0.5
	var cob: Array[Vector3] = col_out_b["pts"]; var cib: Array[Vector3] = col_in_b["pts"]
	var cof: Array[Vector3] = col_out_f["pts"]; var cif: Array[Vector3] = col_in_f["pts"]
	var c_col_hi := Color(1.0, 1.0, 1.0, 1.0)
	var c_col_rim := Color(0.86, 0.86, 0.86, 1.0)
	for i in range(8):
		var j := (i + 1) % 8
		# Wrap leather rivets & stitches cleanly around the 8 collar facets (2 full repeats around neck!)
		var u0 := lerpf(0.76, 0.99, float(i % 4) / 4.0)
		var u1 := lerpf(0.76, 0.99, float((i % 4) + 1) / 4.0)
		# Outer leather strap (v: 0.52 -> 0.73)
		acc.add_quad_outward(
			cob[i], Vector2(u0, 0.52), c_col_hi, col_bw_b,
			cob[j], Vector2(u1, 0.52), c_col_hi, col_bw_b,
			cof[j], Vector2(u1, 0.73), c_col_hi, col_bw_f,
			cof[i], Vector2(u0, 0.73), c_col_hi, col_bw_f,
			col_ref, 0
		)
		# Back & front beveled leather rims closing the collar cleanly onto the neck
		acc.add_quad_outward(
			cib[i], Vector2(u0, 0.51), c_col_rim, col_bw_b,
			cib[j], Vector2(u1, 0.51), c_col_rim, col_bw_b,
			cob[j], Vector2(u1, 0.54), c_col_rim, col_bw_b,
			cob[i], Vector2(u0, 0.54), c_col_rim, col_bw_b,
			col_ref, 0
		)
		acc.add_quad_outward(
			cof[i], Vector2(u0, 0.71), c_col_rim, col_bw_f,
			cof[j], Vector2(u1, 0.71), c_col_rim, col_bw_f,
			cif[j], Vector2(u1, 0.74), c_col_rim, col_bw_f,
			cif[i], Vector2(u0, 0.74), c_col_rim, col_bw_f,
			col_ref, 0
		)

	# 7 chunky forged-iron outward wolf-defense spikes around collar indices 0,1,2,3,5,6,7 (skip 4 = ventral clasp)
	var col_spike_bw := _bw(B_NECK, 0.92, B_CHEST, 0.08)
	for i in [0, 1, 2, 3, 5, 6, 7]:
		var mid_p := (cob[i] + cof[i]) * 0.5
		var out_d := (mid_p - col_ref).normalized()
		# Slightly embed spike base 6mm inside leather so zero floating gaps!
		_add_collar_spike(acc, mid_p - out_d * 0.006, out_d, 0.064, 0.022, col_spike_bw)
	# Small chunky iron buckle tag hanging slightly under ventral collar clasp (index 4)
	var clasp_p := (cob[4] + cof[4]) * 0.5
	_add_collar_spike(acc, clasp_p + Vector3(0.0, 0.006, 0.0), Vector3(0.0, -0.92, 0.38), 0.036, 0.024, col_spike_bw)

	# =========================================================================
	# 3. SOLID VOLUMETRIC DARK VELVET FOLDED KANGAL EARS (Region D: outer u 0.51..0.63, inner u 0.65..0.74, v 0.51..0.74)
	#    Triangular medium ears with softly rounded tips lying close to broad cheeks!
	# =========================================================================
	var head_bw := _bw(B_HEAD, 1.0)
	var ce_out := Color(0.98, 0.98, 0.98, 1.0)
	var ce_in  := Color(0.84, 0.84, 0.84, 1.0)
	for side: float in [-1.0, 1.0]:
		var ear_in_ref := Vector3(side * 0.156, 0.905, 0.655)
		var r_top_b := Vector3(side * 0.098, 0.992, 0.598)
		var r_top_f := Vector3(side * 0.112, 0.984, 0.696)
		var m_out_b := Vector3(side * 0.178, 0.935, 0.598)
		var m_out_f := Vector3(side * 0.186, 0.925, 0.704)
		var m_in_b  := Vector3(side * 0.144, 0.900, 0.608)
		var m_in_f  := Vector3(side * 0.152, 0.892, 0.696)
		var tip_out := Vector3(side * 0.172, 0.805, 0.660)
		var tip_in  := Vector3(side * 0.144, 0.812, 0.658)

		# Outer dark velvet ear surface (u: 0.51..0.625, v: 0.515 -> 0.735)
		acc.add_quad_outward(
			r_top_b, Vector2(0.515, 0.515), ce_out, head_bw,
			r_top_f, Vector2(0.625, 0.515), ce_out, head_bw,
			m_out_f, Vector2(0.625, 0.625), ce_out, head_bw,
			m_out_b, Vector2(0.515, 0.625), ce_out, head_bw,
			ear_in_ref, 2
		)
		acc.add_tri_outward(
			m_out_b, Vector2(0.520, 0.625), ce_out, head_bw,
			m_out_f, Vector2(0.620, 0.625), ce_out, head_bw,
			tip_out, Vector2(0.570, 0.735), ce_out, head_bw,
			ear_in_ref, 2
		)
		# Front & back volumetric ear rims
		acc.add_tri_outward(
			r_top_f, Vector2(0.625, 0.515), ce_in, head_bw,
			m_in_f,  Vector2(0.655, 0.620), ce_in, head_bw,
			m_out_f, Vector2(0.625, 0.625), ce_out, head_bw,
			ear_in_ref, 2
		)
		acc.add_tri_outward(
			r_top_b, Vector2(0.515, 0.515), ce_in, head_bw,
			m_out_b, Vector2(0.515, 0.625), ce_out, head_bw,
			m_in_b,  Vector2(0.655, 0.620), ce_in, head_bw,
			ear_in_ref, 2
		)
		acc.add_quad_outward(
			m_out_f, Vector2(0.625, 0.625), ce_out, head_bw,
			m_in_f,  Vector2(0.655, 0.625), ce_in, head_bw,
			tip_in,  Vector2(0.680, 0.735), ce_in, head_bw,
			tip_out, Vector2(0.570, 0.735), ce_out, head_bw,
			ear_in_ref, 2
		)
		acc.add_quad_outward(
			m_in_b,  Vector2(0.655, 0.625), ce_in, head_bw,
			m_out_b, Vector2(0.515, 0.625), ce_out, head_bw,
			tip_out, Vector2(0.570, 0.735), ce_out, head_bw,
			tip_in,  Vector2(0.680, 0.735), ce_in, head_bw,
			ear_in_ref, 2
		)
		# Inner recessed ear surface (u: 0.655..0.740, v: 0.515..0.735)
		acc.add_quad_outward(
			r_top_f, Vector2(0.735, 0.515), ce_in, head_bw,
			r_top_b, Vector2(0.655, 0.515), ce_in, head_bw,
			m_in_b,  Vector2(0.655, 0.625), ce_in, head_bw,
			m_in_f,  Vector2(0.735, 0.625), ce_in, head_bw,
			ear_in_ref, 2
		)
		acc.add_tri_outward(
			m_in_f, Vector2(0.730, 0.625), ce_in, head_bw,
			m_in_b, Vector2(0.660, 0.625), ce_in, head_bw,
			tip_in, Vector2(0.695, 0.735), ce_in, head_bw,
			ear_in_ref, 2
		)

	# =========================================================================
	# 4. FOUR SEAMLESS HEAVY-BONED KANGAL LEGS & MUDDY PAWS (Region C: u 0.015..0.485, v 0.51..0.99)
	#    Deeply embedded into torso -> ZERO gaps; planted flush on Y = 0.0!
	# =========================================================================
	var leg_vs: Array[float] = [0.515, 0.60, 0.70, 0.80, 0.895, 0.955, 0.990]
	for side_idx in range(2):
		var s: float = -1.0 if side_idx == 0 else 1.0
		var fl_up := B_FL_UPPER if side_idx == 0 else B_FR_UPPER
		var fl_lo := B_FL_LOWER if side_idx == 0 else B_FR_LOWER
		var hl_up := B_HL_UPPER if side_idx == 0 else B_HR_UPPER
		var hl_lo := B_HL_LOWER if side_idx == 0 else B_HR_LOWER

		# FRONT LEG: Tapered shoulder tucked smoothly inside chest (no blocky overhang!) -> elbow -> heavy foreleg -> paw
		var fl_rings: Array[Dictionary] = [
			_make_hex_ring(Vector3(s * 0.088, 0.62, 0.285), 0.056, 0.092, -0.10, _bw(B_CHEST, 0.85, fl_up, 0.15)),
			_make_hex_ring(Vector3(s * 0.114, 0.48, 0.290), 0.060, 0.086, -0.06, _bw(B_CHEST, 0.35, fl_up, 0.65)),
			_make_hex_ring(Vector3(s * 0.116, 0.36, 0.280), 0.052, 0.065,  0.04, _bw(fl_up, 1.0)),
			_make_hex_ring(Vector3(s * 0.116, 0.21, 0.300), 0.045, 0.052,  0.00, _bw(fl_up, 0.45, fl_lo, 0.55)),
			_make_hex_ring(Vector3(s * 0.116, 0.08, 0.314), 0.042, 0.045,  0.10, _bw(fl_lo, 1.0)),
			_make_hex_ring(Vector3(s * 0.116, 0.036, 0.350), 0.050, 0.072, 0.04, _bw(fl_lo, 1.0)),
			_make_hex_ring(Vector3(s * 0.116, 0.000, 0.356), 0.048, 0.074, 0.00, _bw(fl_lo, 1.0)),
		]
		_stitch_hex_tube_uv(acc, fl_rings, leg_vs, 0.015, 0.485, 3 + side_idx, true, true, s)

		# HIND LEG: Muscular haunch tucked smoothly inside pelvis (zero hip ledge!) -> angled stifle -> crisp canine hock -> paw
		var hl_rings: Array[Dictionary] = [
			_make_hex_ring(Vector3(s * 0.088, 0.635, -0.365), 0.056, 0.112,  0.10, _bw(B_PELVIS, 0.85, hl_up, 0.15)),
			_make_hex_ring(Vector3(s * 0.118, 0.505, -0.365), 0.064, 0.110,  0.12, _bw(B_PELVIS, 0.35, hl_up, 0.65)),
			_make_hex_ring(Vector3(s * 0.118, 0.380, -0.345), 0.054, 0.084, -0.22, _bw(hl_up, 1.0)),
			_make_hex_ring(Vector3(s * 0.116, 0.230, -0.468), 0.045, 0.054,  0.08, _bw(hl_up, 0.40, hl_lo, 0.60)),
			_make_hex_ring(Vector3(s * 0.116, 0.080, -0.440), 0.042, 0.045,  0.08, _bw(hl_lo, 1.0)),
			_make_hex_ring(Vector3(s * 0.116, 0.036, -0.402), 0.049, 0.070, 0.04, _bw(hl_lo, 1.0)),
			_make_hex_ring(Vector3(s * 0.116, 0.000, -0.396), 0.047, 0.072, 0.00, _bw(hl_lo, 1.0)),
		]
		_stitch_hex_tube_uv(acc, hl_rings, leg_vs, 0.015, 0.485, 5 + side_idx, true, true, s)

	# =========================================================================
	# 5. PROUD OPEN-CURLED PLUMED KANGAL SICKLE TAIL (Region E: u 0.51..0.74, v 0.76..0.99)
	#    Root embedded cleanly inside croup -> sweeping open wheel curl ending in charcoal tip!
	# =========================================================================
	var tail_spine: Array[Dictionary] = [
		{"p": Vector3(0.0, 0.640, -0.455), "r": 0.072, "bw": _bw(B_PELVIS, 0.75, B_TAIL_BASE, 0.25)},
		{"p": Vector3(0.0, 0.678, -0.565), "r": 0.062, "bw": _bw(B_TAIL_BASE, 1.0)},
		{"p": Vector3(0.0, 0.775, -0.665), "r": 0.056, "bw": _bw(B_TAIL_BASE, 0.75, B_TAIL_TIP, 0.25)},
		{"p": Vector3(0.0, 0.905, -0.680), "r": 0.052, "bw": _bw(B_TAIL_BASE, 0.30, B_TAIL_TIP, 0.70)},
		{"p": Vector3(0.0, 0.998, -0.600), "r": 0.046, "bw": _bw(B_TAIL_TIP, 1.0)},
		{"p": Vector3(0.0, 0.978, -0.500), "r": 0.036, "bw": _bw(B_TAIL_TIP, 1.0)},
		{"p": Vector3(0.0, 0.908, -0.505), "r": 0.022, "bw": _bw(B_TAIL_TIP, 1.0)},
	]
	var tail_rings: Array[Dictionary] = []
	var tail_vs: Array[float] = []
	for ti in range(tail_spine.size()):
		var tc: Vector3 = tail_spine[ti]["p"] as Vector3
		var tr: float = float(tail_spine[ti]["r"])
		var p_prev: Vector3 = tail_spine[maxi(0, ti - 1)]["p"] as Vector3
		var p_next: Vector3 = tail_spine[mini(tail_spine.size() - 1, ti + 1)]["p"] as Vector3
		var tang := (p_next - p_prev).normalized()
		var up_perp := Vector3.RIGHT.cross(tang).normalized()
		var tpts: Array[Vector3] = []
		for k in range(6):
			var a := float(k) * (TAU / 6.0)
			tpts.append(tc + Vector3.RIGHT * (cos(a) * tr) + up_perp * (sin(a) * tr * 1.08))
		tail_rings.append({"pts": tpts, "center": tc, "bw": tail_spine[ti]["bw"]})
		tail_vs.append(lerpf(0.76, 0.985, float(ti) / float(tail_spine.size() - 1)))
	_stitch_hex_tube_uv(acc, tail_rings, tail_vs, 0.515, 0.735, 7, true, true, 1.0)

	var built := acc.build()
	if spectral:
		_cached_spectral_mesh = built
	else:
		_cached_solid_mesh = built
	return built


# ---------------------------------------------------------------------------
# 30 TPS SKELETAL PROCEDURAL ANIMATION (Sleeping, Confused, Running, Cowering, Sitting, Attacking)
# ---------------------------------------------------------------------------

static func animate_rig(rig: Dictionary, state: String, phase: float, delta: float) -> void:
	var skel: Skeleton3D = rig.get("skeleton") as Skeleton3D
	if skel == null:
		return
	var cur_eulers: Array = rig.get("bone_eulers", [])
	if cur_eulers.size() < BONE_COUNT:
		return

	var k := clampf(10.0 * delta, 0.0, 1.0)
	var targets: Array[Vector3] = []
	targets.resize(BONE_COUNT)
	for i in range(BONE_COUNT):
		targets[i] = Vector3.ZERO

	var root_off := Vector3.ZERO

	match state:
		"sleeping":
			# Naturally curled on the ground: torso gently curved sideways, paws neatly tucked, chin lowered!
			root_off = Vector3(0.0, -0.39 + sin(phase * 1.3) * 0.012, 0.0)
			targets[B_ROOT]      = Vector3(0.02, 0.0, 0.14)
			targets[B_PELVIS]    = Vector3(-0.04, 0.42, 0.0)
			targets[B_CHEST]     = Vector3(0.04, -0.26, 0.0)
			targets[B_NECK]      = Vector3(0.46, 0.44, 0.14)
			targets[B_HEAD]      = Vector3(0.24, 0.36, 0.16)
			targets[B_TAIL_BASE] = Vector3(-0.62, 0.52, 0.0)
			targets[B_TAIL_TIP]  = Vector3(-0.28, 0.32, 0.0)
			targets[B_FL_UPPER]  = Vector3(-1.32, 0.0, 0.0)
			targets[B_FL_LOWER]  = Vector3( 0.22, 0.0, 0.0)
			targets[B_FR_UPPER]  = Vector3(-1.32, 0.0, 0.0)
			targets[B_FR_LOWER]  = Vector3( 0.22, 0.0, 0.0)
			targets[B_HL_UPPER]  = Vector3(-1.20, 0.0,  0.26)
			targets[B_HL_LOWER]  = Vector3(-0.32, 0.0, 0.0)
			targets[B_HR_UPPER]  = Vector3(-1.20, 0.0, -0.26)
			targets[B_HR_LOWER]  = Vector3(-0.32, 0.0, 0.0)
		"confused":
			# Alert stance with unmistakable curious dog head-tilt!
			root_off = Vector3(0.0, -0.01, 0.0)
			targets[B_CHEST]     = Vector3(-0.04, 0.0, 0.0)
			targets[B_NECK]      = Vector3(-0.08, 0.06, 0.10)
			targets[B_HEAD]      = Vector3(-0.06, 0.08, 0.38)
			targets[B_TAIL_BASE] = Vector3(0.0, sin(phase * 4.2) * 0.24, 0.0)
			targets[B_TAIL_TIP]  = Vector3(0.0, sin(phase * 4.2 - 0.5) * 0.28, 0.0)
		"running":
			# Athletic bounding Kangal lope with spine flex & knee/hock articulation!
			var stride := sin(phase)
			var stride2 := sin(phase + 0.55)
			var h_stride := -sin(phase + 0.22)
			var h_stride2 := -sin(phase + 0.78)
			root_off = Vector3(0.0, absf(stride) * 0.082, 0.0)
			targets[B_ROOT]      = Vector3(stride * 0.09, 0.0, 0.0)
			targets[B_PELVIS]    = Vector3(-stride * 0.12, 0.0, 0.0)
			targets[B_CHEST]     = Vector3(stride * 0.08, 0.0, 0.0)
			targets[B_NECK]      = Vector3(-0.12, 0.0, 0.0)
			targets[B_HEAD]      = Vector3(0.06, 0.0, 0.0)
			targets[B_TAIL_BASE] = Vector3(-0.24, sin(phase * 2.0) * 0.28, 0.0)
			targets[B_FL_UPPER]  = Vector3(stride * 0.68, 0.0, 0.0)
			targets[B_FL_LOWER]  = Vector3(maxf(0.0, -stride) * 0.55, 0.0, 0.0)
			targets[B_FR_UPPER]  = Vector3(stride2 * 0.68, 0.0, 0.0)
			targets[B_FR_LOWER]  = Vector3(maxf(0.0, -stride2) * 0.55, 0.0, 0.0)
			targets[B_HL_UPPER]  = Vector3(h_stride * 0.72, 0.0, 0.0)
			targets[B_HL_LOWER]  = Vector3(-maxf(0.0, h_stride) * 0.52, 0.0, 0.0)
			targets[B_HR_UPPER]  = Vector3(h_stride2 * 0.72, 0.0, 0.0)
			targets[B_HR_LOWER]  = Vector3(-maxf(0.0, h_stride2) * 0.52, 0.0, 0.0)
		"cowering":
			# Low trembling defensive crouch with tail tucked in fear during mini-hordes!
			root_off = Vector3(0.0, -0.16 + sin(phase * 18.0) * 0.010, 0.0)
			targets[B_ROOT]      = Vector3(0.14, 0.0, 0.0)
			targets[B_NECK]      = Vector3(0.24, sin(phase * 2.6) * 0.22, 0.0)
			targets[B_HEAD]      = Vector3(-0.14, sin(phase * 2.6) * 0.16, 0.0)
			targets[B_TAIL_BASE] = Vector3(-1.35, sin(phase * 14.0) * 0.08, 0.0)
			targets[B_TAIL_TIP]  = Vector3(-0.55, 0.0, 0.0)
			targets[B_FL_UPPER]  = Vector3(-0.42, 0.0, 0.0)
			targets[B_FL_LOWER]  = Vector3( 0.52, 0.0, 0.0)
			targets[B_FR_UPPER]  = Vector3(-0.42, 0.0, 0.0)
			targets[B_FR_LOWER]  = Vector3( 0.52, 0.0, 0.0)
			targets[B_HL_UPPER]  = Vector3( 0.45, 0.0, 0.0)
			targets[B_HL_LOWER]  = Vector3(-0.55, 0.0, 0.0)
			targets[B_HR_UPPER]  = Vector3( 0.45, 0.0, 0.0)
			targets[B_HR_LOWER]  = Vector3(-0.55, 0.0, 0.0)
		"waiting":
			# Faithful upright seated Kangal guardian pose!
			root_off = Vector3(0.0, -0.11, 0.0)
			targets[B_ROOT]      = Vector3(-0.44, 0.0, 0.0)
			targets[B_PELVIS]    = Vector3(-0.22, 0.0, 0.0)
			targets[B_CHEST]     = Vector3( 0.08, 0.0, 0.0)
			targets[B_NECK]      = Vector3( 0.24, 0.0, 0.0)
			targets[B_HEAD]      = Vector3( 0.14, 0.0, 0.0)
			targets[B_TAIL_BASE] = Vector3(-0.68, sin(phase * 3.2) * 0.26, 0.0)
			targets[B_FL_UPPER]  = Vector3( 0.42, 0.0, 0.0)
			targets[B_FL_LOWER]  = Vector3(-0.04, 0.0, 0.0)
			targets[B_FR_UPPER]  = Vector3( 0.42, 0.0, 0.0)
			targets[B_FR_LOWER]  = Vector3(-0.04, 0.0, 0.0)
			targets[B_HL_UPPER]  = Vector3(-0.62, 0.0, 0.0)
			targets[B_HL_LOWER]  = Vector3( 1.32, 0.0, 0.0)
			targets[B_HR_UPPER]  = Vector3(-0.62, 0.0, 0.0)
			targets[B_HR_LOWER]  = Vector3( 1.32, 0.0, 0.0)
		"attacking":
			# Fierce lunging bite!
			root_off = Vector3(0.0, 0.07, 0.10)
			targets[B_ROOT]      = Vector3( 0.18, 0.0, 0.0)
			targets[B_NECK]      = Vector3( 0.20, 0.0, 0.0)
			targets[B_HEAD]      = Vector3(-0.18, 0.0, 0.0)
			targets[B_FL_UPPER]  = Vector3(-0.85, 0.0, 0.0)
			targets[B_FR_UPPER]  = Vector3(-0.85, 0.0, 0.0)
			targets[B_HL_UPPER]  = Vector3( 0.78, 0.0, 0.0)
			targets[B_HR_UPPER]  = Vector3( 0.78, 0.0, 0.0)
		_:
			# Proud alert standing idle with gentle breathing & tail wag
			root_off = Vector3(0.0, sin(phase * 1.8) * 0.010, 0.0)
			targets[B_TAIL_BASE] = Vector3(0.0, sin(phase * 2.8) * 0.18, 0.0)
			targets[B_TAIL_TIP]  = Vector3(0.0, sin(phase * 2.8 - 0.5) * 0.22, 0.0)

	var prev_off: Vector3 = rig.get("root_offset", Vector3.ZERO) as Vector3
	var new_off := prev_off.lerp(root_off, k)
	rig["root_offset"] = new_off

	var root_rest_pos: Vector3 = BONE_DEFS[B_ROOT]["pos"] as Vector3
	skel.set_bone_pose_position(B_ROOT, root_rest_pos + new_off)

	for i in range(BONE_COUNT):
		var ce: Vector3 = cur_eulers[i] as Vector3
		var ne := ce.lerp(targets[i], k)
		cur_eulers[i] = ne
		skel.set_bone_pose_rotation(i, Quaternion.from_euler(ne))
