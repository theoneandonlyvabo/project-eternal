@tool
extends Object
class_name PsxHousesRural

# Builders for the 4 Rural / Frontier / Wilderness ETERNAFALL houses:
#   1. house_woodcutter_cabin     (Ref: Old House #1, #4, #34)
#   2. house_stilt_lakehouse      (Ref: Old Lake House #3, #9, #29-#33)
#   3. house_stone_hearth_cottage (Ref: Medieval House #13, #22-#24)
#   4. house_nordic_longhouse     (Ref: Medieval House #11, #12)

const K := preload("res://scripts/modular/house_builders/psx_house_kit.gd")


static func build(
	house_id: String,
	ext: Node3D,
	intr: Node3D,
	abandoned: bool,
	enable_lights: bool
) -> Dictionary:
	var m := K.get_materials(abandoned)
	match house_id:
		"house_woodcutter_cabin":
			return _build_woodcutter_cabin(ext, intr, m, abandoned, enable_lights)
		"house_stilt_lakehouse":
			return _build_stilt_lakehouse(ext, intr, m, abandoned, enable_lights)
		"house_stone_hearth_cottage":
			return _build_stone_hearth_cottage(ext, intr, m, abandoned, enable_lights)
		"house_nordic_longhouse":
			return _build_nordic_longhouse(ext, intr, m, abandoned, enable_lights)
	return {"doors": [], "interior_bounds": []}


# ===========================================================================
# 1. WOODCUTTER CABIN — Weathered Timber Cabin (Old House #1, #4, #34)
# ===========================================================================

