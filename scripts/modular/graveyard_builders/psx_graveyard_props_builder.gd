@tool
extends Object
class_name PsxGraveyardPropsBuilder

# 18 Pure PSX Low-Poly Graveyard Props recreated natively from Cemetery.obj reference silhouettes
# Strictly obeys PS1/N64 Chunky Minimum Radius (zero toothpick bars/crosses!) & poly budgets.

const Lib := preload("res://scripts/modular/graveyard_builders/psx_graveyard_primitives.gd")


static func get_entries() -> Dictionary:
	return {
		# Headstones & Markers (8 variants — <= 120 tris each)
		"headstone_arched":        {"category": "headstones", "budget": 120, "collider": "box",      "col_box": Vector3(0.95, 1.45, 0.42), "label": "Arched Stone Headstone"},
		"headstone_gothic_spire":  {"category": "headstones", "budget": 120, "collider": "box",      "col_box": Vector3(0.95, 1.95, 0.48), "label": "Gothic Spire Headstone"},
		"headstone_obelisk":       {"category": "headstones", "budget": 120, "collider": "box",      "col_box": Vector3(0.92, 2.55, 0.92), "label": "Funeral Stone Obelisk"},
		"headstone_cross_stone":   {"category": "headstones", "budget": 120, "collider": "box",      "col_box": Vector3(1.15, 2.05, 0.48), "label": "Carved Cross Tombstone"},
		"headstone_wide_tablet":   {"category": "headstones", "budget": 120, "collider": "box",      "col_box": Vector3(1.65, 1.35, 0.56), "label": "Wide Family Monument"},
		"headstone_broken":        {"category": "headstones", "budget": 120, "collider": "box",      "col_box": Vector3(1.10, 1.05, 0.72), "label": "Cracked Broken Headstone"},
		"headstone_tilted_mossy":  {"category": "headstones", "budget": 120, "collider": "box",      "col_box": Vector3(1.00, 1.40, 0.48), "label": "Tilted Mossy Tombstone"},
		"wood_grave_cross":        {"category": "headstones", "budget": 120, "collider": "box",      "col_box": Vector3(0.92, 1.65, 0.30), "label": "Weathered Wooden Grave Cross"},
		# Graves & Coffins (4 variants — <= 120 tris each)
		"grave_mound_earth":       {"category": "graves",     "budget": 120, "collider": "none",     "label": "Earth Burial Mound"},
		"grave_mound_open":        {"category": "graves",     "budget": 120, "collider": "none",     "label": "Collapsed Open Grave Mound"},
		"wooden_coffin_plain":     {"category": "graves",     "budget": 120, "collider": "box",      "col_box": Vector3(0.95, 0.58, 2.25), "label": "Weathered Oak Coffin"},
		"wooden_coffin_cross":     {"category": "graves",     "budget": 120, "collider": "box",      "col_box": Vector3(0.95, 0.66, 2.25), "label": "Crowned Cross Coffin"},
		# Fences, Gates & Chapel Props (6 variants — fences/gates <= 340 tris, props <= 120 tris)
		"cemetery_fence_old":      {"category": "fences",     "budget": 250, "collider": "box",      "col_box": Vector3(3.60, 2.65, 0.55), "label": "Old Wrought-Iron Cemetery Fence"},
		"cemetery_fence_broken":   {"category": "fences",     "budget": 250, "collider": "box",      "col_box": Vector3(3.60, 2.20, 0.65), "label": "Broken Cemetery Fence"},
		"cemetery_pillar":         {"category": "fences",     "budget": 120, "collider": "box",      "col_box": Vector3(0.85, 3.10, 0.85), "label": "Brick Cemetery Gate Pillar"},
		"cemetery_gate_closed":    {"category": "fences",     "budget": 380, "collider": "box",      "col_box": Vector3(5.20, 4.10, 0.90), "label": "Closed Iron Cemetery Gate"},
		"cemetery_gate_open":      {"category": "fences",     "budget": 380, "collider": "trimesh",  "label": "Open Iron Cemetery Gate"},
		"chapel_candelabra_fallen":{"category": "fences",     "budget": 120, "collider": "none",     "label": "Toppled Brass Candelabra"},
	}


