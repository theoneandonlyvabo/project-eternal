class_name KangalDogMesh
extends RefCounted

# True Mirror-Extruded Faceted Low-Poly Anatolian Kangal Shepherd Dog (Salt pepper Blender Tutorial Style)
# Built as ONE continuous flat-shaded ArrayMesh bound to a 15-bone Skeleton3D:
#   - Mirror-extruded octagonal spine loops (rump -> pelvis -> tucked loin -> deep barrel chest
#     -> angled thick neck -> broad flat Kangal skull -> crisp forehead stop -> sturdy downward-tapered
#     black muzzle mask -> faceted obsidian nose pad)
#   - Seamless hexagonal extruded front & hind legs buried solidly into torso with zero gaps
#     (muscular shoulders, straight athletic forelegs, broad angled thighs, sharp canine hocks, forward wedge paws)
#   - Solid volumetric folded dark Kangal ears & visible brow-set faceted eyes
#   - Plush continuous curled Kangal sickle tail with verified outward normals
#   - Crisp per-triangle flat normals (Blender "Shade Flat" faceted look) + PSX Gouraud vertex colors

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
const BONE_DEFS := [
	{"name": "Root",     "parent": -1,          "pos": Vector3( 0.00, 0.64,  0.00)},
	{"name": "Pelvis",   "parent": B_ROOT,      "pos": Vector3( 0.00, 0.65, -0.28)},
	{"name": "Chest",    "parent": B_ROOT,      "pos": Vector3( 0.00, 0.64,  0.22)},
	{"name": "Neck",     "parent": B_CHEST,     "pos": Vector3( 0.00, 0.76,  0.40)},
	{"name": "Head",     "parent": B_NECK,      "pos": Vector3( 0.00, 0.94,  0.54)},
	{"name": "TailBase", "parent": B_PELVIS,    "pos": Vector3( 0.00, 0.74, -0.47)},
	{"name": "TailTip",  "parent": B_TAIL_BASE, "pos": Vector3( 0.00, 0.92, -0.60)},
	{"name": "FL_Upper", "parent": B_CHEST,     "pos": Vector3(-0.120, 0.56,  0.27)},
	{"name": "FL_Lower", "parent": B_FL_UPPER,  "pos": Vector3(-0.118, 0.27,  0.28)},
	{"name": "FR_Upper", "parent": B_CHEST,     "pos": Vector3( 0.120, 0.56,  0.27)},
	{"name": "FR_Lower", "parent": B_FR_UPPER,  "pos": Vector3( 0.118, 0.27,  0.28)},
	{"name": "HL_Upper", "parent": B_PELVIS,    "pos": Vector3(-0.122, 0.58, -0.34)},
	{"name": "HL_Lower", "parent": B_HL_UPPER,  "pos": Vector3(-0.118, 0.25, -0.43)},
	{"name": "HR_Upper", "parent": B_PELVIS,    "pos": Vector3( 0.122, 0.58, -0.34)},
	{"name": "HR_Lower", "parent": B_HR_UPPER,  "pos": Vector3( 0.118, 0.25, -0.43)},
]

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
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.metallic = 0.0
	if spectral:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.68, 1.0, 0.82, 0.82)
		mat.emission_enabled = true
		mat.emission = Color(0.28, 0.88, 0.60)
		mat.emission_energy_multiplier = 0.55
	else:
		mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	return mat


# ---------------------------------------------------------------------------
# CONTINUOUS MIRROR-EXTRUDED FACETED LOW-POLY MESH BUILDER
# ---------------------------------------------------------------------------

