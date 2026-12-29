@tool
extends Object
class_name PsxRuinPrimitives

# Shared Pure PSX Material Palette (100% existing 64x64 Nearest textures)
# & Flat-Faceted Low-Poly Primitives for the 12-asset Stone Ruin, Abbey, Quarry & Village Prop Kit.
# Delegates geometric helpers cleanly to PsxCampPrimitives (zero duplication, strictly acyclic).

const Geom := preload("res://scripts/modular/camp_builders/psx_camp_primitives.gd")

const MAT_SPECS := {
	"ashlar":        {"tex": "psx_cracked_ashlar",  "tint": Color(1.42, 1.44, 1.38), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"ashlar_moss":   {"tex": "psx_mossy_ashlar",    "tint": Color(1.14, 1.20, 1.10), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"slate_dark":    {"tex": "psx_slate_bricks",    "tint": Color(1.16, 1.22, 1.24), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"flagstone":     {"tex": "psx_mossy_flagstone", "tint": Color(1.16, 1.16, 1.06), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"gothic_frieze": {"tex": "psx_gothic_frieze",   "tint": Color(1.32, 1.30, 1.22), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"roof_slate":    {"tex": "roof",                "tint": Color(0.86, 0.90, 0.92), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"stair_stone":   {"tex": "psx_stair_stone",     "tint": Color(0.96, 0.98, 0.94), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "stair"},
	"cave_void":     {"tex": "psx_slate_bricks",    "tint": Color(0.14, 0.16, 0.18), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"rock_quarry":   {"tex": "bedrock",             "tint": Color(0.74, 0.80, 0.80), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"timber_dark":   {"tex": "psx_dark_planks",     "tint": Color(1.08, 0.92, 0.76), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"timber_warm":   {"tex": "psx_old_planks",      "tint": Color(1.04, 0.88, 0.72), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"bark_post":     {"tex": "ds_dark_bark",        "tint": Color(1.12, 0.96, 0.80), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"rope":          {"tex": "cat_woven_rope",      "tint": Color(1.12, 1.02, 0.86), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"iron":          {"tex": "psx_riveted_iron",    "tint": Color(0.76, 0.78, 0.82), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "uv"},
	"altar_glow":    {"tex": "shrine_carved",       "tint": Color(0.92, 1.06, 0.94), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK, "mode": "prop"},
}

static var _mat_cache: Dictionary = {}


static func clear_cache() -> void:
	_mat_cache.clear()


static func get_material(mat_key: String, stone_tint: Color = Color.WHITE) -> StandardMaterial3D:
	var spec: Dictionary = MAT_SPECS.get(mat_key, MAT_SPECS["ashlar"])
	var base_tint: Color = spec["tint"] as Color
	var tint := Color(base_tint.r * stone_tint.r, base_tint.g * stone_tint.g, base_tint.b * stone_tint.b, 1.0)
	var cache_key := "%s_%d_%d_%d" % [
		mat_key,
		int(round(tint.r * 100.0)),
		int(round(tint.g * 100.0)),
		int(round(tint.b * 100.0)),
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
	_mat_cache[cache_key] = mat
	return mat


static func get_bucket(buckets: Dictionary, mat_key: String) -> SurfaceTool:
	return Geom.get_bucket(buckets, mat_key)


static func commit_buckets(buckets: Dictionary, stone_tint: Color = Color.WHITE) -> ArrayMesh:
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
		mesh.surface_set_material(surf_idx, get_material(str(mat_key), stone_tint))
		surf_idx += 1
	return mesh


static func add_box(
	st: SurfaceTool,
	center: Vector3,
	size: Vector3,
	rot_euler: Vector3 = Vector3.ZERO,
	uv_density: float = 0.48,
	face_mask: int = 63,
	unit_uv: bool = false
) -> void:
	Geom.add_box(st, center, size, rot_euler, uv_density, face_mask, unit_uv)


static func add_beam(
	st: SurfaceTool,
	a: Vector3, b: Vector3,
	width: float,
	thickness: float = -1.0,
	cap_a: bool = false,
	cap_b: bool = false,
	uv_density: float = 0.58
) -> void:
	Geom.add_beam(st, a, b, width, thickness, cap_a, cap_b, uv_density)


static func add_cylinder(
	st_side: SurfaceTool,
	st_cap: SurfaceTool,
	a: Vector3, b: Vector3,
	r_a: float, r_b: float,
	segs: int = 6,
	cap_a: bool = false,
	cap_b: bool = true,
	uv_scale_v: float = 0.55,
	angle_offset: float = 0.0
) -> void:
	Geom.add_cylinder(st_side, st_cap, a, b, r_a, r_b, segs, cap_a, cap_b, uv_scale_v, angle_offset, false)


static func add_sloped_stone_stair(
	st_tread: SurfaceTool,
	st_side: SurfaceTool,
	low_center: Vector3,
	high_center: Vector3,
	width: float,
	base_y: float = -0.60,
	visual_steps: float = 6.0
) -> void:
	# Sloped-Stair Rule compliant smooth sloped stone prism (ZERO literal step boxes!)
	# Guarantees bright treads facing upward & dark risers facing bottom climber.
	var delta := high_center - low_center
	var horiz := Vector3(delta.x, 0.0, delta.z)
	if horiz.length_squared() < 1e-4:
		return
	var fwd := horiz.normalized()
	var right := fwd.cross(Vector3.UP).normalized() * (width * 0.5)

	var l0 := low_center - right
	var l1 := low_center + right
	var h0 := high_center - right
	var h1 := high_center + right
	var lb0 := Vector3(l0.x, base_y, l0.z)
	var lb1 := Vector3(l1.x, base_y, l1.z)
	var hb0 := Vector3(h0.x, base_y, h0.z)
	var hb1 := Vector3(h1.x, base_y, h1.z)

	var slope_n := (h0 - l0).cross(l1 - l0).normalized()
	if slope_n.y < 0.0:
		slope_n = -slope_n
	var u_w := maxf(1.0, round(width * 0.5))
	var v_rep := maxf(0.5, visual_steps / 8.0)
	Geom.add_quad(st_tread, l0, l1, h1, h0, Vector2(0.0, v_rep), Vector2(u_w, v_rep), Vector2(u_w, 0.0), Vector2(0.0, 0.0), slope_n)
	# Solid masonry side cheeks & rear face
	Geom.add_quad(st_side, lb0, l0, h0, hb0, Vector2(0.0, 0.0), Vector2(0.0, 0.5), Vector2(1.5, 1.0), Vector2(1.5, 0.0), -right)
	Geom.add_quad(st_side, l1, lb1, hb1, h1, Vector2(0.0, 0.5), Vector2(0.0, 0.0), Vector2(1.5, 0.0), Vector2(1.5, 1.0), right)
	Geom.add_quad(st_side, h0, h1, hb1, hb0, Vector2(0.0, 1.0), Vector2(u_w, 1.0), Vector2(u_w, 0.0), Vector2(0.0, 0.0), fwd)
	Geom.add_quad(st_side, lb1, l1, l0, lb0, Vector2(0.0, 0.0), Vector2(0.0, 0.4), Vector2(u_w, 0.4), Vector2(u_w, 0.0), -fwd)


static func add_pyramid_spire(
	st: SurfaceTool,
	base_center: Vector3,
	base_w: float,
	base_d: float,
	height: float,
	uv_rep: float = 1.6
) -> void:
	var hx := base_w * 0.5
	var hz := base_d * 0.5
	var p0 := base_center + Vector3(-hx, 0.0, -hz)
	var p1 := base_center + Vector3( hx, 0.0, -hz)
	var p2 := base_center + Vector3( hx, 0.0,  hz)
	var p3 := base_center + Vector3(-hx, 0.0,  hz)
	var apex := base_center + Vector3(0.0, height, 0.0)
	Geom.add_tri(st, p0, p1, apex, Vector2(0, uv_rep), Vector2(uv_rep, uv_rep), Vector2(uv_rep * 0.5, 0), Vector3(0, 0.3, -1))
	Geom.add_tri(st, p1, p2, apex, Vector2(0, uv_rep), Vector2(uv_rep, uv_rep), Vector2(uv_rep * 0.5, 0), Vector3(1, 0.3, 0))
	Geom.add_tri(st, p2, p3, apex, Vector2(0, uv_rep), Vector2(uv_rep, uv_rep), Vector2(uv_rep * 0.5, 0), Vector3(0, 0.3, 1))
	Geom.add_tri(st, p3, p0, apex, Vector2(0, uv_rep), Vector2(uv_rep, uv_rep), Vector2(uv_rep * 0.5, 0), Vector3(-1, 0.3, 0))


static func add_gable_prism(
	st_roof: SurfaceTool,
	st_gable: SurfaceTool,
	center_base: Vector3,
	width: float,
	length: float,
	ridge_height: float,
	overhang: float = 0.35
) -> void:
	# Gable roof running along Z (front/back gables on +Z/-Z)
	var hw := width * 0.5 + overhang
	var hl := length * 0.5 + overhang
	var rw := width * 0.5
	var rl := length * 0.5
	var y0 := center_base.y
	var y1 := y0 + ridge_height

	var r_f := Vector3(center_base.x, y1, center_base.z + hl)
	var r_b := Vector3(center_base.x, y1, center_base.z - hl)
	var el_f := Vector3(center_base.x - hw, y0, center_base.z + hl)
	var el_b := Vector3(center_base.x - hw, y0, center_base.z - hl)
	var er_f := Vector3(center_base.x + hw, y0, center_base.z + hl)
	var er_b := Vector3(center_base.x + hw, y0, center_base.z - hl)

	var u_len := maxf(1.0, length * 0.45)
	var v_slp := maxf(1.0, sqrt(hw * hw + ridge_height * ridge_height) * 0.50)
	Geom.add_quad(st_roof, r_b, r_f, el_f, el_b, Vector2(0, 0), Vector2(u_len, 0), Vector2(u_len, v_slp), Vector2(0, v_slp), Vector3(-1, 0.8, 0))
	Geom.add_quad(st_roof, r_f, r_b, er_b, er_f, Vector2(0, 0), Vector2(u_len, 0), Vector2(u_len, v_slp), Vector2(0, v_slp), Vector3(1, 0.8, 0))
	# Underside roof closure
	Geom.add_quad(st_roof, el_b, el_f, r_f, r_b, Vector2(0, 0), Vector2(u_len, 0), Vector2(u_len, v_slp), Vector2(0, v_slp), Vector3(1, -0.8, 0))
	Geom.add_quad(st_roof, er_f, er_b, r_b, r_f, Vector2(0, 0), Vector2(u_len, 0), Vector2(u_len, v_slp), Vector2(0, v_slp), Vector3(-1, -0.8, 0))

	# Front & back stone gable triangles
	var gf_l := Vector3(center_base.x - rw, y0, center_base.z + rl)
	var gf_r := Vector3(center_base.x + rw, y0, center_base.z + rl)
	var gf_t := Vector3(center_base.x, y1 - 0.08, center_base.z + rl)
	Geom.add_tri(st_gable, gf_l, gf_r, gf_t, Vector2(0, 1), Vector2(1.5, 1), Vector2(0.75, 0), Vector3.BACK)

	var gb_l := Vector3(center_base.x - rw, y0, center_base.z - rl)
	var gb_r := Vector3(center_base.x + rw, y0, center_base.z - rl)
	var gb_t := Vector3(center_base.x, y1 - 0.08, center_base.z - rl)
	Geom.add_tri(st_gable, gb_r, gb_l, gb_t, Vector2(0, 1), Vector2(1.5, 1), Vector2(0.75, 0), Vector3.FORWARD)
