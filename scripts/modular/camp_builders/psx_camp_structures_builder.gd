@tool
extends Object
class_name PsxCampStructuresBuilder

# 13 Low-Poly PSX Camp Palisades, Gates, Fences, Tents & Barricade Wall
# Reference Sheets: 01_BIG_TENT .. 13_WALL
# Strict poly budgets: small/fence <= 120 tris, palisade/tent/wall <= 250 tris, large structures <= 550 tris.

const Lib := preload("res://scripts/modular/camp_builders/psx_camp_primitives.gd")


static func get_entries() -> Dictionary:
	return {
		"big_tent": {
			"category": "structures", "ref_code": "01_BIG_TENT", "budget": 450, "tier": "large",
			"collider": "trimesh", "walkable": true, "enterable": true,
			"footprint": Vector3(3.8, 2.55, 2.7), "label": "Large Timber & Canvas Pavilion Tent",
		},
		"corner_post": {
			"category": "palisades", "ref_code": "02_CORNER_POST", "budget": 250, "tier": "env",
			"collider": "box", "col_box": Vector3(0.95, 2.6, 0.95), "walkable": false, "enterable": false,
			"footprint": Vector3(0.95, 2.65, 0.95), "label": "90-Deg Corner Palisade Cluster",
		},
		"cross_post": {
			"category": "palisades", "ref_code": "03_CROSS_POST", "budget": 250, "tier": "env",
			"collider": "box", "col_box": Vector3(1.15, 2.6, 1.15), "walkable": false, "enterable": false,
			"footprint": Vector3(1.15, 2.68, 1.15), "label": "4-Way Cross Palisade Cluster",
		},
		"fence_1": {
			"category": "palisades", "ref_code": "04_FENCE_1", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(2.25, 1.02, 0.24), "walkable": false, "enterable": false,
			"footprint": Vector3(2.25, 1.02, 0.24), "label": "Rustic Two-Rail Wooden Fence A",
		},
		"fence_2": {
			"category": "palisades", "ref_code": "05_FENCE_2", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(2.25, 1.00, 0.24), "walkable": false, "enterable": false,
			"footprint": Vector3(2.25, 1.00, 0.24), "label": "Rustic Two-Rail Wooden Fence B",
		},
		"gate": {
			"category": "structures", "ref_code": "06_GATE", "budget": 450, "tier": "large",
			"collider": "trimesh", "walkable": false, "enterable": true,
			"footprint": Vector3(3.6, 3.65, 1.45), "label": "Canopied Wooden Palisade Gate Arch",
		},
		"gate_with_doors": {
			"category": "structures", "ref_code": "07_GATE_WITH_DOORS", "budget": 550, "tier": "large",
			"collider": "box", "col_box": Vector3(3.2, 3.3, 0.85), "walkable": false, "enterable": false,
			"footprint": Vector3(3.6, 3.65, 1.45), "label": "Canopied Palisade Gate with Double Doors",
		},
		"low_pillars": {
			"category": "palisades", "ref_code": "08_LOW_PILLARS", "budget": 250, "tier": "env",
			"collider": "box", "col_box": Vector3(2.30, 2.35, 0.42), "walkable": false, "enterable": false,
			"footprint": Vector3(2.30, 2.40, 0.42), "label": "Straight 7-Log Palisade Wall",
		},
		"one_pillar": {
			"category": "palisades", "ref_code": "09_ONE_PILLAR", "budget": 120, "tier": "small",
			"collider": "cylinder", "col_r": 0.17, "col_h": 2.60, "walkable": false, "enterable": false,
			"footprint": Vector3(0.34, 2.70, 0.34), "label": "Single Pointed Palisade Log",
		},
		"pillars_support_1": {
			"category": "palisades", "ref_code": "10_PILLARS_SUPPORT_1", "budget": 250, "tier": "env",
			"collider": "box", "col_box": Vector3(2.45, 2.80, 1.35), "walkable": false, "enterable": false,
			"footprint": Vector3(2.45, 2.90, 1.45), "label": "Braced 7-Log Tall Palisade Wall",
		},
		"pillars_support_2": {
			"category": "palisades", "ref_code": "11_PILLARS_SUPPORT_2", "budget": 250, "tier": "env",
			"collider": "box", "col_box": Vector3(1.05, 2.80, 1.35), "walkable": false, "enterable": false,
			"footprint": Vector3(1.05, 2.90, 1.45), "label": "Braced 3-Log Palisade Segment",
		},
		"tent": {
			"category": "structures", "ref_code": "12_TENT", "budget": 250, "tier": "env",
			"collider": "trimesh", "walkable": false, "enterable": true,
			"footprint": Vector3(2.40, 2.05, 2.65), "label": "Small A-Frame Canvas Camp Tent",
		},
		"wall": {
			"category": "palisades", "ref_code": "13_WALL", "budget": 250, "tier": "env",
			"collider": "box", "col_box": Vector3(2.35, 2.15, 0.85), "walkable": false, "enterable": false,
			"footprint": Vector3(2.35, 2.15, 0.90), "label": "Braced Wooden Plank Barricade Wall",
		},
	}