class _MeshAcc:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()

	# Godot front-face winding is CLOCKWISE from outside -> outward normal is (p2 - p0) x (p1 - p0).
	func add_tri(
		p0: Vector3, b0: Array,
		p1: Vector3, b1: Array,
		p2: Vector3, b2: Array,
		col: Color
	) -> void:
		var n := (p2 - p0).cross(p1 - p0)
		if n.length_squared() < 1e-10:
			return
		n = n.normalized()
		verts.append(p0); verts.append(p1); verts.append(p2)
		norms.append(n);  norms.append(n);  norms.append(n)
		cols.append(col); cols.append(col); cols.append(col)
		for bdata: Array in [b0, b1, b2]:
			for k in range(4):
				bones.append(int(bdata[k * 2]))
				weights.append(float(bdata[k * 2 + 1]))

	# Auto-oriented outward triangle relative to a known interior reference point (impossible to invert!)
	func add_tri_outward(
		p0: Vector3, b0: Array,
		p1: Vector3, b1: Array,
		p2: Vector3, b2: Array,
		interior_ref: Vector3,
		col: Color
	) -> void:
		var tri_c := (p0 + p1 + p2) / 3.0
		var n := (p2 - p0).cross(p1 - p0)
		if n.dot(tri_c - interior_ref) < 0.0:
			add_tri(p0, b0, p2, b2, p1, b1, col)
		else:
			add_tri(p0, b0, p1, b1, p2, b2, col)

	func add_quad(
		p0: Vector3, b0: Array,
		p1: Vector3, b1: Array,
		p2: Vector3, b2: Array,
		p3: Vector3, b3: Array,
		col: Color
	) -> void:
		add_tri(p0, b0, p1, b1, p2, b2, col)
		add_tri(p0, b0, p2, b2, p3, b3, col)

	func add_quad_outward(
		p0: Vector3, b0: Array,
		p1: Vector3, b1: Array,
		p2: Vector3, b2: Array,
		p3: Vector3, b3: Array,
		interior_ref: Vector3,
		col: Color
	) -> void:
		add_tri_outward(p0, b0, p1, b1, p2, b2, interior_ref, col)
		add_tri_outward(p0, b0, p2, b2, p3, b3, interior_ref, col)

	func build() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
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


# 6-vertex hexagonal cross-section ring oriented cleanly around a tangent/axis (for legs & curled tail!)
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


static func _stitch_rings_outward(
	acc: _MeshAcc,
	r_back: Dictionary,
	r_front: Dictionary,
	col_top: Color,
	col_upper: Color,
	col_lower: Color,
	col_bot: Color
) -> void:
	var pb: Array[Vector3] = r_back["pts"]
	var pf: Array[Vector3] = r_front["pts"]
	var bb: Array = r_back["bw"]
	var bf: Array = r_front["bw"]
	var ref_c := ((r_back["center"] as Vector3) + (r_front["center"] as Vector3)) * 0.5
	var n := pb.size()
	for i in range(n):
		var j := (i + 1) % n
		var col := col_upper
		if i == 0 or i == 7:
			col = col_top
		elif i == 1 or i == 6:
			col = col_upper
		elif i == 2 or i == 5:
			col = col_lower
		else:
			col = col_bot
		acc.add_quad_outward(pb[i], bb, pb[j], bb, pf[j], bf, pf[i], bf, ref_c, col)


static func _stitch_hex_tube_outward(
	acc: _MeshAcc,
	rings: Array[Dictionary],
	ring_colors: Array[Color],
	cap_start: bool = false,
	cap_end: bool = true
) -> void:
	for k in range(rings.size() - 1):
		var r0: Dictionary = rings[k]
		var r1: Dictionary = rings[k + 1]
		var p0: Array[Vector3] = r0["pts"]
		var p1: Array[Vector3] = r1["pts"]
		var b0: Array = r0["bw"]
		var b1: Array = r1["bw"]
		var ref_c := ((r0["center"] as Vector3) + (r1["center"] as Vector3)) * 0.5
		var col: Color = ring_colors[mini(k, ring_colors.size() - 1)]
		for i in range(6):
			var j := (i + 1) % 6
			acc.add_quad_outward(p0[i], b0, p0[j], b0, p1[j], b1, p1[i], b1, ref_c, col)
	if cap_start and rings.size() >= 2:
		var r0: Dictionary = rings[0]
		var pl: Array[Vector3] = r0["pts"]
		var bl: Array = r0["bw"]
		var c: Vector3 = r0["center"] as Vector3
		var inner_ref: Vector3 = rings[1]["center"] as Vector3
		for i in range(6):
			var j := (i + 1) % 6
			acc.add_tri_outward(c, bl, pl[i], bl, pl[j], bl, inner_ref, ring_colors[0])
	if cap_end and rings.size() >= 2:
		var last: Dictionary = rings[rings.size() - 1]
		var pl: Array[Vector3] = last["pts"]
		var bl: Array = last["bw"]
		var c: Vector3 = last["center"] as Vector3
		var inner_ref: Vector3 = rings[rings.size() - 2]["center"] as Vector3
		var ccol: Color = ring_colors[ring_colors.size() - 1]
		for i in range(6):
			var j := (i + 1) % 6
			acc.add_tri_outward(c, bl, pl[i], bl, pl[j], bl, inner_ref, ccol)


