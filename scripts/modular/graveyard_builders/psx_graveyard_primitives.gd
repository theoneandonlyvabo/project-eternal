@tool
extends Object
class_name PsxGraveyardPrimitives

# Shared Pure PSX Material Palette & Low-Poly Primitives for the Graveyard & Grand Ruined Chapel Pack.
# Delegates geometric helpers cleanly to PsxCampPrimitives (inheriting PS1/N64 chunky minimum radii!).

const Geom := preload("res://scripts/modular/camp_builders/psx_camp_primitives.gd")

const MAT_SPECS := {
	"stone_pale":       {"tex": "psx_cracked_ashlar",  "tint": Color(1.36, 1.34, 1.24), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"stone_mossy":      {"tex": "psx_mossy_ashlar",    "tint": Color(1.18, 1.24, 1.10), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"stone_dark":       {"tex": "psx_slate_bricks",    "tint": Color(1.08, 1.12, 1.14), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"stone_weathered":  {"tex": "psx_weathered_ashlar","tint": Color(1.30, 1.28, 1.18), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"brick_old":        {"tex": "psx_dirty_brick",     "tint": Color(0.88, 0.80, 0.74), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"brick_vault":      {"tex": "psx_brown_bricks",    "tint": Color(1.04, 0.92, 0.82), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"flagstone":        {"tex": "psx_mossy_flagstone", "tint": Color(0.96, 0.98, 0.90), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"gothic_frieze":    {"tex": "psx_gothic_frieze",   "tint": Color(1.14, 1.12, 1.04), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"roof_slate":       {"tex": "roof",                "tint": Color(0.72, 0.76, 0.80), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"stair_stone":      {"tex": "psx_stair_stone",     "tint": Color(0.88, 0.90, 0.86), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "stair"},
	"stair_carpet":     {"tex": "psx_stair_carpet_red","tint": Color(0.84, 0.72, 0.68), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "stair"},
	"carpet_worn":      {"tex": "psx_ornate_rug",      "tint": Color(0.82, 0.66, 0.62), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"iron_rusted":      {"tex": "psx_riveted_iron",    "tint": Color(0.58, 0.56, 0.54), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"brass_tarnished":  {"tex": "psx_rust_grate",      "tint": Color(1.18, 0.90, 0.50), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"wood_coffin":      {"tex": "psx_dark_planks",     "tint": Color(0.92, 0.80, 0.68), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"wood_pew":         {"tex": "psx_old_planks",      "tint": Color(0.86, 0.74, 0.62), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"earth_grave":      {"tex": "ds_dark_loam",        "tint": Color(0.76, 0.74, 0.70), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "uv"},
	"vine_ivy":         {"tex": "leaves",              "tint": Color(0.64, 0.74, 0.54), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_DISABLED, "mode": "uv"},
	"altar_stone":      {"tex": "shrine_carved",       "tint": Color(0.92, 0.96, 0.90), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_BACK,     "mode": "prop"},
	"stained_glass":    {"tex": "psx_stained_glass",   "tint": Color(1.04, 1.04, 1.00), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_DISABLED, "mode": "glass"},
	"rose_window":      {"tex": "psx_rose_window",     "tint": Color(1.06, 1.04, 0.98), "uv": Vector2(1.0, 1.0), "cull": BaseMaterial3D.CULL_DISABLED, "mode": "glass"},
}

static var _mat_cache: Dictionary = {}


static func clear_cache() -> void:
	_mat_cache.clear()


static func get_material(mat_key: String, stone_tint: Color = Color.WHITE) -> StandardMaterial3D:
	var spec: Dictionary = MAT_SPECS.get(mat_key, MAT_SPECS["stone_pale"])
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
		"glass":
			mat = PsxTexturePalette.make_psx_prop_material(tint, str(spec["tex"]))
			mat.emission_enabled = true
			mat.emission_texture = PsxTexturePalette.get_texture(str(spec["tex"]))
			mat.emission = Color(0.52, 0.56, 0.58)
			mat.emission_energy_multiplier = 0.62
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


static func add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, uv_a: Vector2, uv_b: Vector2, uv_c: Vector2, hint: Vector3 = Vector3.ZERO) -> void:
	Geom.add_tri(st, a, b, c, uv_a, uv_b, uv_c, hint)


static func add_quad(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3, uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2, hint: Vector3 = Vector3.ZERO) -> void:
	Geom.add_quad(st, v0, v1, v2, v3, uv0, uv1, uv2, uv3, hint)


static func add_box(st: SurfaceTool, center: Vector3, size: Vector3, rot_euler: Vector3 = Vector3.ZERO, uv_density: float = 0.52, face_mask: int = 63, unit_uv: bool = false) -> void:
	Geom.add_box(st, center, size, rot_euler, uv_density, face_mask, unit_uv)


static func add_beam(st: SurfaceTool, a: Vector3, b: Vector3, width: float, thickness: float = -1.0, cap_a: bool = false, cap_b: bool = false, uv_density: float = 0.62) -> void:
	Geom.add_beam(st, a, b, width, thickness, cap_a, cap_b, uv_density)


static func add_cylinder(st_side: SurfaceTool, st_cap: SurfaceTool, a: Vector3, b: Vector3, r_a: float, r_b: float, segs: int = 6, cap_a: bool = false, cap_b: bool = true, uv_scale_v: float = 0.58, angle_offset: float = 0.0) -> void:
	Geom.add_cylinder(st_side, st_cap, a, b, r_a, r_b, segs, cap_a, cap_b, uv_scale_v, angle_offset, false)


static func add_pyramid_spire(st: SurfaceTool, base_center: Vector3, width_x: float, depth_z: float, height: float, uv_rep: float = 1.6) -> void:
	var hx := width_x * 0.5
	var hz := depth_z * 0.5
	var b0 := base_center + Vector3(-hx, 0.0, -hz)
	var b1 := base_center + Vector3( hx, 0.0, -hz)
	var b2 := base_center + Vector3( hx, 0.0,  hz)
	var b3 := base_center + Vector3(-hx, 0.0,  hz)
	var apex := base_center + Vector3(0.0, height, 0.0)
	add_tri(st, b1, b0, apex, Vector2(0.0, 0.0), Vector2(uv_rep, 0.0), Vector2(uv_rep * 0.5, uv_rep), Vector3(0, 0.35, -1))
	add_tri(st, b2, b1, apex, Vector2(0.0, 0.0), Vector2(uv_rep, 0.0), Vector2(uv_rep * 0.5, uv_rep), Vector3(1, 0.35, 0))
	add_tri(st, b3, b2, apex, Vector2(0.0, 0.0), Vector2(uv_rep, 0.0), Vector2(uv_rep * 0.5, uv_rep), Vector3(0, 0.35, 1))
	add_tri(st, b0, b3, apex, Vector2(0.0, 0.0), Vector2(uv_rep, 0.0), Vector2(uv_rep * 0.5, uv_rep), Vector3(-1, 0.35, 0))


static func add_sloped_stair(
	st_tread: SurfaceTool,
	st_side: SurfaceTool,
	low_center: Vector3,
	high_center: Vector3,
	width: float,
	base_y: float = -0.80,
	visual_steps: float = 5.0
) -> void:
	# Sloped-Stair Rule compliant smooth sloped ramp (ZERO literal step boxes!)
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
	add_quad(st_tread, l0, l1, h1, h0, Vector2(0.0, v_rep), Vector2(u_w, v_rep), Vector2(u_w, 0.0), Vector2(0.0, 0.0), slope_n)
	add_quad(st_side, lb0, l0, h0, hb0, Vector2(0.0, 0.0), Vector2(0.0, 0.5), Vector2(1.5, 1.0), Vector2(1.5, 0.0), -right)
	add_quad(st_side, l1, lb1, hb1, h1, Vector2(0.0, 0.5), Vector2(0.0, 0.0), Vector2(1.5, 0.0), Vector2(1.5, 1.0), right)
	add_quad(st_side, h0, h1, hb1, hb0, Vector2(0.0, 1.0), Vector2(u_w, 1.0), Vector2(u_w, 0.0), Vector2(0.0, 0.0), fwd)
	add_quad(st_side, lb1, l1, l0, lb0, Vector2(0.0, 0.0), Vector2(0.0, 0.4), Vector2(u_w, 0.4), Vector2(u_w, 0.0), -fwd)
