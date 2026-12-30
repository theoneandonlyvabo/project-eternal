@tool
extends Object
class_name PsxCampPrimitives

# Shared Pure PSX Material Palette (100% existing 64x64 / 64x128 Nearest textures)
# & Flat-Faceted Low-Poly Geometry Primitives for the 33-asset Medieval Camp Pack.
# Zero dependency on domain builders -> strictly acyclic DAG.

const MAT_SPECS := {
	# Weathered dark-fantasy camp timber (100% existing res://assets/textures/ files)
	"log_bark":         {"tex": "ds_dark_bark",        "tint": Color(1.18, 1.00, 0.82), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood",  "mode": "uv"},
	"log_tip":          {"tex": "sand",                "tint": Color(1.18, 0.90, 0.60), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood",  "mode": "uv"},
	"plank_warm":       {"tex": "psx_medieval_planks", "tint": Color(1.04, 0.86, 0.70), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood",  "mode": "uv"},
	"plank_dark":       {"tex": "psx_dark_planks",     "tint": Color(1.14, 0.96, 0.78), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood",  "mode": "uv"},
	"plank_roof":       {"tex": "psx_old_planks",      "tint": Color(1.00, 0.84, 0.68), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood",  "mode": "uv"},
	"stair_wood":       {"tex": "psx_old_planks",      "tint": Color(1.12, 0.94, 0.76), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood",  "mode": "stair"},
	# Hero prop 1:1 textures (existing 64x64 / 64x128)
	"barrel_stave":     {"tex": "barrel_medieval",     "tint": Color(1.10, 1.02, 0.94), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood",  "mode": "prop"},
	"chest_wood":       {"tex": "chest_medieval",      "tint": Color(1.12, 1.02, 0.92), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood",  "mode": "prop"},
	"gate_door":        {"tex": "door_medieval",       "tint": Color(1.12, 0.98, 0.86), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood",  "mode": "prop"},
	# Tent canvas & rope (double-sided canvas for walk-in interiors!)
	"tent_canvas":      {"tex": "psx_stained_linen",   "tint": Color(0.84, 0.86, 0.78), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_DISABLED, "group": "cloth", "mode": "uv"},
	"tent_canvas_dark": {"tex": "psx_worn_curtain",    "tint": Color(0.92, 0.90, 0.84), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_DISABLED, "group": "cloth", "mode": "uv"},
	"rope_lash":        {"tex": "cat_woven_rope",      "tint": Color(1.12, 1.02, 0.86), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood",  "mode": "uv"},
	# Metal, firepit stone & charred ash
	"iron_dark":        {"tex": "psx_riveted_iron",    "tint": Color(0.76, 0.78, 0.80), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "metal", "mode": "uv"},
	"stone_ring":       {"tex": "bedrock",             "tint": Color(0.72, 0.76, 0.76), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "stone", "mode": "uv"},
	"ash_bed":          {"tex": "dirt",                "tint": Color(0.32, 0.30, 0.28), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "stone", "mode": "uv"},
}

static var _mat_cache: Dictionary = {}


static func clear_cache() -> void:
	_mat_cache.clear()


static func get_material(mat_key: String, wood_tint: Color = Color.WHITE, instance_color_group: String = "") -> StandardMaterial3D:
	var spec: Dictionary = MAT_SPECS.get(mat_key, MAT_SPECS["plank_warm"])
	var grp := str(spec.get("group", ""))
	var use_inst_col := (not instance_color_group.is_empty() and grp == instance_color_group)
	var tint: Color = Color.WHITE if use_inst_col else (spec["tint"] as Color)
	if not use_inst_col and wood_tint != Color.WHITE and grp == "wood":
		tint = Color(tint.r * wood_tint.r, tint.g * wood_tint.g, tint.b * wood_tint.b, 1.0)

	var cache_key := "%s_%d_%d_%d_%s" % [
		mat_key,
		int(round(tint.r * 100.0)),
		int(round(tint.g * 100.0)),
		int(round(tint.b * 100.0)),
		"ic" if use_inst_col else "st",
	]
	if _mat_cache.has(cache_key):
		return _mat_cache[cache_key] as StandardMaterial3D

	var mode := str(spec.get("mode", "uv"))
	var mat: StandardMaterial3D
	match mode:
		"stair":
			mat = PsxTexturePalette.make_psx_stair_material(tint, str(spec["tex"]))
		"prop":
			mat = PsxTexturePalette.make_psx_prop_material(tint, str(spec["tex"]))
		_:
			mat = PsxTexturePalette.make_psx_uv_material(tint, str(spec["tex"]), spec["uv"] as Vector2)
	mat.cull_mode = int(spec["cull"])
	mat.vertex_color_use_as_albedo = use_inst_col
	_mat_cache[cache_key] = mat
	return mat


static func get_bucket(buckets: Dictionary, mat_key: String) -> SurfaceTool:
	if buckets.has(mat_key):
		return buckets[mat_key] as SurfaceTool
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	buckets[mat_key] = st
	return st


static func commit_buckets(buckets: Dictionary, wood_tint: Color = Color.WHITE, instance_color_group: String = "") -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var surf_idx := 0
	for mat_key in buckets.keys():
		var st := buckets[mat_key] as SurfaceTool
		var arrays := st.commit_to_arrays()
		if arrays.is_empty():
			continue
		var verts_v: Variant = arrays[Mesh.ARRAY_VERTEX]
		if not (verts_v is PackedVector3Array) or (verts_v as PackedVector3Array).is_empty():
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(surf_idx, get_material(str(mat_key), wood_tint, instance_color_group))
		surf_idx += 1
	return mesh


static func add_tri(
	st: SurfaceTool,
	a: Vector3, b: Vector3, c: Vector3,
	uv_a: Vector2, uv_b: Vector2, uv_c: Vector2,
	outward_hint: Vector3 = Vector3.ZERO
) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-10:
		return
	if outward_hint.length_squared() > 1e-8 and n.dot(outward_hint) < 0.0:
		var tmp := b; b = c; c = tmp
		var tuv := uv_b; uv_b = uv_c; uv_c = tuv
		n = -n
	n = n.normalized()
	st.set_normal(n); st.set_uv(uv_a); st.add_vertex(a)
	st.set_normal(n); st.set_uv(uv_b); st.add_vertex(b)
	st.set_normal(n); st.set_uv(uv_c); st.add_vertex(c)


static func add_quad(
	st: SurfaceTool,
	v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3,
	uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2,
	outward_hint: Vector3 = Vector3.ZERO
) -> void:
	add_tri(st, v0, v1, v2, uv0, uv1, uv2, outward_hint)
	add_tri(st, v0, v2, v3, uv0, uv2, uv3, outward_hint)


static func basis_from_dir(axis_dir: Vector3) -> Array[Vector3]:
	var up := axis_dir.normalized()
	var ref := Vector3.RIGHT if absf(up.dot(Vector3.UP)) > 0.92 else Vector3.UP
	var right := up.cross(ref).normalized()
	var fwd := right.cross(up).normalized()
	return [right, up, fwd]


static func add_box(
	st: SurfaceTool,
	center: Vector3,
	size: Vector3,
	rot_euler: Vector3 = Vector3.ZERO,
	uv_density: float = 0.68,
	face_mask: int = 63,
	unit_uv: bool = false
) -> void:
	# face_mask bits: 1=+X, 2=-X, 4=+Y, 8=-Y, 16=+Z, 32=-Z
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var basis := Basis.from_euler(rot_euler)

	var p := [
		center + basis * Vector3(-hx, -hy, -hz), # 0
		center + basis * Vector3( hx, -hy, -hz), # 1
		center + basis * Vector3( hx,  hy, -hz), # 2
		center + basis * Vector3(-hx,  hy, -hz), # 3
		center + basis * Vector3(-hx, -hy,  hz), # 4
		center + basis * Vector3( hx, -hy,  hz), # 5
		center + basis * Vector3( hx,  hy,  hz), # 6
		center + basis * Vector3(-hx,  hy,  hz), # 7
	]

	var ux_z := 1.0 if unit_uv else maxf(0.25, size.z * uv_density)
	var uy_y := 1.0 if unit_uv else maxf(0.25, size.y * uv_density)
	var ux_x := 1.0 if unit_uv else maxf(0.25, size.x * uv_density)

	if (face_mask & 1) != 0: # +X
		add_quad(st, p[5], p[1], p[2], p[6], Vector2(0, uy_y), Vector2(ux_z, uy_y), Vector2(ux_z, 0), Vector2(0, 0), basis * Vector3.RIGHT)
	if (face_mask & 2) != 0: # -X
		add_quad(st, p[0], p[4], p[7], p[3], Vector2(0, uy_y), Vector2(ux_z, uy_y), Vector2(ux_z, 0), Vector2(0, 0), basis * Vector3.LEFT)
	if (face_mask & 4) != 0: # +Y
		add_quad(st, p[3], p[7], p[6], p[2], Vector2(0, ux_z), Vector2(0, 0), Vector2(ux_x, 0), Vector2(ux_x, ux_z), basis * Vector3.UP)
	if (face_mask & 8) != 0: # -Y
		add_quad(st, p[4], p[0], p[1], p[5], Vector2(0, ux_z), Vector2(0, 0), Vector2(ux_x, 0), Vector2(ux_x, ux_z), basis * Vector3.DOWN)
	if (face_mask & 16) != 0: # +Z
		add_quad(st, p[4], p[5], p[6], p[7], Vector2(0, uy_y), Vector2(ux_x, uy_y), Vector2(ux_x, 0), Vector2(0, 0), basis * Vector3.BACK)
	if (face_mask & 32) != 0: # -Z
		add_quad(st, p[1], p[0], p[3], p[2], Vector2(0, uy_y), Vector2(ux_x, uy_y), Vector2(ux_x, 0), Vector2(0, 0), basis * Vector3.FORWARD)


# Global PS1/N64 Chunky Structural Minimums (shared across Camp, Ruin, and Graveyard packs)
const PSX_MIN_CYL_RADIUS: float = 0.055  # >= 11cm diameter for posts, bars, stakes, pillars, poles
const PSX_MIN_BEAM_WIDTH: float = 0.095  # >= 9.5cm chunky beams, rails, struts, frames


static func add_beam(
	st: SurfaceTool,
	a: Vector3, b: Vector3,
	width: float,
	thickness: float = -1.0,
	cap_a: bool = false,
	cap_b: bool = false,
	uv_density: float = 0.68
) -> void:
	var axis := b - a
	var length := axis.length()
	if length < 0.004:
		return
	var eff_w := maxf(width * 1.10, PSX_MIN_BEAM_WIDTH)
	var th := maxf((width if thickness <= 0.0 else thickness) * 1.10, PSX_MIN_BEAM_WIDTH)
	var basis := basis_from_dir(axis)
	var right: Vector3 = basis[0] * (eff_w * 0.5)
	var up: Vector3 = basis[1]
	var fwd: Vector3 = basis[2] * (th * 0.5)

	var a0 := a - right - fwd
	var a1 := a + right - fwd
	var a2 := a + right + fwd
	var a3 := a - right + fwd
	var b0 := b - right - fwd
	var b1 := b + right - fwd
	var b2 := b + right + fwd
	var b3 := b - right + fwd

	var u_w := maxf(0.25, eff_w * uv_density)
	var u_t := maxf(0.25, th * uv_density)
	var v_l := maxf(0.25, length * uv_density)

	add_quad(st, a0, a1, b1, b0, Vector2(0, 0), Vector2(u_w, 0), Vector2(u_w, v_l), Vector2(0, v_l), -fwd)
	add_quad(st, a1, a2, b2, b1, Vector2(0, 0), Vector2(u_t, 0), Vector2(u_t, v_l), Vector2(0, v_l), right)
	add_quad(st, a2, a3, b3, b2, Vector2(0, 0), Vector2(u_w, 0), Vector2(u_w, v_l), Vector2(0, v_l), fwd)
	add_quad(st, a3, a0, b0, b3, Vector2(0, 0), Vector2(u_t, 0), Vector2(u_t, v_l), Vector2(0, v_l), -right)

	if cap_a:
		add_quad(st, a3, a2, a1, a0, Vector2(0, 0), Vector2(u_w, 0), Vector2(u_w, u_t), Vector2(0, u_t), -up)
	if cap_b:
		add_quad(st, b0, b1, b2, b3, Vector2(0, 0), Vector2(u_w, 0), Vector2(u_w, u_t), Vector2(0, u_t), up)


static func add_cylinder(
	st_side: SurfaceTool,
	st_cap: SurfaceTool,
	a: Vector3, b: Vector3,
	r_a: float, r_b: float,
	segs: int = 6,
	cap_a: bool = false,
	cap_b: bool = false,
	uv_scale_v: float = 0.72,
	angle_offset: float = 0.0,
	unit_uv_side: bool = false
) -> void:
	var axis := b - a
	var length := axis.length()
	if length < 0.003:
		return
	var eff_ra := maxf(r_a * 1.14, PSX_MIN_CYL_RADIUS) if r_a >= 0.004 else r_a
	var eff_rb := maxf(r_b * 1.14, PSX_MIN_CYL_RADIUS * 0.88) if r_b >= 0.004 else r_b
	var basis := basis_from_dir(axis)
	var right: Vector3 = basis[0]
	var up: Vector3 = basis[1]
	var fwd: Vector3 = basis[2]

	var ring_a: Array[Vector3] = []
	var ring_b: Array[Vector3] = []
	for s in range(segs):
		var ang := angle_offset + (float(s) / float(segs)) * TAU
		var radial := right * cos(ang) + fwd * sin(ang)
		ring_a.append(a + radial * eff_ra)
		ring_b.append(b + radial * eff_rb)

	var u_rep := 1.0 if unit_uv_side else maxf(1.0, round(TAU * maxf(eff_ra, eff_rb) * 0.75))
	var v_span := 1.0 if unit_uv_side else maxf(0.25, length * uv_scale_v)

	for s in range(segs):
		var ns := (s + 1) % segs
		var u0 := (float(s) / float(segs)) * u_rep
		var u1 := (float(s + 1) / float(segs)) * u_rep
		var mid_rad := ((ring_a[s] + ring_a[ns]) * 0.5 - a).normalized()
		if eff_rb < 0.004:
			add_tri(st_side, ring_a[s], ring_a[ns], b, Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2((u0 + u1) * 0.5, v_span), mid_rad + up * 0.35)
		elif eff_ra < 0.004:
			add_tri(st_side, a, ring_b[ns], ring_b[s], Vector2((u0 + u1) * 0.5, 0.0), Vector2(u1, v_span), Vector2(u0, v_span), mid_rad - up * 0.35)
		else:
			add_quad(
				st_side,
				ring_a[s], ring_a[ns], ring_b[ns], ring_b[s],
				Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, v_span), Vector2(u0, v_span),
				mid_rad
			)

	# Fan triangulation from vertex 0 -> ONLY (segs - 2) tris per cap (saves 40% cap tris vs center-fan!)
	var cst := st_cap if st_cap != null else st_side
	if cap_a and eff_ra >= 0.004 and segs >= 3:
		for s in range(1, segs - 1):
			var a0 := 0.0
			var a1 := (float(s) / float(segs)) * TAU
			var a2 := (float(s + 1) / float(segs)) * TAU
			add_tri(
				cst, ring_a[0], ring_a[s + 1], ring_a[s],
				Vector2(0.5 + 0.44 * cos(a0), 0.5 + 0.44 * sin(a0)),
				Vector2(0.5 + 0.44 * cos(a2), 0.5 + 0.44 * sin(a2)),
				Vector2(0.5 + 0.44 * cos(a1), 0.5 + 0.44 * sin(a1)),
				-up
			)
	if cap_b and eff_rb >= 0.004 and segs >= 3:
		for s in range(1, segs - 1):
			var a0 := 0.0
			var a1 := (float(s) / float(segs)) * TAU
			var a2 := (float(s + 1) / float(segs)) * TAU
			add_tri(
				cst, ring_b[0], ring_b[s], ring_b[s + 1],
				Vector2(0.5 + 0.44 * cos(a0), 0.5 + 0.44 * sin(a0)),
				Vector2(0.5 + 0.44 * cos(a1), 0.5 + 0.44 * sin(a1)),
				Vector2(0.5 + 0.44 * cos(a2), 0.5 + 0.44 * sin(a2)),
				up
			)


static func add_pointed_log(
	st_bark: SurfaceTool,
	st_tip: SurfaceTool,
	base_pos: Vector3,
	dir_vec: Vector3,
	shaft_len: float,
	tip_len: float,
	r_base: float,
	r_top: float,
	segs: int = 5,
	cap_bottom: bool = false,
	angle_offset: float = 0.0
) -> void:
	var udir := dir_vec.normalized()
	var shoulder := base_pos + udir * shaft_len
	var tip := shoulder + udir * tip_len
	add_cylinder(st_bark, st_tip, base_pos, shoulder, r_base, r_top, segs, cap_bottom, false, 0.72, angle_offset)
	add_cylinder(st_tip, st_tip, shoulder, tip, r_top, 0.0, segs, false, false, 1.20, angle_offset)


static func add_sloped_plank_ramp(
	st_tread: SurfaceTool,
	st_side: SurfaceTool,
	low_center: Vector3,
	high_center: Vector3,
	width: float,
	thickness: float = 0.14,
	tread_repeats: float = 6.0
) -> void:
	# Sloped-Stair Rule compliant smooth sloped wooden ramp (12 tris total, zero literal step boxes!).
	var delta := high_center - low_center
	var horiz := Vector3(delta.x, 0.0, delta.z)
	if horiz.length_squared() < 1e-4:
		return
	var fwd := horiz.normalized()
	var right := fwd.cross(Vector3.UP).normalized() * (width * 0.5)
	var drop := Vector3(0.0, -thickness, 0.0)

	var l0 := low_center - right
	var l1 := low_center + right
	var h0 := high_center - right
	var h1 := high_center + right
	var lb0 := l0 + drop
	var lb1 := l1 + drop
	var hb0 := h0 + drop
	var hb1 := h1 + drop

	var slope_n := (h0 - l0).cross(l1 - l0).normalized()
	if slope_n.y < 0.0:
		slope_n = -slope_n
	var u_w := maxf(1.0, round(width * 0.75))
	# Top walkable tread surface (slope-aligned UVs -> crisp horizontal plank treads!)
	add_quad(st_tread, l0, l1, h1, h0, Vector2(0.0, 0.0), Vector2(u_w, 0.0), Vector2(u_w, tread_repeats), Vector2(0.0, tread_repeats), slope_n)
	# Underside & solid side cheeks
	add_quad(st_side, hb0, hb1, lb1, lb0, Vector2(0.0, 0.0), Vector2(u_w, 0.0), Vector2(u_w, tread_repeats), Vector2(0.0, tread_repeats), -slope_n)
	add_quad(st_side, lb0, l0, h0, hb0, Vector2(0.0, 0.0), Vector2(0.0, 0.4), Vector2(tread_repeats, 0.4), Vector2(tread_repeats, 0.0), -right)
	add_quad(st_side, l1, lb1, hb1, h1, Vector2(0.0, 0.4), Vector2(0.0, 0.0), Vector2(tread_repeats, 0.0), Vector2(tread_repeats, 0.4), right)
	add_quad(st_side, lb1, l1, l0, lb0, Vector2(0.0, 0.0), Vector2(0.0, 0.4), Vector2(u_w, 0.4), Vector2(u_w, 0.0), -fwd)
	add_quad(st_side, h0, h1, hb1, hb0, Vector2(0.0, 0.4), Vector2(u_w, 0.4), Vector2(u_w, 0.0), Vector2(0.0, 0.0), fwd)


static func add_cloth_sheet(
	st: SurfaceTool,
	p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3,
	sag_vec: Vector3 = Vector3(0.0, -0.06, 0.0),
	subdiv_u: int = 2,
	subdiv_v: int = 2,
	uv_rep: Vector2 = Vector2(1.5, 1.5)
) -> void:
	var su := maxi(1, subdiv_u)
	var sv := maxi(1, subdiv_v)
	var grid: Array = []
	for iv in range(sv + 1):
		var v := float(iv) / float(sv)
		var row: Array[Vector3] = []
		for iu in range(su + 1):
			var u := float(iu) / float(su)
			var top := p00.lerp(p10, u)
			var bot := p01.lerp(p11, u)
			var pt := top.lerp(bot, v)
			var sag_w := sin(u * PI) * sin(v * PI)
			row.append(pt + sag_vec * sag_w)
		grid.append(row)

	for iv in range(sv):
		var v0 := (float(iv) / float(sv)) * uv_rep.y
		var v1 := (float(iv + 1) / float(sv)) * uv_rep.y
		for iu in range(su):
			var u0 := (float(iu) / float(su)) * uv_rep.x
			var u1 := (float(iu + 1) / float(su)) * uv_rep.x
			var a: Vector3 = grid[iv][iu]
			var b: Vector3 = grid[iv][iu + 1]
			var c: Vector3 = grid[iv + 1][iu + 1]
			var d: Vector3 = grid[iv + 1][iu]
			add_quad(st, a, b, c, d, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))


static func add_campfire_stone(
	st: SurfaceTool,
	center: Vector3,
	radii: Vector3,
	yaw: float = 0.0
) -> void:
	# Chunky 10-tri flat-topped faceted river cobble grounded at center.y (4 sloped sides + 1 top quad = 10 tris!)
	var rot := Basis(Vector3.UP, yaw)
	var base: Array[Vector3] = []
	var top: Array[Vector3] = []
	for i in range(4):
		var ang := (float(i) / 4.0) * TAU + 0.35
		var c := cos(ang)
		var s := sin(ang)
		base.append(center + rot * Vector3(c * radii.x, 0.0, s * radii.z))
		top.append(center + rot * Vector3(c * radii.x * 0.64, radii.y, s * radii.z * 0.64))
	for i in range(4):
		var ni := (i + 1) % 4
		var out := ((top[i] + top[ni]) * 0.5 - (center + Vector3(0, radii.y * 0.25, 0))).normalized()
		add_quad(st, base[i], base[ni], top[ni], top[i], Vector2(0.0, 0.0), Vector2(0.5, 0.0), Vector2(0.5, 0.5), Vector2(0.0, 0.5), out)
	add_quad(st, top[0], top[1], top[2], top[3], Vector2(0.0, 0.5), Vector2(0.5, 0.5), Vector2(0.5, 1.0), Vector2(0.0, 1.0), Vector3.UP)