static func build(asset_id: String, buckets: Dictionary) -> void:
	match asset_id:
		"headstone_arched":        _build_headstone_arched(buckets)
		"headstone_gothic_spire":  _build_headstone_gothic_spire(buckets)
		"headstone_obelisk":       _build_headstone_obelisk(buckets)
		"headstone_cross_stone":   _build_headstone_cross(buckets)
		"headstone_wide_tablet":   _build_headstone_wide(buckets)
		"headstone_broken":        _build_headstone_broken(buckets)
		"headstone_tilted_mossy":  _build_headstone_tilted(buckets)
		"wood_grave_cross":        _build_wood_cross(buckets)
		"grave_mound_earth":       _build_grave_mound(buckets, false)
		"grave_mound_open":        _build_grave_mound(buckets, true)
		"wooden_coffin_plain":     _build_coffin(buckets, false)
		"wooden_coffin_cross":     _build_coffin(buckets, true)
		"cemetery_fence_old":      _build_fence(buckets, false)
		"cemetery_fence_broken":   _build_fence(buckets, true)
		"cemetery_pillar":         _build_pillar(buckets)
		"cemetery_gate_closed":    _build_gate(buckets, false)
		"cemetery_gate_open":      _build_gate(buckets, true)
		"chapel_candelabra_fallen":_build_fallen_candelabra(buckets)


static func _build_headstone_arched(buckets: Dictionary) -> void:
	var st := Lib.get_bucket(buckets, "stone_pale")
	var dk := Lib.get_bucket(buckets, "stone_dark")
	# Grounded stepped base (-0.28m .. +0.26m)
	Lib.add_box(dk, Vector3(0.0, -0.01, 0.0), Vector3(0.96, 0.54, 0.44), Vector3.ZERO, 0.65, 63 - 8)
	# Main vertical slab + chamfered arched crown
	Lib.add_box(st, Vector3(0.0, 0.72, 0.0), Vector3(0.76, 0.96, 0.24), Vector3.ZERO, 0.68, 63 - 8)
	Lib.add_box(st, Vector3(0.0, 1.28, 0.0), Vector3(0.58, 0.22, 0.24), Vector3.ZERO, 0.68)
	Lib.add_box(st, Vector3(0.0, 1.44, 0.0), Vector3(0.36, 0.14, 0.22), Vector3.ZERO, 0.68)


static func _build_headstone_gothic_spire(buckets: Dictionary) -> void:
	var st := Lib.get_bucket(buckets, "stone_weathered")
	var dk := Lib.get_bucket(buckets, "stone_dark")
	Lib.add_box(dk, Vector3(0.0, 0.02, 0.0), Vector3(0.98, 0.58, 0.52), Vector3.ZERO, 0.60, 63 - 8)
	Lib.add_box(st, Vector3(0.0, 0.92, 0.0), Vector3(0.78, 1.24, 0.30), Vector3.ZERO, 0.64, 63 - 8)
	Lib.add_box(dk, Vector3(0.0, 1.56, 0.0), Vector3(0.86, 0.14, 0.36), Vector3.ZERO, 0.64)
	Lib.add_pyramid_spire(st, Vector3(0.0, 1.62, 0.0), 0.74, 0.30, 0.48, 1.2)


static func _build_headstone_obelisk(buckets: Dictionary) -> void:
	var st := Lib.get_bucket(buckets, "stone_dark")
	var pale := Lib.get_bucket(buckets, "stone_pale")
	Lib.add_box(st, Vector3(0.0, 0.08, 0.0), Vector3(0.96, 0.72, 0.96), Vector3.ZERO, 0.58, 63 - 8)
	Lib.add_box(pale, Vector3(0.0, 0.60, 0.0), Vector3(0.74, 0.36, 0.74), Vector3.ZERO, 0.62, 63 - 8)
	Lib.add_cylinder(pale, pale, Vector3(0.0, 0.76, 0.0), Vector3(0.0, 2.18, 0.0), 0.34, 0.20, 4, false, false, 0.65, PI * 0.25)
	Lib.add_pyramid_spire(st, Vector3(0.0, 2.18, 0.0), 0.30, 0.30, 0.42, 1.0)


static func _build_headstone_cross(buckets: Dictionary) -> void:
	var st := Lib.get_bucket(buckets, "stone_mossy")
	var dk := Lib.get_bucket(buckets, "stone_dark")
	Lib.add_box(dk, Vector3(0.0, 0.04, 0.0), Vector3(0.96, 0.62, 0.52), Vector3.ZERO, 0.60, 63 - 8)
	Lib.add_box(st, Vector3(0.0, 0.48, 0.0), Vector3(0.68, 0.32, 0.38), Vector3.ZERO, 0.64, 63 - 8)
	# Chunky stone cross stem & arms (zero thin bars!)
	Lib.add_box(st, Vector3(0.0, 1.32, 0.0), Vector3(0.32, 1.48, 0.24), Vector3.ZERO, 0.68, 63 - 8)
	Lib.add_box(st, Vector3(0.0, 1.54, 0.0), Vector3(1.10, 0.30, 0.24), Vector3.ZERO, 0.68)