static func build(asset_id: String, buckets: Dictionary) -> void:
	match asset_id:
		"big_tent":          _build_big_tent(buckets)
		"corner_post":       _build_corner_post(buckets)
		"cross_post":        _build_cross_post(buckets)
		"fence_1":           _build_fence(buckets, true)
		"fence_2":           _build_fence(buckets, false)
		"gate":              _build_gate(buckets, false)
		"gate_with_doors":   _build_gate(buckets, true)
		"low_pillars":       _build_low_pillars(buckets)
		"one_pillar":        _build_one_pillar(buckets)
		"pillars_support_1": _build_pillars_support(buckets, 7, 3)
		"pillars_support_2": _build_pillars_support(buckets, 3, 1)
		"tent":              _build_small_tent(buckets)
		"wall":              _build_wall(buckets)


static func _build_big_tent(buckets: Dictionary) -> void:
	# Open-front timber-framed canvas pavilion matching 01_BIG_TENT (walk-in interior!)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var dark := Lib.get_bucket(buckets, "plank_dark")
	var canvas := Lib.get_bucket(buckets, "tent_canvas")

	var half_w := 1.82
	var half_d := 1.25
	var eave_h := 1.92
	var ridge_h := 2.48

	# 6 vertical timber posts (front-left, front-mid, front-right, back-left, back-mid, back-right)
	var post_xs := [-half_w, 0.0, half_w]
	for px: float in post_xs:
		Lib.add_cylinder(bark, dark, Vector3(px, 0.0, half_d), Vector3(px, eave_h, half_d), 0.085, 0.075, 5, false, true)
		Lib.add_cylinder(bark, dark, Vector3(px, 0.0, -half_d), Vector3(px, eave_h, -half_d), 0.085, 0.075, 5, false, true)

	# Front & back horizontal eave beams + side beams
	Lib.add_beam(dark, Vector3(-half_w - 0.14, eave_h - 0.08, half_d), Vector3(half_w + 0.14, eave_h - 0.08, half_d), 0.11, 0.11, true, true)
	Lib.add_beam(dark, Vector3(-half_w - 0.14, eave_h - 0.08, -half_d), Vector3(half_w + 0.14, eave_h - 0.08, -half_d), 0.11, 0.11, true, true)
	Lib.add_beam(dark, Vector3(-half_w, eave_h - 0.10, -half_d - 0.10), Vector3(-half_w, eave_h - 0.10, half_d + 0.10), 0.10, 0.10, true, true)
	Lib.add_beam(dark, Vector3(half_w, eave_h - 0.10, -half_d - 0.10), Vector3(half_w, eave_h - 0.10, half_d + 0.10), 0.10, 0.10, true, true)

	# Ridge pole running front-to-back across center gable (matching ref central ridge peak!)
	Lib.add_beam(bark, Vector3(0.0, ridge_h, -half_d - 0.18), Vector3(0.0, ridge_h, half_d + 0.18), 0.11, 0.11, true, true)
	# Crossed king-posts / rafters supporting ridge at front & back
	Lib.add_beam(dark, Vector3(-half_w, eave_h, half_d), Vector3(0.0, ridge_h, half_d), 0.08, 0.08)
	Lib.add_beam(dark, Vector3(half_w, eave_h, half_d), Vector3(0.0, ridge_h, half_d), 0.08, 0.08)
	Lib.add_beam(dark, Vector3(-half_w, eave_h, -half_d), Vector3(0.0, ridge_h, -half_d), 0.08, 0.08)
	Lib.add_beam(dark, Vector3(half_w, eave_h, -half_d), Vector3(0.0, ridge_h, -half_d), 0.08, 0.08)

	# Gently sagging peaked canvas tarp roof (left & right pitches, CULL_DISABLED!)
	var r_f := Vector3(0.0, ridge_h + 0.04, half_d + 0.14)
	var r_b := Vector3(0.0, ridge_h + 0.04, -half_d - 0.14)
	var el_f := Vector3(-half_w - 0.14, eave_h + 0.02, half_d + 0.14)
	var el_b := Vector3(-half_w - 0.14, eave_h + 0.02, -half_d - 0.14)
	var er_f := Vector3(half_w + 0.14, eave_h + 0.02, half_d + 0.14)
	var er_b := Vector3(half_w + 0.14, eave_h + 0.02, -half_d - 0.14)
	Lib.add_cloth_sheet(canvas, r_b, r_f, el_f, el_b, Vector3(0.0, -0.09, 0.0), 2, 2, Vector2(2.0, 1.8))
	Lib.add_cloth_sheet(canvas, r_f, r_b, er_b, er_f, Vector3(0.0, -0.09, 0.0), 2, 2, Vector2(2.0, 1.8))

	# Draped left, right & back canvas side walls matching roof canvas (open front!)
	Lib.add_cloth_sheet(
		canvas,
		Vector3(-half_w - 0.05, eave_h - 0.02, -half_d),
		Vector3(-half_w - 0.05, eave_h - 0.02, half_d),
		Vector3(-half_w - 0.14, 0.05, half_d),
		Vector3(-half_w - 0.14, 0.05, -half_d),
		Vector3(0.06, 0.0, 0.0), 2, 1, Vector2(1.8, 1.5)
	)
	Lib.add_cloth_sheet(
		canvas,
		Vector3(half_w + 0.05, eave_h - 0.02, half_d),
		Vector3(half_w + 0.05, eave_h - 0.02, -half_d),
		Vector3(half_w + 0.14, 0.05, -half_d),
		Vector3(half_w + 0.14, 0.05, half_d),
		Vector3(-0.06, 0.0, 0.0), 2, 1, Vector2(1.8, 1.5)
	)
	Lib.add_cloth_sheet(
		canvas,
		Vector3(half_w, eave_h - 0.02, -half_d - 0.05),
		Vector3(-half_w, eave_h - 0.02, -half_d - 0.05),
		Vector3(-half_w, 0.05, -half_d - 0.12),
		Vector3(half_w, 0.05, -half_d - 0.12),
		Vector3(0.0, 0.0, 0.06), 2, 1, Vector2(2.4, 1.5)
	)


