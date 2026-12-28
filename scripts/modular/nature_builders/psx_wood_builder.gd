@tool
extends Object
class_name PsxWoodBuilder

# All 24 Low-Poly PSX Tree Stumps, Snags, Fallen Logs, Hollow Logs & Branches (Reference Image 5)
# Strict poly budget: <= 120 tris for small stumps/twigs, <= 250 tris for flared stumps & hollow logs.

const Lib := preload("res://scripts/modular/nature_builders/psx_nature_primitives.gd")


static func get_entries() -> Dictionary:
	return {
		# Small cut stump posts (Image 5 front-center — 4 tiny variants)
		"stump_post_01":       {"category": "wood", "budget": 120, "solid": true,  "col_r": 0.22, "col_h": 0.36, "label": "Small Cut Stump A"},
		"stump_post_02":       {"category": "wood", "budget": 120, "solid": true,  "col_r": 0.25, "col_h": 0.42, "label": "Small Cut Stump B"},
		"stump_post_hollow":   {"category": "wood", "budget": 120, "solid": true,  "col_r": 0.24, "col_h": 0.40, "label": "Small Hollow Stump"},
		"stump_post_tall":     {"category": "wood", "budget": 120, "solid": true,  "col_r": 0.24, "col_h": 0.88, "label": "Tall Slender Stump"},
		# Medium flared-root tree stumps (Image 5 mid-row — 4 variants)
		"stump_med_01":        {"category": "wood", "budget": 250, "solid": true,  "col_r": 0.46, "col_h": 0.62, "label": "Medium Root Stump A"},
		"stump_med_02":        {"category": "wood", "budget": 250, "solid": true,  "col_r": 0.52, "col_h": 0.72, "label": "Medium Root Stump B"},
		"stump_med_hollow":    {"category": "wood", "budget": 250, "solid": true,  "col_r": 0.52, "col_h": 0.72, "label": "Medium Hollow Stump"},
		"stump_med_tall":      {"category": "wood", "budget": 250, "solid": true,  "col_r": 0.42, "col_h": 1.38, "label": "Medium Snag Stump"},
		# Large flared-root tree stumps (Image 5 back-row — 4 variants)
		"stump_large_01":      {"category": "wood", "budget": 250, "solid": true,  "col_r": 0.72, "col_h": 0.85, "label": "Large Root Stump A"},
		"stump_large_02":      {"category": "wood", "budget": 250, "solid": true,  "col_r": 0.78, "col_h": 0.96, "label": "Large Root Stump B"},
		"stump_large_hollow":  {"category": "wood", "budget": 250, "solid": true,  "col_r": 0.78, "col_h": 0.96, "label": "Large Hollow Stump"},
		"stump_large_tall":    {"category": "wood", "budget": 250, "solid": true,  "col_r": 0.68, "col_h": 2.05, "label": "Large Snag Stump"},
		# Fallen logs (Image 5 left & right — 6 variants)
		"log_med_plain":       {"category": "wood", "budget": 250, "solid": true,  "col_box": Vector3(2.4, 0.48, 0.48), "label": "Medium Fallen Log"},
		"log_med_branched":    {"category": "wood", "budget": 250, "solid": true,  "col_box": Vector3(2.5, 0.52, 0.52), "label": "Medium Branched Log"},
		"log_med_hollow":      {"category": "wood", "budget": 250, "solid": true,  "col_box": Vector3(2.5, 0.50, 0.50), "label": "Medium Hollow Log"},
		"log_large_plain":     {"category": "wood", "budget": 250, "solid": true,  "col_box": Vector3(3.6, 0.82, 0.82), "label": "Large Fallen Log"},
		"log_large_branched":  {"category": "wood", "budget": 250, "solid": true,  "col_box": Vector3(3.7, 0.84, 0.84), "label": "Large Branched Log"},
		"log_large_hollow":    {"category": "wood", "budget": 250, "solid": true,  "col_box": Vector3(3.7, 0.84, 0.84), "label": "Large Hollow Log"},
		# Fallen twigs & branches (Image 5 bottom — 6 variants)
		"branch_twig_bare":    {"category": "wood", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Small Bare Twig"},
		"branch_twig_leafy":   {"category": "wood", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Small Leafy Twig"},
		"branch_med_bare":     {"category": "wood", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Medium Bare Branch"},
		"branch_large_bare":   {"category": "wood", "budget": 120, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Large Bare Branch"},
		"branch_med_leafy":    {"category": "wood", "budget": 250, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Medium Leafy Branch"},
		"branch_large_leafy":  {"category": "wood", "budget": 250, "solid": false, "col_r": 0.0, "col_h": 0.0, "label": "Large Leafy Branch"},
	}


static func build(asset_id: String, buckets: Dictionary) -> void:
	match asset_id:
		"stump_post_01":      _build_post_stump(buckets, 0.22, 0.36, false)
		"stump_post_02":      _build_post_stump(buckets, 0.26, 0.44, false)
		"stump_post_hollow":  _build_post_stump(buckets, 0.24, 0.40, true)
		"stump_post_tall":    _build_post_stump(buckets, 0.23, 0.86, false)
		"stump_med_01":       _build_flared_stump(buckets, 0.72, 0.56, 5, false, false, 11)
		"stump_med_02":       _build_flared_stump(buckets, 0.80, 0.68, 5, false, false, 23)
		"stump_med_hollow":   _build_flared_stump(buckets, 0.80, 0.70, 5, true,  false, 37)
		"stump_med_tall":     _build_flared_stump(buckets, 0.74, 1.38, 5, false, true,  51)
		"stump_large_01":     _build_flared_stump(buckets, 1.12, 0.78, 6, false, false, 67)
		"stump_large_02":     _build_flared_stump(buckets, 1.22, 0.92, 6, false, false, 83)
		"stump_large_hollow": _build_flared_stump(buckets, 1.22, 0.94, 6, true,  false, 97)
		"stump_large_tall":   _build_flared_stump(buckets, 1.14, 2.08, 6, false, true,  113)
		"log_med_plain":      _build_log(buckets, 2.4, 0.25, 0, 17)
		"log_med_branched":   _build_log(buckets, 2.5, 0.26, 1, 29)
		"log_med_hollow":     _build_log(buckets, 2.5, 0.26, 2, 43)
		"log_large_plain":    _build_log(buckets, 3.6, 0.42, 0, 59)
		"log_large_branched": _build_log(buckets, 3.7, 0.43, 1, 71)
		"log_large_hollow":   _build_log(buckets, 3.7, 0.44, 2, 89)
		"branch_twig_bare":   _build_branch(buckets, 0.95, 0.036, false, false, 13)
		"branch_twig_leafy":  _build_branch(buckets, 1.05, 0.042, false, true,  27)
		"branch_med_bare":    _build_branch(buckets, 1.85, 0.075, false, false, 41)
		"branch_large_bare":  _build_branch(buckets, 2.45, 0.115, true,  false, 53)
		"branch_med_leafy":   _build_branch(buckets, 1.95, 0.088, false, true,  67)
		"branch_large_leafy": _build_branch(buckets, 2.55, 0.112, true,  true,  81)


static func _build_post_stump(buckets: Dictionary, rad: float, h: float, hollow: bool) -> void:
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	if hollow:
		var st_in: SurfaceTool = Lib.get_bucket(buckets, "bark_hollow_in")
		var st_hw: SurfaceTool = Lib.get_bucket(buckets, "heartwood")
		Lib.append_hollow_tube(st_b, st_in, st_hw, Vector3(0.0, -0.06, 0.0), Vector3(0.0, h, 0.0), rad * 1.15, rad * 0.88, 0.28, 6, false, true, -1, true, 19)
		# Dark flat inner floor
		Lib.append_tube(st_in, Vector3(0.0, 0.02, 0.0), Vector3(0.0, 0.08, 0.0), rad * 0.62, rad * 0.62, 6, false, true)
	else:
		var st_hw: SurfaceTool = Lib.get_bucket(buckets, "heartwood")
		Lib.append_tube(st_b, Vector3(0.0, -0.06, 0.0), Vector3(0.0, h, 0.0), rad * 1.18, rad * 0.84, 6, false, true, null, st_hw)


static func _build_flared_stump(buckets: Dictionary, sc: float, h: float, root_count: int, hollow: bool, snag: bool, seed_val: int) -> void:
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	var st_hw: SurfaceTool = Lib.get_bucket(buckets, "heartwood")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var r_bot := 0.56 * sc
	var r_top := 0.36 * sc

	if hollow:
		var st_in: SurfaceTool = Lib.get_bucket(buckets, "bark_hollow_in")
		Lib.append_hollow_tube(st_b, st_in, st_hw, Vector3(0.0, -0.08, 0.0), Vector3(0.0, h, 0.0), r_bot, r_top, 0.24, 6, false, true, -1, true, seed_val)
		Lib.append_tube(st_in, Vector3(0.0, 0.02, 0.0), Vector3(0.0, 0.10, 0.0), r_bot * 0.72, r_bot * 0.72, 6, false, true)
	elif snag:
		# Tall broken snag trunk + jagged splintered peak collar (matches Image 5 back-right tall stumps!)
		Lib.append_tube(st_b, Vector3(0.0, -0.08, 0.0), Vector3(0.0, h * 0.88, 0.0), r_bot, r_top * 0.86, 6, false, true, null, st_hw)
		for s in range(3):
			var a := (float(s) / 3.0) * TAU + rng.randf_range(-0.3, 0.3)
			var base := Vector3(cos(a) * r_top * 0.68, h * 0.76, sin(a) * r_top * 0.68)
			var tip := Vector3(cos(a) * r_top * 0.76, h * rng.randf_range(1.00, 1.12), sin(a) * r_top * 0.76)
			Lib.append_tube(st_b, base, tip, r_top * 0.30, 0.015, 3)
	else:
		Lib.append_tube(st_b, Vector3(0.0, -0.08, 0.0), Vector3(0.0, h, 0.0), r_bot, r_top, 6, false, true, null, st_hw)

	# Radiating angular buttress root fins hugging the ground (Image 5 signature silhouette!)
	for i in range(root_count):
		var ang := (float(i) / float(root_count)) * TAU + rng.randf_range(-0.24, 0.24)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var r_len := sc * rng.randf_range(0.98, 1.32)
		var r_start := dir * (r_bot * 0.56) + Vector3(0.0, minf(h * 0.56, 0.42 * sc), 0.0)
		var r_mid := dir * (r_len * 0.62) + Vector3(0.0, 0.14 * sc, 0.0)
		var r_tip := dir * r_len + Vector3(0.0, -0.06, 0.0)
		Lib.append_tube(st_b, r_start, r_mid, 0.20 * sc, 0.12 * sc, 4)
		Lib.append_tube(st_b, r_mid, r_tip, 0.12 * sc, 0.015, 3)


static func _build_log(buckets: Dictionary, length: float, rad: float, mode: int, seed_val: int) -> void:
	# mode: 0=plain, 1=branched, 2=hollow with side knot hole (Image 5 left & right!)
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	var st_hw: SurfaceTool = Lib.get_bucket(buckets, "heartwood")
	var half_l := length * 0.5
	var y_c := rad * 0.86
	var p_a := Vector3(-half_l, y_c, 0.0)
	var p_b := Vector3(half_l, y_c, 0.0)

	if mode == 2:
		var st_in: SurfaceTool = Lib.get_bucket(buckets, "bark_hollow_in")
		Lib.append_hollow_tube(st_b, st_in, st_hw, p_a, p_b, rad, rad * 0.94, 0.22, 6, true, true, 1, false, seed_val)
	else:
		Lib.append_tube(st_b, p_a, p_b, rad, rad * 0.92, 6, true, true, st_hw, st_hw)
		if mode == 1:
			# Two stubby broken branch snags sticking out of the trunk
			var b1_a := Vector3(-half_l * 0.15, y_c + rad * 0.4, rad * 0.35)
			var b1_b := b1_a + Vector3(0.32 * length * 0.45, rad * 1.15, rad * 1.25)
			Lib.append_tube(st_b, b1_a, b1_b, rad * 0.34, rad * 0.10, 4, false, true, null, st_hw)
			var b2_a := Vector3(half_l * 0.30, y_c + rad * 0.2, -rad * 0.40)
			var b2_b := b2_a + Vector3(-0.22 * length * 0.40, rad * 0.82, -rad * 1.10)
			Lib.append_tube(st_b, b2_a, b2_b, rad * 0.28, rad * 0.08, 4, false, true, null, st_hw)


static func _build_branch(buckets: Dictionary, length: float, rad: float, forked: bool, leafy: bool, seed_val: int) -> void:
	# Fallen branches & twigs lying on the ground (Image 5 bottom)
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	var st_hw: SurfaceTool = Lib.get_bucket(buckets, "heartwood")
	var half_l := length * 0.5
	var y_c := maxf(0.05, rad * 0.90)
	var p0 := Vector3(-half_l, y_c, 0.0)
	var p1 := Vector3(-half_l * 0.08, y_c + 0.03, 0.08 * length)
	var p2 := Vector3(half_l, y_c * 0.85, -0.05 * length)
	Lib.append_tube(st_b, p0, p1, rad, rad * 0.72, 4, true, false, st_hw, null)
	Lib.append_tube(st_b, p1, p2, rad * 0.72, rad * 0.16, 4)

	# Main side fork
	var f1 := p1 + Vector3(0.36 * length, 0.06, 0.32 * length)
	Lib.append_tube(st_b, p1, f1, rad * 0.56, rad * 0.12, 4)
	if forked:
		var f2 := p1.lerp(p2, 0.35) + Vector3(0.28 * length, 0.08, -0.34 * length)
		Lib.append_tube(st_b, p1.lerp(p2, 0.35), f2, rad * 0.44, rad * 0.10, 3)

	if leafy:
		var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_broad")
		var r_main := clampf(length * 0.22, 0.16, 0.46)
		Lib.append_lobe(st_f, p2 + Vector3(0.04, r_main * 0.42, 0.0), Vector3(r_main * 1.15, r_main * 0.72, r_main * 0.95), 5, seed_val, 0.14, 0.0)
		Lib.append_lobe(st_f, f1 + Vector3(0.0, r_main * 0.34, 0.04), Vector3(r_main * 0.82, r_main * 0.58, r_main * 0.78), 5, seed_val + 17, 0.14, 0.0)
		if forked:
			Lib.append_lobe(st_f, p1.lerp(p2, 0.45) + Vector3(0.24 * length, r_main * 0.42, -0.28 * length), Vector3(r_main * 0.74, r_main * 0.56, r_main * 0.72), 5, seed_val + 31, 0.14, 0.0)
