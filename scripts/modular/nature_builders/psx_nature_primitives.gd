@tool
extends Object
class_name PsxNaturePrimitives

# Shared PSX Material Palette (100% existing 64x64 Nearest textures) & Low-Poly Flat-Faceted Primitives.
# Zero dependency on builder scripts -> strictly acyclic DAG.

const MAT_SPECS := {
	# Bark & wood (existing wood / ds_dark_bark / psx_dirty_wood / sand / clay — metric UVs baked directly!)
	"bark_oak":          {"tex": "ds_dark_bark",      "tint": Color(1.24, 1.12, 0.96), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood"},
	"bark_warm":         {"tex": "wood",              "tint": Color(1.18, 1.00, 0.82), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood"},
	"bark_dead":         {"tex": "psx_dirty_wood",    "tint": Color(0.96, 0.86, 0.72), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood"},
	"bark_gnarled":      {"tex": "ds_dark_bark",      "tint": Color(0.96, 0.78, 0.66), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood"},
	"bark_hollow_in":    {"tex": "ds_dark_bark",      "tint": Color(0.56, 0.44, 0.34), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood"},
	"bark_birch_white":  {"tex": "clay",              "tint": Color(1.52, 1.48, 1.40), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood"},
	"bark_birch_stripe": {"tex": "ds_dark_bark",      "tint": Color(0.34, 0.32, 0.30), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood"},
	"heartwood":         {"tex": "sand",              "tint": Color(1.36, 1.18, 0.82), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "wood"},
	# Foliage, ferns, bushes & grass (existing leaves / grass / ds_limgrave_grass / ds_forest_moss)
	"foliage_broad":     {"tex": "leaves",            "tint": Color(1.18, 1.24, 0.86), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "foliage"},
	"foliage_broad_deep":{"tex": "leaves",            "tint": Color(0.84, 0.98, 0.68), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "foliage"},
	"foliage_birch":     {"tex": "leaves",            "tint": Color(1.38, 1.40, 0.88), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "foliage"},
	"foliage_pine":      {"tex": "leaves",            "tint": Color(0.96, 1.12, 0.80), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "foliage"},
	"foliage_frond":     {"tex": "leaves",            "tint": Color(0.74, 1.24, 0.98), "uv": Vector2(1.4, 1.6), "cull": BaseMaterial3D.CULL_DISABLED, "group": "foliage"},
	"foliage_fern":      {"tex": "grass",             "tint": Color(1.22, 1.28, 0.82), "uv": Vector2(1.4, 1.4), "cull": BaseMaterial3D.CULL_DISABLED, "group": "foliage"},
	"foliage_rosette":   {"tex": "leaves",            "tint": Color(1.10, 1.22, 0.78), "uv": Vector2(1.2, 1.2), "cull": BaseMaterial3D.CULL_DISABLED, "group": "foliage"},
	"foliage_bush":      {"tex": "leaves",            "tint": Color(1.06, 1.18, 0.78), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "foliage"},
	"foliage_grass":     {"tex": "ds_limgrave_grass", "tint": Color(1.26, 1.32, 0.88), "uv": Vector2(1.0, 1.4), "cull": BaseMaterial3D.CULL_DISABLED, "group": "foliage"},
	"foliage_grass_deep":{"tex": "ds_forest_moss",    "tint": Color(1.16, 1.28, 0.82), "uv": Vector2(1.0, 1.4), "cull": BaseMaterial3D.CULL_DISABLED, "group": "foliage"},
	# Rocks & mossy stone (world-space triplanar bedrock/moss matching Wakeshore cliff palette #313F3F / #667357
	# -> ZERO triangle UV seams, ZERO scale stretch from 0.5m pebbles up to 12m megaliths!)
	"rock_plain":        {"tex": "bedrock",           "tint": Color(0.76, 0.82, 0.80), "uv": Vector2(0.32, 0.32), "cull": BaseMaterial3D.CULL_BACK, "group": "rock",    "world_tri": true},
	"rock_dark":         {"tex": "psx_cliff_rock",    "tint": Color(0.68, 0.74, 0.73), "uv": Vector2(0.32, 0.32), "cull": BaseMaterial3D.CULL_BACK, "group": "rock",    "world_tri": true},
	"rock_moss":         {"tex": "ds_forest_moss",    "tint": Color(0.86, 0.96, 0.58), "uv": Vector2(0.36, 0.36), "cull": BaseMaterial3D.CULL_BACK, "group": "foliage", "world_tri": true},
	# Berries, petals & mushrooms (existing clay — neutral 64x64 matte pixel grain)
	"berry_red":         {"tex": "clay",              "tint": Color(1.50, 0.30, 0.24), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "accent"},
	"berry_blue":        {"tex": "clay",              "tint": Color(0.32, 0.58, 1.48), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "accent"},
	"petal_white":       {"tex": "clay",              "tint": Color(1.56, 1.52, 1.44), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_DISABLED, "group": "accent"},
	"petal_yellow":      {"tex": "clay",              "tint": Color(1.56, 1.28, 0.30), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_DISABLED, "group": "accent"},
	"petal_red":         {"tex": "clay",              "tint": Color(1.50, 0.34, 0.24), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_DISABLED, "group": "accent"},
	"petal_blue":        {"tex": "clay",              "tint": Color(0.36, 0.66, 1.52), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_DISABLED, "group": "accent"},
	"petal_violet":      {"tex": "clay",              "tint": Color(1.32, 0.42, 1.28), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_DISABLED, "group": "accent"},
	"flower_center":     {"tex": "clay",              "tint": Color(1.58, 1.24, 0.26), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "accent"},
	"mushroom_stem":     {"tex": "clay",              "tint": Color(1.48, 1.42, 1.32), "uv": Vector2(1.0, 1.4), "cull": BaseMaterial3D.CULL_BACK,     "group": "accent"},
	"mushroom_brown":    {"tex": "clay",              "tint": Color(0.88, 0.54, 0.34), "uv": Vector2(1.2, 1.2), "cull": BaseMaterial3D.CULL_BACK,     "group": "accent"},
	"mushroom_red":      {"tex": "clay",              "tint": Color(1.46, 0.34, 0.24), "uv": Vector2(1.2, 1.2), "cull": BaseMaterial3D.CULL_BACK,     "group": "accent"},
	"mushroom_yellow":   {"tex": "clay",              "tint": Color(1.52, 1.24, 0.32), "uv": Vector2(1.2, 1.2), "cull": BaseMaterial3D.CULL_BACK,     "group": "accent"},
	"mushroom_white":    {"tex": "clay",              "tint": Color(1.58, 1.54, 1.48), "uv": Vector2(1.2, 1.2), "cull": BaseMaterial3D.CULL_BACK,     "group": "accent"},
	"mushroom_spot":     {"tex": "clay",              "tint": Color(1.60, 1.56, 1.48), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "group": "accent"},
}

static var _mat_cache: Dictionary = {}
static var _mossy_rock_shader: Shader = null


static func clear_cache() -> void:
	_mat_cache.clear()
	_mossy_rock_shader = null


static func get_mossy_rock_material(foliage_tint: Color = Color.WHITE, moss_coverage: float = 0.44) -> ShaderMaterial:
	var base_moss := Color(1.04, 1.12, 0.68)
	if foliage_tint != Color.WHITE:
		base_moss = Color(base_moss.r * foliage_tint.r, base_moss.g * foliage_tint.g, base_moss.b * foliage_tint.b, 1.0)
	var cache_key := "mossy_rock_sh_%d_%d_%d_%d" % [
		int(round(base_moss.r * 100.0)),
		int(round(base_moss.g * 100.0)),
		int(round(base_moss.b * 100.0)),
		int(round(moss_coverage * 100.0)),
	]
	if _mat_cache.has(cache_key):
		return _mat_cache[cache_key] as ShaderMaterial

	if _mossy_rock_shader == null:
		_mossy_rock_shader = load("res://assets/shaders/psx_mossy_rock.gdshader") as Shader
	var sm := ShaderMaterial.new()
	sm.shader = _mossy_rock_shader
	sm.set_shader_parameter("tex_rock", PsxTexturePalette.get_texture("bedrock"))
	sm.set_shader_parameter("tex_moss", PsxTexturePalette.get_texture("ds_forest_moss"))
	sm.set_shader_parameter("rock_uv_scale", 0.30)
	sm.set_shader_parameter("moss_uv_scale", 0.36)
	sm.set_shader_parameter("rock_tint", Vector3(0.76, 0.82, 0.80))
	sm.set_shader_parameter("moss_tint", Vector3(base_moss.r, base_moss.g, base_moss.b))
	sm.set_shader_parameter("moss_coverage", moss_coverage)
	sm.set_shader_parameter("pixel_grid", 3.2)
	_mat_cache[cache_key] = sm
	return sm


static func get_material(mat_key: String, foliage_tint: Color = Color.WHITE, instance_color_group: String = "") -> Material:
	if mat_key == "rock_moss_blend":
		return get_mossy_rock_material(foliage_tint, 0.44)
	var spec: Dictionary = MAT_SPECS.get(mat_key, MAT_SPECS["rock_plain"])
	var grp := str(spec.get("group", ""))
	var use_inst_col := (not instance_color_group.is_empty() and grp == instance_color_group)
	var tint: Color = Color.WHITE if use_inst_col else (spec["tint"] as Color)
	if not use_inst_col and foliage_tint != Color.WHITE and grp == "foliage":
		tint = Color(tint.r * foliage_tint.r, tint.g * foliage_tint.g, tint.b * foliage_tint.b, 1.0)
	var cache_key := "%s_%d_%d_%d_%s" % [
		mat_key,
		int(round(tint.r * 100.0)),
		int(round(tint.g * 100.0)),
		int(round(tint.b * 100.0)),
		"ic" if use_inst_col else "st",
	]
	if _mat_cache.has(cache_key):
		return _mat_cache[cache_key] as StandardMaterial3D

	var mat: StandardMaterial3D
	if bool(spec.get("world_tri", false)):
		var uv_s: Vector2 = spec["uv"] as Vector2
		mat = PsxTexturePalette.make_psx_material(tint, str(spec["tex"]), uv_s.x, true)
	else:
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


static func commit_buckets(buckets: Dictionary, foliage_tint: Color = Color.WHITE, instance_color_group: String = "") -> ArrayMesh:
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
		mesh.surface_set_material(surf_idx, get_material(str(mat_key), foliage_tint, instance_color_group))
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


static func add_tri_planar(
	st: SurfaceTool,
	a: Vector3, b: Vector3, c: Vector3,
	uv_density: float = 0.50,
	outward_hint: Vector3 = Vector3.ZERO
) -> void:
	# Exact distortion-free 1:1 planar metric UV projection on each flat facet (zero polar pinch or stripe stretch!).
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-10:
		return
	if outward_hint.length_squared() > 1e-8 and n.dot(outward_hint) < 0.0:
		var tmp := b; b = c; c = tmp
		n = -n
	n = n.normalized()
	# Orthonormal face-plane tangent frame aligned horizontally with world UP -> crisp square PSX pixels!
	var tx: Vector3
	var ty: Vector3
	if absf(n.y) > 0.88:
		tx = Vector3.RIGHT
		ty = Vector3.BACK
	else:
		tx = Vector3.UP.cross(n).normalized()
		ty = n.cross(tx).normalized()
	var uv_a := Vector2(a.dot(tx), -a.dot(ty)) * uv_density
	var uv_b := Vector2(b.dot(tx), -b.dot(ty)) * uv_density
	var uv_c := Vector2(c.dot(tx), -c.dot(ty)) * uv_density
	st.set_normal(n); st.set_uv(uv_a); st.add_vertex(a)
	st.set_normal(n); st.set_uv(uv_b); st.add_vertex(b)
	st.set_normal(n); st.set_uv(uv_c); st.add_vertex(c)


static func add_quad_planar(
	st: SurfaceTool,
	v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3,
	uv_density: float = 0.50,
	outward_hint: Vector3 = Vector3.ZERO
) -> void:
	add_tri_planar(st, v0, v1, v2, uv_density, outward_hint)
	add_tri_planar(st, v0, v2, v3, uv_density, outward_hint)


static func basis_from_dir(axis_dir: Vector3) -> Array[Vector3]:
	var up := axis_dir.normalized()
	var ref := Vector3.RIGHT if absf(up.dot(Vector3.UP)) > 0.92 else Vector3.UP
	var right := up.cross(ref).normalized()
	var fwd := right.cross(up).normalized()
	return [right, up, fwd]


static func append_tube(
	st: SurfaceTool,
	a: Vector3, b: Vector3,
	r_a: float, r_b: float,
	segs: int = 5,
	cap_a: bool = false,
	cap_b: bool = false,
	cap_st_a: SurfaceTool = null,
	cap_st_b: SurfaceTool = null,
	uv_v0: float = 0.0,
	uv_v1: float = 1.0,
	angle_offset: float = 0.0
) -> void:
	var axis := b - a
	var length := axis.length()
	if length < 0.002:
		return
	var basis := basis_from_dir(axis)
	var right: Vector3 = basis[0]
	var up: Vector3 = basis[1]
	var fwd: Vector3 = basis[2]

	var ring_a: Array[Vector3] = []
	var ring_b: Array[Vector3] = []
	for s in range(segs):
		var ang := angle_offset + (float(s) / float(segs)) * TAU
		var radial := right * cos(ang) + fwd * sin(ang)
		ring_a.append(a + radial * r_a)
		ring_b.append(b + radial * r_b)

	# Metric UVs proportional to actual circumference & cylinder length -> square unstretched bark pixels!
	var avg_r := maxf(0.05, (r_a + r_b) * 0.5)
	var u_rep := maxf(1.0, round(TAU * avg_r * 0.72))
	var v_span := maxf(0.25, length * 0.62)
	var v_start := uv_v0 * v_span
	var v_end := uv_v1 * v_span

	for s in range(segs):
		var ns := (s + 1) % segs
		var u0 := (float(s) / float(segs)) * u_rep
		var u1 := (float(s + 1) / float(segs)) * u_rep
		var mid_rad := ((ring_a[s] + ring_a[ns]) * 0.5 - a).normalized()
		if r_b < 0.004:
			add_tri(st, ring_a[s], ring_a[ns], b, Vector2(u0, v_start), Vector2(u1, v_start), Vector2((u0 + u1) * 0.5, v_end), mid_rad + up * 0.3)
		elif r_a < 0.004:
			add_tri(st, a, ring_b[ns], ring_b[s], Vector2((u0 + u1) * 0.5, v_start), Vector2(u1, v_end), Vector2(u0, v_end), mid_rad - up * 0.3)
		else:
			add_quad(
				st,
				ring_a[s], ring_a[ns], ring_b[ns], ring_b[s],
				Vector2(u0, v_start), Vector2(u1, v_start), Vector2(u1, v_end), Vector2(u0, v_end),
				mid_rad
			)

	if cap_a and r_a >= 0.004:
		var cst := cap_st_a if cap_st_a != null else st
		for s in range(segs):
			var ns := (s + 1) % segs
			var a0 := (float(s) / float(segs)) * TAU
			var a1 := (float(ns) / float(segs)) * TAU
			add_tri(
				cst, a, ring_a[ns], ring_a[s],
				Vector2(0.5, 0.5),
				Vector2(0.5 + 0.45 * cos(a1), 0.5 + 0.45 * sin(a1)),
				Vector2(0.5 + 0.45 * cos(a0), 0.5 + 0.45 * sin(a0)),
				-up
			)

	if cap_b and r_b >= 0.004:
		var cst := cap_st_b if cap_st_b != null else st
		for s in range(segs):
			var ns := (s + 1) % segs
			var a0 := (float(s) / float(segs)) * TAU
			var a1 := (float(ns) / float(segs)) * TAU
			add_tri(
				cst, b, ring_b[s], ring_b[ns],
				Vector2(0.5, 0.5),
				Vector2(0.5 + 0.45 * cos(a0), 0.5 + 0.45 * sin(a0)),
				Vector2(0.5 + 0.45 * cos(a1), 0.5 + 0.45 * sin(a1)),
				up
			)


static func append_hollow_tube(
	st_out: SurfaceTool,
	st_in: SurfaceTool,
	st_rim: SurfaceTool,
	a: Vector3, b: Vector3,
	r_out_a: float, r_out_b: float,
	wall_ratio: float = 0.24,
	segs: int = 6,
	cap_rim_a: bool = true,
	cap_rim_b: bool = true,
	knot_seg: int = -1,
	jagged_top: bool = false,
	seed_val: int = 11
) -> void:
	var axis := b - a
	if axis.length() < 0.002:
		return
	var basis := basis_from_dir(axis)
	var right: Vector3 = basis[0]
	var up: Vector3 = basis[1]
	var fwd: Vector3 = basis[2]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var r_in_a := r_out_a * (1.0 - wall_ratio)
	var r_in_b := r_out_b * (1.0 - wall_ratio)
	var out_a: Array[Vector3] = []
	var out_b: Array[Vector3] = []
	var in_a: Array[Vector3] = []
	var in_b: Array[Vector3] = []
	for s in range(segs):
		var ang := (float(s) / float(segs)) * TAU
		var radial := right * cos(ang) + fwd * sin(ang)
		var top_jitter := up * rng.randf_range(-0.14, 0.14) * axis.length() if jagged_top else Vector3.ZERO
		out_a.append(a + radial * r_out_a)
		out_b.append(b + radial * r_out_b + top_jitter)
		in_a.append(a + radial * r_in_a)
		in_b.append(b + radial * r_in_b + top_jitter)

	var len_h := axis.length()
	var u_rep_h := maxf(1.0, round(TAU * maxf(r_out_a, r_out_b) * 0.72))
	var v_span_h := maxf(0.35, len_h * 0.62)
	for s in range(segs):
		var ns := (s + 1) % segs
		var u0 := (float(s) / float(segs)) * u_rep_h
		var u1 := (float(s + 1) / float(segs)) * u_rep_h
		var mid_rad := ((out_a[s] + out_a[ns]) * 0.5 - a).normalized()
		if s == knot_seg:
			var p_m0 := out_a[s].lerp(out_b[s], 0.42)
			var p_m1 := out_a[ns].lerp(out_b[ns], 0.42)
			var p_m2 := out_a[s].lerp(out_b[s], 0.62)
			var p_m3 := out_a[ns].lerp(out_b[ns], 0.62)
			var k_bot := p_m0.lerp(p_m1, 0.5)
			var k_top := p_m2.lerp(p_m3, 0.5)
			var k_l := out_a[s].lerp(out_b[s], 0.52).lerp(out_a[ns].lerp(out_b[ns], 0.52), 0.18)
			var k_r := out_a[s].lerp(out_b[s], 0.52).lerp(out_a[ns].lerp(out_b[ns], 0.52), 0.82)
			add_quad(st_out, out_a[s], out_a[ns], p_m1, p_m0, Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 0.42 * v_span_h), Vector2(u0, 0.42 * v_span_h), mid_rad)
			add_quad(st_out, p_m2, p_m3, out_b[ns], out_b[s], Vector2(u0, 0.62 * v_span_h), Vector2(u1, 0.62 * v_span_h), Vector2(u1, v_span_h), Vector2(u0, v_span_h), mid_rad)
			add_tri(st_out, p_m0, k_bot, k_l, Vector2(u0, 0.42 * v_span_h), Vector2((u0 + u1) * 0.5, 0.42 * v_span_h), Vector2(u0, 0.52 * v_span_h), mid_rad)
			add_tri(st_out, k_bot, p_m1, k_r, Vector2((u0 + u1) * 0.5, 0.42 * v_span_h), Vector2(u1, 0.42 * v_span_h), Vector2(u1, 0.52 * v_span_h), mid_rad)
			add_tri(st_out, p_m0, k_l, p_m2, Vector2(u0, 0.42 * v_span_h), Vector2(u0, 0.52 * v_span_h), Vector2(u0, 0.62 * v_span_h), mid_rad)
			add_tri(st_out, k_r, p_m1, p_m3, Vector2(u1, 0.52 * v_span_h), Vector2(u1, 0.42 * v_span_h), Vector2(u1, 0.62 * v_span_h), mid_rad)
			add_tri(st_out, k_l, k_top, p_m2, Vector2(u0, 0.52 * v_span_h), Vector2((u0 + u1) * 0.5, 0.62 * v_span_h), Vector2(u0, 0.62 * v_span_h), mid_rad)
			add_tri(st_out, k_top, k_r, p_m3, Vector2((u0 + u1) * 0.5, 0.62 * v_span_h), Vector2(u1, 0.52 * v_span_h), Vector2(u1, 0.62 * v_span_h), mid_rad)
		else:
			add_quad(st_out, out_a[s], out_a[ns], out_b[ns], out_b[s], Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, v_span_h), Vector2(u0, v_span_h), mid_rad)
		add_quad(st_in, in_a[ns], in_a[s], in_b[s], in_b[ns], Vector2(u1, 0.0), Vector2(u0, 0.0), Vector2(u0, v_span_h), Vector2(u1, v_span_h), -mid_rad)
		if cap_rim_a:
			add_quad(st_rim, out_a[ns], out_a[s], in_a[s], in_a[ns], Vector2(u1, 0.0), Vector2(u0, 0.0), Vector2(u0, 0.3), Vector2(u1, 0.3), -up)
		if cap_rim_b:
			add_quad(st_rim, out_b[s], out_b[ns], in_b[ns], in_b[s], Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 0.3), Vector2(u0, 0.3), up)


static func append_lobe(
	st: SurfaceTool,
	center: Vector3,
	radii: Vector3,
	segs: int = 5,
	seed_val: int = 17,
	jitter: float = 0.14,
	spiky: float = 0.0
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var bot_c := center + Vector3(0.0, -radii.y * (0.76 + spiky * 0.12), 0.0)
	var top_c := center + Vector3(0.0, radii.y * (0.98 + spiky * 0.22), 0.0)
	var ring_lo: Array[Vector3] = []
	var ring_hi: Array[Vector3] = []
	for s in range(segs):
		var ang_lo := (float(s) / float(segs)) * TAU + rng.randf_range(-0.12, 0.12) * jitter * 4.0
		var ang_hi := ang_lo + (PI / float(segs))
		var j_lo := 1.0 + rng.randf_range(-jitter, jitter) + (spiky if s % 2 == 0 else -spiky * 0.45)
		var j_hi := 1.0 + rng.randf_range(-jitter, jitter) + (spiky if s % 2 == 1 else -spiky * 0.45)
		ring_lo.append(center + Vector3(cos(ang_lo) * radii.x * 0.96 * j_lo, -radii.y * 0.24 + rng.randf_range(-0.10, 0.10) * radii.y, sin(ang_lo) * radii.z * 0.96 * j_lo))
		ring_hi.append(center + Vector3(cos(ang_hi) * radii.x * 0.72 * j_hi, radii.y * 0.44 + rng.randf_range(-0.10, 0.10) * radii.y, sin(ang_hi) * radii.z * 0.72 * j_hi))

	var uv_d := 0.56
	for s in range(segs):
		var ns := (s + 1) % segs
		var c_bot := (bot_c + ring_lo[s] + ring_lo[ns]) / 3.0 - center
		add_tri_planar(st, bot_c, ring_lo[ns], ring_lo[s], uv_d, c_bot)
		var c_m1 := (ring_lo[s] + ring_lo[ns] + ring_hi[s]) / 3.0 - center
		var c_m2 := (ring_lo[ns] + ring_hi[ns] + ring_hi[s]) / 3.0 - center
		add_tri_planar(st, ring_lo[s], ring_lo[ns], ring_hi[s], uv_d, c_m1)
		add_tri_planar(st, ring_lo[ns], ring_hi[ns], ring_hi[s], uv_d, c_m2)
		var c_top := (top_c + ring_hi[s] + ring_hi[ns]) / 3.0 - center
		add_tri_planar(st, top_c, ring_hi[s], ring_hi[ns], uv_d, c_top)


static func append_pine_tier(
	st: SurfaceTool,
	y_bot: float, y_top: float,
	r_bot: float, r_top: float,
	segs: int = 6,
	angle_offset: float = 0.0,
	close_underside: bool = true
) -> void:
	var ring_b: Array[Vector3] = []
	var ring_t: Array[Vector3] = []
	for s in range(segs):
		var ang := angle_offset + (float(s) / float(segs)) * TAU
		var ca := cos(ang); var sa := sin(ang)
		ring_b.append(Vector3(ca * r_bot, y_bot, sa * r_bot))
		ring_t.append(Vector3(ca * r_top, y_top, sa * r_top))
	var tip := Vector3(0.0, y_top, 0.0)
	var bot_c := Vector3(0.0, y_bot + 0.08, 0.0)
	var uv_d := 0.58
	for s in range(segs):
		var ns := (s + 1) % segs
		var out_h := ((ring_b[s] + ring_b[ns]) * 0.5 - Vector3(0.0, y_bot, 0.0)).normalized() + Vector3.UP * 0.45
		if r_top < 0.02:
			add_tri_planar(st, ring_b[s], ring_b[ns], tip, uv_d, out_h)
		else:
			add_quad_planar(st, ring_b[s], ring_b[ns], ring_t[ns], ring_t[s], uv_d, out_h)
		if close_underside:
			add_tri_planar(st, bot_c, ring_b[ns], ring_b[s], uv_d, Vector3.DOWN)


static func append_notched_frond(
	st: SurfaceTool,
	origin: Vector3,
	yaw: float,
	length: float,
	width: float,
	pitch_start: float = 0.35,
	droop: float = 0.48
) -> void:
	var dir := Vector3(cos(yaw), 0.0, sin(yaw))
	var side := Vector3(-dir.z, 0.0, dir.x)
	var pts: Array[Vector3] = []
	var ts := [0.0, 0.32, 0.64, 1.0]
	for t_v in ts:
		var t: float = float(t_v)
		var y: float = (pitch_start * t - droop * t * t) * length
		pts.append(origin + dir * (t * length) + Vector3(0.0, y, 0.0))
	var w_arr := [width * 0.16, width * 0.52, width * 0.42, 0.0]
	var ridge := Vector3(0.0, width * 0.11, 0.0)
	for i in range(3):
		var p0 := pts[i] + ridge * (0.6 if i == 0 else 1.0)
		var p1 := pts[i + 1] + ridge * (0.0 if i == 2 else 0.9)
		var wa: float = w_arr[i]
		var wb: float = w_arr[i + 1]
		var notch_pull := 0.80 if i < 2 else 1.0
		var l0 := pts[i] + side * (wa * notch_pull)
		var r0 := pts[i] - side * (wa * notch_pull)
		var v0 := float(i) / 3.0
		var v1 := float(i + 1) / 3.0
		if i == 2:
			add_tri(st, p0, l0, p1, Vector2(0.5, v0), Vector2(0.0, v0), Vector2(0.5, v1), Vector3.UP)
			add_tri(st, p0, p1, r0, Vector2(0.5, v0), Vector2(0.5, v1), Vector2(1.0, v0), Vector3.UP)
		else:
			var wing_l := pts[i + 1] + side * (wb * 1.18) - dir * (length * 0.05)
			var wing_r := pts[i + 1] - side * (wb * 1.18) - dir * (length * 0.05)
			add_tri(st, p0, l0, wing_l, Vector2(0.5, v0), Vector2(0.0, v0), Vector2(0.0, v1), Vector3.UP)
			add_tri(st, p0, wing_l, p1, Vector2(0.5, v0), Vector2(0.0, v1), Vector2(0.5, v1), Vector3.UP)
			add_tri(st, p0, wing_r, r0, Vector2(0.5, v0), Vector2(1.0, v1), Vector2(1.0, v0), Vector3.UP)
			add_tri(st, p0, p1, wing_r, Vector2(0.5, v0), Vector2(0.5, v1), Vector2(1.0, v1), Vector3.UP)


static func append_tetra(st: SurfaceTool, center: Vector3, radius: float, rot_y: float = 0.0) -> void:
	var top := center + Vector3(0.0, radius, 0.0)
	var b: Array[Vector3] = []
	for i in range(3):
		var a := rot_y + (float(i) / 3.0) * TAU
		b.append(center + Vector3(cos(a) * radius * 0.92, -radius * 0.45, sin(a) * radius * 0.92))
	for i in range(3):
		var ni := (i + 1) % 3
		add_tri(st, top, b[i], b[ni], Vector2(0.5, 1.0), Vector2(0.0, 0.0), Vector2(1.0, 0.0), (top + b[i] + b[ni]) / 3.0 - center)
	add_tri(st, b[0], b[2], b[1], Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.5, 1.0), Vector3.DOWN)


static func append_star_blossom(
	st_petal: SurfaceTool,
	st_center: SurfaceTool,
	pos: Vector3,
	normal: Vector3,
	radius: float,
	petals: int = 5
) -> void:
	var basis := basis_from_dir(normal)
	var right: Vector3 = basis[0]
	var up: Vector3 = basis[1]
	var fwd: Vector3 = basis[2]
	var c := pos + up * (radius * 0.06)
	for i in range(petals):
		var a := (float(i) / float(petals)) * TAU
		var a_l := a - (PI / float(petals)) * 0.82
		var a_r := a + (PI / float(petals)) * 0.82
		var p_tip := c + (right * cos(a) + fwd * sin(a)) * radius + up * (radius * 0.08)
		var p_l := c + (right * cos(a_l) + fwd * sin(a_l)) * (radius * 0.44)
		var p_r := c + (right * cos(a_r) + fwd * sin(a_r)) * (radius * 0.44)
		add_tri(st_petal, p_l, p_r, p_tip, Vector2(0.0, 0.2), Vector2(1.0, 0.2), Vector2(0.5, 1.0), up)
	if st_center != null:
		var cr := radius * 0.34
		var c0 := c + up * (radius * 0.14) + right * cr
		var c1 := c + up * (radius * 0.14) + (-right * 0.5 + fwd * 0.866) * cr
		var c2 := c + up * (radius * 0.14) + (-right * 0.5 - fwd * 0.866) * cr
		add_tri(st_center, c0, c1, c2, Vector2(0.5, 1.0), Vector2(0.0, 0.0), Vector2(1.0, 0.0), up)


static func append_rock_polyhedron(
	st_rock: SurfaceTool,
	st_moss: SurfaceTool,
	center: Vector3,
	radii: Vector3,
	segs: int = 6,
	seed_val: int = 17,
	moss_coverage: float = 0.0,
	peak_bias: float = 0.0,
	flat_base: bool = true
) -> void:
	# Broad, weathered, flat-beveled low-poly PS1 boulder (NO sharp pyramid/cone tips!).
	# Wide upper shoulder ring + gently beveled table-like top + deep buried underground base skirt.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var pb := clampf(peak_bias, 0.0, 0.28)
	var bot_y := -radii.y * (0.62 if flat_base else 0.78)
	var bot_c := center + Vector3(rng.randf_range(-0.08, 0.08) * radii.x, bot_y, rng.randf_range(-0.08, 0.08) * radii.z)
	var top_c := center + Vector3(rng.randf_range(-0.18, 0.18) * radii.x, radii.y * (0.86 + pb * 0.16), rng.randf_range(-0.18, 0.18) * radii.z)

	var ring_lo: Array[Vector3] = []
	var ring_hi: Array[Vector3] = []
	for s in range(segs):
		var ang0 := (float(s) / float(segs)) * TAU + rng.randf_range(-0.16, 0.16)
		var ang1 := ang0 + (PI / float(segs)) * 0.75 + rng.randf_range(-0.10, 0.10)
		var r0 := rng.randf_range(0.88, 1.14)
		# Keep upper shoulder wide & chunky (0.68..0.82 of base) so boulders read as heavy stone, not spikes!
		var r1 := r0 * lerpf(0.80, 0.64, pb * 3.0) * rng.randf_range(0.88, 1.08)
		var y0 := -radii.y * rng.randf_range(0.08, 0.22) if flat_base else -radii.y * rng.randf_range(0.20, 0.36)
		var y1 := radii.y * rng.randf_range(0.62, 0.78)
		ring_lo.append(center + Vector3(cos(ang0) * radii.x * r0, y0, sin(ang0) * radii.z * r0))
		ring_hi.append(center + Vector3(cos(ang1) * radii.x * r1, y1, sin(ang1) * radii.z * r1))

	var moss_dir := Vector3(cos(rng.randf_range(0.0, TAU)), 0.85, sin(rng.randf_range(0.0, TAU))).normalized()
	var pick_st := func(a: Vector3, b: Vector3, c: Vector3, is_top: bool, is_bot: bool) -> SurfaceTool:
		if st_moss == null or moss_coverage <= 0.001 or is_bot:
			return st_rock
		var f_center := (a + b + c) / 3.0 - center
		var f_dir := f_center.normalized()
		var score := f_dir.dot(moss_dir) * 0.50 + (0.48 if is_top else 0.0) + rng.randf_range(-0.28, 0.28)
		return st_moss if score > (1.0 - moss_coverage * 1.45) else st_rock

	var uv_d := 0.38
	var h_min_y := center.y - radii.y * 0.12
	var h_span := maxf(radii.y * 1.02, 0.05)
	var add_rock_tri := func(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward_hint: Vector3) -> void:
		var n := (c - a).cross(b - a)
		if n.length_squared() < 1e-10:
			return
		if outward_hint.length_squared() > 1e-8 and n.dot(outward_hint) < 0.0:
			var tmp := b; b = c; c = tmp
			n = -n
		n = n.normalized()
		var an := n.abs()
		var p_uv := func(p: Vector3) -> Vector2:
			if an.y >= an.x and an.y >= an.z:
				return Vector2(p.x, p.z) * uv_d
			elif an.x >= an.z:
				return Vector2(p.z, -p.y) * uv_d
			return Vector2(p.x, -p.y) * uv_d
		for p in [a, b, c]:
			var nh := clampf((p.y - h_min_y) / h_span, 0.0, 1.0)
			st.set_normal(n)
			st.set_uv(p_uv.call(p))
			st.set_uv2(Vector2(0.0, nh))
			st.add_vertex(p)

	for s in range(segs):
		var ns := (s + 1) % segs
		add_rock_tri.call(st_rock, bot_c, ring_lo[ns], ring_lo[s], Vector3.DOWN)
		var st1: SurfaceTool = pick_st.call(ring_lo[s], ring_lo[ns], ring_hi[s], false, false)
		add_rock_tri.call(st1, ring_lo[s], ring_lo[ns], ring_hi[s], (ring_lo[s] + ring_lo[ns] + ring_hi[s]) / 3.0 - center)
		var st2: SurfaceTool = pick_st.call(ring_lo[ns], ring_hi[ns], ring_hi[s], false, false)
		add_rock_tri.call(st2, ring_lo[ns], ring_hi[ns], ring_hi[s], (ring_lo[ns] + ring_hi[ns] + ring_hi[s]) / 3.0 - center)
		var st3: SurfaceTool = pick_st.call(top_c, ring_hi[s], ring_hi[ns], true, false)
		add_rock_tri.call(st3, top_c, ring_hi[s], ring_hi[ns], (top_c + ring_hi[s] + ring_hi[ns]) / 3.0 - center)
