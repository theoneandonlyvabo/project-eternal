@tool
extends Object
class_name PsxTreeBuilder

# All 34 Low-Poly PSX Tree & Sapling Assets (Reference Images 2 & 3)
# Strict poly budget: <= 250 tris for full trees, <= 120 tris for saplings.

const Lib := preload("res://scripts/modular/nature_builders/psx_nature_primitives.gd")


static func get_entries() -> Dictionary:
	return {
		# Tall stacked multi-lobe broadleaf trees (Image 2 back)
		"tree_cluster_tall_01": {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.48, "col_h": 5.5, "label": "Tall Clustered Oak A"},
		"tree_cluster_tall_02": {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.56, "col_h": 6.0, "label": "Giant Clustered Oak B"},
		# Dead / bare branching trees (Image 2)
		"tree_dead_tall":       {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.42, "col_h": 5.2, "label": "Tall Dead Tree"},
		"tree_dead_gnarled":    {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.50, "col_h": 4.4, "label": "Gnarled Dead Tree"},
		"tree_dead_med":        {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.30, "col_h": 3.2, "label": "Medium Dead Tree"},
		"tree_dead_small":      {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.22, "col_h": 2.4, "label": "Small Dead Tree"},
		"tree_dead_forked":     {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.36, "col_h": 3.4, "label": "Forked Dead Tree"},
		# Spreading 3-lobe broadleaf trees (Image 2 mid & left)
		"tree_broadleaf_med_01":   {"category": "trees", "budget": 250, "solid": true, "col_r": 0.36, "col_h": 4.0, "label": "Broadleaf Tree Med A"},
		"tree_broadleaf_med_02":   {"category": "trees", "budget": 250, "solid": true, "col_r": 0.44, "col_h": 4.6, "label": "Broadleaf Tree Large"},
		"tree_broadleaf_med_03":   {"category": "trees", "budget": 250, "solid": true, "col_r": 0.46, "col_h": 4.8, "label": "Deep Broadleaf Tree"},
		"tree_broadleaf_small_01": {"category": "trees", "budget": 250, "solid": true, "col_r": 0.26, "col_h": 2.8, "label": "Broadleaf Tree Small A"},
		"tree_broadleaf_small_02": {"category": "trees", "budget": 250, "solid": true, "col_r": 0.28, "col_h": 3.0, "label": "Broadleaf Tree Small B"},
		# Twin-fork Y-trunk broadleaf trees (Image 2 front-right)
		"tree_forked_01":       {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.38, "col_h": 3.8, "label": "Forked Trunk Tree A"},
		"tree_forked_02":       {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.42, "col_h": 4.2, "label": "Forked Trunk Tree B"},
		# White-striped Birch trees (Image 2 bottom-left)
		"tree_birch_01":        {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.24, "col_h": 4.2, "label": "Pale Birch Tree"},
		"tree_birch_dead":      {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.22, "col_h": 3.6, "label": "Bare Birch Tree"},
		# Saplings (Image 2 bottom-right — small prop budget <= 120 tris!)
		"sapling_bare_01":      {"category": "trees", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Tiny Bare Sapling"},
		"sapling_bare_02":      {"category": "trees", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Small Forked Sapling"},
		"sapling_bare_03":      {"category": "trees", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Medium Bare Sapling"},
		"sapling_round":        {"category": "trees", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Round Leaf Sapling"},
		"sapling_spire":        {"category": "trees", "budget": 120, "solid": false, "col_r": 0.0,  "col_h": 0.0, "label": "Spire Leaf Sapling"},
		"sapling_young_01":     {"category": "trees", "budget": 120, "solid": false, "col_r": 0.14, "col_h": 1.6, "label": "Young Broadleaf Sapling A"},
		"sapling_young_02":     {"category": "trees", "budget": 120, "solid": false, "col_r": 0.16, "col_h": 1.8, "label": "Young Broadleaf Sapling B"},
		# Tiered Conical Pine / Spruce trees (Image 3 front/left — 6 sizes)
		"pine_small_01":        {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.24, "col_h": 2.4, "label": "Small Narrow Pine"},
		"pine_small_02":        {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.28, "col_h": 2.2, "label": "Small Squat Pine"},
		"pine_med_01":          {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.36, "col_h": 3.8, "label": "Medium Wide Pine"},
		"pine_med_02":          {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.34, "col_h": 4.2, "label": "Medium Slender Pine"},
		"pine_large_01":        {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.46, "col_h": 5.6, "label": "Tall 4-Tier Pine"},
		"pine_large_02":        {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.50, "col_h": 6.2, "label": "Broad 5-Tier Pine"},
		# Rugged Spiky-Crown Trees (Image 3 back-center)
		"tree_rugged_med":      {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.32, "col_h": 4.8, "label": "Rugged Canopy Tree Med"},
		"tree_rugged_tall":     {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.44, "col_h": 6.4, "label": "Rugged Canopy Tree Tall"},
		# Drooping Frond-Bough Conifer/Fir Trees (Image 3 right — 3 sizes)
		"tree_frond_small":     {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.22, "col_h": 2.4, "label": "Small Frond Conifer"},
		"tree_frond_med":       {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.30, "col_h": 3.8, "label": "Medium Frond Conifer"},
		"tree_frond_tall":      {"category": "trees", "budget": 250, "solid": true,  "col_r": 0.38, "col_h": 5.4, "label": "Tall Frond Conifer"},
	}


static func build(asset_id: String, buckets: Dictionary) -> void:
	match asset_id:
		"tree_cluster_tall_01": _build_cluster_tall(buckets, false)
		"tree_cluster_tall_02": _build_cluster_tall(buckets, true)
		"tree_dead_tall":       _build_dead_tall(buckets)
		"tree_dead_gnarled":    _build_dead_gnarled(buckets)
		"tree_dead_med":        _build_dead_med(buckets, 1.0, 21)
		"tree_dead_small":      _build_dead_med(buckets, 0.68, 37)
		"tree_dead_forked":     _build_dead_forked(buckets)
		"tree_broadleaf_med_01":   _build_broadleaf_three(buckets, 1.0, "foliage_broad", 11)
		"tree_broadleaf_med_02":   _build_broadleaf_three(buckets, 1.28, "foliage_broad", 23)
		"tree_broadleaf_med_03":   _build_broadleaf_three(buckets, 1.32, "foliage_broad_deep", 41)
		"tree_broadleaf_small_01": _build_broadleaf_three(buckets, 0.68, "foliage_broad", 53)
		"tree_broadleaf_small_02": _build_broadleaf_three(buckets, 0.76, "foliage_broad", 71)
		"tree_forked_01":       _build_forked_tree(buckets, 1.0, 17)
		"tree_forked_02":       _build_forked_tree(buckets, 1.16, 29)
		"tree_birch_01":        _build_birch(buckets, true)
		"tree_birch_dead":      _build_birch(buckets, false)
		"sapling_bare_01":      _build_sapling_bare(buckets, 0.65, 1)
		"sapling_bare_02":      _build_sapling_bare(buckets, 0.95, 2)
		"sapling_bare_03":      _build_sapling_bare(buckets, 1.45, 3)
		"sapling_round":        _build_sapling_leaf(buckets, false)
		"sapling_spire":        _build_sapling_leaf(buckets, true)
		"sapling_young_01":     _build_sapling_young(buckets, 1.0, 13)
		"sapling_young_02":     _build_sapling_young(buckets, 1.15, 31)
		"pine_small_01":        _build_pine(buckets, 2, 2.6, 0.85, 5, 11)
		"pine_small_02":        _build_pine(buckets, 2, 2.3, 1.12, 6, 19)
		"pine_med_01":          _build_pine(buckets, 3, 4.1, 1.72, 6, 29)
		"pine_med_02":          _build_pine(buckets, 3, 4.5, 1.42, 6, 37)
		"pine_large_01":        _build_pine(buckets, 4, 6.2, 2.18, 6, 47)
		"pine_large_02":        _build_pine(buckets, 5, 6.9, 2.48, 6, 61)
		"tree_rugged_med":      _build_rugged_tree(buckets, false)
		"tree_rugged_tall":     _build_rugged_tree(buckets, true)
		"tree_frond_small":     _build_frond_tree(buckets, 1)
		"tree_frond_med":       _build_frond_tree(buckets, 2)
		"tree_frond_tall":      _build_frond_tree(buckets, 3)


static func _build_cluster_tall(buckets: Dictionary, giant: bool) -> void:
	# Conical stack of rounded faceted foliage globes (Image 2 back-center pair)
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_oak")
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_broad")
	var s := 1.18 if giant else 1.0
	# Central tapered trunk + 2 short lower limbs
	Lib.append_tube(st_b, Vector3(0.0, -0.20, 0.0), Vector3(0.0, 5.2 * s, 0.0), 0.42 * s, 0.14 * s, 5)
	Lib.append_tube(st_b, Vector3(0.0, 2.3 * s, 0.0), Vector3(1.1 * s, 3.2 * s, 0.4 * s), 0.16 * s, 0.07 * s, 4)
	Lib.append_tube(st_b, Vector3(0.0, 2.6 * s, 0.0), Vector3(-1.0 * s, 3.4 * s, -0.5 * s), 0.16 * s, 0.07 * s, 4)

	# 8-9 tightly packed pyramidal clustered globes (matches Image 2 back-center pair!)
	var lobes: Array = [
		[Vector3(0.92, 2.85, 0.52),  Vector3(1.24, 1.08, 1.20)],
		[Vector3(-0.92, 2.95, 0.56), Vector3(1.22, 1.06, 1.18)],
		[Vector3(0.08, 2.85, -0.96), Vector3(1.28, 1.10, 1.22)],
		[Vector3(-0.74, 4.25, -0.44),Vector3(1.16, 1.02, 1.12)],
		[Vector3(0.80, 4.35, -0.36), Vector3(1.14, 1.00, 1.10)],
		[Vector3(0.04, 4.15, 0.82),  Vector3(1.18, 1.04, 1.14)],
		[Vector3(0.38, 5.45, 0.20),  Vector3(1.02, 0.94, 0.98)],
		[Vector3(-0.40, 5.55, -0.18),Vector3(0.98, 0.92, 0.96)],
		[Vector3(0.0, 6.45, 0.0),    Vector3(0.96, 1.04, 0.94)],
	]
	var max_l := 9 if giant else 8
	for i in range(max_l):
		var c: Vector3 = (lobes[i][0] as Vector3) * s
		var r: Vector3 = (lobes[i][1] as Vector3) * (s * (1.08 if giant else 0.98))
		Lib.append_lobe(st_f, c, r, 5, 101 + i * 17 + (50 if giant else 0), 0.08, 0.0)


static func _build_dead_tall(buckets: Dictionary) -> void:
	# Tall multi-tiered leafless skeleton tree (Image 2 back-left)
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	Lib.append_tube(st_b, Vector3(0.0, -0.2, 0.0), Vector3(0.08, 3.2, -0.04), 0.34, 0.18, 5)
	Lib.append_tube(st_b, Vector3(0.08, 3.1, -0.04), Vector3(-0.04, 6.4, 0.06), 0.18, 0.03, 4)
	var limbs: Array = [
		[Vector3(0.04, 2.0, 0.0),  Vector3(1.75, 3.0, 0.75),   0.11, 0.02],
		[Vector3(0.04, 2.2, 0.0),  Vector3(-1.65, 3.3, 0.55),  0.11, 0.02],
		[Vector3(0.06, 2.5, 0.0),  Vector3(0.25, 3.6, -1.75),  0.10, 0.02],
		[Vector3(0.05, 3.5, 0.0),  Vector3(1.35, 4.7, -0.85),  0.09, 0.02],
		[Vector3(0.05, 3.7, 0.0),  Vector3(-1.30, 4.9, -0.70), 0.09, 0.02],
		[Vector3(0.02, 4.2, 0.0),  Vector3(0.30, 5.4, 1.35),   0.08, 0.02],
		[Vector3(0.00, 5.0, 0.03), Vector3(0.85, 6.2, 0.35),   0.06, 0.015],
		[Vector3(0.00, 5.1, 0.03), Vector3(-0.80, 6.3, -0.30), 0.06, 0.015],
	]
	for l in limbs:
		var a: Vector3 = l[0]; var b: Vector3 = l[1]
		Lib.append_tube(st_b, a, b, float(l[2]), float(l[3]), 4)
		# Crisp secondary fork twig on each main limb
		var mid := a.lerp(b, 0.52)
		var side := Vector3(-(b.z - a.z), 0.85, b.x - a.x).normalized() * 0.82
		Lib.append_tube(st_b, mid, mid + side, float(l[2]) * 0.55, 0.012, 3)


static func _build_dead_gnarled(buckets: Dictionary) -> void:
	# Gnarled dark dead tree with flared root buttresses & jagged spreading branches (Image 2 mid-center)
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_gnarled")
	Lib.append_tube(st_b, Vector3(0.0, -0.15, 0.0), Vector3(0.14, 2.45, -0.08), 0.44, 0.24, 5)
	# 4 dramatic flared roots
	for i in range(4):
		var ang := (float(i) / 4.0) * TAU + 0.35
		var d := Vector3(cos(ang), 0.0, sin(ang))
		Lib.append_tube(st_b, Vector3(0.0, 0.65, 0.0), d * 1.12 + Vector3(0.0, -0.14, 0.0), 0.18, 0.04, 4)
	# 4 crooked main limbs + sharp upward sub-twigs
	var boughs: Array = [
		[Vector3(0.14, 2.35, -0.08), Vector3(1.65, 3.75, 0.62),  Vector3(2.35, 4.65, 0.95)],
		[Vector3(0.14, 2.35, -0.08), Vector3(-1.55, 3.65, 0.80), Vector3(-2.15, 4.70, 1.15)],
		[Vector3(0.14, 2.35, -0.08), Vector3(-0.30, 3.85, -1.45),Vector3(-0.45, 4.85, -2.05)],
		[Vector3(0.14, 2.40, -0.08), Vector3(0.75, 3.95, -0.95), Vector3(1.15, 4.95, -1.30)],
	]
	for b in boughs:
		var p0: Vector3 = b[0]; var p1: Vector3 = b[1]; var p2: Vector3 = b[2]
		Lib.append_tube(st_b, p0, p1, 0.15, 0.08, 4)
		Lib.append_tube(st_b, p1, p2, 0.08, 0.018, 3)
		var twig_dir := Vector3(-(p1.z - p0.z), 0.95, p1.x - p0.x).normalized() * 0.95
		Lib.append_tube(st_b, p1, p1 + twig_dir, 0.06, 0.015, 3)


static func _build_dead_med(buckets: Dictionary, sc: float, seed_val: int) -> void:
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var top := Vector3(rng.randf_range(-0.18, 0.18), 1.9, rng.randf_range(-0.15, 0.15)) * sc
	Lib.append_tube(st_b, Vector3(0.0, -0.14, 0.0), top, 0.24 * sc, 0.13 * sc, 5)
	var dirs := [Vector3(1.25, 1.55, 0.42), Vector3(-1.18, 1.48, 0.65), Vector3(0.12, 1.62, -1.20)]
	for d_raw in dirs:
		var d: Vector3 = (d_raw as Vector3) * sc
		var mid := top + d * 0.56
		var tip := top + d + Vector3(0.0, 0.35 * sc, 0.0)
		Lib.append_tube(st_b, top, mid, 0.10 * sc, 0.055 * sc, 4)
		Lib.append_tube(st_b, mid, tip, 0.055 * sc, 0.012 * sc, 3)
		var fork := Vector3(-d.z, absf(d.y) * 0.72, d.x).normalized() * (0.85 * sc)
		Lib.append_tube(st_b, mid, mid + fork, 0.045 * sc, 0.01 * sc, 3)


static func _build_dead_forked(buckets: Dictionary) -> void:
	# Bare Y-forked double-trunk dead tree (Image 2 bottom center-left)
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	Lib.append_tube(st_b, Vector3(0.0, -0.15, 0.0), Vector3(0.0, 0.55, 0.0), 0.34, 0.26, 5)
	for side_x: float in [-1.0, 1.0]:
		var fork_top := Vector3(side_x * 0.88, 2.35, side_x * 0.14)
		Lib.append_tube(st_b, Vector3(0.0, 0.48, 0.0), fork_top, 0.16, 0.09, 4)
		for k in range(3):
			var ang := (float(k) - 1.0) * 1.1 + (0.3 if side_x > 0.0 else -0.3)
			var tip := fork_top + Vector3(side_x * 0.65 + cos(ang) * 0.55, 1.35 + (k % 2) * 0.25, sin(ang) * 0.85)
			Lib.append_tube(st_b, fork_top, tip, 0.065, 0.014, 3)


static func _build_broadleaf_three(buckets: Dictionary, sc: float, fol_mat: String, seed_val: int) -> void:
	# Classic 3-lobe spreading broadleaf tree (Image 2 left & center & right)
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_oak")
	var st_f: SurfaceTool = Lib.get_bucket(buckets, fol_mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lean := Vector3(rng.randf_range(-0.18, 0.18), 0.0, rng.randf_range(-0.14, 0.14)) * sc
	var fork_p := Vector3(0.0, 2.25 * sc, 0.0) + lean
	Lib.append_tube(st_b, Vector3(0.0, -0.18, 0.0), fork_p, 0.34 * sc, 0.20 * sc, 5)
	var centers: Array[Vector3] = [
		fork_p + Vector3(1.18, 1.35, 0.52) * sc,
		fork_p + Vector3(-1.12, 1.48, 0.64) * sc,
		fork_p + Vector3(0.06, 1.85, -1.05) * sc,
	]
	var rads: Array[Vector3] = [
		Vector3(1.38, 1.12, 1.32) * sc,
		Vector3(1.32, 1.16, 1.28) * sc,
		Vector3(1.48, 1.22, 1.40) * sc,
	]
	for i in range(3):
		Lib.append_tube(st_b, fork_p - Vector3(0.0, 0.15 * sc, 0.0), centers[i] - Vector3(0.0, 0.45 * sc, 0.0), 0.14 * sc, 0.06 * sc, 4)
		Lib.append_lobe(st_f, centers[i], rads[i], 6, seed_val + i * 29, 0.14, 0.0)


static func _build_forked_tree(buckets: Dictionary, sc: float, seed_val: int) -> void:
	# Twin Y-fork trunk topped by 2 bold asymmetrical rounded faceted lobes (Image 2 front-right)
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_broad")
	Lib.append_tube(st_b, Vector3(0.0, -0.18, 0.0), Vector3(0.0, 0.52 * sc, 0.0), 0.34 * sc, 0.26 * sc, 5)
	var left_tip := Vector3(-0.95, 2.95, 0.18) * sc
	var right_tip := Vector3(1.02, 3.20, -0.16) * sc
	Lib.append_tube(st_b, Vector3(0.0, 0.45 * sc, 0.0), left_tip, 0.17 * sc, 0.09 * sc, 5)
	Lib.append_tube(st_b, Vector3(0.0, 0.45 * sc, 0.0), right_tip, 0.17 * sc, 0.09 * sc, 5)
	Lib.append_lobe(st_f, left_tip + Vector3(-0.12, 0.85, 0.05) * sc, Vector3(1.38, 1.32, 1.30) * sc, 6, seed_val + 7, 0.14, 0.0)
	Lib.append_lobe(st_f, right_tip + Vector3(0.14, 0.92, -0.05) * sc, Vector3(1.44, 1.38, 1.34) * sc, 6, seed_val + 19, 0.14, 0.0)


static func _build_birch(buckets: Dictionary, leafy: bool) -> void:
	# Signature white birch with dark horizontal bark stripes (Image 2 bottom-left)
	var st_w: SurfaceTool = Lib.get_bucket(buckets, "bark_birch_white")
	var st_k: SurfaceTool = Lib.get_bucket(buckets, "bark_birch_stripe")
	# Segmented trunk alternating dark foot + white birch bark + 3 dark horizontal bark rings
	var y_stops := [-0.14, 0.28, 0.95, 1.12, 1.82, 1.98, 2.75, 2.90, 3.85]
	var is_dark := [true,  false, true, false, true, false, true, false]
	for i in range(is_dark.size()):
		var y0: float = y_stops[i]
		var y1: float = y_stops[i + 1]
		var r0 := lerpf(0.24, 0.07, clampf((y0 + 0.14) / 4.0, 0.0, 1.0))
		var r1 := lerpf(0.24, 0.07, clampf((y1 + 0.14) / 4.0, 0.0, 1.0))
		var dst := st_k if bool(is_dark[i]) else st_w
		Lib.append_tube(dst, Vector3(0.0, y0, 0.0), Vector3(0.0, y1, 0.0), r0, r1, 5)

	# Upper slender white birch limbs
	var branches := [
		[Vector3(0.0, 2.1, 0.0), Vector3(-0.75, 3.25, 0.32), 0.07, 0.02],
		[Vector3(0.0, 2.5, 0.0), Vector3(0.78, 3.65, -0.26), 0.065, 0.02],
		[Vector3(0.0, 3.0, 0.0), Vector3(-0.22, 4.35, -0.45), 0.055, 0.015],
	]
	for br in branches:
		Lib.append_tube(st_w, br[0], br[1], float(br[2]), float(br[3]), 4)
		if not leafy:
			var a: Vector3 = br[0]; var b: Vector3 = br[1]
			var mid := a.lerp(b, 0.55)
			var twig := Vector3(-(b.z - a.z), 0.72, b.x - a.x).normalized() * 0.62
			Lib.append_tube(st_w, mid, mid + twig, 0.032, 0.01, 3)

	if leafy:
		var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_birch")
		Lib.append_lobe(st_f, Vector3(-0.62, 3.35, 0.28), Vector3(0.92, 0.84, 0.88), 5, 61, 0.14, 0.0)
		Lib.append_lobe(st_f, Vector3(0.58, 3.72, -0.22), Vector3(0.95, 0.88, 0.90), 5, 73, 0.14, 0.0)
		Lib.append_lobe(st_f, Vector3(0.0, 4.48, -0.05),  Vector3(0.88, 1.04, 0.84), 5, 89, 0.14, 0.0)


static func _build_sapling_bare(buckets: Dictionary, h: float, variant: int) -> void:
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	Lib.append_tube(st_b, Vector3(0.0, -0.06, 0.0), Vector3(0.0, h * 0.65, 0.0), 0.055 * h, 0.025 * h, 4)
	Lib.append_tube(st_b, Vector3(0.0, h * 0.55, 0.0), Vector3(0.24 * h, h, 0.10 * h), 0.024 * h, 0.006, 3)
	Lib.append_tube(st_b, Vector3(0.0, h * 0.58, 0.0), Vector3(-0.22 * h, h * 0.96, -0.12 * h), 0.024 * h, 0.006, 3)
	if variant >= 2:
		Lib.append_tube(st_b, Vector3(0.0, h * 0.42, 0.0), Vector3(0.04 * h, h * 0.88, -0.26 * h), 0.022 * h, 0.006, 3)
	if variant >= 3:
		Lib.append_tube(st_b, Vector3(0.12 * h, h * 0.78, 0.05 * h), Vector3(0.36 * h, h * 1.12, -0.06 * h), 0.016 * h, 0.005, 3)


static func _build_sapling_leaf(buckets: Dictionary, spire: bool) -> void:
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_broad")
	Lib.append_tube(st_b, Vector3(0.0, -0.06, 0.0), Vector3(0.0, 0.78, 0.0), 0.055, 0.028, 4)
	if spire:
		Lib.append_lobe(st_f, Vector3(0.0, 1.24, 0.0), Vector3(0.34, 0.68, 0.34), 5, 19, 0.08, 0.0)
	else:
		Lib.append_lobe(st_f, Vector3(0.0, 0.95, 0.0), Vector3(0.38, 0.36, 0.38), 5, 23, 0.10, 0.0)


static func _build_sapling_young(buckets: Dictionary, sc: float, seed_val: int) -> void:
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_broad")
	Lib.append_tube(st_b, Vector3(0.0, -0.08, 0.0), Vector3(0.0, 1.12 * sc, 0.0), 0.09 * sc, 0.045 * sc, 4)
	Lib.append_tube(st_b, Vector3(0.0, 0.82 * sc, 0.0), Vector3(0.38 * sc, 1.38 * sc, 0.16 * sc), 0.04 * sc, 0.02 * sc, 3)
	Lib.append_tube(st_b, Vector3(0.0, 0.88 * sc, 0.0), Vector3(-0.36 * sc, 1.32 * sc, -0.18 * sc), 0.04 * sc, 0.02 * sc, 3)
	Lib.append_lobe(st_f, Vector3(0.0, 1.62 * sc, 0.0), Vector3(0.46, 0.44, 0.44) * sc, 5, seed_val, 0.12, 0.0)
	Lib.append_lobe(st_f, Vector3(0.42 * sc, 1.36 * sc, 0.18 * sc), Vector3(0.36, 0.32, 0.36) * sc, 5, seed_val + 11, 0.12, 0.0)
	Lib.append_lobe(st_f, Vector3(-0.38 * sc, 1.32 * sc, -0.18 * sc), Vector3(0.35, 0.32, 0.34) * sc, 5, seed_val + 23, 0.12, 0.0)


static func _build_pine(buckets: Dictionary, tiers: int, total_h: float, base_r: float, segs: int, seed_val: int) -> void:
	# Faceted stacked conical pine/spruce (Image 3 left/front — 6 crisp sizes!)
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_oak")
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_pine")
	var trunk_h := total_h * 0.26
	Lib.append_tube(st_b, Vector3(0.0, -0.18, 0.0), Vector3(0.0, trunk_h + 0.55, 0.0), base_r * 0.18, base_r * 0.10, 5)
	var canopy_bot := trunk_h * 0.72
	var canopy_span := total_h - canopy_bot
	for i in range(tiers):
		var t0 := float(i) / float(tiers)
		var t1 := float(i + 1) / float(tiers)
		var y0 := canopy_bot + canopy_span * maxf(0.0, t0 - 0.10)
		var y1 := canopy_bot + canopy_span * minf(1.0, t1 + (0.0 if i == tiers - 1 else 0.06))
		var r0 := base_r * lerpf(1.0, 0.44, t0)
		var r1 := 0.0 if i == tiers - 1 else r0 * 0.34
		var rot := float(i) * (PI / float(segs)) * 0.55 + float(seed_val % 7) * 0.12
		Lib.append_pine_tier(st_f, y0, y1, r0, r1, segs, rot, i == 0)


static func _build_rugged_tree(buckets: Dictionary, tall: bool) -> void:
	# Straight-trunk tree with exposed twigs & jagged spiky foliage balls (Image 3 back-center pair!)
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_warm")
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_broad_deep")
	var s := 1.24 if tall else 1.0
	Lib.append_tube(st_b, Vector3(0.0, -0.20, 0.0), Vector3(0.06, 4.9 * s, -0.04), 0.28 * s, 0.11 * s, 5)
	var clusters: Array = [
		[Vector3(0.04, 5.1, -0.02),  Vector3(1.24, 1.18, 1.24)],
		[Vector3(-1.08, 3.7, 0.34),  Vector3(1.08, 1.04, 1.06)],
		[Vector3(1.04, 3.9, -0.28),  Vector3(1.10, 1.06, 1.08)],
		[Vector3(0.16, 3.5, 1.04),   Vector3(1.06, 1.02, 1.04)],
	]
	if tall:
		clusters.append([Vector3(-0.86, 4.7, -0.76), Vector3(1.08, 1.04, 1.06)])
		clusters.append([Vector3(0.82, 4.9, 0.66),   Vector3(1.04, 1.00, 1.02)])
		clusters.append([Vector3(-0.32, 3.3, -1.00), Vector3(1.00, 0.96, 0.98)])
	for i in range(clusters.size()):
		var c: Vector3 = (clusters[i][0] as Vector3) * s
		var r: Vector3 = (clusters[i][1] as Vector3) * s
		if i > 0:
			var attach_y := clampf(c.y - 0.85 * s, 2.2 * s, 4.5 * s)
			Lib.append_tube(st_b, Vector3(0.03, attach_y, -0.02), c, 0.08 * s, 0.035 * s, 4)
		# Spiky rugged facets (spiky=0.28 -> iconic craggy poly-sphere look from Image 3!)
		Lib.append_lobe(st_f, c, r, 5, 211 + i * 31, 0.10, 0.28)
	# Exposed protruding dry upper twigs (signature detail on Image 3 left rugged tree!)
	Lib.append_tube(st_b, Vector3(0.04, 3.7 * s, 0.0), Vector3(1.38 * s, 4.45 * s, 0.42 * s), 0.045 * s, 0.012, 3)
	Lib.append_tube(st_b, Vector3(0.04, 3.9 * s, 0.0), Vector3(-1.32 * s, 4.52 * s, -0.48 * s), 0.045 * s, 0.012, 3)


static func _build_frond_tree(buckets: Dictionary, tier_count: int) -> void:
	# Pointed-spire trunk with radiating notched drooping bough fronds (Image 3 right — 3 sizes!)
	var st_b: SurfaceTool = Lib.get_bucket(buckets, "bark_oak")
	var st_f: SurfaceTool = Lib.get_bucket(buckets, "foliage_frond")
	var h := 1.45 + float(tier_count) * 1.35
	var r_base := 0.16 + float(tier_count) * 0.08
	# Tapered trunk culminating in exposed sharp spire tip
	Lib.append_tube(st_b, Vector3(0.0, -0.15, 0.0), Vector3(0.0, h, 0.0), r_base, 0.01, 5)
	var frond_tiers := tier_count + 1
	for ti in range(frond_tiers):
		var frac := float(ti) / float(maxi(1, frond_tiers))
		var y := lerpf(h * 0.34, h * 0.82, frac)
		var n_fronds := 4 if ti < frond_tiers - 1 else 3
		var flen := lerpf(1.25 + float(tier_count) * 0.48, 0.68 + float(tier_count) * 0.16, frac)
		var fwid := flen * 0.46
		for fi in range(n_fronds):
			var yaw := (float(fi) / float(n_fronds)) * TAU + float(ti) * 0.85
			Lib.append_notched_frond(st_f, Vector3(0.0, y, 0.0), yaw, flen, fwid, 0.18, 0.56)
