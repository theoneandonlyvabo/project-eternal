@tool
extends Object
class_name PsxFloraBuilder

# All 57 Low-Poly PSX Grass Tufts, Wildflowers & Mushrooms (Reference Image 7)
# Strict small-prop poly budget: EVERY single asset <= 120 tris!

const Lib := preload("res://scripts/modular/nature_builders/psx_nature_primitives.gd")

const FLOWER_COLORS := ["red", "blue", "white", "violet", "yellow"]
const MUSHROOM_COLORS := ["brown", "red", "yellow", "white"]


static func get_entries() -> Dictionary:
	var out: Dictionary = {
		# 8 Low-poly grass tufts & clumps (Image 7 top row)
		"grass_tuft_tall_01":  {"category": "grass", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Tall Grass Tuft A"},
		"grass_tuft_tall_02":  {"category": "grass", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Tall Grass Tuft B"},
		"grass_tuft_wide_01":  {"category": "grass", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Wide Grass Clump A"},
		"grass_tuft_wide_02":  {"category": "grass", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Wide Grass Clump B"},
		"grass_patch_tall_01": {"category": "grass", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Tall Grass Strip A"},
		"grass_patch_tall_02": {"category": "grass", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Tall Grass Strip B"},
		"grass_patch_short_01":{"category": "grass", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Short Grass Strip A"},
		"grass_patch_short_02":{"category": "grass", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Short Grass Strip B"},
		# 2 Spotted Amanita / Fly Agaric mushrooms (Image 7 bottom-center)
		"mushroom_amanita_single":  {"category": "mushrooms", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Spotted Amanita Single"},
		"mushroom_amanita_cluster": {"category": "mushrooms", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Spotted Amanita Cluster"},
	}
	# 15 Wildflowers (3 forms x 5 colors — Image 7 middle row)
	for col: String in FLOWER_COLORS:
		var cap: String = col.capitalize()
		out["flower_clump_" + col]  = {"category": "flowers", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "%s Flower Clump" % cap}
		out["flower_spire_" + col]  = {"category": "flowers", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "%s Foxglove Spire" % cap}
		out["flower_sprout_" + col] = {"category": "flowers", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "%s Twin Sprout Flower" % cap}
	# 32 Colored Mushrooms (4 shapes x 4 colors x single & cluster — Image 7 bottom row)
	for shape: String in ["round", "flat", "small", "cone"]:
		var s_cap: String = shape.capitalize()
		for col: String in MUSHROOM_COLORS:
			var c_cap: String = col.capitalize()
			out["mushroom_%s_%s" % [shape, col]] = {"category": "mushrooms", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "%s %s Mushroom" % [c_cap, s_cap]}
			out["mushroom_%s_cluster_%s" % [shape, col]] = {"category": "mushrooms", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "%s %s Mushroom Cluster" % [c_cap, s_cap]}
	return out


static func build(asset_id: String, buckets: Dictionary) -> void:
	match asset_id:
		"grass_tuft_tall_01":  _build_grass_tuft(buckets, 0.72, 0.34, 7, 11)
		"grass_tuft_tall_02":  _build_grass_tuft(buckets, 0.84, 0.38, 9, 23)
		"grass_tuft_wide_01":  _build_grass_tuft(buckets, 0.42, 0.62, 8, 37)
		"grass_tuft_wide_02":  _build_grass_tuft(buckets, 0.34, 0.50, 7, 51)
		"grass_patch_tall_01": _build_grass_strip(buckets, 0.56, 0.58, 9, 17)
		"grass_patch_tall_02": _build_grass_strip(buckets, 0.54, 0.54, 8, 31)
		"grass_patch_short_01":_build_grass_strip(buckets, 0.24, 0.36, 7, 47)
		"grass_patch_short_02":_build_grass_strip(buckets, 0.22, 0.30, 5, 61)
		"mushroom_amanita_single":  _build_amanita(buckets, false)
		"mushroom_amanita_cluster": _build_amanita(buckets, true)
		_:
			if asset_id.begins_with("flower_clump_"):
				_build_flower_clump(buckets, "petal_" + asset_id.trim_prefix("flower_clump_"))
			elif asset_id.begins_with("flower_spire_"):
				_build_flower_spire(buckets, "petal_" + asset_id.trim_prefix("flower_spire_"))
			elif asset_id.begins_with("flower_sprout_"):
				_build_flower_sprout(buckets, "petal_" + asset_id.trim_prefix("flower_sprout_"))
			elif asset_id.begins_with("mushroom_"):
				_dispatch_mushroom(asset_id, buckets)


static func _build_grass_tuft(buckets: Dictionary, height: float, spread: float, blades: int, seed_val: int) -> void:
	var st_g: SurfaceTool = Lib.get_bucket(buckets, "foliage_grass")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in range(blades):
		var ang := (float(i) / float(blades)) * TAU + rng.randf_range(-0.22, 0.22)
		var d := Vector3(cos(ang), 0.0, sin(ang))
		var s := Vector3(-d.z, 0.0, d.x)
		var bh := height * rng.randf_range(0.76, 1.18)
		var bs := spread * rng.randf_range(0.72, 1.16)
		var bw := clampf(height * 0.14, 0.05, 0.10)
		var base := d * (bw * 0.65)
		var b_l := base + s * bw
		var b_r := base - s * bw
		var mid := base + d * (bs * 0.48) + Vector3(0.0, bh * 0.58, 0.0)
		var m_l := mid + s * (bw * 0.62)
		var m_r := mid - s * (bw * 0.62)
		var tip := base + d * bs + Vector3(0.0, bh, 0.0)
		# Lower quad (2 tris) + tapering upper blade tip (1 tri) = 3 tris/blade!
		Lib.add_quad(st_g, b_l, b_r, m_r, m_l, Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.85, 0.55), Vector2(0.15, 0.55), Vector3.UP)
		Lib.add_tri(st_g, m_l, m_r, tip, Vector2(0.15, 0.55), Vector2(0.85, 0.55), Vector2(0.5, 1.0), Vector3.UP)


static func _build_grass_strip(buckets: Dictionary, height: float, width: float, blades: int, seed_val: int) -> void:
	# Stylized dense row of upright chunky blades (Image 7 top-right!)
	var st_g: SurfaceTool = Lib.get_bucket(buckets, "foliage_grass_deep")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in range(blades):
		var frac := (float(i) / float(maxi(1, blades - 1))) - 0.5
		var x := frac * width
		var z := rng.randf_range(-0.10, 0.10)
		var bh := height * rng.randf_range(0.74, 1.12)
		var bw := (width / float(blades)) * 0.72
		var lean_x := rng.randf_range(-0.08, 0.14) * height
		var lean_z := rng.randf_range(-0.07, 0.07) * height
		var v0 := Vector3(x - bw, 0.0, z)
		var v1 := Vector3(x + bw, 0.0, z)
		var m0 := Vector3(x - bw * 0.78 + lean_x * 0.45, bh * 0.58, z + lean_z * 0.45)
		var m1 := Vector3(x + bw * 0.78 + lean_x * 0.45, bh * 0.58, z + lean_z * 0.45)
		var tip := Vector3(x + lean_x, bh, z + lean_z)
		Lib.add_quad(st_g, v0, v1, m1, m0, Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.9, 0.58), Vector2(0.1, 0.58), Vector3.BACK)
		Lib.add_tri(st_g, m0, m1, tip, Vector2(0.1, 0.58), Vector2(0.9, 0.58), Vector2(0.5, 1.0), Vector3.BACK)


static func _build_flower_clump(buckets: Dictionary, petal_mat: String) -> void:
	# Leafy 5-frond rosette with 3 elevated 5-petal star blossoms (Image 7 middle-left)
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_fern")
	var st_p: SurfaceTool = Lib.get_bucket(buckets, petal_mat)
	var st_c: SurfaceTool = Lib.get_bucket(buckets, "flower_center")
	# 5 radiating basal leaves (10 tris)
	for i in range(5):
		var ang := (float(i) / 5.0) * TAU + 0.25
		var d := Vector3(cos(ang), 0.0, sin(ang))
		var s := Vector3(-d.z, 0.0, d.x)
		var p0 := Vector3(0.0, 0.02, 0.0)
		var pl := d * 0.20 + s * 0.09 + Vector3(0.0, 0.14, 0.0)
		var pr := d * 0.20 - s * 0.09 + Vector3(0.0, 0.14, 0.0)
		var tip := d * 0.42 + Vector3(0.0, 0.18, 0.0)
		Lib.add_tri(st_f, p0, pl, tip, Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(0.5, 1.0), Vector3.UP)
		Lib.add_tri(st_f, p0, tip, pr, Vector2(0.5, 0.0), Vector2(0.5, 1.0), Vector2(1.0, 0.5), Vector3.UP)

	# 3 slender stems + 5-petal blooms (3 * (6 + 6) = 36 tris -> total ~46 tris!)
	var heads := [
		[Vector3(-0.14, 0.26, 0.10),  Vector3(-0.22, 0.94, 0.24).normalized()],
		[Vector3(0.16, 0.29, 0.06),   Vector3(0.24, 0.95, 0.14).normalized()],
		[Vector3(-0.02, 0.34, -0.14), Vector3(-0.05, 0.96, -0.26).normalized()],
	]
	for h in heads:
		var tip: Vector3 = h[0]
		var nrm: Vector3 = h[1]
		Lib.append_tube(st_f, Vector3(0.0, 0.02, 0.0), tip, 0.018, 0.012, 3)
		Lib.append_star_blossom(st_p, st_c, tip, nrm, 0.145, 5)


static func _build_flower_spire(buckets: Dictionary, petal_mat: String) -> void:
	# Tall Foxglove / Lupine flower spike with basal leaves & tiered petal bells (Image 7 center!)
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_fern")
	var st_p: SurfaceTool = Lib.get_bucket(buckets, petal_mat)
	# Basal 5-leaf rosette (10 tris)
	for i in range(5):
		var a := (float(i) / 5.0) * TAU + 0.15
		var d := Vector3(cos(a), 0.0, sin(a))
		var s := Vector3(-d.z, 0.0, d.x)
		var p0 := Vector3(0.0, 0.02, 0.0)
		var pl := d * 0.14 + s * 0.06 + Vector3(0.0, 0.10, 0.0)
		var pr := d * 0.14 - s * 0.06 + Vector3(0.0, 0.10, 0.0)
		var tip := d * 0.30 + Vector3(0.0, 0.12, 0.0)
		Lib.add_tri(st_f, p0, pl, tip, Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(0.5, 1.0), Vector3.UP)
		Lib.add_tri(st_f, p0, tip, pr, Vector2(0.5, 0.0), Vector2(0.5, 1.0), Vector2(1.0, 0.5), Vector3.UP)

	# Upright green stem (8 tris)
	Lib.append_tube(st_f, Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.76, 0.0), 0.028, 0.008, 4)

	# 4 stacked floral rings of drooping bell petals + pointed floral tip (4 * 4 * 3 + 4 = 52 tris -> total ~70 tris!)
	for ring in range(4):
		var y := lerpf(0.26, 0.66, float(ring) / 3.0)
		var r_ring := lerpf(0.095, 0.042, float(ring) / 3.0)
		for k in range(4):
			var a := (float(k) / 4.0) * TAU + float(ring) * 0.78
			var dir := Vector3(cos(a), 0.0, sin(a))
			var side := Vector3(-dir.z, 0.0, dir.x)
			var base := Vector3(0.0, y + 0.03, 0.0) + dir * 0.015
			var bl := base + dir * r_ring + side * (r_ring * 0.56) - Vector3(0.0, 0.045, 0.0)
			var br := base + dir * r_ring - side * (r_ring * 0.56) - Vector3(0.0, 0.045, 0.0)
			var top_lip := base + dir * (r_ring * 1.15) - Vector3(0.0, 0.095, 0.0)
			Lib.add_tri(st_p, base, bl, br, Vector2(0.5, 1.0), Vector2(0.0, 0.3), Vector2(1.0, 0.3), dir + Vector3.UP * 0.4)
			Lib.add_tri(st_p, bl, top_lip, br, Vector2(0.0, 0.3), Vector2(0.5, 0.0), Vector2(1.0, 0.3), dir)
	# Sharp floral spire tip
	Lib.append_tube(st_p, Vector3(0.0, 0.64, 0.0), Vector3(0.0, 0.88, 0.0), 0.042, 0.002, 4)


static func _build_flower_sprout(buckets: Dictionary, petal_mat: String) -> void:
	# Delicate forked twin-stem bell blossom sprout (Image 7 middle-right)
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_fern")
	var st_p: SurfaceTool = Lib.get_bucket(buckets, petal_mat)
	# 2 tiny arched ground leaves
	for side_x: float in [-1.0, 1.0]:
		var d := Vector3(side_x, 0.0, 0.25 * side_x).normalized()
		var s := Vector3(-d.z, 0.0, d.x)
		Lib.add_tri(st_f, Vector3.ZERO, d * 0.14 + s * 0.04 + Vector3(0.0, 0.08, 0.0), d * 0.24 + Vector3(0.0, 0.04, 0.0), Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(0.5, 1.0), Vector3.UP)
		Lib.add_tri(st_f, Vector3.ZERO, d * 0.24 + Vector3(0.0, 0.04, 0.0), d * 0.14 - s * 0.04 + Vector3(0.0, 0.08, 0.0), Vector2(0.5, 0.0), Vector2(0.5, 1.0), Vector2(1.0, 0.5), Vector3.UP)
	# 2 diverging stems topped with cupped 4-petal bell buds
	for idx in range(2):
		var sx := -1.0 if idx == 0 else 1.0
		var tip := Vector3(sx * 0.16, 0.28 + idx * 0.05, -sx * 0.04)
		Lib.append_tube(st_f, Vector3(0.0, 0.0, 0.0), tip, 0.015, 0.010, 3)
		for p in range(4):
			var a := (float(p) / 4.0) * TAU + 0.4
			var b1 := tip + Vector3(cos(a) * 0.022, 0.0, sin(a) * 0.022)
			var b2 := tip + Vector3(cos(a + 1.2) * 0.022, 0.0, sin(a + 1.2) * 0.022)
			var pt := tip + Vector3(cos(a + 0.6) * 0.075, 0.095, sin(a + 0.6) * 0.075)
			Lib.add_tri(st_p, b1, b2, pt, Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.5, 1.0), (pt - tip).normalized())


static func _dispatch_mushroom(asset_id: String, buckets: Dictionary) -> void:
	var parts := asset_id.split("_") # mushroom_<shape>_[cluster_]<color>
	if parts.size() < 3:
		return
	var shape := parts[1]
	var is_cluster := (parts.size() >= 4 and parts[2] == "cluster")
	var col_name := parts[parts.size() - 1]
	var cap_mat := "mushroom_" + col_name

	if not is_cluster:
		_append_mushroom(buckets, shape, cap_mat, Vector3.ZERO, 1.0, 0.0, false)
	else:
		# Classic low-poly trio cluster (1 main + 2 tilted companion caps — strictly <= 115 tris!)
		_append_mushroom(buckets, shape, cap_mat, Vector3(0.0, 0.0, -0.04),   1.02, 0.08, false)
		_append_mushroom(buckets, shape, cap_mat, Vector3(-0.18, 0.0, 0.10),  0.72, -0.22, false)
		_append_mushroom(buckets, shape, cap_mat, Vector3(0.17, 0.0, 0.12),   0.60, 0.24, false)


static func _build_amanita(buckets: Dictionary, cluster: bool) -> void:
	if not cluster:
		_append_mushroom(buckets, "amanita", "mushroom_red", Vector3.ZERO, 1.0, 0.0, true)
	else:
		_append_mushroom(buckets, "amanita", "mushroom_red", Vector3(-0.02, 0.0, -0.04), 1.04, 0.05, true)
		_append_mushroom(buckets, "amanita", "mushroom_red", Vector3(-0.18, 0.0, 0.10),  0.68, -0.20, true)
		_append_mushroom(buckets, "amanita", "mushroom_red", Vector3(0.16, 0.0, 0.12),   0.56, 0.22, true)


static func _append_mushroom(
	buckets: Dictionary,
	shape: String,
	cap_mat: String,
	pos: Vector3,
	sc: float,
	tilt_x: float,
	spotted: bool
) -> void:
	var st_s: SurfaceTool = Lib.get_bucket(buckets, "mushroom_stem")
	var st_c: SurfaceTool = Lib.get_bucket(buckets, cap_mat)

	var stem_h := 0.22 * sc
	var stem_r0 := 0.058 * sc
	var stem_r1 := 0.042 * sc
	var cap_r := 0.17 * sc
	var cap_h := 0.16 * sc
	var segs := 5

	match shape:
		"round":
			stem_h = 0.24 * sc; stem_r0 = 0.072 * sc; stem_r1 = 0.054 * sc; cap_r = 0.18 * sc; cap_h = 0.17 * sc
		"flat":
			stem_h = 0.24 * sc; stem_r0 = 0.044 * sc; stem_r1 = 0.032 * sc; cap_r = 0.22 * sc; cap_h = 0.075 * sc
		"amanita":
			stem_h = 0.24 * sc; stem_r0 = 0.052 * sc; stem_r1 = 0.038 * sc; cap_r = 0.19 * sc; cap_h = 0.11 * sc
		"small":
			stem_h = 0.16 * sc; stem_r0 = 0.028 * sc; stem_r1 = 0.020 * sc; cap_r = 0.14 * sc; cap_h = 0.055 * sc
		"cone":
			stem_h = 0.14 * sc; stem_r0 = 0.036 * sc; stem_r1 = 0.026 * sc; cap_r = 0.12 * sc; cap_h = 0.22 * sc

	var stem_top := pos + Vector3(tilt_x * stem_h, stem_h, 0.0)
	# Tapered pale mushroom stalk (8 tris)
	Lib.append_tube(st_s, pos + Vector3(0.0, -0.02, 0.0), stem_top + Vector3(0.0, 0.02 * sc, 0.0), stem_r0, stem_r1, 4)

	# Faceted cap geometry (15-20 tris per mushroom!)
	var rim: Array[Vector3] = []
	var upper: Array[Vector3] = []
	for s in range(segs):
		var a := (float(s) / float(segs)) * TAU
		var ca := cos(a); var sa := sin(a)
		rim.append(stem_top + Vector3(ca * cap_r, 0.0, sa * cap_r))
		var u_r := cap_r * (0.46 if shape == "cone" else 0.62)
		var u_y := cap_h * (0.58 if shape == "cone" else 0.72)
		upper.append(stem_top + Vector3(ca * u_r, u_y, sa * u_r))
	var apex := stem_top + Vector3(0.0, cap_h, 0.0)
	var under_c := stem_top + Vector3(0.0, 0.015 * sc, 0.0)

	for s in range(segs):
		var ns := (s + 1) % segs
		var u0 := float(s) / float(segs); var u1 := float(s + 1) / float(segs)
		# Gill underside (5 tris, pale stem color!)
		Lib.add_tri(st_s, under_c, rim[ns], rim[s], Vector2(0.5, 0.5), Vector2(u1, 0.1), Vector2(u0, 0.1), Vector3.DOWN)
		if shape == "flat" or shape == "small":
			# Single clean saucer slope (5 tris!)
			Lib.add_tri(st_c, rim[s], rim[ns], apex, Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(0.5, 1.0), Vector3.UP)
		else:
			# 2-band domed / conical cap (15 tris)
			var mid_n := ((rim[s] + rim[ns]) * 0.5 - stem_top).normalized() + Vector3.UP * 0.5
			Lib.add_quad(st_c, rim[s], rim[ns], upper[ns], upper[s], Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 0.65), Vector2(u0, 0.65), mid_n)
			Lib.add_tri(st_c, upper[s], upper[ns], apex, Vector2(u0, 0.65), Vector2(u1, 0.65), Vector2(0.5, 1.0), Vector3.UP)

	if spotted:
		# Crisp pale diamond spots sitting cleanly on the red Amanita cap (4 spots x 2 tris = 8 tris!)
		var st_sp: SurfaceTool = Lib.get_bucket(buckets, "mushroom_spot")
		for k in range(4):
			var a := (float(k) / 4.0) * TAU + 0.35
			var spot_dir := Vector3(cos(a) * 0.72, 0.70, sin(a) * 0.72).normalized()
			var sp_pos := stem_top + Vector3(cos(a) * cap_r * 0.62, cap_h * 0.56, sin(a) * cap_r * 0.62) + spot_dir * (0.012 * sc)
			var basis := Lib.basis_from_dir(spot_dir)
			var rx: Vector3 = basis[0] * (0.026 * sc)
			var rz: Vector3 = basis[2] * (0.026 * sc)
			Lib.add_quad(st_sp, sp_pos - rx, sp_pos + rz, sp_pos + rx, sp_pos - rz, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), spot_dir)