static func _build_woodcutter_cabin(ext: Node3D, intr: Node3D, m: Dictionary, abandoned: bool, enable_lights: bool) -> Dictionary:
	var doors: Array[Node3D] = []
	var fy := 0.36
	var wall_h := 3.28

	# --- FOUNDATION & FLOOR (extends to y = -0.65m for sloped terrain grounding) ---
	K.static_box(ext, Vector3(1.1, (fy - 0.65) * 0.5, 0.0), Vector3(7.6, fy + 0.65, 5.6), m["timber_dark"], Vector3.ZERO, "MainFoundation")
	K.static_box(ext, Vector3(-3.8, (fy - 0.65) * 0.5, 0.3), Vector3(2.6, fy + 0.65, 4.0), m["timber_dark"], Vector3.ZERO, "ShedFoundation")
	# Front wooden porch deck
	K.static_box(ext, Vector3(1.1, (fy - 0.55) * 0.5, 3.45), Vector3(7.4, fy + 0.55, 1.55), m["plank_weathered"], Vector3.ZERO, "PorchDeck")
	# Smooth sloped timber entry step (Sloped-Stair Rule!)
	K.build_sloped_stair(ext, Vector3(0.4, 0.0, 5.05), Vector3(0.4, fy, 4.22), 2.1, 3, m["stair_wood"], m["timber_dark"], 0.45, false, null, "SlopedStairPorch")

	# Interior floor boards (part of Interior so culled until opened)
	K.mesh_box(intr, Vector3(1.1, fy + 0.02, 0.0), Vector3(7.1, 0.04, 5.1), m["plank_floor"])
	K.mesh_box(intr, Vector3(-3.8, fy + 0.02, 0.3), Vector3(2.3, 0.04, 3.5), m["plank_floor"])

	# --- MAIN CABIN WALLS (x in [-2.6, +4.8], z in [-2.7, +2.7]) ---
	# Back wall (-Z = -2.7) with rear window
	K.build_wall_segment(ext, Vector3(1.1, fy, -2.7), 7.4, wall_h, 0.26, 0.0, m["plank_weathered"], [
		{"x": 0.2, "w": 1.30, "y0": 1.05, "y1": 2.35},
	])
	K.build_window(ext, Vector3(1.3, fy + 1.70, -2.7), PI, 1.30, 1.30, m, abandoned, true, true)

	# Front wall (+Z = +2.7) with doorway at x = +0.4 (local -0.7) and window at x = +3.0 (local +1.9)
	K.build_wall_segment(ext, Vector3(1.1, fy, 2.7), 7.4, wall_h, 0.26, 0.0, m["plank_weathered"], [
		{"x": -0.7, "w": 1.38, "y0": 0.0, "y1": 2.36},
		{"x": 1.9, "w": 1.48, "y0": 1.00, "y1": 2.38},
	])
	var main_door := K.build_hinged_door(ext, Vector3(0.4, fy, 2.7), 0.0, 1.38, 2.36, m, 98.0, "CabinFrontDoor")
	doors.append(main_door)
	K.build_window(ext, Vector3(3.0, fy + 1.69, 2.7), 0.0, 1.48, 1.38, m, abandoned, true, true)

	# Right wall (+X = +4.8) solid timber with small upper window
	K.build_wall_segment(ext, Vector3(4.8, fy, 0.0), 5.4, wall_h, 0.26, PI * 0.5, m["plank_weathered"], [
		{"x": 0.0, "w": 1.15, "y0": 1.10, "y1": 2.25},
	])
	K.build_window(ext, Vector3(4.8, fy + 1.68, 0.0), PI * 0.5, 1.15, 1.15, m, abandoned, true, false)

	# Left wall (-X = -2.6) with interior open pass-through into attached side shed!
	K.build_wall_segment(ext, Vector3(-2.6, fy, 0.0), 5.4, wall_h, 0.26, PI * 0.5, m["plank_weathered"], [
		{"x": -0.2, "w": 1.50, "y0": 0.0, "y1": 2.35},
	])

	# --- ATTACHED LEFT SIDE SHED (x in [-5.0, -2.6], z in [-1.6, +2.2], h = 2.75m) ---
	var shed_h := 2.75
	K.build_wall_segment(ext, Vector3(-3.8, fy, 2.2), 2.4, shed_h, 0.24, 0.0, m["plank_weathered"], [
		{"x": 0.0, "w": 1.05, "y0": 1.00, "y1": 2.05},
	])
	K.build_window(ext, Vector3(-3.8, fy + 1.52, 2.2), 0.0, 1.05, 1.05, m, abandoned, true, true)
	K.build_wall_segment(ext, Vector3(-3.8, fy, -1.6), 2.4, shed_h, 0.24, 0.0, m["plank_weathered"])
	K.build_wall_segment(ext, Vector3(-5.0, fy, 0.3), 3.8, shed_h, 0.24, PI * 0.5, m["plank_weathered"])
	# Sloped plank shed roof
	K.static_box(ext, Vector3(-3.95, fy + shed_h + 0.14, 0.3), Vector3(3.0, 0.20, 4.5), m["roof_plank"], Vector3(0.0, 0.0, 0.16), "ShedRoof")

	# Heavy vertical corner & structural log posts (Ref #1, #4 rustic timber silhouette)
	for cp in [
		Vector3(-2.66, fy + wall_h * 0.5, -2.76), Vector3(4.86, fy + wall_h * 0.5, -2.76),
		Vector3(-2.66, fy + wall_h * 0.5, 2.76), Vector3(4.86, fy + wall_h * 0.5, 2.76),
		Vector3(-5.04, fy + shed_h * 0.5, -1.64), Vector3(-5.04, fy + shed_h * 0.5, 2.24),
	]:
		K.mesh_box(ext, cp, Vector3(0.24, wall_h if cp.x > -3.0 else shed_h, 0.24), m["timber_dark"])
	# Porch corner support posts tucked cleanly beneath main front roof eaves (no poking through slope!)
	K.static_box(ext, Vector3(4.62, fy + 1.34, 3.66), Vector3(0.20, 2.68, 0.20), m["timber_dark"])
	K.static_box(ext, Vector3(-1.85, fy + 1.34, 3.66), Vector3(0.20, 2.68, 0.20), m["timber_dark"])
	K.mesh_box(ext, Vector3(1.38, fy + 2.66, 3.66), Vector3(6.8, 0.20, 0.20), m["timber_dark"])

	# --- MAIN PITCHED PLANK GABLE ROOF ---
	K.build_gable_roof(
		ext, Vector3(1.1, fy + wall_h, 0.0), 7.4, 5.4, 2.55, 1.35, 0.55, 0.22,
		true, m["roof_plank"], m["timber_dark"], m["plank_weathered"], false, true
	)
	# Compact stone chimney stack outside back-right corner (aligned with interior stove hearth, zero interior protrusion!)
	K.static_box(ext, Vector3(4.25, fy + 3.4, -3.15), Vector3(1.00, 6.8, 1.00), m["stone_mossy"], Vector3.ZERO, "CabinChimney")
	K.mesh_box(ext, Vector3(4.25, fy + 6.92, -3.15), Vector3(1.16, 0.20, 1.16), m["stone_ashlar"])

	# --- EXTERIOR STORYTELLING CLUTTER (Woodcutter Yard) ---
	# Rustic pole fence wrapping around front & sides (leaving clear path to front porch!)
	K.build_fence_run(ext, Vector3(-5.6, 0.0, 4.6), Vector3(-1.1, 0.0, 4.6), m["timber_mid"], 1.02, "rustic")
	K.build_fence_run(ext, Vector3(1.9, 0.0, 4.6), Vector3(5.6, 0.0, 4.6), m["timber_mid"], 1.02, "rustic")
	K.build_fence_run(ext, Vector3(-5.6, 0.0, -2.5), Vector3(-5.6, 0.0, 4.6), m["timber_mid"], 1.02, "rustic")
	K.build_fence_run(ext, Vector3(5.6, 0.0, -2.8), Vector3(5.6, 0.0, 4.6), m["timber_mid"], 1.02, "rustic")
	# Stick drying screen on right side offset cleanly away from right window (Ref #34 signature!)
	K.prop_drying_rack(ext, Vector3(5.25, 0.0, -1.65), PI * 0.5, m, "sticks")
	K.prop_chopping_block(ext, Vector3(-2.8, 0.0, 3.6), m)
	K.prop_firewood_stack(ext, Vector3(-4.2, 0.0, 2.85), 0.0, m)
	K.prop_barrel(ext, Vector3(1.55, fy, 3.22), m, 0.95, abandoned)
	K.prop_barrel(ext, Vector3(2.20, fy, 3.35), m, 0.85, false)
	K.prop_bench(ext, Vector3(3.25, fy, 3.32), 0.0, m, 1.55, abandoned)
	K.prop_wall_lantern(ext, Vector3(-0.55, fy + 2.15, 2.90), 0.0, m, abandoned, enable_lights)

	# --- INTERIOR FURNISHINGS (CULLED UNTIL DOOR OPENS!) ---
	# Corner stone stove hearth directly under chimney (x=3.75, z=-1.75)
	K.build_stone_hearth(intr, Vector3(3.75, fy, -1.75), -PI * 0.25, m, abandoned, enable_lights, 0.85)
	# Rough woodcutter workbench & stools
	K.prop_table(intr, Vector3(1.3, fy, -0.2), 0.0, m, abandoned, 1.85, 0.95, "craft")
	K.prop_stool(intr, Vector3(0.8, fy, 0.65), m, abandoned)
	K.prop_bench(intr, Vector3(1.5, fy, -1.10), 0.0, m, 1.55, abandoned)
	# Humble straw & hide woodcutter cot + woven rug + storage chest (NO bookshelves!)
	K.prop_bed(intr, Vector3(-1.35, fy, -1.45), 0.0, m, "straw")
	K.prop_rug(intr, Vector3(1.2, fy, 0.1), Vector2(2.6, 2.0), m, false)
	K.prop_chest(intr, Vector3(-1.35, fy, 1.85), PI, m)
	K.prop_barrel(intr, Vector3(4.0, fy, 1.75), m, 0.95, abandoned)
	K.prop_sack_cluster(intr, Vector3(3.9, fy, 0.45), 0.4, m, 3)
	K.prop_clay_pot(intr, Vector3(2.7, fy, -2.1), m, 0.9)
	# Side shed interior packed with firewood, crates & drying hide
	K.prop_firewood_stack(intr, Vector3(-4.2, fy, -0.9), PI * 0.5, m)
	K.prop_crate(intr, Vector3(-4.2, fy, 1.1), 0.15, m, Vector3(0.82, 0.78, 0.82))
	K.prop_crate(intr, Vector3(-3.3, fy, 1.2), -0.22, m, Vector3(0.66, 0.64, 0.66))
	K.prop_sack_cluster(intr, Vector3(-3.4, fy, -0.8), 1.1, m, 2)
	K.add_point_light(intr, Vector3(1.0, fy + 2.85, 0.0), Color(1.0, 0.74, 0.42), 1.75, 9.5, (not abandoned) and enable_lights)

	return {
		"doors": doors,
		"interior_bounds": [
			AABB(Vector3(-2.6, fy - 0.1, -2.7), Vector3(7.4, wall_h + 2.0, 5.4)),
			AABB(Vector3(-5.0, fy - 0.1, -1.6), Vector3(2.4, shed_h + 0.5, 3.8)),
		],
	}