static func _build_headstone_wide(buckets: Dictionary) -> void:
	var st := Lib.get_bucket(buckets, "stone_pale")
	var dk := Lib.get_bucket(buckets, "stone_dark")
	Lib.add_box(dk, Vector3(0.0, 0.02, 0.0), Vector3(1.68, 0.56, 0.58), Vector3.ZERO, 0.55, 63 - 8)
	Lib.add_box(st, Vector3(0.0, 0.72, 0.0), Vector3(1.44, 0.92, 0.30), Vector3.ZERO, 0.60, 63 - 8)
	Lib.add_box(dk, Vector3(0.0, 1.24, 0.0), Vector3(1.56, 0.16, 0.38), Vector3.ZERO, 0.60)
	Lib.add_box(st, Vector3(0.0, 1.40, 0.0), Vector3(0.76, 0.18, 0.28), Vector3.ZERO, 0.62)


static func _build_headstone_broken(buckets: Dictionary) -> void:
	var st := Lib.get_bucket(buckets, "stone_mossy")
	var dk := Lib.get_bucket(buckets, "stone_dark")
	Lib.add_box(dk, Vector3(0.0, 0.00, 0.0), Vector3(0.92, 0.50, 0.44), Vector3.ZERO, 0.62, 63 - 8)
	# Remaining jagged lower stump tilted slightly
	Lib.add_box(st, Vector3(-0.08, 0.58, 0.0), Vector3(0.74, 0.72, 0.24), Vector3(0.04, 0.0, 0.10), 0.66, 63 - 8)
	# Snapped upper top lying fallen in front on the grass
	Lib.add_box(st, Vector3(0.28, 0.12, 0.44), Vector3(0.66, 0.22, 0.46), Vector3(0.08, 0.42, -0.14), 0.66)


static func _build_headstone_tilted(buckets: Dictionary) -> void:
	var st := Lib.get_bucket(buckets, "stone_mossy")
	var dk := Lib.get_bucket(buckets, "stone_dark")
	var rot := Vector3(0.14, 0.06, -0.18)
	Lib.add_box(dk, Vector3(0.0, -0.02, 0.0), Vector3(0.90, 0.48, 0.42), Vector3(0.04, 0.0, -0.08), 0.64, 63 - 8)
	Lib.add_box(st, Vector3(-0.10, 0.68, 0.06), Vector3(0.76, 1.08, 0.24), rot, 0.66, 63 - 8)
	Lib.add_box(st, Vector3(-0.19, 1.24, 0.14), Vector3(0.54, 0.20, 0.22), rot, 0.66)


static func _build_wood_cross(buckets: Dictionary) -> void:
	var wd := Lib.get_bucket(buckets, "wood_coffin")
	var ir := Lib.get_bucket(buckets, "iron_rusted")
	# Chunky PS1/N64 weathered wooden cross (thick 16cm x 14cm timber beams!)
	Lib.add_box(wd, Vector3(0.0, 0.72, 0.0), Vector3(0.18, 1.92, 0.15), Vector3(0.04, 0.0, -0.07), 0.72, 63 - 8)
	Lib.add_box(wd, Vector3(-0.04, 1.18, 0.06), Vector3(0.94, 0.17, 0.14), Vector3(0.04, 0.0, -0.04), 0.72)
	Lib.add_box(ir, Vector3(-0.03, 1.18, 0.06), Vector3(0.24, 0.23, 0.20), Vector3(0.04, 0.0, -0.06), 0.85)


