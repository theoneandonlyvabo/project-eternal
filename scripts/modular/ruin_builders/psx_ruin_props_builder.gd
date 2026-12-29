@tool
extends Object
class_name PsxRuinPropsBuilder

# 7 Low-Poly PSX Village, Roadside & Wilderness Ruin Props
# (Stone Village Well, Broken Wooden Cart, Tall & Broken Pillars, Ruined Wall Corner, Waystone Cairn, Signpost)
# Strict poly budgets: roadside/micro props <= 120 tris, well/cart <= 250 tris!

const Lib := preload("res://scripts/modular/ruin_builders/psx_ruin_primitives.gd")


static func get_entries() -> Dictionary:
	return {
		"stone_village_well": {
			"category": "village", "budget": 250, "tier": "env",
			"collider": "cylinder", "col_r": 0.92, "col_h": 2.65, "walkable": false, "enterable": false,
			"footprint": Vector3(1.9, 2.8, 1.9), "label": "Roofed Medieval Cobblestone Village Well",
		},
		"broken_wooden_cart": {
			"category": "village", "budget": 250, "tier": "env",
			"collider": "box", "col_box": Vector3(2.45, 1.15, 1.55), "walkable": false, "enterable": false,
			"footprint": Vector3(2.5, 1.15, 1.6), "label": "Abandoned Broken Medieval Wooden Cart",
		},
		"ruined_pillar_tall": {
			"category": "ruins", "budget": 120, "tier": "small",
			"collider": "cylinder", "col_r": 0.44, "col_h": 3.85, "walkable": false, "enterable": false,
			"footprint": Vector3(0.95, 3.9, 0.95), "label": "Tall Fractured Stone Ruin Column",
		},
		"ruined_pillar_broken": {
			"category": "ruins", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(2.05, 1.55, 1.15), "walkable": false, "enterable": false,
			"footprint": Vector3(2.1, 1.55, 1.2), "label": "Broken Stone Column Stump & Fallen Drum",
		},
		"ruined_wall_corner": {
			"category": "ruins", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(3.6, 2.15, 2.8), "walkable": false, "enterable": false,
			"footprint": Vector3(3.6, 2.15, 2.8), "label": "Crumbling L-Shaped Mossy Ruin Wall",
		},
		"waystone_cairn": {
			"category": "ruins", "budget": 120, "tier": "small",
			"collider": "cylinder", "col_r": 0.48, "col_h": 2.25, "walkable": false, "enterable": false,
			"footprint": Vector3(1.0, 2.25, 1.0), "label": "Carved Ancient Trail Waystone Monolith",
		},
		"weathered_signpost": {
			"category": "village", "budget": 120, "tier": "small",
			"collider": "cylinder", "col_r": 0.22, "col_h": 2.55, "walkable": false, "enterable": false,
			"footprint": Vector3(1.3, 2.65, 1.1), "label": "Weathered Wooden Crossroads Signpost",
		},
	}


static func build(asset_id: String, buckets: Dictionary) -> void:
	match asset_id:
		"stone_village_well":   _build_stone_well(buckets)
		"broken_wooden_cart":   _build_broken_cart(buckets)
		"ruined_pillar_tall":   _build_pillar_tall(buckets)
		"ruined_pillar_broken": _build_pillar_broken(buckets)
		"ruined_wall_corner":   _build_ruined_wall_corner(buckets)
		"waystone_cairn":       _build_waystone_cairn(buckets)
		"weathered_signpost":   _build_signpost(buckets)