# ===========================================================================
# 2. STILT LAKEHOUSE — Pier & Stilt Boathouse (Old Lake House #3, #9, #29-#33)
# ===========================================================================

static func _build_stilt_lakehouse(ext: Node3D, intr: Node3D, m: Dictionary, abandoned: bool, enable_lights: bool) -> Dictionary:
	var doors: Array[Node3D] = []
	var deck_y := 1.35
	var fy := deck_y + 0.06
	var wall_h := 3.20

	# --- ELEVATED PIER DECK & 16 DEEP PILINGS (extends to y = -1.8m for lakebanks / water!) ---
	K.static_box(ext, Vector3(0.0, deck_y - 0.10, 0.2), Vector3(12.6, 0.22, 9.8), m["plank_lake"], Vector3.ZERO, "PierDeck")
	# Heavy perimeter deck joists
	K.mesh_box(ext, Vector3(0.0, deck_y - 0.28, 4.95), Vector3(12.7, 0.22, 0.24), m["timber_dark"])
	K.mesh_box(ext, Vector3(0.0, deck_y - 0.28, -4.55), Vector3(12.7, 0.22, 0.24), m["timber_dark"])
	for px in [-5.8, -2.0, 2.0, 5.8]:
		for pz in [-4.3, -1.4, 1.6, 4.7]:
			K.static_cyl(ext, Vector3(px, (deck_y - 1.8) * 0.5, pz), 0.20, 0.23, deck_y + 1.8, m["log_bark"], 7)
			# Stone riprap footing collar around piling base
			K.mesh_cyl(ext, Vector3(px, 0.05, pz), 0.36, 0.44, 0.55, m["cobble_base"], 6)
	# Under-pier cross bracing logs
	for pz in [-4.3, 4.7]:
		K.mesh_box(ext, Vector3(0.0, 0.55, pz), Vector3(11.8, 0.14, 0.14), m["timber_dark"])

	# Sloped pier entry ramp from ground/shore up to front-right deck (Sloped-Stair Rule!)
	K.build_sloped_stair(ext, Vector3(1.6, 0.0, 7.65), Vector3(1.6, deck_y, 5.10), 2.6, 6, m["stair_wood"], m["timber_dark"], 0.80, true, m["timber_dark"], "SlopedStairDock")

	# Heavy timber pier railings around entire deck (open at ramp x in [0.25, 2.95])
	K.build_fence_run(ext, Vector3(-6.2, deck_y, 5.0), Vector3(0.2, deck_y, 5.0), m["timber_mid"], 1.05, "heavy_dock")
	K.build_fence_run(ext, Vector3(3.0, deck_y, 5.0), Vector3(6.2, deck_y, 5.0), m["timber_mid"], 1.05, "heavy_dock")
	K.build_fence_run(ext, Vector3(-6.2, deck_y, -4.6), Vector3(-6.2, deck_y, 5.0), m["timber_mid"], 1.05, "heavy_dock")
	K.build_fence_run(ext, Vector3(6.2, deck_y, -4.6), Vector3(6.2, deck_y, 5.0), m["timber_mid"], 1.05, "heavy_dock")
	K.build_fence_run(ext, Vector3(-6.2, deck_y, -4.6), Vector3(6.2, deck_y, -4.6), m["timber_mid"], 1.05, "heavy_dock")

	# --- MAIN FISHERMAN HOUSE ON PIER (x in [-5.3, +1.3], z in [-3.9, +1.9]) ---
	K.mesh_box(intr, Vector3(-2.0, fy + 0.02, -1.0), Vector3(6.3, 0.04, 5.5), m["plank_warm"])
	# Front wall (+Z = +1.9) with doorway at x = -2.0 (local 0.0) & window at x = -4.0 (local -2.0)
	K.build_wall_segment(ext, Vector3(-2.0, fy, 1.9), 6.6, wall_h, 0.24, 0.0, m["plank_lake"], [
		{"x": 0.0, "w": 1.38, "y0": 0.0, "y1": 2.34},
		{"x": -2.0, "w": 1.25, "y0": 1.02, "y1": 2.24},
	])
	var main_door := K.build_hinged_door(ext, Vector3(-2.0, fy, 1.9), 0.0, 1.38, 2.34, m, 98.0, "LakehouseDoor")
	doors.append(main_door)
	K.build_window(ext, Vector3(-4.0, fy + 1.63, 1.9), 0.0, 1.25, 1.22, m, abandoned, true, true)

	# Back wall (-Z = -3.9) with shuttered window
	K.build_wall_segment(ext, Vector3(-2.0, fy, -3.9), 6.6, wall_h, 0.24, 0.0, m["plank_lake"], [
		{"x": 0.5, "w": 1.25, "y0": 1.02, "y1": 2.24},
	])
	K.build_window(ext, Vector3(-1.5, fy + 1.63, -3.9), PI, 1.25, 1.22, m, abandoned, true, true)

	# Left & Right walls
	K.build_wall_segment(ext, Vector3(-5.3, fy, -1.0), 5.8, wall_h, 0.24, PI * 0.5, m["plank_lake"], [
		{"x": 0.0, "w": 1.20, "y0": 1.05, "y1": 2.20},
	])
	K.build_window(ext, Vector3(-5.3, fy + 1.62, -1.0), -PI * 0.5, 1.20, 1.15, m, abandoned, true, false)
	K.build_wall_segment(ext, Vector3(1.3, fy, -1.0), 5.8, wall_h, 0.24, PI * 0.5, m["plank_lake"], [
		{"x": -0.6, "w": 1.15, "y0": 1.05, "y1": 2.20},
	])
	K.build_window(ext, Vector3(1.3, fy + 1.62, -0.4), PI * 0.5, 1.15, 1.15, m, abandoned, true, true)

	# Corner posts + front covered deck canopy columns
	for cx in [-5.34, 1.34]:
		for cz in [-3.94, 1.94]:
			K.mesh_box(ext, Vector3(cx, fy + wall_h * 0.5, cz), Vector3(0.22, wall_h, 0.22), m["timber_dark"])
	for px in [-5.15, -2.95, -0.95, 1.15]:
		K.static_box(ext, Vector3(px, fy + 1.48, 3.65), Vector3(0.18, 2.96, 0.18), m["timber_dark"])
	K.mesh_box(ext, Vector3(-2.0, fy + 2.98, 3.65), Vector3(6.6, 0.18, 0.18), m["timber_dark"])
	K.static_box(ext, Vector3(-2.0, fy + 3.22, 2.85), Vector3(6.9, 0.16, 2.25), m["roof_plank_mossy"], Vector3(0.22, 0.0, 0.0), "PorchCanopy")

	# Main mossy plank gable roof + subtle horizontal timber purlins
	var lrf := K.build_gable_roof(
		ext, Vector3(-2.0, fy + wall_h, -1.0), 6.6, 5.8, 2.65, 0.85, 0.55, 0.22,
		true, m["roof_plank_mossy"], m["timber_dark"], m["plank_lake"], false, true
	)
	for py_t: float in [0.28, 0.62]:
		var s_len := sqrt(2.9 * 2.9 + 2.65 * 2.65)
		var ang := atan2(2.65, 2.9)
		var dist := s_len * py_t
		K.mesh_box(lrf, Vector3(0.0, 2.65 - dist * sin(ang) + 0.22, dist * cos(ang)), Vector3(7.6, 0.10, 0.12), m["timber_dark"], Vector3(ang, 0.0, 0.0))
		K.mesh_box(lrf, Vector3(0.0, 2.65 - dist * sin(ang) + 0.22, -dist * cos(ang)), Vector3(7.6, 0.10, 0.12), m["timber_dark"], Vector3(-ang, 0.0, 0.0))
	# Iron stovepipe chimney extending continuously from roof cap cleanly down to interior brazier!
	K.mesh_cyl(ext, Vector3(-4.3, fy + 4.95, -2.9), 0.20, 0.22, 2.4, m["iron"], 7)
	K.mesh_cyl(ext, Vector3(-4.3, fy + 6.22, -2.9), 0.34, 0.18, 0.18, m["iron"], 7)

	# --- DETACHED OPEN BOATHOUSE / GEAR SHED ON RIGHT DECK (Ref #30, #32) ---
	for bx in [2.6, 5.6]:
		for bz in [-3.6, 0.2]:
			K.static_box(ext, Vector3(bx, fy + 1.38, bz), Vector3(0.18, 2.76, 0.18), m["timber_dark"])
	K.static_box(ext, Vector3(5.6, fy + 1.38, -1.7), Vector3(0.16, 2.76, 3.8), m["plank_lake"]) # Back-right solid windbreak wall
	K.static_box(ext, Vector3(4.1, fy + 1.38, -3.6), Vector3(3.0, 2.76, 0.16), m["plank_lake"]) # Back wall
	K.static_box(ext, Vector3(4.1, fy + 2.88, -1.7), Vector3(3.6, 0.18, 4.4), m["roof_plank"], Vector3(0.0, 0.0, -0.14), "BoathouseRoof")

	# --- EXTERIOR DOCK STORYTELLING CLUTTER ---
	K.prop_leaning_ladder(ext, Vector3(1.75, deck_y, 0.9), -PI * 0.5, 3.3, m) # Iconic leaning ladder (Ref #3, #33!)
	K.prop_barrel(ext, Vector3(0.45, deck_y, 2.9), m, 0.95, false)
	K.prop_barrel(ext, Vector3(-0.25, deck_y, 3.05), m, 0.88, abandoned)
	K.prop_barrel(ext, Vector3(4.5, deck_y, -2.6), m, 1.0, false)
	K.prop_crate(ext, Vector3(3.4, deck_y, -2.7), 0.18, m, Vector3(0.88, 0.76, 0.88))
	K.prop_crate(ext, Vector3(3.5, deck_y + 0.76, -2.65), -0.25, m, Vector3(0.62, 0.58, 0.62))
	K.prop_crate(ext, Vector3(-4.6, deck_y, 3.9), 0.08, m, Vector3(0.84, 0.72, 0.84))
	K.prop_rope_coil(ext, Vector3(5.2, deck_y, 4.1), m)
	K.prop_rope_coil(ext, Vector3(-5.3, deck_y, 4.2), m)
	K.prop_clay_pot(ext, Vector3(-3.4, deck_y, 2.3), m, 1.05)
	K.prop_bench(ext, Vector3(4.2, deck_y, 2.2), PI * 0.5, m, 1.65, abandoned)
	K.prop_drying_rack(ext, Vector3(4.2, deck_y, 3.9), 0.0, m, "linen")
	K.prop_wall_lantern(ext, Vector3(-0.95, fy + 2.15, 2.08), 0.0, m, abandoned, enable_lights)
	K.prop_wall_lantern(ext, Vector3(2.6, fy + 2.25, 0.36), 0.0, m, abandoned, enable_lights)

	# --- INTERIOR FURNISHINGS (CULLED UNTIL DOOR OPENS!) ---
	# Fish-gutting & tackle table + stools
	K.prop_table(intr, Vector3(-0.4, fy, -1.2), PI * 0.5, m, abandoned, 1.95, 0.92, "fish")
	K.prop_stool(intr, Vector3(-1.35, fy, -1.0), m, abandoned)
	K.prop_stool(intr, Vector3(-1.35, fy, -1.8), m, false)
	# Small corner stove brazier with full continuous flue pipe connecting to exterior roof stovepipe!
	K.static_box(intr, Vector3(-4.3, fy + 0.45, -2.9), Vector3(1.05, 0.90, 1.05), m["stone_mossy"])
	K.mesh_box(intr, Vector3(-4.3, fy + 0.95, -2.9), Vector3(0.55, 0.18, 0.55), m["ember"])
	K.mesh_cyl(intr, Vector3(-4.3, fy + 2.45, -2.9), 0.18, 0.20, 3.05, m["iron"], 7)
	K.add_point_light(intr, Vector3(-4.0, fy + 1.35, -2.6), Color(1.0, 0.58, 0.22), 1.8, 6.5, (not abandoned) and enable_lights)
	# Sailor bunk, sea chest, salt barrels, rope coils, sacks, woven mat (NO bookshelves!)
	K.prop_bed(intr, Vector3(-4.1, fy, 0.2), 0.0, m, "straw")
	K.prop_chest(intr, Vector3(-2.6, fy, -3.1), 0.0, m)
	K.prop_barrel(intr, Vector3(0.55, fy, 1.15), m, 0.92, abandoned)
	K.prop_crate(intr, Vector3(0.45, fy, -3.15), 0.12, m, Vector3(0.84, 0.74, 0.84))
	K.prop_sack_cluster(intr, Vector3(-0.7, fy, -3.15), 0.4, m, 3)
	K.prop_rope_coil(intr, Vector3(-3.3, fy, 1.1), m)
	K.prop_clay_pot(intr, Vector3(-3.4, fy, -3.2), m, 0.95)
	K.prop_rug(intr, Vector3(-2.0, fy, -0.5), Vector2(2.4, 2.2), m, false)
	K.add_point_light(intr, Vector3(-1.8, fy + 2.75, -0.8), Color(1.0, 0.78, 0.46), 1.65, 9.0, (not abandoned) and enable_lights)

	return {
		"doors": doors,
		"interior_bounds": [
			AABB(Vector3(-5.3, fy - 0.1, -3.9), Vector3(6.6, wall_h + 1.8, 5.8)),
		],
	}


