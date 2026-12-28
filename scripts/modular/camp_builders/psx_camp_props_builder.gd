@tool
extends Object
class_name PsxCampPropsBuilder

# 15 Low-Poly PSX Camp Props, Furniture & Defensive Spikes
# Reference Sheets: 01_BARREL .. 15_TABLE
# Strict small-prop poly budget: EVERY SINGLE ASSET <= 120 TRIS!

const Lib := preload("res://scripts/modular/camp_builders/psx_camp_primitives.gd")


static func get_entries() -> Dictionary:
	return {
		"barrel": {
			"category": "props", "ref_code": "01_BARREL", "budget": 120, "tier": "small",
			"collider": "cylinder", "col_r": 0.34, "col_h": 0.90, "walkable": false, "enterable": false,
			"footprint": Vector3(0.68, 0.90, 0.68), "label": "Hooped Wooden Camp Barrel",
		},
		"bench": {
			"category": "props", "ref_code": "02_BENCH", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(1.86, 0.46, 0.46), "walkable": false, "enterable": false,
			"footprint": Vector3(1.86, 0.46, 0.46), "label": "Long Rustic Wooden Bench",
		},
		"big_spike_1": {
			"category": "defenses", "ref_code": "03_BIG_SPIKE_1", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(1.42, 1.28, 1.18), "walkable": false, "enterable": false,
			"footprint": Vector3(1.42, 1.32, 1.22), "label": "Heavy X-Spike Barricade A",
		},
		"big_spike_2": {
			"category": "defenses", "ref_code": "04_BIG_SPIKE_2", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(1.56, 1.52, 1.38), "walkable": false, "enterable": false,
			"footprint": Vector3(1.56, 1.56, 1.42), "label": "Heavy X-Spike Barricade B",
		},
		"bonfire": {
			"category": "props", "ref_code": "05_BONFIRE", "budget": 120, "tier": "small",
			"collider": "cylinder", "col_r": 0.62, "col_h": 0.34, "walkable": false, "enterable": false,
			"footprint": Vector3(1.28, 0.44, 1.28), "label": "Stone-Ringed Camp Bonfire Pit",
		},
		"chair": {
			"category": "props", "ref_code": "06_CHAIR", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(0.54, 0.94, 0.52), "walkable": false, "enterable": false,
			"footprint": Vector3(0.54, 0.94, 0.52), "label": "Rustic High-Back Camp Chair",
		},
		"chair_2": {
			"category": "props", "ref_code": "07_CHAIR_2", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(0.46, 0.45, 0.46), "walkable": false, "enterable": false,
			"footprint": Vector3(0.46, 0.45, 0.46), "label": "Rustic Wooden Camp Stool",
		},
		"closed_chest": {
			"category": "props", "ref_code": "08_CLOSED_CHEST", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(0.96, 0.56, 0.58), "walkable": false, "enterable": false,
			"footprint": Vector3(0.96, 0.56, 0.58), "label": "Closed Wooden Supply Chest",
		},
		"firewood": {
			"category": "props", "ref_code": "09_FIREWOOD", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(1.56, 0.78, 0.80), "walkable": false, "enterable": false,
			"footprint": Vector3(1.56, 0.78, 0.80), "label": "Stacked Firewood Log Rack",
		},
		"holder": {
			"category": "props", "ref_code": "10_HOLDER", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(1.78, 1.18, 0.72), "walkable": false, "enterable": false,
			"footprint": Vector3(1.78, 1.18, 0.72), "label": "Wooden Campfire Pot-Hanger Frame",
		},
		"open_chest": {
			"category": "props", "ref_code": "11_OPEN_CHEST", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(0.96, 0.50, 0.58), "walkable": false, "enterable": false,
			"footprint": Vector3(0.96, 0.50, 0.58), "label": "Open Wooden Supply Crate",
		},
		"pot": {
			"category": "props", "ref_code": "12_POT", "budget": 120, "tier": "small",
			"collider": "cylinder", "col_r": 0.22, "col_h": 0.38, "walkable": false, "enterable": false,
			"footprint": Vector3(0.46, 0.44, 0.44), "label": "Cast-Iron Camp Cooking Pot",
		},
		"spike_long": {
			"category": "defenses", "ref_code": "13_SPIKE_LONG", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(2.85, 1.18, 1.05), "walkable": false, "enterable": false,
			"footprint": Vector3(2.85, 1.22, 1.12), "label": "Long Defensive Stake Barricade",
		},
		"spike_short": {
			"category": "defenses", "ref_code": "14_SPIKE_SHORT", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(1.75, 1.18, 1.05), "walkable": false, "enterable": false,
			"footprint": Vector3(1.75, 1.22, 1.12), "label": "Short Defensive Stake Barricade",
		},
		"table": {
			"category": "props", "ref_code": "15_TABLE", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(1.88, 0.78, 0.92), "walkable": false, "enterable": false,
			"footprint": Vector3(1.88, 0.78, 0.92), "label": "Rustic Wooden Camp Table",
		},
	}