static func _build_one_pillar(buckets: Dictionary) -> void:
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")
	Lib.add_pointed_log(bark, tip, Vector3.ZERO, Vector3.UP, 2.32, 0.36, 0.155, 0.142, 6, false, 0.25)


static func _build_corner_post(buckets: Dictionary) -> void:
	# 90-deg L-shaped cluster of 5 pointed vertical logs (02_CORNER_POST)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")
	var positions := [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.30, 0.0, 0.0),
		Vector3(0.58, 0.0, 0.02),
		Vector3(0.0, 0.0, 0.30),
		Vector3(0.02, 0.0, 0.58),
	]
	var heights := [2.36, 2.26, 2.30, 2.24, 2.32]
	for i in range(positions.size()):
		var p: Vector3 = positions[i] - Vector3(0.22, 0.0, 0.22)
		Lib.add_pointed_log(bark, tip, p, Vector3.UP, heights[i], 0.34, 0.155, 0.142, 6, false, float(i) * 0.45)


static func _build_cross_post(buckets: Dictionary) -> void:
	# Dense 4-way cross junction of 9 pointed palisade logs (03_CROSS_POST)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")
	var offsets := [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.30, 0.0, 0.0), Vector3(-0.30, 0.0, 0.0),
		Vector3(0.0, 0.0, 0.30), Vector3(0.0, 0.0, -0.30),
		Vector3(0.26, 0.0, 0.26), Vector3(-0.26, 0.0, 0.26),
		Vector3(0.26, 0.0, -0.26), Vector3(-0.26, 0.0, -0.26),
	]
	var h_vars := [2.42, 2.30, 2.34, 2.28, 2.32, 2.22, 2.26, 2.20, 2.24]
	for i in range(offsets.size()):
		Lib.add_pointed_log(bark, tip, offsets[i], Vector3.UP, h_vars[i], 0.32, 0.148, 0.136, 5, false, float(i) * 0.62)