# ===========================================================================
# 3. STONE HEARTH COTTAGE — Stone-Corner Thatch Cottage (Ref #13, #22-#24)
# ===========================================================================

static func _build_stone_hearth_cottage(ext: Node3D, intr: Node3D, m: Dictionary, abandoned: bool, enable_lights: bool) -> Dictionary:
	var doors: Array[Node3D] = []
	var fy := 0.34
	var wall_h := 3.15

	# --- FOUNDATION & FLOOR (extends to y = -0.65m) ---
	K.static_box(ext, Vector3(-0.8, (fy - 0.65) * 0.5, 0.0), Vector3(7.6, fy + 0.65, 6.2), m["cobble_base"], Vector3.ZERO, "StoneFoundation")
	# Right shelter ground pad
	K.static_box(ext, Vector3(4.1, -0.25, 0.0), Vector3(2.8, 0.52, 5.8), m["dirt_mound"])
	K.mesh_box(intr, Vector3(-0.8, fy + 0.02, 0.0), Vector3(7.0, 0.04, 5.4), m["plank_floor"])
	# Smooth sloped stone threshold entry (Sloped-Stair Rule!)
	K.build_sloped_stair(ext, Vector3(-0.8, 0.0, 3.85), Vector3(-0.8, fy, 3.05), 1.85, 3, m["stair_stone"], m["cobble_base"], 0.45, false, null, "SlopedStairEntry")

	# --- MAIN WALLS (x in [-4.4, +2.8], z in [-2.9, +2.9]) ---
	# Front wall (+Z = +2.9) with doorway at x = -0.8 (local 0.0) & small window at x = +1.4 (local +2.2)
	K.build_wall_segment(ext, Vector3(-0.8, fy, 2.9), 7.2, wall_h, 0.28, 0.0, m["timber_nordic"], [
		{"x": 0.0, "w": 1.38, "y0": 0.0, "y1": 2.34},
		{"x": 2.2, "w": 1.08, "y0": 1.05, "y1": 2.15},
	])
	var main_door := K.build_hinged_door(ext, Vector3(-0.8, fy, 2.9), 0.0, 1.38, 2.34, m, 98.0, "CottageFrontDoor")
	doors.append(main_door)
	K.build_window(ext, Vector3(1.4, fy + 1.60, 2.9), 0.0, 1.08, 1.10, m, abandoned, true, true)

	# Back wall (-Z = -2.9) with rear window
	K.build_wall_segment(ext, Vector3(-0.8, fy, -2.9), 7.2, wall_h, 0.28, 0.0, m["timber_nordic"], [
		{"x": 0.8, "w": 1.18, "y0": 1.05, "y1": 2.18},
	])
	K.build_window(ext, Vector3(0.0, fy + 1.62, -2.9), PI, 1.18, 1.13, m, abandoned, true, true)

	# Left wall (-X = -4.4) solid behind hearth (z=-0.8) + window at z=+1.4 (local ox=-1.4 at yaw=+PI/2)
	K.build_wall_segment(ext, Vector3(-4.4, fy, 0.0), 5.8, wall_h, 0.28, PI * 0.5, m["timber_nordic"], [
		{"x": -1.4, "w": 1.12, "y0": 1.05, "y1": 2.15},
	])
	K.build_window(ext, Vector3(-4.4, fy + 1.60, 1.4), -PI * 0.5, 1.12, 1.10, m, abandoned, true, true)

	# Right wall (+X = +2.8) bordering the sweeping thatch lean-to
	K.build_wall_segment(ext, Vector3(2.8, fy, 0.0), 5.8, wall_h, 0.28, PI * 0.5, m["timber_nordic"])

	# --- MASSIVE STONE CORNER BUTTRESSES & DOOR CHEEK PIERS (Wrapped cleanly OUTSIDE interior corners! Ref #13, #22-#24) ---
	for bp in [
		[Vector3(-4.72, 1.25, -3.14), Vector3(0.96, 3.60, 0.96)],
		[Vector3(-4.72, 0.95, 3.14), Vector3(0.96, 3.00, 0.96)],
		[Vector3(3.06, 1.25, -3.14), Vector3(0.94, 3.60, 0.94)],
		[Vector3(3.06, 0.95, 3.14), Vector3(0.94, 3.00, 0.94)],
		# Low stone cheek piers flanking doorway
		[Vector3(-1.82, 0.42, 3.22), Vector3(0.68, 1.85, 0.68)],
		[Vector3(0.22, 0.42, 3.22), Vector3(0.68, 1.85, 0.68)],
	]:
		K.static_box(ext, bp[0], bp[1], m["cobble_base"])

	# Opening-aware timber framing
	K.build_timber_frame_face(ext, Vector3(-0.8, fy, 3.06), 7.2, wall_h, 0.0, m["timber_dark"], 3, false, false, 0.18, 0.06, [
		{"x": 0.0, "w": 1.38, "y0": 0.0, "y1": 2.34},
		{"x": 2.2, "w": 1.08, "y0": 1.05, "y1": 2.15},
	])
	K.build_timber_frame_face(ext, Vector3(-4.56, fy, 0.0), 5.8, wall_h, -PI * 0.5, m["timber_dark"], 3, false, false, 0.18, 0.06, [
		{"x": -1.4, "w": 1.12, "y0": 1.05, "y1": 2.15},
	])

	# --- CHUNKY STORM-BEATEN THATCH GABLE ROOF + ASYMMETRIC SWEEPING RIGHT SHELTER (Ref #24!) ---
	# Main gable ridge along Z (spanning X from -4.4 to +2.8, width 7.2m -> half_span 3.6m, ridge_height 2.55m)
	K.build_gable_roof(
		ext, Vector3(-0.8, fy + wall_h, 0.0), 5.8, 7.2, 2.55, 0.72, 0.58, 0.36,
		false, m["roof_thatch_dark"], m["timber_dark"], m["timber_nordic"], true, true
	)
	# Sweeping lower thatch lean-to extending right (+X from +2.8 to +5.4, sloping down to y = 1.65m!)
	K.static_box(ext, Vector3(4.15, fy + 2.38, 0.0), Vector3(3.35, 0.32, 6.7), m["roof_thatch_dark"], Vector3(0.0, 0.0, -0.58), "SweepingThatchShelter")
	# Timber support posts & rail framing the open livestock/wood lean-to
	for sz in [-2.6, 0.0, 2.6]:
		K.static_box(ext, Vector3(5.35, 0.85, sz), Vector3(0.18, 1.75, 0.18), m["timber_dark"])
	K.build_fence_run(ext, Vector3(5.35, 0.0, -2.6), Vector3(5.35, 0.0, 2.6), m["timber_mid"], 0.95, "rustic")
	K.build_fence_run(ext, Vector3(2.85, 0.0, -2.6), Vector3(5.35, 0.0, -2.6), m["timber_mid"], 0.95, "rustic")

	# Cobblestone chimney rising on left wall above hearth (x = -4.65, z = -0.8)
	K.static_box(ext, Vector3(-4.65, 3.2, -0.8), Vector3(1.10, 7.6, 1.25), m["cobble_base"], Vector3.ZERO, "CottageChimney")
	K.mesh_box(ext, Vector3(-4.65, 7.12, -0.8), Vector3(1.28, 0.22, 1.42), m["stone_ashlar"])

	# --- EXTERIOR SHEPHERD / PASTORAL CLUTTER ---
	K.prop_bench(ext, Vector3(-4.95, 0.0, 1.2), -PI * 0.5, m, 1.75, abandoned)
	K.prop_firewood_stack(ext, Vector3(4.1, 0.0, -1.6), PI * 0.5, m)
	K.prop_sack_cluster(ext, Vector3(3.9, 0.0, 0.6), 0.3, m, 3)
	K.prop_barrel(ext, Vector3(4.4, 0.0, 1.85), m, 0.92, abandoned)
	K.prop_clay_pot(ext, Vector3(1.4, 0.0, 3.35), m, 0.95)
	K.prop_wall_lantern(ext, Vector3(0.38, fy + 2.05, 3.12), 0.0, m, abandoned, enable_lights)

	# --- INTERIOR FURNISHINGS (CULLED UNTIL DOOR OPENS!) ---
	# Warm rustic stone hearth on left wall (aligned with chimney x=-4.65, z=-0.8)
	K.build_stone_hearth(intr, Vector3(-3.75, fy, -0.8), PI * 0.5, m, abandoned, enable_lights, 0.95)
	# Pastoral dining table + 2 rustic benches (NO bookshelves — lore-true Wakeshore shepherd!)
	K.prop_table(intr, Vector3(-0.7, fy, -0.2), 0.0, m, abandoned, 1.85, 0.96, "meal")
	K.prop_bench(intr, Vector3(-0.7, fy, 0.68), 0.0, m, 1.55, abandoned)
	K.prop_bench(intr, Vector3(-0.7, fy, -1.08), 0.0, m, 1.55, false)
	K.prop_rug(intr, Vector3(-0.7, fy, -0.2), Vector2(2.7, 2.2), m, false)
	# Humble wool/straw bed + chest + sacks + shepherd pots
	K.prop_bed(intr, Vector3(1.65, fy, -1.55), 0.0, m, "straw")
	K.prop_chest(intr, Vector3(1.65, fy, 0.35), -PI * 0.5, m)
	K.prop_sack_cluster(intr, Vector3(1.9, fy, 1.95), 0.7, m, 3)
	K.prop_barrel(intr, Vector3(-3.6, fy, 2.05), m, 0.90, abandoned)
	K.prop_clay_pot(intr, Vector3(-2.6, fy, -2.25), m, 1.0)
	K.prop_clay_pot(intr, Vector3(-2.1, fy, -2.35), m, 0.78)
	K.add_point_light(intr, Vector3(-0.6, fy + 2.75, -0.1), Color(1.0, 0.76, 0.44), 1.65, 9.0, (not abandoned) and enable_lights)

	return {
		"doors": doors,
		"interior_bounds": [
			AABB(Vector3(-4.4, fy - 0.1, -2.9), Vector3(7.2, wall_h + 2.2, 5.8)),
		],
	}