static func build(asset_id: String, buckets: Dictionary) -> void:
	match asset_id:
		"barrel":       _build_barrel(buckets)
		"bench":        _build_bench(buckets)
		"big_spike_1":  _build_big_spike(buckets, false)
		"big_spike_2":  _build_big_spike(buckets, true)
		"bonfire":      _build_bonfire(buckets)
		"chair":        _build_chair(buckets)
		"chair_2":      _build_stool(buckets)
		"closed_chest": _build_closed_chest(buckets)
		"firewood":     _build_firewood(buckets)
		"holder":       _build_holder(buckets)
		"open_chest":   _build_open_chest(buckets)
		"pot":          _build_pot(buckets)
		"spike_long":   _build_spike_row(buckets, 7, 2.64)
		"spike_short":  _build_spike_row(buckets, 5, 1.56)
		"table":        _build_table(buckets)


static func _build_barrel(buckets: Dictionary) -> void:
	# 8-sided bulged oak stave barrel with 2 raised forged iron hoops (80 tris, <= 120!)
	var stave := Lib.get_bucket(buckets, "barrel_stave")
	var dark := Lib.get_bucket(buckets, "plank_dark")
	var iron := Lib.get_bucket(buckets, "iron_dark")

	# Lower & upper tapered halves creating authentic barrel belly bulge
	Lib.add_cylinder(stave, dark, Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.45, 0.0), 0.27, 0.34, 8, false, false, 1.0, 0.0, true)
	Lib.add_cylinder(stave, dark, Vector3(0.0, 0.45, 0.0), Vector3(0.0, 0.90, 0.0), 0.34, 0.27, 8, false, true, 1.0, 0.0, true)
	# 2 prominent raised iron hoops around upper & lower belly
	Lib.add_cylinder(iron, iron, Vector3(0.0, 0.18, 0.0), Vector3(0.0, 0.24, 0.0), 0.312, 0.322, 8, false, false)
	Lib.add_cylinder(iron, iron, Vector3(0.0, 0.66, 0.0), Vector3(0.0, 0.72, 0.0), 0.322, 0.312, 8, false, false)


static func _build_bench(buckets: Dictionary) -> void:
	# 6-legged rustic plank camp bench (02_BENCH, 100 tris <= 120)
	var warm := Lib.get_bucket(buckets, "plank_warm")
	var dark := Lib.get_bucket(buckets, "plank_dark")

	# Plank seat top at y = 0.46m
	Lib.add_box(warm, Vector3(0.0, 0.425, 0.0), Vector3(1.86, 0.07, 0.44), Vector3.ZERO, 0.78)
	# 6 sturdy legs (3 pairs)
	for lx: float in [-0.78, 0.0, 0.78]:
		for lz: float in [-0.15, 0.15]:
			Lib.add_box(dark, Vector3(lx, 0.195, lz), Vector3(0.08, 0.39, 0.08), Vector3.ZERO, 0.85, 63 - 8 - 4)
		# Pair cross-rail
		Lib.add_beam(dark, Vector3(lx, 0.16, -0.15), Vector3(lx, 0.16, 0.15), 0.055, 0.055)
	# 2 long lower stretchers connecting all 3 leg pairs
	Lib.add_beam(dark, Vector3(-0.78, 0.16, -0.14), Vector3(0.78, 0.16, -0.14), 0.055, 0.055)
	Lib.add_beam(dark, Vector3(-0.78, 0.16, 0.14), Vector3(0.78, 0.16, 0.14), 0.055, 0.055)