static func _build_low_pillars(buckets: Dictionary) -> void:
	# Straight 7-log palisade wall section (08_LOW_PILLARS)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")
	var dark := Lib.get_bucket(buckets, "plank_dark")
	var count := 7
	var step := 0.31
	var start_x := -float(count - 1) * step * 0.5
	var heights := [2.04, 2.12, 2.00, 2.15, 2.06, 2.10, 2.02]
	for i in range(count):
		var x := start_x + float(i) * step
		var z_jit := -0.02 if (i % 2 == 0) else 0.02
		Lib.add_pointed_log(bark, tip, Vector3(x, 0.0, z_jit), Vector3.UP, heights[i], 0.32, 0.155, 0.144, 6, false, float(i) * 0.52)
	# Rear horizontal binding rail
	Lib.add_beam(dark, Vector3(start_x - 0.08, 1.32, -0.15), Vector3(-start_x + 0.08, 1.32, -0.15), 0.11, 0.09, true, true)


static func _build_pillars_support(buckets: Dictionary, log_count: int, strut_count: int) -> void:
	# Braced tall palisade wall with angled diagonal buttress logs (10_PILLARS_SUPPORT_1 & 11_PILLARS_SUPPORT_2)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")
	var dark := Lib.get_bucket(buckets, "plank_dark")
	var step := 0.32
	var start_x := -float(log_count - 1) * step * 0.5
	for i in range(log_count):
		var x := start_x + float(i) * step
		var h := 2.48 + (0.09 if (i % 2 == 1) else -0.04)
		Lib.add_pointed_log(bark, tip, Vector3(x, 0.0, -0.22), Vector3.UP, h, 0.34, 0.158, 0.145, 6, false, float(i) * 0.48)

	# Horizontal cross-rail holding logs together
	if log_count >= 3:
		Lib.add_beam(dark, Vector3(start_x - 0.06, 1.52, -0.06), Vector3(-start_x + 0.06, 1.52, -0.06), 0.11, 0.09, true, true)

	# Angled diagonal buttress support poles propped against the palisade
	for s in range(strut_count):
		var t := 0.5 if strut_count == 1 else (float(s) / float(strut_count - 1))
		var sx := lerpf(start_x + 0.22, -start_x - 0.22, t) if strut_count > 1 else 0.0
		var bot := Vector3(sx, 0.0, 0.98)
		var top := Vector3(sx, 1.72, -0.12)
		Lib.add_cylinder(bark, tip, bot, top, 0.105, 0.092, 5, false, true, 0.72, float(s) * 0.7)


static func _build_fence(buckets: Dictionary, variant_a: bool) -> void:
	# Low rustic 2-rail camp fence (04_FENCE_1 / 05_FENCE_2)
	var dark := Lib.get_bucket(buckets, "plank_dark")
	var warm := Lib.get_bucket(buckets, "plank_warm")
	var half_w := 0.94
	var tilt_a := 0.04 if variant_a else -0.02
	var tilt_b := -0.03 if variant_a else 0.02

	# 2 vertical fence posts
	Lib.add_box(dark, Vector3(-half_w, 0.49, 0.0), Vector3(0.14, 0.98, 0.14), Vector3(0.0, 0.0, tilt_a), 0.8, 63 - 8)
	Lib.add_box(dark, Vector3(half_w, 0.48, 0.0), Vector3(0.14, 0.96, 0.14), Vector3(0.0, 0.0, tilt_b), 0.8, 63 - 8)

	# 2 horizontal rails extending slightly past posts
	var dy_top := 0.04 if variant_a else -0.01
	var dy_bot := -0.03 if variant_a else 0.01
	Lib.add_beam(warm, Vector3(-half_w - 0.18, 0.78 + dy_top, 0.07), Vector3(half_w + 0.18, 0.78 - dy_top, 0.07), 0.10, 0.06, true, true)
	Lib.add_beam(warm, Vector3(-half_w - 0.18, 0.44 + dy_bot, 0.07), Vector3(half_w + 0.18, 0.44 - dy_bot, 0.07), 0.10, 0.06, true, true)