static func _build_grave_mound(buckets: Dictionary, open_trench: bool) -> void:
	var earth := Lib.get_bucket(buckets, "earth_grave")
	var curb := Lib.get_bucket(buckets, "stone_dark")
	# Low weathered stone grave border curb grounded to -0.25m
	Lib.add_box(curb, Vector3(-0.62, 0.04, 0.0), Vector3(0.18, 0.42, 2.30), Vector3.ZERO, 0.65, 63 - 8)
	Lib.add_box(curb, Vector3( 0.62, 0.04, 0.0), Vector3(0.18, 0.42, 2.30), Vector3.ZERO, 0.65, 63 - 8)
	Lib.add_box(curb, Vector3(0.0, 0.04, -1.08), Vector3(1.42, 0.42, 0.18), Vector3.ZERO, 0.65, 63 - 8)
	Lib.add_box(curb, Vector3(0.0, 0.04,  1.08), Vector3(1.42, 0.42, 0.18), Vector3.ZERO, 0.65, 63 - 8)
	if not open_trench:
		# Raised faceted earthen burial mound
		Lib.add_box(earth, Vector3(0.0, 0.16, 0.0), Vector3(1.06, 0.36, 1.98), Vector3.ZERO, 0.60, 63 - 8)
		Lib.add_box(earth, Vector3(0.0, 0.36, -0.04), Vector3(0.74, 0.18, 1.56), Vector3(0.02, 0.0, 0.0), 0.62, 63 - 8)
	else:
		# Collapsed/dug-out trench with spoil piles heaped along the sides
		Lib.add_box(earth, Vector3(0.0, -0.02, 0.0), Vector3(1.02, 0.18, 1.96), Vector3.ZERO, 0.62, 4)
		Lib.add_box(earth, Vector3(-0.98, 0.18, 0.12), Vector3(0.68, 0.44, 1.42), Vector3(0.05, 0.14, -0.18), 0.60, 63 - 8)
		Lib.add_box(earth, Vector3( 0.92, 0.14, -0.22), Vector3(0.58, 0.36, 1.18), Vector3(-0.04, -0.18, 0.15), 0.60, 63 - 8)


static func _build_coffin(buckets: Dictionary, with_cross: bool) -> void:
	var wd := Lib.get_bucket(buckets, "wood_coffin")
	var dk := Lib.get_bucket(buckets, "wood_pew")
	var br := Lib.get_bucket(buckets, "brass_tarnished")
	# Classic hexagonal tapered wooden coffin (head wider, foot narrower)
	Lib.add_box(wd, Vector3(0.0, 0.24, -0.32), Vector3(0.84, 0.48, 0.92), Vector3.ZERO, 0.65, 63 - 8)
	Lib.add_box(wd, Vector3(0.0, 0.24,  0.54), Vector3(0.66, 0.46, 0.94), Vector3.ZERO, 0.65, 63 - 8)
	Lib.add_box(wd, Vector3(0.0, 0.24, -0.94), Vector3(0.66, 0.46, 0.42), Vector3.ZERO, 0.65, 63 - 8)
	# Slightly overhanging beveled lid
	Lib.add_box(dk, Vector3(0.0, 0.52, -0.32), Vector3(0.90, 0.12, 0.96), Vector3.ZERO, 0.68)
	Lib.add_box(dk, Vector3(0.0, 0.52,  0.54), Vector3(0.72, 0.12, 0.96), Vector3.ZERO, 0.68)
	Lib.add_box(dk, Vector3(0.0, 0.52, -0.94), Vector3(0.72, 0.12, 0.44), Vector3.ZERO, 0.68)
	if with_cross:
		Lib.add_box(br, Vector3(0.0, 0.62, -0.10), Vector3(0.14, 0.10, 0.98), Vector3.ZERO, 0.85)
		Lib.add_box(br, Vector3(0.0, 0.62, -0.38), Vector3(0.54, 0.10, 0.14), Vector3.ZERO, 0.85)


static func _build_pillar(buckets: Dictionary) -> void:
	var br := Lib.get_bucket(buckets, "brick_old")
	var st := Lib.get_bucket(buckets, "stone_dark")
	var pale := Lib.get_bucket(buckets, "stone_pale")
	# Massive grounded brick gate pier (-0.55m -> 3.05m)
	Lib.add_box(st, Vector3(0.0, 0.05, 0.0), Vector3(0.94, 1.20, 0.94), Vector3.ZERO, 0.52, 63 - 8)
	Lib.add_box(br, Vector3(0.0, 1.60, 0.0), Vector3(0.74, 2.02, 0.74), Vector3.ZERO, 0.56, 63 - 8)
	Lib.add_box(pale, Vector3(0.0, 2.68, 0.0), Vector3(0.96, 0.22, 0.96), Vector3.ZERO, 0.58)
	Lib.add_pyramid_spire(st, Vector3(0.0, 2.79, 0.0), 0.70, 0.70, 0.42, 1.0)