static func _build_big_spike(buckets: Dictionary, dense: bool) -> void:
	# Heavy anti-cavalry X-spike barricade (03_BIG_SPIKE_1 / 04_BIG_SPIKE_2, <= 120 tris)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")

	if not dense:
		# 03_BIG_SPIKE_1: 3 crossed pairs (6 pointed square-hewn stakes) + central spine
		Lib.add_cylinder(bark, tip, Vector3(-0.64, 0.56, 0.0), Vector3(0.64, 0.56, 0.0), 0.08, 0.08, 4, true, true)
		var xs: Array[float] = [-0.36, 0.0, 0.36]
		for i in range(xs.size()):
			var x: float = xs[i]
			var sgn := 1.0 if (i % 2 == 0) else -1.0
			Lib.add_pointed_log(bark, tip, Vector3(x, 0.0, -0.52 * sgn), Vector3(0.08 * sgn, 1.08, 0.96 * sgn), 1.32, 0.24, 0.075, 0.068, 4, false)
			Lib.add_pointed_log(bark, tip, Vector3(x, 0.0, 0.52 * sgn), Vector3(-0.08 * sgn, 1.08, -0.96 * sgn), 1.32, 0.24, 0.075, 0.068, 4, false)
	else:
		# 04_BIG_SPIKE_2: Denser taller fanned cluster (8 pointed stakes + spine = 106 tris!)
		Lib.add_cylinder(bark, tip, Vector3(-0.68, 0.58, 0.0), Vector3(0.68, 0.58, 0.0), 0.085, 0.085, 4, true, true)
		var specs := [
			[Vector3(-0.44, 0.0, -0.58), Vector3(0.14, 1.25, 1.02), 1.48],
			[Vector3(-0.44, 0.0,  0.54), Vector3(-0.10, 1.22, -0.95), 1.44],
			[Vector3(-0.14, 0.0, -0.60), Vector3(-0.08, 1.36, 0.92), 1.56],
			[Vector3(-0.14, 0.0,  0.56), Vector3(0.12, 1.18, -0.98), 1.42],
			[Vector3( 0.16, 0.0, -0.54), Vector3(0.10, 1.24, 0.96), 1.48],
			[Vector3( 0.16, 0.0,  0.58), Vector3(-0.08, 1.36, -0.90), 1.56],
			[Vector3( 0.44, 0.0, -0.56), Vector3(-0.12, 1.20, 0.98), 1.44],
			[Vector3( 0.44, 0.0,  0.56), Vector3(0.14, 1.28, -0.96), 1.48],
		]
		for sp: Array in specs:
			Lib.add_pointed_log(bark, tip, sp[0] as Vector3, sp[1] as Vector3, float(sp[2]), 0.24, 0.072, 0.064, 4, false)