static func _build_gate(buckets: Dictionary, with_doors: bool) -> void:
	# Canopied wooden palisade gatehouse matching 06_GATE & 07_GATE_WITH_DOORS
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")
	var dark := Lib.get_bucket(buckets, "plank_dark")
	var roof := Lib.get_bucket(buckets, "plank_roof")
	var door_st := Lib.get_bucket(buckets, "gate_door")
	var iron := Lib.get_bucket(buckets, "iron_dark")

	var half_span := 1.42
	var post_h := 2.95

	# 2 heavy main vertical gate posts
	Lib.add_cylinder(bark, tip, Vector3(-half_span, 0.0, 0.0), Vector3(-half_span, post_h, 0.0), 0.18, 0.16, 6, false, true)
	Lib.add_cylinder(bark, tip, Vector3(half_span, 0.0, 0.0), Vector3(half_span, post_h, 0.0), 0.18, 0.16, 6, false, true)

	# Top lintel beam & symmetric pointed horizontal roof ridge log (tips pointing outward on BOTH ends!)
	Lib.add_box(dark, Vector3(0.0, 2.74, 0.0), Vector3(half_span * 2.0 + 0.30, 0.24, 0.26), Vector3.ZERO, 0.65)
	var ridge_half := half_span + 0.26
	Lib.add_cylinder(bark, tip, Vector3(-ridge_half, 3.24, 0.0), Vector3(ridge_half, 3.24, 0.0), 0.115, 0.115, 5, false, false)
	Lib.add_cylinder(tip, tip, Vector3(-ridge_half, 3.24, 0.0), Vector3(-ridge_half - 0.30, 3.24, 0.0), 0.115, 0.0, 5, false, false)
	Lib.add_cylinder(tip, tip, Vector3(ridge_half, 3.24, 0.0), Vector3(ridge_half + 0.30, 3.24, 0.0), 0.115, 0.0, 5, false, false)

	# Iconic crossed X-rafter pointed horn poles at left & right roof gable ends!
	for sx: float in [-1.0, 1.0]:
		var gx := sx * (half_span - 0.04)
		Lib.add_pointed_log(bark, tip, Vector3(gx, 2.52, -0.78), Vector3(0.0, 0.92, 0.68), 1.18, 0.24, 0.085, 0.075, 5, true)
		Lib.add_pointed_log(bark, tip, Vector3(gx, 2.52, 0.78), Vector3(0.0, 0.92, -0.68), 1.18, 0.24, 0.085, 0.075, 5, true)
		# Diagonal knee braces under lintel
		Lib.add_beam(dark, Vector3(sx * (half_span - 0.08), 2.15, 0.0), Vector3(sx * (half_span - 0.62), 2.70, 0.0), 0.12, 0.12)

	# Dual-pitch sloped plank canopy roof
	var roof_w := half_span * 2.0 + 0.56
	var pitch_ang := 0.52
	Lib.add_box(roof, Vector3(0.0, 2.94, 0.38), Vector3(roof_w, 0.12, 0.92), Vector3(pitch_ang, 0.0, 0.0), 0.75)
	Lib.add_box(roof, Vector3(0.0, 2.94, -0.38), Vector3(roof_w, 0.12, 0.92), Vector3(-pitch_ang, 0.0, 0.0), 0.75)

	if with_doors:
		# Sturdy double wooden doors framed inside the archway + iron ring pulls
		var leaf_w := half_span - 0.18
		var door_h := 2.58
		# Door frame jambs & threshold
		Lib.add_box(dark, Vector3(-half_span + 0.15, door_h * 0.5, 0.0), Vector3(0.14, door_h, 0.26), Vector3.ZERO, 0.7, 63 - 8)
		Lib.add_box(dark, Vector3(half_span - 0.15, door_h * 0.5, 0.0), Vector3(0.14, door_h, 0.26), Vector3.ZERO, 0.7, 63 - 8)
		# Left & right door leaves (1:1 door_medieval texture!)
		Lib.add_box(door_st, Vector3(-leaf_w * 0.5 - 0.02, door_h * 0.5, 0.0), Vector3(leaf_w - 0.04, door_h - 0.04, 0.16), Vector3.ZERO, 1.0, 63 - 8, true)
		Lib.add_box(door_st, Vector3(leaf_w * 0.5 + 0.02, door_h * 0.5, 0.0), Vector3(leaf_w - 0.04, door_h - 0.04, 0.16), Vector3.ZERO, 1.0, 63 - 8, true)
		# Center iron lock rings & strap plates (front & back)
		for sz: float in [-0.11, 0.11]:
			Lib.add_box(iron, Vector3(-0.14, 1.18, sz), Vector3(0.14, 0.14, 0.05), Vector3.ZERO, 1.0)
			Lib.add_box(iron, Vector3(0.14, 1.18, sz), Vector3(0.14, 0.14, 0.05), Vector3.ZERO, 1.0)
		# Horizontal timber cross-bar on rear side
		Lib.add_box(dark, Vector3(0.0, 1.32, -0.14), Vector3(half_span * 1.82, 0.14, 0.10), Vector3.ZERO, 0.7)


