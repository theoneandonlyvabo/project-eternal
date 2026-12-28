@tool
extends Object
class_name PsxBushBuilder

# All 28 Low-Poly PSX Bushes, Ferns, Rosettes, Berry/Flower Bushes, Dead Shrubs & Brambles (Reference Image 4)
# Strict poly budget: <= 250 tris for large bushes/brambles, <= 120 tris for small plants/ferns.

const Lib := preload("res://scripts/modular/nature_builders/psx_nature_primitives.gd")


static func get_entries() -> Dictionary:
	return {
		# Notched broadleaf ferns (3 sizes — Image 4 bottom-left)
		"fern_small":            {"category": "bushes", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Small Notched Fern"},
		"fern_med":              {"category": "bushes", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Medium Notched Fern"},
		"fern_large":            {"category": "bushes", "budget": 250, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Large Notched Fern"},
		# Star ground rosette plants (3 sizes — Image 4 bottom-right)
		"rosette_small":         {"category": "bushes", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Small Ground Rosette"},
		"rosette_med":           {"category": "bushes", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Medium Ground Rosette"},
		"rosette_large":         {"category": "bushes", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Large Ground Rosette"},
		# Plain round bushes (3 sizes — Image 4 left-mid)
		"bush_round_small":      {"category": "bushes", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Small Round Bush"},
		"bush_round_med":        {"category": "bushes", "budget": 250, "solid": true,  "col_r": 0.55, "col_h": 0.9, "label": "Medium Round Bush"},
		"bush_round_large":      {"category": "bushes", "budget": 250, "solid": true,  "col_r": 0.82, "col_h": 1.3, "label": "Large Round Bush"},
		# Multi-lobe clumped bushes (3 variants — Image 4 center-right)
		"bush_clump_small":      {"category": "bushes", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Small Clumped Bush"},
		"bush_clump_double":     {"category": "bushes", "budget": 250, "solid": true,  "col_r": 0.65, "col_h": 0.9, "label": "Double Clumped Bush"},
		"bush_clump_triple":     {"category": "bushes", "budget": 250, "solid": true,  "col_r": 0.85, "col_h": 1.1, "label": "Triple Clumped Bush"},
		# Blueberry bushes (3 sizes — Image 4 top-left)
		"bush_berry_blue_small": {"category": "bushes", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Small Blueberry Bush"},
		"bush_berry_blue_med":   {"category": "bushes", "budget": 250, "solid": true,  "col_r": 0.58, "col_h": 1.0, "label": "Medium Blueberry Bush"},
		"bush_berry_blue_large": {"category": "bushes", "budget": 250, "solid": true,  "col_r": 0.82, "col_h": 1.3, "label": "Large Blueberry Bush"},
		# Red-berry bushes (3 sizes — Image 4 top-right)
		"bush_berry_red_small":  {"category": "bushes", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Small Red Berry Bush"},
		"bush_berry_red_med":    {"category": "bushes", "budget": 250, "solid": true,  "col_r": 0.58, "col_h": 1.0, "label": "Medium Red Berry Bush"},
		"bush_berry_red_large":  {"category": "bushes", "budget": 250, "solid": true,  "col_r": 0.82, "col_h": 1.3, "label": "Large Red Berry Bush"},
		# White flowering bushes (3 sizes — Image 4 mid-right)
		"bush_flower_small":     {"category": "bushes", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Small Flower Bush"},
		"bush_flower_med":       {"category": "bushes", "budget": 250, "solid": true,  "col_r": 0.58, "col_h": 1.0, "label": "Medium Flower Bush"},
		"bush_flower_large":     {"category": "bushes", "budget": 250, "solid": true,  "col_r": 0.84, "col_h": 1.3, "label": "Large Flower Bush"},
		# Dry dead twig shrubs (3 sizes — Image 4 center)
		"shrub_dead_small":      {"category": "bushes", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Small Dead Shrub"},
		"shrub_dead_med":        {"category": "bushes", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Medium Dead Shrub"},
		"shrub_dead_large":      {"category": "bushes", "budget": 250, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Large Dead Shrub"},
		# Upright woody bramble / reed stalk clusters (4 variants — Image 4 far-right)
		"bramble_bare":          {"category": "bushes", "budget": 250, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Bare Bramble Stalks"},
		"bramble_leafy_01":      {"category": "bushes", "budget": 250, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Leafy Bramble Stalks A"},
		"bramble_leafy_02":      {"category": "bushes", "budget": 250, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Leafy Bramble Stalks B"},
		"bramble_flowering":     {"category": "bushes", "budget": 250, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Flowering Bramble Stalks"},
	}


static func build(asset_id: String, buckets: Dictionary) -> void:
	match asset_id:
		"fern_small":            _build_fern(buckets, 0.72, 4, 11)
		"fern_med":              _build_fern(buckets, 1.08, 5, 23)
		"fern_large":            _build_fern(buckets, 1.55, 6, 37)
		"rosette_small":         _build_rosette(buckets, 0.42, 6, false)
		"rosette_med":           _build_rosette(buckets, 0.68, 7, true)
		"rosette_large":         _build_rosette(buckets, 0.98, 8, true)
		"bush_round_small":      _build_round_bush(buckets, 0.48, "", 13)
		"bush_round_med":        _build_round_bush(buckets, 0.78, "", 27)
		"bush_round_large":      _build_round_bush(buckets, 1.12, "", 41)
		"bush_clump_small":      _build_clump_bush(buckets, 1, 17)
		"bush_clump_double":     _build_clump_bush(buckets, 2, 29)
		"bush_clump_triple":     _build_clump_bush(buckets, 3, 43)
		"bush_berry_blue_small": _build_round_bush(buckets, 0.50, "berry_blue", 51)
		"bush_berry_blue_med":   _build_round_bush(buckets, 0.78, "berry_blue", 67)
		"bush_berry_blue_large": _build_round_bush(buckets, 1.12, "berry_blue", 83)
		"bush_berry_red_small":  _build_round_bush(buckets, 0.50, "berry_red", 59)
		"bush_berry_red_med":    _build_round_bush(buckets, 0.78, "berry_red", 71)
		"bush_berry_red_large":  _build_round_bush(buckets, 1.12, "berry_red", 89)
		"bush_flower_small":     _build_flower_bush(buckets, 0.52, 5, 101)
		"bush_flower_med":       _build_flower_bush(buckets, 0.80, 7, 113)
		"bush_flower_large":     _build_flower_bush(buckets, 1.14, 9, 127)
		"shrub_dead_small":      _build_dead_shrub(buckets, 0.56, 3, 19)
		"shrub_dead_med":        _build_dead_shrub(buckets, 0.86, 4, 31)
		"shrub_dead_large":      _build_dead_shrub(buckets, 1.24, 6, 47)
		"bramble_bare":          _build_bramble(buckets, 0, 17)
		"bramble_leafy_01":      _build_bramble(buckets, 1, 29)
		"bramble_leafy_02":      _build_bramble(buckets, 2, 43)
		"bramble_flowering":     _build_bramble(buckets, 3, 61)


static func _build_fern(buckets: Dictionary, sc: float, count: int, seed_val: int) -> void:
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_fern")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in range(count):
		var yaw := (float(i) / float(count)) * TAU + rng.randf_range(-0.18, 0.18)
		var flen := sc * rng.randf_range(0.84, 1.16)
		var fwid := flen * 0.48
		Lib.append_notched_frond(st_f, Vector3(0.0, 0.04, 0.0), yaw, flen, fwid, 0.58, 0.44)


static func _build_rosette(buckets: Dictionary, sc: float, leaves: int, with_shoots: bool) -> void:
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_rosette")
	for layer in range(2):
		var n := leaves if layer == 0 else maxi(4, leaves - 2)
		var r_len := sc * (1.0 if layer == 0 else 0.66)
		var lift := sc * (0.20 if layer == 0 else 0.44)
		for i in range(n):
			var ang := (float(i) / float(n)) * TAU + (0.35 if layer == 1 else 0.0)
			var d := Vector3(cos(ang), 0.0, sin(ang))
			var s := Vector3(-d.z, 0.0, d.x)
			var p0 := Vector3(0.0, 0.03, 0.0)
			var p_l := d * (r_len * 0.48) + s * (r_len * 0.24) + Vector3(0.0, lift * 0.72, 0.0)
			var p_r := d * (r_len * 0.48) - s * (r_len * 0.24) + Vector3(0.0, lift * 0.72, 0.0)
			var p_tip := d * r_len + Vector3(0.0, lift, 0.0)
			Lib.add_tri(st_f, p0, p_l, p_tip, Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(0.5, 1.0), Vector3.UP)
			Lib.add_tri(st_f, p0, p_tip, p_r, Vector2(0.5, 0.0), Vector2(0.5, 1.0), Vector2(1.0, 0.5), Vector3.UP)
	if with_shoots:
		var st_c: SurfaceTool = Lib.get_bucket(buckets, "petal_white")
		for i in range(3):
			var a := (float(i) / 3.0) * TAU + 0.4
			var base := Vector3(cos(a) * sc * 0.06, 0.06, sin(a) * sc * 0.06)
			var tip := base + Vector3(cos(a) * sc * 0.14, sc * 0.42, sin(a) * sc * 0.14)
			Lib.add_tri(st_c, base, base + Vector3(0.04 * sc, 0.0, 0.0), tip, Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.5, 1.0), Vector3.UP)


static func _build_round_bush(buckets: Dictionary, sc: float, berry_mat: String, seed_val: int) -> void:
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_bush")
	# Small visible forked woody stem under larger bushes (Image 4)
	if sc >= 0.72:
		Lib.append_tube(st_b, Vector3(0.0, -0.08, 0.0), Vector3(0.0, 0.28 * sc, 0.0), 0.11 * sc, 0.08 * sc, 4)
		Lib.append_tube(st_b, Vector3(0.0, 0.20 * sc, 0.0), Vector3(0.24 * sc, 0.44 * sc, 0.12 * sc), 0.06 * sc, 0.03 * sc, 3)
		Lib.append_tube(st_b, Vector3(0.0, 0.20 * sc, 0.0), Vector3(-0.22 * sc, 0.44 * sc, -0.10 * sc), 0.06 * sc, 0.03 * sc, 3)

	var center := Vector3(0.0, 0.68 * sc, 0.0)
	var rad := Vector3(0.76, 0.68, 0.74) * sc
	Lib.append_lobe(st_f, center, rad, 6, seed_val, 0.08, 0.0)

	if not berry_mat.is_empty():
		var st_a: SurfaceTool = Lib.get_bucket(buckets, berry_mat)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_val + 99
		var berry_count := 8 if sc < 0.65 else (11 if sc < 0.95 else 14)
		var b_rad := 0.084 * maxf(0.78, sc)
		for i in range(berry_count):
			var phi := rng.randf_range(0.32, 1.24)
			var theta := (float(i) / float(berry_count)) * TAU + rng.randf_range(-0.18, 0.18)
			var dir := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
			# Embedded snugly on the dome surface (0.85 radius) so zero berries ever float!
			var pos := center + Vector3(dir.x * rad.x * 0.86, dir.y * rad.y * 0.84, dir.z * rad.z * 0.86)
			Lib.append_tetra(st_a, pos, b_rad, theta)


static func _build_clump_bush(buckets: Dictionary, lobes: int, seed_val: int) -> void:
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_bush")
	if lobes == 1:
		Lib.append_lobe(st_f, Vector3(0.0, 0.34, 0.0), Vector3(0.46, 0.38, 0.42), 5, seed_val, 0.18, 0.0)
		Lib.append_lobe(st_f, Vector3(0.24, 0.28, 0.14), Vector3(0.32, 0.28, 0.30), 5, seed_val + 7, 0.16, 0.0)
	elif lobes == 2:
		Lib.append_tube(st_b, Vector3(-0.28, -0.05, 0.0), Vector3(-0.28, 0.28, 0.0), 0.07, 0.04, 4)
		Lib.append_tube(st_b, Vector3(0.32, -0.05, 0.08), Vector3(0.32, 0.24, 0.08), 0.06, 0.04, 4)
		Lib.append_lobe(st_f, Vector3(-0.32, 0.56, -0.04), Vector3(0.54, 0.48, 0.50), 5, seed_val, 0.14, 0.0)
		Lib.append_lobe(st_f, Vector3(0.36, 0.48, 0.10),   Vector3(0.48, 0.44, 0.46), 5, seed_val + 13, 0.14, 0.0)
	else:
		Lib.append_tube(st_b, Vector3(0.0, -0.06, 0.0), Vector3(0.0, 0.34, 0.0), 0.10, 0.06, 4)
		Lib.append_lobe(st_f, Vector3(-0.46, 0.62, 0.22),  Vector3(0.58, 0.52, 0.54), 5, seed_val, 0.14, 0.0)
		Lib.append_lobe(st_f, Vector3(0.48, 0.66, 0.16),   Vector3(0.56, 0.54, 0.52), 5, seed_val + 11, 0.14, 0.0)
		Lib.append_lobe(st_f, Vector3(0.04, 0.72, -0.44),  Vector3(0.62, 0.58, 0.56), 5, seed_val + 23, 0.14, 0.0)


static func _build_flower_bush(buckets: Dictionary, sc: float, blossoms: int, seed_val: int) -> void:
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_bush")
	var st_p: SurfaceTool = Lib.get_bucket(buckets, "petal_white")
	var st_c: SurfaceTool = Lib.get_bucket(buckets, "flower_center")
	if sc >= 0.72:
		Lib.append_tube(st_b, Vector3(0.0, -0.08, 0.0), Vector3(0.0, 0.28 * sc, 0.0), 0.10 * sc, 0.07 * sc, 4)
	var center := Vector3(0.0, 0.68 * sc, 0.0)
	var rad := Vector3(0.76, 0.68, 0.74) * sc
	Lib.append_lobe(st_f, center, rad, 6, seed_val, 0.08, 0.0)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 41
	var f_rad := 0.19 * maxf(0.78, sc)
	for i in range(blossoms):
		var phi := rng.randf_range(0.36, 1.18)
		var theta := (float(i) / float(blossoms)) * TAU + rng.randf_range(-0.16, 0.16)
		var dir := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta)).normalized()
		# Snugly seated flush against dome facets (0.85 radius -> zero floating blossoms!)
		var pos := center + Vector3(dir.x * rad.x * 0.86, dir.y * rad.y * 0.84, dir.z * rad.z * 0.86)
		Lib.append_star_blossom(st_p, st_c, pos, dir, f_rad, 5)


static func _build_dead_shrub(buckets: Dictionary, sc: float, stems: int, seed_val: int) -> void:
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_dead")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for i in range(stems):
		var ang := (float(i) / float(stems)) * TAU + rng.randf_range(-0.3, 0.3)
		var root_p := Vector3(cos(ang) * 0.12 * sc, -0.04, sin(ang) * 0.12 * sc)
		var mid_p := Vector3(cos(ang) * 0.38 * sc, 0.48 * sc, sin(ang) * 0.38 * sc)
		var tip_p := Vector3(cos(ang) * 0.64 * sc, rng.randf_range(0.86, 1.12) * sc, sin(ang) * 0.64 * sc)
		Lib.append_tube(st_b, root_p, mid_p, 0.045 * sc, 0.025 * sc, 3)
		Lib.append_tube(st_b, mid_p, tip_p, 0.025 * sc, 0.008, 3)
		# Fork twig
		var fork_ang := ang + (0.65 if i % 2 == 0 else -0.65)
		var fork_tip := mid_p + Vector3(cos(fork_ang) * 0.38 * sc, 0.46 * sc, sin(fork_ang) * 0.38 * sc)
		Lib.append_tube(st_b, mid_p, fork_tip, 0.020 * sc, 0.006, 3)


static func _build_bramble(buckets: Dictionary, mode: int, seed_val: int) -> void:
	# Upright woody bramble/reed stalks (mode: 0=bare, 1=leafy A, 2=leafy B, 3=flowering — Image 4 far-right!)
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_fern") if mode >= 1 else null
	var st_p: SurfaceTool = Lib.get_bucket(buckets, "petal_white") if mode == 3 else null
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var stalk_count := 5 if mode == 0 else 4
	for i in range(stalk_count):
		var ang := (float(i) / float(stalk_count)) * TAU + rng.randf_range(-0.25, 0.25)
		var off := Vector3(cos(ang) * rng.randf_range(0.10, 0.34), 0.0, sin(ang) * rng.randf_range(0.10, 0.34))
		var h := rng.randf_range(1.05, 1.62)
		var lean := Vector3(cos(ang) * 0.14, 0.0, sin(ang) * 0.14)
		Lib.append_tube(st_b, off + Vector3(0.0, -0.06, 0.0), off + lean + Vector3(0.0, h, 0.0), 0.048, 0.012, 4)
		# Small side spur twig
		var spur_y := h * rng.randf_range(0.45, 0.72)
		var sp0 := off + lean * (spur_y / h) + Vector3(0.0, spur_y, 0.0)
		var sp1 := sp0 + Vector3(cos(ang + 0.9) * 0.22, 0.28, sin(ang + 0.9) * 0.22)
		Lib.append_tube(st_b, sp0, sp1, 0.022, 0.006, 3)
		if st_f != null:
			var leaf_n := 3 if mode == 1 else 4
			for li in range(leaf_n):
				var ly := lerpf(0.32, h * 0.88, float(li) / float(leaf_n))
				var la := ang + float(li) * 2.1
				var lp := off + lean * (ly / h) + Vector3(0.0, ly, 0.0)
				var d := Vector3(cos(la), 0.22, sin(la)).normalized()
				var s := Vector3(-d.z, 0.0, d.x).normalized()
				var p1 := lp + d * 0.18 + s * 0.09
				var p2 := lp + d * 0.18 - s * 0.09
				var tip := lp + d * 0.32 - Vector3(0.0, 0.05, 0.0)
				Lib.add_tri(st_f, lp, p1, tip, Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(0.5, 1.0), Vector3.UP)
				Lib.add_tri(st_f, lp, tip, p2, Vector2(0.5, 0.0), Vector2(0.5, 1.0), Vector2(1.0, 0.5), Vector3.UP)
		if st_p != null:
			var bp := off + lean * 0.78 + Vector3(cos(ang) * 0.08, h * 0.78, sin(ang) * 0.08)
			Lib.append_star_blossom(st_p, null, bp, Vector3(cos(ang), 0.6, sin(ang)).normalized(), 0.10, 4)