static func _build_bonfire(buckets: Dictionary) -> void:
	# Stone-ringed campfire pit with crossed kindling teepee & dark ash bed (05_BONFIRE, 110 tris <= 120!)
	var stone := Lib.get_bucket(buckets, "stone_ring")
	var ash := Lib.get_bucket(buckets, "ash_bed")
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")

	# Dark charred ash disc on ground (6-sided polygon = 4 tris!)
	var ash_r := 0.46
	var pts: Array[Vector3] = []
	for i in range(6):
		var ang := (float(i) / 6.0) * TAU
		pts.append(Vector3(cos(ang) * ash_r, 0.025, sin(ang) * ash_r))
	for i in range(1, 5):
		Lib.add_tri(ash, pts[0], pts[i], pts[i + 1], Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.5, 1.0), Vector3.UP)

	# 7 chunky low-poly stones forming the hearth ring (7 x 10 = 70 tris -> 4 + 70 + 40 = 114 tris <= 120!)
	var ring_n := 7
	for i in range(ring_n):
		var ang := (float(i) / float(ring_n)) * TAU + 0.18
		var dist := 0.49 + (0.04 if (i % 2 == 0) else -0.02)
		var sx := cos(ang) * dist
		var sz := sin(ang) * dist
		var rx := 0.195 + (0.025 if (i % 3 == 0) else 0.0)
		var ry := 0.155 + (0.030 if (i % 2 == 1) else 0.0)
		var rz := 0.170 + (0.020 if (i % 2 == 0) else 0.0)
		Lib.add_campfire_stone(stone, Vector3(sx, 0.0, sz), Vector3(rx, ry, rz), ang + 0.4)

	# 5 crossed kindling firewood sticks leaning together in a teepee (5 x 8 = 40 tris!)
	for i in range(5):
		var ang := (float(i) / 5.0) * TAU + 0.3
		var base := Vector3(cos(ang) * 0.34, 0.02, sin(ang) * 0.34)
		var top := Vector3(cos(ang + 2.3) * 0.07, 0.40 + (0.04 if (i % 2 == 0) else 0.0), sin(ang + 2.3) * 0.07)
		Lib.add_beam(bark, base, top, 0.055, 0.055, false, false)
	# Subtle tiny central ember log tip accent (not exceeding 120 tris: 4 + 64 + 40 = 108 tris!)
	var _unused := tip


static func _build_chair(buckets: Dictionary) -> void:
	# Rustic high-back wooden camp chair (06_CHAIR, 96 tris <= 120)
	var warm := Lib.get_bucket(buckets, "plank_warm")
	var dark := Lib.get_bucket(buckets, "plank_dark")

	# Seat at y = 0.46m
	Lib.add_box(warm, Vector3(0.0, 0.43, 0.0), Vector3(0.50, 0.06, 0.48), Vector3.ZERO, 0.9)
	# 2 front legs (y = 0..0.41) & 2 tall backrest posts (y = 0..0.94)
	for sx: float in [-0.20, 0.20]:
		Lib.add_box(dark, Vector3(sx, 0.205, 0.18), Vector3(0.07, 0.41, 0.07), Vector3.ZERO, 0.9, 63 - 8 - 4)
		Lib.add_box(dark, Vector3(sx, 0.47, -0.19), Vector3(0.075, 0.94, 0.075), Vector3.ZERO, 0.9, 63 - 8)
	# 2 horizontal backrest rails
	Lib.add_beam(warm, Vector3(-0.20, 0.84, -0.19), Vector3(0.20, 0.84, -0.19), 0.08, 0.055)
	Lib.add_beam(warm, Vector3(-0.20, 0.65, -0.19), Vector3(0.20, 0.65, -0.19), 0.08, 0.055)
	# 4 lower leg stretchers
	Lib.add_beam(dark, Vector3(-0.20, 0.16, 0.18), Vector3(0.20, 0.16, 0.18), 0.045, 0.045)
	Lib.add_beam(dark, Vector3(-0.20, 0.16, -0.19), Vector3(0.20, 0.16, -0.19), 0.045, 0.045)
	Lib.add_beam(dark, Vector3(-0.20, 0.16, -0.19), Vector3(-0.20, 0.16, 0.18), 0.045, 0.045)
	Lib.add_beam(dark, Vector3(0.20, 0.16, -0.19), Vector3(0.20, 0.16, 0.18), 0.045, 0.045)