static func _build_small_tent(buckets: Dictionary) -> void:
	# Small A-frame canvas camp tent with crossed wooden poles & flared flaps (12_TENT)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")
	var canvas := Lib.get_bucket(buckets, "tent_canvas")
	var half_w := 1.08
	var half_l := 1.16
	var apex_y := 1.84

	# Front & back crossed wooden A-frame end poles (crossing slightly past apex!)
	for sz: float in [-half_l, half_l]:
		Lib.add_pointed_log(bark, tip, Vector3(-half_w, 0.0, sz), Vector3(half_w, apex_y, 0.0), 2.12, 0.18, 0.055, 0.048, 5, false)
		Lib.add_pointed_log(bark, tip, Vector3(half_w, 0.0, sz), Vector3(-half_w, apex_y, 0.0), 2.12, 0.18, 0.055, 0.048, 5, false)

	# Top ridge pole
	Lib.add_cylinder(bark, tip, Vector3(0.0, apex_y - 0.04, -half_l - 0.14), Vector3(0.0, apex_y - 0.04, half_l + 0.14), 0.055, 0.055, 5, true, true)

	# Left & right pitched canvas sheets with slight outward ground flare (CULL_DISABLED -> walk/crouch inside!)
	var r_f := Vector3(0.0, apex_y, half_l + 0.04)
	var r_b := Vector3(0.0, apex_y, -half_l - 0.04)
	var bl_f := Vector3(-half_w - 0.16, 0.02, half_l + 0.06)
	var bl_b := Vector3(-half_w - 0.16, 0.02, -half_l - 0.06)
	var br_f := Vector3(half_w + 0.16, 0.02, half_l + 0.06)
	var br_b := Vector3(half_w + 0.16, 0.02, -half_l - 0.06)
	Lib.add_cloth_sheet(canvas, r_b, r_f, bl_f, bl_b, Vector3(0.06, -0.05, 0.0), 2, 2, Vector2(1.8, 1.6))
	Lib.add_cloth_sheet(canvas, r_f, r_b, br_b, br_f, Vector3(-0.06, -0.05, 0.0), 2, 2, Vector2(1.8, 1.6))


static func _build_wall(buckets: Dictionary) -> void:
	# Free-standing horizontal plank defensive barricade wall with rear triangular braces (13_WALL)
	var warm := Lib.get_bucket(buckets, "plank_warm")
	var dark := Lib.get_bucket(buckets, "plank_dark")

	var w := 2.26
	var h := 2.08
	# Main plank barricade shield wall
	Lib.add_box(warm, Vector3(0.0, h * 0.5 + 0.02, 0.0), Vector3(w, h, 0.14), Vector3.ZERO, 0.72, 63 - 8)
	# Top & bottom horizontal edge trim boards for crisp silhouette
	Lib.add_box(dark, Vector3(0.0, h + 0.02, 0.0), Vector3(w + 0.06, 0.12, 0.20), Vector3.ZERO, 0.72)
	Lib.add_box(dark, Vector3(0.0, 0.08, 0.0), Vector3(w + 0.06, 0.16, 0.20), Vector3.ZERO, 0.72, 63 - 8)

	# 2 vertical backing posts + 2 rear diagonal support struts + ground skids
	for sx: float in [-0.88, 0.88]:
		Lib.add_box(dark, Vector3(sx, h * 0.52, -0.12), Vector3(0.14, h + 0.08, 0.14), Vector3.ZERO, 0.75, 63 - 8)
		Lib.add_beam(dark, Vector3(sx, 0.06, -0.78), Vector3(sx, h * 0.84, -0.14), 0.11, 0.11, true, true)
		Lib.add_box(dark, Vector3(sx, 0.06, -0.44), Vector3(0.14, 0.12, 0.78), Vector3.ZERO, 0.75, 63 - 8)