static func _build_stone_well(buckets: Dictionary) -> void:
	# Circular 8-sided mossy stone well with A-frame timber roof canopy & rope windlass (<= 250 tris)
	var moss := Lib.get_bucket(buckets, "ashlar_moss")
	var slate := Lib.get_bucket(buckets, "slate_dark")
	var void_st := Lib.get_bucket(buckets, "cave_void")
	var dark := Lib.get_bucket(buckets, "timber_dark")
	var warm := Lib.get_bucket(buckets, "timber_warm")
	var rope := Lib.get_bucket(buckets, "rope")

	# Stone cylinder well basin grounded to -0.45m -> +0.92m + dark well shadow throat
	Lib.add_cylinder(moss, slate, Vector3(0.0, -0.45, 0.0), Vector3(0.0, 0.90, 0.0), 0.88, 0.84, 8, false, true, 0.62)
	Lib.add_cylinder(void_st, void_st, Vector3(0.0, 0.88, 0.0), Vector3(0.0, 0.93, 0.0), 0.62, 0.62, 6, false, true)
	# 2 vertical timber canopy support posts
	Lib.add_box(dark, Vector3(-0.76, 1.48, 0.0), Vector3(0.14, 1.48, 0.14), Vector3.ZERO, 0.72, 63 - 8)
	Lib.add_box(dark, Vector3( 0.76, 1.48, 0.0), Vector3(0.14, 1.48, 0.14), Vector3.ZERO, 0.72, 63 - 8)
	# Windlass axle + coiled rope drum + hanging wooden bucket
	Lib.add_cylinder(dark, dark, Vector3(-0.76, 1.48, 0.0), Vector3(0.76, 1.48, 0.0), 0.055, 0.055, 5, false, false)
	Lib.add_cylinder(rope, rope, Vector3(-0.24, 1.48, 0.0), Vector3(0.24, 1.48, 0.0), 0.095, 0.095, 5, true, true)
	Lib.add_beam(rope, Vector3(0.0, 1.48, 0.0), Vector3(0.0, 1.10, 0.0), 0.03, 0.03)
	Lib.add_cylinder(warm, dark, Vector3(0.0, 0.92, 0.0), Vector3(0.0, 1.16, 0.0), 0.13, 0.16, 6, false, true)
	# Small pitched plank canopy roof
	Lib.add_box(warm, Vector3(0.0, 2.38,  0.46), Vector3(1.98, 0.10, 1.15), Vector3(0.62, 0.0, 0.0), 0.68)
	Lib.add_box(warm, Vector3(0.0, 2.38, -0.46), Vector3(1.98, 0.10, 1.15), Vector3(-0.62, 0.0, 0.0), 0.68)


static func _build_broken_cart(buckets: Dictionary) -> void:
	# Abandoned tilted 2-wheel medieval wooden cart with 1 intact wheel & 1 detached wheel (<= 250 tris!)
	var warm := Lib.get_bucket(buckets, "timber_warm")
	var dark := Lib.get_bucket(buckets, "timber_dark")
	var iron := Lib.get_bucket(buckets, "iron")

	# Tilted cart cargo bed & side rails (nose dipping down onto ground along +Z!)
	var tilt := Vector3(0.18, 0.0, -0.10)
	Lib.add_box(warm, Vector3(0.0, 0.56, -0.15), Vector3(1.22, 0.10, 1.75), tilt, 0.68)
	Lib.add_box(dark, Vector3(-0.56, 0.84, -0.15), Vector3(0.08, 0.48, 1.72), tilt, 0.72)
	Lib.add_box(dark, Vector3( 0.56, 0.84, -0.15), Vector3(0.08, 0.48, 1.72), tilt, 0.72)
	Lib.add_box(dark, Vector3(0.0, 0.86, -0.96), Vector3(1.20, 0.46, 0.08), tilt, 0.72)
	# 2 forward wooden pulling shafts resting on the ground (+Z)
	Lib.add_beam(dark, Vector3(-0.44, 0.44, 0.60), Vector3(-0.44, 0.08, 1.65), 0.08, 0.08, false, true)
	Lib.add_beam(dark, Vector3( 0.44, 0.52, 0.60), Vector3( 0.44, 0.10, 1.65), 0.08, 0.08, false, true)
	# Axle bar
	Lib.add_beam(dark, Vector3(-0.78, 0.44, -0.18), Vector3(0.76, 0.34, -0.18), 0.09, 0.09, true, true)
	# Left intact 8-sided banded wheel (upright)
	Lib.add_cylinder(iron, warm, Vector3(-0.78, 0.46, -0.18), Vector3(-0.68, 0.46, -0.18), 0.46, 0.46, 8, true, true)
	# Right detached wheel fallen flat beside axle on ground
	Lib.add_cylinder(iron, warm, Vector3(0.86, 0.02, 0.16), Vector3(0.86, 0.12, 0.16), 0.44, 0.44, 8, false, true)


static func _build_pillar_tall(buckets: Dictionary) -> void:
	# Tall fractured hexagonal weathered ashlar column (<= 120 tris)
	var ashlar := Lib.get_bucket(buckets, "ashlar")
	var slate := Lib.get_bucket(buckets, "slate_dark")
	var moss := Lib.get_bucket(buckets, "ashlar_moss")

	# Grounded stepped square plinth (-0.50m -> +0.42m)
	Lib.add_box(slate, Vector3(0.0, -0.04, 0.0), Vector3(0.92, 0.92, 0.92), Vector3.ZERO, 0.55, 63 - 8)
	# Main tall 6-sided shaft + slightly angled sheared top block
	Lib.add_cylinder(ashlar, slate, Vector3(0.0, 0.40, 0.0), Vector3(0.0, 3.25, 0.0), 0.35, 0.32, 6, false, true, 0.55)
	Lib.add_box(moss, Vector3(-0.04, 3.45, 0.02), Vector3(0.56, 0.58, 0.52), Vector3(0.22, 0.35, -0.28), 0.60)