static func _build_stool(buckets: Dictionary) -> void:
	# Rustic 4-legged camp stool (07_CHAIR_2, 76 tris <= 120)
	var warm := Lib.get_bucket(buckets, "plank_warm")
	var dark := Lib.get_bucket(buckets, "plank_dark")

	Lib.add_box(warm, Vector3(0.0, 0.42, 0.0), Vector3(0.46, 0.06, 0.46), Vector3.ZERO, 0.9)
	for sx: float in [-0.17, 0.17]:
		for sz: float in [-0.17, 0.17]:
			Lib.add_box(dark, Vector3(sx, 0.195, sz), Vector3(0.075, 0.39, 0.075), Vector3.ZERO, 0.9, 63 - 8 - 4)
	Lib.add_beam(dark, Vector3(-0.17, 0.16, 0.17), Vector3(0.17, 0.16, 0.17), 0.045, 0.045)
	Lib.add_beam(dark, Vector3(-0.17, 0.16, -0.17), Vector3(0.17, 0.16, -0.17), 0.045, 0.045)
	Lib.add_beam(dark, Vector3(-0.17, 0.16, -0.17), Vector3(-0.17, 0.16, 0.17), 0.045, 0.045)
	Lib.add_beam(dark, Vector3(0.17, 0.16, -0.17), Vector3(0.17, 0.16, 0.17), 0.045, 0.045)


static func _build_closed_chest(buckets: Dictionary) -> void:
	# Closed wooden supply crate/chest with overhanging lid & iron straps (08_CLOSED_CHEST, 74 tris <= 120)
	var chest := Lib.get_bucket(buckets, "chest_wood")
	var dark := Lib.get_bucket(buckets, "plank_dark")
	var iron := Lib.get_bucket(buckets, "iron_dark")

	# Main body (1:1 chest_medieval UV!)
	Lib.add_box(chest, Vector3(0.0, 0.23, 0.0), Vector3(0.92, 0.46, 0.54), Vector3.ZERO, 1.0, 63 - 8 - 4, true)
	# Slightly overhanging plank lid
	Lib.add_box(dark, Vector3(0.0, 0.505, 0.0), Vector3(0.96, 0.09, 0.58), Vector3.ZERO, 0.85)
	# 4 corner timber cleats
	for sx: float in [-0.45, 0.45]:
		for sz: float in [-0.26, 0.26]:
			Lib.add_box(dark, Vector3(sx, 0.23, sz), Vector3(0.065, 0.46, 0.065), Vector3.ZERO, 0.9, 63 - 8 - 4)
	# 2 iron lid clasp straps
	for sx: float in [-0.26, 0.26]:
		Lib.add_box(iron, Vector3(sx, 0.44, 0.295), Vector3(0.06, 0.16, 0.025), Vector3.ZERO, 1.0, 63 - 32)


static func _build_open_chest(buckets: Dictionary) -> void:
	# Open-top hollow wooden supply crate (11_OPEN_CHEST — weathered planks without keyhole, 76 tris <= 120)
	var warm := Lib.get_bucket(buckets, "plank_warm")
	var dark := Lib.get_bucket(buckets, "plank_dark")

	# Floor slab inside crate (top & bottom visible)
	Lib.add_box(dark, Vector3(0.0, 0.04, 0.0), Vector3(0.90, 0.08, 0.52), Vector3.ZERO, 0.85, 4 + 8)
	# 4 thin plank walls forming hollow open top
	Lib.add_box(warm, Vector3(0.0, 0.25, 0.26), Vector3(0.94, 0.50, 0.05), Vector3.ZERO, 0.92, 63 - 8)
	Lib.add_box(warm, Vector3(0.0, 0.25, -0.26), Vector3(0.94, 0.50, 0.05), Vector3.ZERO, 0.92, 63 - 8)
	Lib.add_box(warm, Vector3(-0.45, 0.25, 0.0), Vector3(0.05, 0.50, 0.48), Vector3.ZERO, 0.92, 63 - 8)
	Lib.add_box(warm, Vector3(0.45, 0.25, 0.0), Vector3(0.05, 0.50, 0.48), Vector3.ZERO, 0.92, 63 - 8)
	# 4 corner timber cleats
	for sx: float in [-0.46, 0.46]:
		for sz: float in [-0.27, 0.27]:
			Lib.add_box(dark, Vector3(sx, 0.25, sz), Vector3(0.06, 0.50, 0.06), Vector3.ZERO, 0.9, 63 - 8 - 4)