static func _build_fence(buckets: Dictionary, broken: bool) -> void:
	var br := Lib.get_bucket(buckets, "brick_old")
	var st := Lib.get_bucket(buckets, "stone_dark")
	var ir := Lib.get_bucket(buckets, "iron_rusted")
	# Low brick curb plinth grounded to -0.45m (3.6m span along X)
	Lib.add_box(br, Vector3(0.0, 0.12, 0.0), Vector3(3.60, 1.14, 0.42), Vector3.ZERO, 0.52, 63 - 8)
	Lib.add_box(st, Vector3(0.0, 0.74, 0.0), Vector3(3.66, 0.14, 0.50), Vector3.ZERO, 0.55)
	# Twin chunky end stone posts
	for sx: float in [-1.72, 1.72]:
		var ph := 2.45 if (not broken or sx < 0.0) else 1.75
		Lib.add_box(br, Vector3(sx, 0.70 + (ph - 0.70) * 0.5, 0.0), Vector3(0.46, ph - 0.70, 0.46), Vector3.ZERO, 0.58, 63 - 8)
		Lib.add_box(st, Vector3(sx, ph + 0.08, 0.0), Vector3(0.56, 0.16, 0.56), Vector3.ZERO, 0.60)
	# Horizontal iron top & bottom rails (chunky >= 11cm!)
	if not broken:
		Lib.add_box(ir, Vector3(0.0, 1.08, 0.0), Vector3(3.26, 0.12, 0.12), Vector3.ZERO, 0.75)
		Lib.add_box(ir, Vector3(0.0, 2.18, 0.0), Vector3(3.26, 0.13, 0.13), Vector3.ZERO, 0.75)
	else:
		Lib.add_box(ir, Vector3(-0.78, 1.08, 0.0), Vector3(1.62, 0.12, 0.12), Vector3(0.0, 0.0, -0.06), 0.75)
		Lib.add_box(ir, Vector3(-0.82, 2.12, 0.02), Vector3(1.52, 0.13, 0.13), Vector3(0.04, 0.0, -0.14), 0.75)
		Lib.add_box(ir, Vector3( 0.92, 1.06, 0.04), Vector3(1.26, 0.12, 0.12), Vector3(0.0, 0.0, 0.10), 0.75)
	# 7 Chunky wrought-iron vertical picket bars with spear tips (r >= 0.055m enforced by add_cylinder!)
	for i in range(7):
		var px := -1.26 + float(i) * 0.42
		if broken and (i == 3 or i == 4):
			# Snapped stub picket for breached gap
			Lib.add_cylinder(ir, ir, Vector3(px, 0.76, 0.0), Vector3(px + 0.06, 1.18, 0.05), 0.058, 0.055, 5, false, true)
			continue
		var top_y := 2.44 if not broken else (2.36 if i < 3 else 1.88)
		var lean := Vector3(0.0, 0.0, 0.0) if not broken else Vector3((float(i) - 3.0) * 0.03, 0.0, 0.08)
		Lib.add_cylinder(ir, ir, Vector3(px, 0.76, 0.0), Vector3(px, top_y, 0.0) + lean, 0.058, 0.055, 5, false, false)
		Lib.add_cylinder(ir, ir, Vector3(px, top_y, 0.0) + lean, Vector3(px, top_y + 0.22, 0.0) + lean, 0.072, 0.002, 4, false, false)