static func _get_or_build_mesh(spectral: bool) -> ArrayMesh:
	if spectral and _cached_spectral_mesh != null:
		return _cached_spectral_mesh
	if not spectral and _cached_solid_mesh != null:
		return _cached_solid_mesh

	var acc := _MeshAcc.new()

	# Authentic Anatolian Kangal Low-Poly Faceted Color Zones (warm fawn/cream + iconic charcoal mask!)
	var c_saddle := Color(0.76, 0.66, 0.49) if not spectral else Color(0.46, 0.88, 0.66)
	var c_coat   := Color(0.85, 0.76, 0.59) if not spectral else Color(0.58, 0.96, 0.75)
	var c_flank  := Color(0.89, 0.82, 0.67) if not spectral else Color(0.68, 0.98, 0.80)
	var c_pale   := Color(0.94, 0.89, 0.78) if not spectral else Color(0.80, 1.00, 0.88)
	var c_paw    := Color(0.96, 0.92, 0.83) if not spectral else Color(0.88, 1.00, 0.92)
	var c_brow   := Color(0.48, 0.42, 0.35) if not spectral else Color(0.36, 0.76, 0.58)
	var c_mask   := Color(0.21, 0.19, 0.175) if not spectral else Color(0.22, 0.56, 0.44)
	var c_nose   := Color(0.08, 0.075, 0.075) if not spectral else Color(0.14, 0.40, 0.32)
	var c_collar := Color(0.36, 0.21, 0.12) if not spectral else Color(0.28, 0.64, 0.48)
	var c_eye_iris := Color(0.16, 0.10, 0.05) if not spectral else Color(0.96, 1.00, 0.84)
	var c_eye_glint := Color(0.92, 0.86, 0.72) if not spectral else Color(1.00, 1.00, 1.00)

	# =========================================================================
	# 1. CONTINUOUS MIRROR-EXTRUDED SPINE (Rump -> Pelvis -> Tucked Loin -> Deep Chest -> Neck -> Skull -> Broad Kangal Muzzle!)
	#    Proportional match to Salt pepper tutorial silhouette + sturdy Anatolian Kangal head/snout!
	# =========================================================================
	var spine_rings: Array[Dictionary] = [
		# 0: Rear Rump / Croup slope
		_make_octa_ring(-0.48, -0.51, -0.47,  0.74, 0.56,  0.125, 0.64, 0.62, 0.54, _bw(B_PELVIS, 1.0)),
		# 1: Pelvis / Muscular Haunches
		_make_octa_ring(-0.35, -0.35, -0.33,  0.80, 0.54,  0.180, 0.66, 0.62, 0.52, _bw(B_PELVIS, 1.0)),
		# 2: Athletic Tucked Loin / Waist (crisp upward canine belly tuck!)
		_make_octa_ring(-0.14, -0.14, -0.12,  0.79, 0.56,  0.142, 0.64, 0.56, 0.52, _bw(B_PELVIS, 0.5, B_CHEST, 0.5)),
		# 3: Mid Ribcage (deepening barrel chest)
		_make_octa_ring( 0.08,  0.09,  0.10,  0.81, 0.45,  0.184, 0.66, 0.58, 0.52, _bw(B_CHEST, 1.0)),
		# 4: Deep Chest / Withers / Broad Shoulders
		_make_octa_ring( 0.26,  0.29,  0.32,  0.84, 0.44,  0.198, 0.66, 0.58, 0.50, _bw(B_CHEST, 1.0)),
		# 5: Proud Forward Brisket & Thick Kangal Ruff Base
		_make_octa_ring( 0.39,  0.43,  0.44,  0.90, 0.54,  0.172, 0.66, 0.60, 0.50, _bw(B_CHEST, 0.45, B_NECK, 0.55)),
		# 6: Muscular Angled Neck Mid (sweeping upward ~45 deg like maxresdefault.jpg!)
		_make_octa_ring( 0.47,  0.51,  0.53,  1.00, 0.70,  0.144, 0.68, 0.62, 0.50, _bw(B_NECK, 1.0)),
		# 7: Upper Neck / Occiput & Throat
		_make_octa_ring( 0.52,  0.56,  0.58,  1.06, 0.80,  0.140, 0.70, 0.62, 0.52, _bw(B_NECK, 0.35, B_HEAD, 0.65)),
		# 8: Broad Flat-Crowned Kangal Skull & Powerful Cheeks (matches Anatomy of the Kangal's Head!)
		_make_octa_ring( 0.62,  0.66,  0.65,  1.095, 0.815, 0.158, 0.74, 0.66, 0.52, _bw(B_HEAD, 1.0)),
		# 9: Forehead Stop / Brow Ridge / Eye Sockets
		_make_octa_ring( 0.73,  0.75,  0.73,  1.035, 0.815, 0.128, 0.70, 0.64, 0.52, _bw(B_HEAD, 1.0)),
		# 10: Stout Mid Muzzle (Signature Black Kangal Mask — broad, strong jaw, gently sloping DOWN!)
		_make_octa_ring( 0.83,  0.83,  0.81,  0.960, 0.805, 0.096, 0.70, 0.66, 0.54, _bw(B_HEAD, 1.0)),
		# 11: Sturdy Blunt Snout Front / Lips (NOT pointy!)
		_make_octa_ring( 0.915, 0.915, 0.895, 0.935, 0.812, 0.072, 0.72, 0.64, 0.56, _bw(B_HEAD, 1.0)),
		# 12: Faceted Black Nose Pad (prominent angled wedge like maxresdefault.jpg!)
		_make_octa_ring( 0.955, 0.945, 0.922, 0.930, 0.865, 0.048, 0.74, 0.58, 0.60, _bw(B_HEAD, 1.0)),
	]

	var seg_cols := [
		[c_saddle, c_coat,  c_flank, c_pale], # 0->1 Rump to Hip
		[c_saddle, c_coat,  c_flank, c_pale], # 1->2 Hip to Loin
		[c_saddle, c_coat,  c_flank, c_pale], # 2->3 Loin to Ribcage
		[c_saddle, c_coat,  c_flank, c_pale], # 3->4 Ribcage to Deep Chest
		[c_coat,   c_flank, c_pale,  c_pale], # 4->5 Chest to Ruff
		[c_coat,   c_flank, c_pale,  c_pale], # 5->6 Lower Neck
		[c_coat,   c_flank, c_pale,  c_pale], # 6->7 Mid to Upper Neck
		[c_coat,   c_coat,  c_flank, c_pale], # 7->8 Occiput to Broad Kangal Skull
		[c_coat,   c_brow,  c_brow,  c_flank],# 8->9 Skull to Smoky Brow / Cheeks
		[c_mask,   c_mask,  c_mask,  c_mask], # 9->10 Brow to Broad Black Muzzle Mask
		[c_mask,   c_mask,  c_mask,  c_mask], # 10->11 Muzzle to Blunt Lips
		[c_nose,   c_nose,  c_mask,  c_mask], # 11->12 Black Faceted Nose Pad
	]

	for k in range(spine_rings.size() - 1):
		var sc: Array = seg_cols[k]
		_stitch_rings_outward(acc, spine_rings[k], spine_rings[k + 1], sc[0], sc[1], sc[2], sc[3])

	# Solid outward rear rump cap (ring 0)
	var r0_pts: Array[Vector3] = spine_rings[0]["pts"]
	var r0_bw: Array = spine_rings[0]["bw"]
	var r0_ref: Vector3 = spine_rings[1]["center"] as Vector3
	var rump_tip := Vector3(0.0, 0.65, -0.535)
	for i in range(8):
		var j := (i + 1) % 8
		acc.add_tri_outward(rump_tip, r0_bw, r0_pts[i], r0_bw, r0_pts[j], r0_bw, r0_ref, c_coat)

	# Solid outward black nose tip cap (ring 12)
	var rn_pts: Array[Vector3] = spine_rings[spine_rings.size() - 1]["pts"]
	var rn_bw: Array = spine_rings[spine_rings.size() - 1]["bw"]
	var rn_ref: Vector3 = spine_rings[spine_rings.size() - 2]["center"] as Vector3
	var nose_tip := Vector3(0.0, 0.902, 0.970)
	for i in range(8):
		var j := (i + 1) % 8
		acc.add_tri_outward(nose_tip, rn_bw, rn_pts[i], rn_bw, rn_pts[j], rn_bw, rn_ref, c_nose)

	# =========================================================================
	# 2. CLOSED 3D SHEPHERD LEATHER COLLAR (clean outer + top/bottom bevel rims hugging the throat!)
	# =========================================================================
	var col_bw_b := _bw(B_NECK, 0.85, B_CHEST, 0.15)
	var col_bw_f := _bw(B_NECK, 1.0)
	var col_in_b := _make_octa_ring(0.450, 0.490, 0.510, 0.955, 0.655, 0.145, 0.68, 0.62, 0.50, col_bw_b)
	var col_out_b := _make_octa_ring(0.448, 0.488, 0.508, 0.980, 0.648, 0.170, 0.68, 0.62, 0.50, col_bw_b)
	var col_out_f := _make_octa_ring(0.492, 0.532, 0.550, 1.022, 0.700, 0.164, 0.68, 0.62, 0.50, col_bw_f)
	var col_in_f := _make_octa_ring(0.496, 0.536, 0.554, 1.005, 0.712, 0.140, 0.68, 0.62, 0.50, col_bw_f)
	_stitch_rings_outward(acc, col_out_b, col_out_f, c_collar, c_collar, c_collar, c_collar)
	# Front & back bevel collars closing the leather band cleanly onto the neck!
	var col_ref := ((col_out_b["center"] as Vector3) + (col_out_f["center"] as Vector3)) * 0.5
	var cob: Array[Vector3] = col_out_b["pts"]; var cib: Array[Vector3] = col_in_b["pts"]
	var cof: Array[Vector3] = col_out_f["pts"]; var cif: Array[Vector3] = col_in_f["pts"]
	for i in range(8):
		var j := (i + 1) % 8
		acc.add_quad_outward(cib[i], col_bw_b, cib[j], col_bw_b, cob[j], col_bw_b, cob[i], col_bw_b, col_ref, c_collar)
		acc.add_quad_outward(cof[i], col_bw_f, cof[j], col_bw_f, cif[j], col_bw_f, cif[i], col_bw_f, col_ref, c_collar)

	# =========================================================================
	# 3. SOLID VOLUMETRIC FOLDED DARK KANGAL EARS + CLEAR SURFACE-SET ALMOND EYES!
	#    Exact rounded-pentagonal hanging ear flap silhouette from maxresdefault.jpg + Kangal photos!
	# =========================================================================
	var head_bw := _bw(B_HEAD, 1.0)
	for side: float in [-1.0, 1.0]:
		# Solid 3D low-poly folded ear prism: outer & inner shells around ear_mid interior ref (0 inverted faces!)
		var ear_in_ref := Vector3(side * 0.168, 0.985, 0.625)
		var r_top_b := Vector3(side * 0.105, 1.078, 0.568)
		var r_top_f := Vector3(side * 0.118, 1.070, 0.672)
		var m_out_b := Vector3(side * 0.196, 1.018, 0.565)
		var m_out_f := Vector3(side * 0.205, 1.008, 0.680)
		var m_in_b  := Vector3(side * 0.155, 0.975, 0.578)
		var m_in_f  := Vector3(side * 0.164, 0.968, 0.670)
		var tip_out := Vector3(side * 0.188, 0.878, 0.630)
		var tip_in  := Vector3(side * 0.156, 0.885, 0.628)

		# Outer dark ear surface
		acc.add_quad_outward(r_top_b, head_bw, r_top_f, head_bw, m_out_f, head_bw, m_out_b, head_bw, ear_in_ref, c_mask)
		acc.add_tri_outward(m_out_b, head_bw, m_out_f, head_bw, tip_out, head_bw, ear_in_ref, c_nose)
		# Front & back edges giving solid volumetric thickness
		acc.add_quad_outward(r_top_f, head_bw, m_in_f, head_bw, m_out_f, head_bw, m_out_f, head_bw, ear_in_ref, c_brow)
		acc.add_tri_outward(r_top_f, head_bw, m_in_f, head_bw, m_out_f, head_bw, ear_in_ref, c_brow)
		acc.add_tri_outward(r_top_b, head_bw, m_out_b, head_bw, m_in_b, head_bw, ear_in_ref, c_brow)
		acc.add_quad_outward(m_out_f, head_bw, m_in_f, head_bw, tip_in, head_bw, tip_out, head_bw, ear_in_ref, c_mask)
		acc.add_quad_outward(m_in_b, head_bw, m_out_b, head_bw, tip_out, head_bw, tip_in, head_bw, ear_in_ref, c_mask)
		# Inner ear face
		acc.add_quad_outward(r_top_f, head_bw, r_top_b, head_bw, m_in_b, head_bw, m_in_f, head_bw, ear_in_ref, c_brow)
		acc.add_tri_outward(m_in_f, head_bw, m_in_b, head_bw, tip_in, head_bw, ear_in_ref, c_brow)

		# Clear surface-mounted faceted almond eyes perched cleanly on the forehead stop (ring 8->9 slope)!
		var eye_base := Vector3(side * 0.088, 0.992, 0.728)
		var eye_apex := Vector3(side * 0.114, 0.996, 0.752)
		var eu := Vector3(side * 0.084, 1.014, 0.734)
		var ed := Vector3(side * 0.095, 0.974, 0.742)
		var ef := Vector3(side * 0.072, 0.992, 0.764)
		var eb := Vector3(side * 0.118, 0.998, 0.718)
		acc.add_tri_outward(eye_apex, head_bw, eu, head_bw, ef, head_bw, eye_base, c_eye_iris)
		acc.add_tri_outward(eye_apex, head_bw, ef, head_bw, ed, head_bw, eye_base, c_eye_iris)
		acc.add_tri_outward(eye_apex, head_bw, ed, head_bw, eb, head_bw, eye_base, c_eye_iris)
		acc.add_tri_outward(eye_apex, head_bw, eb, head_bw, eu, head_bw, eye_base, c_eye_iris)
		# Tiny upper glint facet so the eyes catch light cleanly like an expressive RPG companion!
		var gl_c := eye_apex + Vector3(side * 0.004, 0.006, 0.006)
		var gl_u := gl_c + Vector3(0.0, 0.007, 0.0)
		var gl_f := gl_c + Vector3(-side * 0.006, -0.004, 0.007)
		var gl_b := gl_c + Vector3( side * 0.006, -0.004, -0.005)
		acc.add_tri_outward(gl_u, head_bw, gl_f, head_bw, gl_b, head_bw, eye_base, c_eye_glint)

	# =========================================================================
	# 4. FOUR SEAMLESS EXTRUDED LOW-POLY CANINE LEGS (Deeply embedded into torso -> ZERO gaps!)
	# =========================================================================
	for side_idx in range(2):
		var s: float = -1.0 if side_idx == 0 else 1.0
		var fl_up := B_FL_UPPER if side_idx == 0 else B_FR_UPPER
		var fl_lo := B_FL_LOWER if side_idx == 0 else B_FR_LOWER
		var hl_up := B_HL_UPPER if side_idx == 0 else B_HR_UPPER
		var hl_lo := B_HL_LOWER if side_idx == 0 else B_HR_LOWER

		# FRONT LEG: Shoulder deeply embedded into chest (y=0.66) -> elbow -> straight foreleg -> forward wedge paw!
		var fl_rings: Array[Dictionary] = [
			_make_hex_ring(Vector3(s * 0.118, 0.66, 0.275), 0.074, 0.112, -0.08, _bw(B_CHEST, 0.80, fl_up, 0.20)),
			_make_hex_ring(Vector3(s * 0.122, 0.50, 0.270), 0.064, 0.092, -0.06, _bw(B_CHEST, 0.35, fl_up, 0.65)),
			_make_hex_ring(Vector3(s * 0.120, 0.38, 0.258), 0.054, 0.068,  0.04, _bw(fl_up, 1.0)),
			_make_hex_ring(Vector3(s * 0.118, 0.22, 0.278), 0.046, 0.054,  0.00, _bw(fl_up, 0.45, fl_lo, 0.55)),
			_make_hex_ring(Vector3(s * 0.118, 0.08, 0.292), 0.042, 0.046,  0.10, _bw(fl_lo, 1.0)),
			_make_hex_ring(Vector3(s * 0.118, 0.036, 0.330), 0.050, 0.072, 0.04, _bw(fl_lo, 1.0)),
			_make_hex_ring(Vector3(s * 0.118, 0.000, 0.336), 0.048, 0.074, 0.00, _bw(fl_lo, 1.0)),
		]
		_stitch_hex_tube_outward(acc, fl_rings, [c_coat, c_coat, c_flank, c_pale, c_paw, c_paw], true, true)

		# HIND LEG: Wide haunch deeply embedded into pelvis (y=0.69 -> ZERO hip gap!) -> forward stifle -> sharp bent hock -> paw!
		var hl_rings: Array[Dictionary] = [
			_make_hex_ring(Vector3(s * 0.120, 0.69, -0.345), 0.078, 0.138,  0.10, _bw(B_PELVIS, 0.85, hl_up, 0.15)),
			_make_hex_ring(Vector3(s * 0.126, 0.54, -0.335), 0.068, 0.118,  0.12, _bw(B_PELVIS, 0.35, hl_up, 0.65)),
			_make_hex_ring(Vector3(s * 0.122, 0.41, -0.315), 0.056, 0.088, -0.22, _bw(hl_up, 1.0)),
			_make_hex_ring(Vector3(s * 0.118, 0.24, -0.432), 0.046, 0.056,  0.08, _bw(hl_up, 0.40, hl_lo, 0.60)),
			_make_hex_ring(Vector3(s * 0.118, 0.08, -0.404), 0.042, 0.046,  0.08, _bw(hl_lo, 1.0)),
			_make_hex_ring(Vector3(s * 0.118, 0.036, -0.366), 0.049, 0.070, 0.04, _bw(hl_lo, 1.0)),
			_make_hex_ring(Vector3(s * 0.118, 0.000, -0.360), 0.047, 0.072, 0.00, _bw(hl_lo, 1.0)),
		]
		_stitch_hex_tube_outward(acc, hl_rings, [c_coat, c_coat, c_flank, c_pale, c_paw, c_paw], true, true)

	# =========================================================================
	# 5. SIGNATURE CURLED PLUSH KANGAL TAIL (Twist-free parallel-transport YZ spline!)
	#    Sweeps back from rump and curls cleanly UP & FORWARD over the croup with zero pinches!
	# =========================================================================
	var tail_spine: Array[Dictionary] = [
		{"p": Vector3(0.0, 0.715, -0.455), "r": 0.068, "bw": _bw(B_PELVIS, 0.65, B_TAIL_BASE, 0.35)},
		{"p": Vector3(0.0, 0.745, -0.560), "r": 0.062, "bw": _bw(B_TAIL_BASE, 1.0)},
		{"p": Vector3(0.0, 0.835, -0.635), "r": 0.058, "bw": _bw(B_TAIL_BASE, 0.75, B_TAIL_TIP, 0.25)},
		{"p": Vector3(0.0, 0.955, -0.640), "r": 0.054, "bw": _bw(B_TAIL_BASE, 0.30, B_TAIL_TIP, 0.70)},
		{"p": Vector3(0.0, 1.045, -0.560), "r": 0.048, "bw": _bw(B_TAIL_TIP, 1.0)},
		{"p": Vector3(0.0, 1.020, -0.460), "r": 0.038, "bw": _bw(B_TAIL_TIP, 1.0)},
		{"p": Vector3(0.0, 0.945, -0.465), "r": 0.022, "bw": _bw(B_TAIL_TIP, 1.0)},
	]
	var tail_rings: Array[Dictionary] = []
	for ti in range(tail_spine.size()):
		var tc: Vector3 = tail_spine[ti]["p"] as Vector3
		var tr: float = float(tail_spine[ti]["r"])
		var p_prev: Vector3 = tail_spine[maxi(0, ti - 1)]["p"] as Vector3
		var p_next: Vector3 = tail_spine[mini(tail_spine.size() - 1, ti + 1)]["p"] as Vector3
		var tang := (p_next - p_prev).normalized()
		# Constant X-right frame in the YZ plane -> guaranteed ZERO twist across 270 deg curl!
		var up_perp := Vector3.RIGHT.cross(tang).normalized()
		var tpts: Array[Vector3] = []
		for k in range(6):
			var a := float(k) * (TAU / 6.0)
			tpts.append(tc + Vector3.RIGHT * (cos(a) * tr) + up_perp * (sin(a) * tr * 1.08))
		tail_rings.append({"pts": tpts, "center": tc, "bw": tail_spine[ti]["bw"]})
	_stitch_hex_tube_outward(acc, tail_rings, [c_coat, c_flank, c_pale, c_pale, c_coat, c_mask], true, true)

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
			root_off = Vector3(0.0, -0.42 + sin(phase * 1.3) * 0.012, 0.0)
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
			root_off = Vector3(0.0, absf(stride) * 0.085, 0.0)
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
			root_off = Vector3(0.0, -0.17 + sin(phase * 18.0) * 0.010, 0.0)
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
			# Faithful upright seated dog pose (like the sitting low-poly reference!)
			root_off = Vector3(0.0, -0.12, 0.0)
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