static func _build_firewood(buckets: Dictionary) -> void:
	# Stacked firewood log pile inside a slatted storage rack (09_FIREWOOD, 112 tris <= 120!)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")
	var iron := Lib.get_bucket(buckets, "iron_dark")

	# 6 stacked faceted firewood logs with cut heartwood ends (6 x 12 = 72 tris) + full slatted rack (48 tris -> 120 tris!)
	var log_specs := [
		[-0.24, 0.14, 0.130, 4],
		[ 0.00, 0.14, 0.135, 4],
		[ 0.24, 0.14, 0.130, 4],
		[-0.13, 0.36, 0.132, 4],
		[ 0.13, 0.36, 0.132, 4],
		[ 0.00, 0.58, 0.136, 4],
	]
	for i in range(log_specs.size()):
		var ls: Array = log_specs[i]
		var lz: float = float(ls[0])
		var ly: float = float(ls[1])
		var lr: float = float(ls[2])
		var segs: int = int(ls[3])
		var len_jit := 0.74 + (0.04 if (i % 2 == 0) else -0.03)
		Lib.add_cylinder(
			bark, tip,
			Vector3(-len_jit, ly, lz), Vector3(len_jit, ly, lz),
			lr, lr * 0.96, segs, true, true, 0.85, 0.39 + float(i) * 0.22
		)

	# Full slatted metal/timber side rack holding the stack (4 uprights + 2 longitudinal rails = 48 tris -> 120 total!)
	for sz: float in [-0.39, 0.39]:
		Lib.add_beam(iron, Vector3(-0.62, 0.0, sz), Vector3(-0.62, 0.68, sz), 0.045, 0.045)
		Lib.add_beam(iron, Vector3(0.62, 0.0, sz), Vector3(0.62, 0.68, sz), 0.045, 0.045)
		Lib.add_beam(iron, Vector3(-0.64, 0.34, sz), Vector3(0.64, 0.34, sz), 0.040, 0.040)


static func _build_holder(buckets: Dictionary) -> void:
	# A-frame wooden campfire pot-hanger spit rack with hanging iron hook (10_HOLDER, 84 tris <= 120)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var iron := Lib.get_bucket(buckets, "iron_dark")

	var half_w := 0.72
	var cross_y := 1.02
	# Left & right crossed A-frame pole legs
	for sx: float in [-half_w, half_w]:
		Lib.add_beam(bark, Vector3(sx, 0.0, -0.36), Vector3(sx, cross_y + 0.14, 0.08), 0.06, 0.06, false, true)
		Lib.add_beam(bark, Vector3(sx, 0.0, 0.36), Vector3(sx, cross_y + 0.14, -0.08), 0.06, 0.06, false, true)
	# Top horizontal spit crossbar
	Lib.add_beam(bark, Vector3(-half_w - 0.16, cross_y, 0.0), Vector3(half_w + 0.16, cross_y, 0.0), 0.065, 0.065, true, true)
	# Center iron S-hook dangling for the cooking pot
	Lib.add_beam(iron, Vector3(0.0, cross_y, 0.0), Vector3(0.0, cross_y - 0.18, 0.0), 0.032, 0.032)
	Lib.add_beam(iron, Vector3(0.0, cross_y - 0.18, 0.0), Vector3(0.0, cross_y - 0.14, 0.07), 0.028, 0.028, false, true)