static func _build_gate(buckets: Dictionary, is_open: bool) -> void:
	var br := Lib.get_bucket(buckets, "brick_old")
	var st := Lib.get_bucket(buckets, "stone_dark")
	var pale := Lib.get_bucket(buckets, "stone_pale")
	var ir := Lib.get_bucket(buckets, "iron_rusted")

	# Massive twin brick & stone gate piers flanking 3.8m wide road pass (-0.60m -> 3.45m)
	for sx: float in [-2.35, 2.35]:
		Lib.add_box(st, Vector3(sx, 0.15, 0.0), Vector3(1.12, 1.50, 1.12), Vector3.ZERO, 0.48, 63 - 8)
		Lib.add_box(br, Vector3(sx, 1.95, 0.0), Vector3(0.92, 2.25, 0.92), Vector3.ZERO, 0.52, 63 - 8)
		Lib.add_box(pale, Vector3(sx, 3.16, 0.0), Vector3(1.16, 0.24, 1.16), Vector3.ZERO, 0.54)
		Lib.add_pyramid_spire(st, Vector3(sx, 3.28, 0.0), 0.84, 0.84, 0.54, 1.1)

	# Overhead Gothic Wrought-Iron Archway spanning between piers (chunky beams!)
	Lib.add_beam(ir, Vector3(-2.10, 3.18, 0.0), Vector3(-0.85, 3.92, 0.0), 0.16, 0.16, true, true)
	Lib.add_beam(ir, Vector3(-0.85, 3.92, 0.0), Vector3( 0.85, 3.92, 0.0), 0.16, 0.16, true, true)
	Lib.add_beam(ir, Vector3( 0.85, 3.92, 0.0), Vector3( 2.10, 3.18, 0.0), 0.16, 0.16, true, true)
	# Small chunky iron cross crowning the cemetery arch apex
	Lib.add_box(ir, Vector3(0.0, 4.28, 0.0), Vector3(0.14, 0.72, 0.14), Vector3.ZERO, 0.80)
	Lib.add_box(ir, Vector3(0.0, 4.38, 0.0), Vector3(0.46, 0.13, 0.13), Vector3.ZERO, 0.80)

	# Twin Heavy Rusted Iron Gate Leaves (either locked shut across path, or swung wide open inward!)
	for side: float in [-1.0, 1.0]:
		var hinge := Vector3(side * 1.84, 0.0, 0.0)
		var yaw := (side * 1.28) if is_open else 0.0
		var leaf_dir := Vector3(-side * cos(yaw), 0.0, -sin(absf(yaw)))
		var leaf_w := 1.76
		var mid := hinge + leaf_dir * (leaf_w * 0.5)
		var end_p := hinge + leaf_dir * leaf_w
		# Frame rails & diagonal brace
		Lib.add_beam(ir, hinge + Vector3(0, 0.34, 0), end_p + Vector3(0, 0.34, 0), 0.13, 0.13, true, true)
		Lib.add_beam(ir, hinge + Vector3(0, 2.52, 0), end_p + Vector3(0, 2.86, 0), 0.14, 0.14, true, true)
		Lib.add_beam(ir, hinge + Vector3(0, 0.38, 0), end_p + Vector3(0, 2.74, 0), 0.11, 0.11, true, true)
		# 4 Chunky vertical spear bars per gate leaf
		for k in range(4):
			var frac := (float(k) + 0.35) / 3.7
			var bp := hinge + leaf_dir * (leaf_w * frac)
			var top_y := lerpf(2.58, 2.94, frac)
			Lib.add_cylinder(ir, ir, bp + Vector3(0, 0.20, 0), bp + Vector3(0, top_y, 0), 0.058, 0.055, 5, false, false)
			Lib.add_cylinder(ir, ir, bp + Vector3(0, top_y, 0), bp + Vector3(0, top_y + 0.22, 0), 0.072, 0.002, 4, false, false)
		# Lock plate center clasp when closed
		if not is_open and side < 0.0:
			Lib.add_box(st, mid * 0.0 + Vector3(0.0, 1.44, 0.0), Vector3(0.32, 0.42, 0.22), Vector3.ZERO, 0.85)


static func _build_fallen_candelabra(buckets: Dictionary) -> void:
	var br := Lib.get_bucket(buckets, "brass_tarnished")
	var st := Lib.get_bucket(buckets, "stone_pale")
	# Toppled chunky multi-branch brass chapel candelabra lying on its side (y = 0.14m)
	Lib.add_cylinder(br, br, Vector3(-0.78, 0.16, 0.0), Vector3(-0.56, 0.16, 0.0), 0.26, 0.12, 6, true, true)
	Lib.add_cylinder(br, br, Vector3(-0.56, 0.16, 0.0), Vector3( 0.72, 0.16, 0.04), 0.072, 0.062, 6, false, true)
	# Twin curved chunky side candle arms + center candle cup
	Lib.add_beam(br, Vector3(0.56, 0.16, 0.02), Vector3(0.76, 0.16, -0.34), 0.095, 0.095, true, true)
	Lib.add_beam(br, Vector3(0.56, 0.16, 0.02), Vector3(0.76, 0.16,  0.38), 0.095, 0.095, true, true)
	# Stubby melted wax candle stubs
	Lib.add_cylinder(st, st, Vector3(0.74, 0.16,  0.04), Vector3(0.92, 0.18,  0.06), 0.056, 0.055, 5, false, true)
	Lib.add_cylinder(st, st, Vector3(0.76, 0.16, -0.34), Vector3(0.92, 0.15, -0.38), 0.056, 0.055, 5, false, true)