static func _build_pillar_broken(buckets: Dictionary) -> void:
	# Short broken stone column stump + fallen drum resting beside it (<= 120 tris)
	var ashlar := Lib.get_bucket(buckets, "ashlar")
	var slate := Lib.get_bucket(buckets, "slate_dark")
	var moss := Lib.get_bucket(buckets, "ashlar_moss")

	Lib.add_box(slate, Vector3(-0.42, -0.06, 0.0), Vector3(0.90, 0.84, 0.90), Vector3.ZERO, 0.55, 63 - 8)
	Lib.add_cylinder(ashlar, slate, Vector3(-0.42, 0.34, 0.0), Vector3(-0.42, 1.48, 0.0), 0.34, 0.32, 6, false, true, 0.55)
	# Fallen broken stone drum partially sunk in ground beside stump
	Lib.add_cylinder(moss, ashlar, Vector3(0.18, 0.24, 0.14), Vector3(1.18, 0.22, -0.22), 0.32, 0.30, 6, true, true, 0.55)


static func _build_ruined_wall_corner(buckets: Dictionary) -> void:
	# Crumbling L-shaped mossy stone foundation wall (grounded to -0.55m, <= 120 tris)
	var moss := Lib.get_bucket(buckets, "ashlar_moss")
	var ashlar := Lib.get_bucket(buckets, "ashlar")
	var slate := Lib.get_bucket(buckets, "slate_dark")

	# Corner pier
	Lib.add_box(slate, Vector3(-1.10, 0.80, -0.85), Vector3(0.86, 2.70, 0.86), Vector3.ZERO, 0.48, 63 - 8)
	# +X wing stepping down
	Lib.add_box(moss, Vector3(0.10, 0.55, -0.85), Vector3(1.70, 2.20, 0.64), Vector3.ZERO, 0.48, 63 - 8)
	Lib.add_box(ashlar, Vector3(1.30, 0.15, -0.85), Vector3(0.95, 1.40, 0.60), Vector3.ZERO, 0.48, 63 - 8)
	# +Z wing stepping down
	Lib.add_box(moss, Vector3(-1.10, 0.42, 0.35), Vector3(0.64, 1.94, 1.65), Vector3.ZERO, 0.48, 63 - 8)
	Lib.add_box(ashlar, Vector3(-1.10, 0.06, 1.42), Vector3(0.58, 1.22, 0.80), Vector3.ZERO, 0.48, 63 - 8)


static func _build_waystone_cairn(buckets: Dictionary) -> void:
	# Carved ancient trail waystone obelisk / boundary cairn (grounded to -0.45m, <= 120 tris)
	var slate := Lib.get_bucket(buckets, "slate_dark")
	var moss := Lib.get_bucket(buckets, "ashlar_moss")
	var frieze := Lib.get_bucket(buckets, "gothic_frieze")

	Lib.add_box(slate, Vector3(0.0, -0.08, 0.0), Vector3(0.96, 0.74, 0.96), Vector3.ZERO, 0.55, 63 - 8)
	Lib.add_cylinder(moss, slate, Vector3(0.0, 0.28, 0.0), Vector3(0.0, 1.82, 0.0), 0.34, 0.22, 4, false, false, 0.60, 0.7854)
	Lib.add_box(frieze, Vector3(0.0, 1.15, 0.0), Vector3(0.54, 0.42, 0.54), Vector3.ZERO, 0.75)
	Lib.add_pyramid_spire(slate, Vector3(0.0, 1.82, 0.0), 0.36, 0.36, 0.44, 0.8)


static func _build_signpost(buckets: Dictionary) -> void:
	# Slightly leaning rustic wooden crossroads signpost with 2 directional arrow planks (<= 120 tris)
	var bark := Lib.get_bucket(buckets, "bark_post")
	var warm := Lib.get_bucket(buckets, "timber_warm")
	var slate := Lib.get_bucket(buckets, "slate_dark")

	# Base cairn stones around post foot (-0.45m -> +0.24m)
	Lib.add_box(slate, Vector3(0.0, -0.10, 0.0), Vector3(0.46, 0.68, 0.46), Vector3(0.0, 0.4, 0.0), 0.70, 63 - 8)
	# Leaning vertical wooden post
	Lib.add_cylinder(bark, warm, Vector3(0.0, -0.35, 0.0), Vector3(0.06, 2.58, -0.04), 0.085, 0.072, 5, false, true, 0.75)
	# Upper & lower directional plank signboards angled in different directions
	Lib.add_box(warm, Vector3(0.32, 2.28, 0.02), Vector3(0.86, 0.22, 0.05), Vector3(0.0, 0.22, 0.05), 0.85)
	Lib.add_box(warm, Vector3(-0.28, 1.92, -0.08), Vector3(0.80, 0.22, 0.05), Vector3(0.0, -0.45, -0.06), 0.85)