# ===========================================================================
# 4. NORDIC LONGHOUSE — Sweeping-Thatch Timber Longhouse (Ref #11, #12)
# ===========================================================================

static func _build_nordic_longhouse(ext: Node3D, intr: Node3D, m: Dictionary, abandoned: bool, enable_lights: bool) -> Dictionary:
	var doors: Array[Node3D] = []
	var fy := 0.42
	var wall_h := 3.35

	# --- FOUNDATION & FLOOR (extends to y = -0.70m) ---
	K.static_box(ext, Vector3(0.0, (fy - 0.70) * 0.5, 0.0), Vector3(11.6, fy + 0.70, 6.6), m["stone_mossy"], Vector3.ZERO, "LonghouseBase")
	# Front entry vestibule deck (x in [-5.2, -1.4], z in [+3.1, +5.0])
	K.static_box(ext, Vector3(-3.3, (fy - 0.60) * 0.5, 4.05), Vector3(3.8, fy + 0.60, 1.95), m["timber_dark"])
	# Smooth sloped timber entry steps up to vestibule (Sloped-Stair Rule!)
	K.build_sloped_stair(ext, Vector3(-3.3, 0.0, 6.05), Vector3(-3.3, fy, 5.02), 2.1, 3, m["stair_wood"], m["timber_dark"], 0.48, false, null, "SlopedStairEntry")
	K.mesh_box(intr, Vector3(0.0, fy + 0.02, 0.0), Vector3(10.8, 0.04, 5.9), m["plank_floor"])
	K.mesh_box(intr, Vector3(-3.3, fy + 0.02, 3.65), Vector3(3.3, 0.04, 1.4), m["plank_floor"])

	# --- MAIN HALL WALLS (x in [-5.6, +5.6], z in [-3.1, +3.1]) ---
	# Back wall (-Z = -3.1) solid heavy northern logs/planks
	K.build_wall_segment(ext, Vector3(0.0, fy, -3.1), 11.2, wall_h, 0.30, 0.0, m["timber_nordic"])
	# Left & Right gable end walls
	K.build_wall_segment(ext, Vector3(-5.6, fy, 0.0), 6.2, wall_h, 0.30, PI * 0.5, m["timber_nordic"], [
		{"x": 0.0, "w": 1.20, "y0": 1.10, "y1": 2.25},
	])
	K.build_window(ext, Vector3(-5.6, fy + 1.68, 0.0), -PI * 0.5, 1.20, 1.15, m, abandoned, true, true)
	K.build_wall_segment(ext, Vector3(5.6, fy, 0.0), 6.2, wall_h, 0.30, PI * 0.5, m["timber_nordic"], [
		{"x": 0.0, "w": 1.20, "y0": 1.10, "y1": 2.25},
	])
	K.build_window(ext, Vector3(5.6, fy + 1.68, 0.0), PI * 0.5, 1.20, 1.15, m, abandoned, true, true)

	# Front wall (+Z = +3.1) with wide archway into front vestibule (x = -3.3) & 2 front windows
	K.build_wall_segment(ext, Vector3(0.0, fy, 3.1), 11.2, wall_h, 0.30, 0.0, m["timber_nordic"], [
		{"x": -3.3, "w": 2.20, "y0": 0.0, "y1": 2.55},
		{"x": -0.2, "w": 1.35, "y0": 1.05, "y1": 2.25},
		{"x": 3.2, "w": 1.35, "y0": 1.05, "y1": 2.25},
	])
	K.build_window(ext, Vector3(-0.2, fy + 1.65, 3.1), 0.0, 1.35, 1.20, m, abandoned, true, true)
	K.build_window(ext, Vector3(3.2, fy + 1.65, 3.1), 0.0, 1.35, 1.20, m, abandoned, true, false)

	# --- FRONT ENTRY VESTIBULE PORCH (x in [-5.1, -1.5], z in [+3.1, +4.5]) ---
	var vest_h := 2.85
	K.build_wall_segment(ext, Vector3(-3.3, fy, 4.5), 3.6, vest_h, 0.26, 0.0, m["timber_nordic"], [
		{"x": 0.0, "w": 1.44, "y0": 0.0, "y1": 2.40},
	])
	var main_door := K.build_hinged_door(ext, Vector3(-3.3, fy, 4.5), 0.0, 1.44, 2.40, m, 98.0, "LonghouseDoor")
	doors.append(main_door)
	K.build_wall_segment(ext, Vector3(-5.1, fy, 3.8), 1.4, vest_h, 0.24, PI * 0.5, m["timber_nordic"])
	K.build_wall_segment(ext, Vector3(-1.5, fy, 3.8), 1.4, vest_h, 0.24, PI * 0.5, m["timber_nordic"])
	# Vestibule cross-gable thatched roof with crossed Nordic horns!
	K.build_gable_roof(
		ext, Vector3(-3.3, fy + vest_h, 3.8), 2.6, 3.8, 1.75, 0.55, 0.45, 0.30,
		false, m["roof_thatch"], m["timber_dark"], m["timber_nordic"], true, false
	)
	# Porch side railings framing the front step
	K.build_fence_run(ext, Vector3(-5.05, fy, 4.5), Vector3(-5.05, fy, 5.1), m["timber_mid"], 0.95, "picket")
	K.build_fence_run(ext, Vector3(-1.55, fy, 4.5), Vector3(-1.55, fy, 5.1), m["timber_mid"], 0.95, "picket")

	# Diagonal exterior timber wall buttresses along front wall (exact iconic detail of Ref #11 & #12!)
	for bx in [-0.9, 0.4, 1.4]:
		K.mesh_box(ext, Vector3(bx, fy + 0.85, 3.52), Vector3(0.16, 1.85, 0.16), m["timber_dark"], Vector3(-0.34, 0.0, 0.0))

	# --- MASSIVE SWEEPING NORDIC THATCH ROOF (Ridge along X, back slope sweeping seamlessly down near ground! Ref #11) ---
	var rf := K.build_gable_roof(
		ext, Vector3(0.0, fy + wall_h, 0.0), 11.2, 6.2, 3.15, 0.90, 0.72, 0.38,
		true, m["roof_thatch"], m["timber_dark"], m["timber_nordic"], true, true
	)
	# Seamless flush continuation of back thatch slope running all the way down to y ~ 0.35m (exact slope angle atan2(3.15, 3.1))
	var back_ang := atan2(3.15, 3.10)
	var cont_s := 6.75 # midpoint down continuous back slope from ridge
	K.static_box(
		rf,
		Vector3(0.0, 3.15 - cont_s * sin(back_ang) + 0.18, -cont_s * cos(back_ang)),
		Vector3(12.64, 0.38, 4.30),
		m["roof_thatch"],
		Vector3(-back_ang, 0.0, 0.0),
		"SweepingGroundThatch"
	)
	# Laced dark wooden wind-poles resting cleanly across both thatch slopes (Ref #11 & #12 visual signature!)
	for px: float in [-5.0, -3.0, -1.0, 1.0, 3.0, 5.0]:
		var f_mid := 2.65
		K.mesh_box(rf, Vector3(px, 3.15 - f_mid * sin(back_ang) + 0.38, f_mid * cos(back_ang)), Vector3(0.11, 0.12, 4.9), m["timber_dark"], Vector3(back_ang, 0.0, 0.0))
		var b_mid := 4.45
		K.mesh_box(rf, Vector3(px, 3.15 - b_mid * sin(back_ang) + 0.38, -b_mid * cos(back_ang)), Vector3(0.11, 0.12, 8.2), m["timber_dark"], Vector3(-back_ang, 0.0, 0.0))
	# Ridge smoke-vent louver cap above central hearth
	K.mesh_box(rf, Vector3(0.4, 3.60, 0.0), Vector3(1.85, 0.42, 0.90), m["timber_dark"])

	# --- OPEN TIMBER CART / BARN LEAN-TO ON FRONT-RIGHT (Ref #12!) ---
	for cx in [1.8, 3.7, 5.5]:
		K.static_box(ext, Vector3(cx, 1.38, 5.25), Vector3(0.20, 2.76, 0.20), m["timber_dark"])
	K.static_box(ext, Vector3(5.5, 1.38, 4.15), Vector3(0.18, 2.76, 2.2), m["timber_nordic"]) # Right slatted windbreak
	K.static_box(ext, Vector3(3.65, 2.86, 4.25), Vector3(4.1, 0.18, 2.65), m["roof_plank"], Vector3(0.18, 0.0, 0.0), "CartShedRoof")

	# --- EXTERIOR NORTHERN CLUTTER ---
	K.prop_wooden_cart(ext, Vector3(3.4, 0.0, 4.35), 0.12, m, false)
	K.prop_firewood_stack(ext, Vector3(0.2, 0.0, 3.85), 0.0, m)
	K.prop_barrel(ext, Vector3(1.25, 0.0, 4.25), m, 0.95, abandoned)
	K.prop_barrel(ext, Vector3(-5.9, 0.0, 2.2), m, 0.92, false)
	K.prop_drying_rack(ext, Vector3(-6.2, 0.0, -0.8), PI * 0.5, m, "hide")
	K.prop_wall_lantern(ext, Vector3(-2.15, fy + 2.15, 4.70), 0.0, m, abandoned, enable_lights)

	# --- INTERIOR FURNISHINGS (CULLED UNTIL DOOR OPENS!) ---
	# Central northern stone firepit hearth + iron cauldron frame (x = +0.4, z = 0.0)
	K.static_box(intr, Vector3(0.4, fy + 0.18, 0.0), Vector3(2.2, 0.36, 1.45), m["stone_mossy"])
	K.mesh_box(intr, Vector3(0.4, fy + 0.40, 0.0), Vector3(1.45, 0.20, 0.85), m["ember"])
	K.mesh_box(intr, Vector3(-0.6, fy + 0.95, 0.0), Vector3(0.08, 1.55, 0.08), m["iron"])
	K.mesh_box(intr, Vector3(1.4, fy + 0.95, 0.0), Vector3(0.08, 1.55, 0.08), m["iron"])
	K.mesh_box(intr, Vector3(0.4, fy + 1.72, 0.0), Vector3(2.1, 0.08, 0.08), m["iron"])
	K.mesh_box(intr, Vector3(0.4, fy + 1.44, 0.0), Vector3(0.055, 0.56, 0.055), m["iron"]) # Iron chain suspending cauldron!
	K.mesh_cyl(intr, Vector3(0.4, fy + 0.98, 0.0), 0.26, 0.32, 0.40, m["iron"], 8)
	K.add_point_light(intr, Vector3(0.4, fy + 1.25, 0.0), Color(1.0, 0.54, 0.18), 2.5, 11.0, (not abandoned) and enable_lights)

	# Long communal clan banquet table + twin benches + chieftain chair
	K.prop_table(intr, Vector3(-2.6, fy, -0.5), 0.0, m, abandoned, 2.95, 1.05, "meal")
	K.prop_bench(intr, Vector3(-2.6, fy, 0.42), 0.0, m, 2.60, abandoned)
	K.prop_bench(intr, Vector3(-2.6, fy, -1.42), 0.0, m, 2.60, false)
	K.prop_chair(intr, Vector3(-4.55, fy, -0.5), PI * 0.5, m, abandoned, true)
	K.prop_rug(intr, Vector3(-2.6, fy, -0.5), Vector2(3.6, 2.6), m, false)

	# Weapon & shield rack on back wall, twin fur bunks at right end, winter supply barrels/chests
	K.prop_weapon_rack(intr, Vector3(0.4, fy, -2.65), 0.0, m)
	K.prop_bed(intr, Vector3(4.3, fy, -1.8), -PI * 0.5, m, "straw")
	K.prop_bed(intr, Vector3(4.3, fy, 1.6), -PI * 0.5, m, "straw")
	K.prop_chest(intr, Vector3(2.6, fy, -2.45), 0.0, m)
	K.prop_barrel(intr, Vector3(2.4, fy, 2.3), m, 1.0, false)
	K.prop_barrel(intr, Vector3(3.15, fy, 2.35), m, 0.92, abandoned)
	K.prop_sack_cluster(intr, Vector3(-4.6, fy, -2.2), 0.6, m, 3)
	K.prop_firewood_stack(intr, Vector3(0.4, fy, 2.35), 0.0, m)
	K.add_point_light(intr, Vector3(-2.4, fy + 3.2, -0.3), Color(1.0, 0.74, 0.42), 1.6, 9.5, (not abandoned) and enable_lights)

	return {
		"doors": doors,
		"interior_bounds": [
			AABB(Vector3(-5.6, fy - 0.1, -3.1), Vector3(11.2, wall_h + 2.5, 6.2)),
			AABB(Vector3(-5.1, fy - 0.1, 3.1), Vector3(3.6, vest_h + 0.5, 1.4)),
		],
	}