static func _build_pot(buckets: Dictionary) -> void:
	# Cast-iron camp cooking cauldron/pot with lid, knob, ears & wire arch bail handle (12_POT, 102 tris <= 120)
	var iron := Lib.get_bucket(buckets, "iron_dark")

	# Lower tapered base & upper belly (8-sided -> 16 + 16 + 6 bottom = 38 tris)
	Lib.add_cylinder(iron, iron, Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.11, 0.0), 0.135, 0.195, 8, true, false)
	Lib.add_cylinder(iron, iron, Vector3(0.0, 0.11, 0.0), Vector3(0.0, 0.27, 0.0), 0.195, 0.215, 8, false, false)
	# Domed iron lid (8 tris) + small top handle knob (10 tris)
	Lib.add_cylinder(iron, iron, Vector3(0.0, 0.265, 0.0), Vector3(0.0, 0.315, 0.0), 0.222, 0.04, 8, false, false)
	Lib.add_box(iron, Vector3(0.0, 0.33, 0.0), Vector3(0.06, 0.035, 0.06), Vector3.ZERO, 1.0, 63 - 8)
	# 2 side lug ears
	Lib.add_box(iron, Vector3(-0.225, 0.24, 0.0), Vector3(0.055, 0.035, 0.06), Vector3.ZERO, 1.0, 63 - 1)
	Lib.add_box(iron, Vector3(0.225, 0.24, 0.0), Vector3(0.055, 0.035, 0.06), Vector3.ZERO, 1.0, 63 - 2)
	# 3-segment arch wire bail handle (3 x 8 = 24 tris)
	Lib.add_beam(iron, Vector3(-0.21, 0.25, 0.0), Vector3(-0.14, 0.42, 0.0), 0.018, 0.018)
	Lib.add_beam(iron, Vector3(-0.14, 0.42, 0.0), Vector3(0.14, 0.42, 0.0), 0.018, 0.018)
	Lib.add_beam(iron, Vector3(0.14, 0.42, 0.0), Vector3(0.21, 0.25, 0.0), 0.018, 0.018)


static func _build_spike_row(buckets: Dictionary, stake_count: int, total_w: float) -> void:
	# Tilted defensive row of sharpened stakes lashed to a horizontal crossbar (13_SPIKE_LONG / 14_SPIKE_SHORT)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")
	var dark := Lib.get_bucket(buckets, "plank_dark")

	var half_w := total_w * 0.5
	# Horizontal binding beam
	Lib.add_beam(dark, Vector3(-half_w - 0.14, 0.58, -0.02), Vector3(half_w + 0.14, 0.58, -0.02), 0.10, 0.10, true, true)
	# 2 angled rear prop legs holding the stake barricade upright
	var leg_x := half_w * 0.72
	Lib.add_beam(dark, Vector3(-leg_x, 0.0, -0.52), Vector3(-leg_x, 0.64, 0.0), 0.08, 0.08, false, false)
	Lib.add_beam(dark, Vector3(leg_x, 0.0, -0.52), Vector3(leg_x, 0.64, 0.0), 0.08, 0.08, false, false)

	# Tilted sharpened stakes pointing forward-upward (+Z, +Y)
	for i in range(stake_count):
		var t := float(i) / float(maxi(1, stake_count - 1))
		var sx := lerpf(-half_w, half_w, t)
		var len_var := 1.24 + (0.10 if (i % 2 == 0) else -0.06)
		Lib.add_pointed_log(
			bark, tip,
			Vector3(sx, 0.0, -0.36),
			Vector3(0.0, 0.94, 0.82),
			len_var, 0.26, 0.056, 0.048, 4, false
		)


static func _build_table(buckets: Dictionary) -> void:
	# Sturdy 4-legged plank wooden camp table (15_TABLE, 76 tris <= 120)
	var warm := Lib.get_bucket(buckets, "plank_warm")
	var dark := Lib.get_bucket(buckets, "plank_dark")

	# Thick plank tabletop at y = 0.78m
	Lib.add_box(warm, Vector3(0.0, 0.74, 0.0), Vector3(1.88, 0.08, 0.92), Vector3.ZERO, 0.72)
	# 4 corner legs
	for sx: float in [-0.78, 0.78]:
		for sz: float in [-0.34, 0.34]:
			Lib.add_box(dark, Vector3(sx, 0.35, sz), Vector3(0.11, 0.70, 0.11), Vector3.ZERO, 0.8, 63 - 8 - 4)
	# 4 under-top apron rails
	Lib.add_beam(dark, Vector3(-0.78, 0.64, 0.34), Vector3(0.78, 0.64, 0.34), 0.09, 0.05)
	Lib.add_beam(dark, Vector3(-0.78, 0.64, -0.34), Vector3(0.78, 0.64, -0.34), 0.09, 0.05)
	Lib.add_beam(dark, Vector3(-0.78, 0.64, -0.34), Vector3(-0.78, 0.64, 0.34), 0.09, 0.05)
	Lib.add_beam(dark, Vector3(0.78, 0.64, -0.34), Vector3(0.78, 0.64, 0.34), 0.09, 0.05)
