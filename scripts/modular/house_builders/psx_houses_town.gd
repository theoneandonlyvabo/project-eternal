@tool
extends Object
class_name PsxHousesTown

# Builders for the 4 Homestead / Village-Hub / Town / Manor ETERNAFALL houses:
#   5. house_raised_daub_homestead   (Ref: Medieval House #6, #8, #27, #28)
#   6. house_colonnade_thatch_hall   (Ref: Medieval House #5, #7, #18-#21, #25, #26)
#   7. house_chimney_plaster_cottage (Ref: Medieval House #14-#17)
#   8. house_archway_bridge_manor    (Ref: Medieval House #2, #10, #35)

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
		"house_raised_daub_homestead":
			return _build_raised_daub_homestead(ext, intr, m, abandoned, enable_lights)
		"house_colonnade_thatch_hall":
			return _build_colonnade_thatch_hall(ext, intr, m, abandoned, enable_lights)
		"house_chimney_plaster_cottage":
			return _build_chimney_plaster_cottage(ext, intr, m, abandoned, enable_lights)
		"house_archway_bridge_manor":
			return _build_archway_bridge_manor(ext, intr, m, abandoned, enable_lights)
	return {"doors": [], "interior_bounds": []}


# ===========================================================================
# 5. RAISED DAUB HOMESTEAD — L-Shaped Wattle-and-Daub on Stone Piers (Ref #6, #8, #27, #28)
# ===========================================================================

static func _build_raised_daub_homestead(ext: Node3D, intr: Node3D, m: Dictionary, abandoned: bool, enable_lights: bool) -> Dictionary:
	var doors: Array[Node3D] = []
	var deck_y := 1.18
	var fy := deck_y + 0.06
	var wall_h := 3.25

	# --- STONE CORNER PIERS + CRISS-CROSS LATTICE CRAWLSPACE (Signature of Ref #6, #8, #27, #28!) ---
	K.static_box(ext, Vector3(0.4, deck_y - 0.11, 0.5), Vector3(10.6, 0.22, 8.0), m["plank_weathered"], Vector3.ZERO, "RaisedDeck")
	var pier_pts := [
		Vector3(-4.8, 0.0, -3.4), Vector3(-1.4, 0.0, -3.4), Vector3(2.0, 0.0, -3.4), Vector3(5.6, 0.0, -3.4),
		Vector3(-4.8, 0.0, 0.5), Vector3(5.6, 0.0, 0.5),
		Vector3(-4.8, 0.0, 4.4), Vector3(-1.4, 0.0, 4.4), Vector3(2.0, 0.0, 4.4), Vector3(5.6, 0.0, 4.4),
	]
	for pp in pier_pts:
		K.static_box(ext, Vector3(pp.x, (deck_y - 0.72) * 0.5, pp.z), Vector3(0.76, deck_y + 0.72, 0.76), m["cobble_base"])
	# Criss-cross wooden lattice skirts spanning between stone piers
	K.build_lattice_crawlspace(ext, Vector3(-4.8, 0.0, 4.4), Vector3(-1.4, 0.0, 4.4), deck_y, m["timber_dark"])
	K.build_lattice_crawlspace(ext, Vector3(-1.4, 0.0, 4.4), Vector3(2.0, 0.0, 4.4), deck_y, m["timber_dark"])
	K.build_lattice_crawlspace(ext, Vector3(2.0, 0.0, 4.4), Vector3(5.6, 0.0, 4.4), deck_y, m["timber_dark"])
	K.build_lattice_crawlspace(ext, Vector3(-4.8, 0.0, -3.4), Vector3(-4.8, 0.0, 4.4), deck_y, m["timber_dark"])
	K.build_lattice_crawlspace(ext, Vector3(5.6, 0.0, -3.4), Vector3(5.6, 0.0, 4.4), deck_y, m["timber_dark"])
	K.build_lattice_crawlspace(ext, Vector3(-4.8, 0.0, -3.4), Vector3(5.6, 0.0, -3.4), deck_y, m["timber_dark"])

	# Smooth sloped wooden stair descending from deck to ground (Sloped-Stair Rule!)
	K.build_sloped_stair(ext, Vector3(0.6, 0.0, 6.45), Vector3(0.6, deck_y, 4.45), 1.85, 5, m["stair_wood"], m["timber_dark"], 0.65, true, m["timber_dark"], "SlopedStairDeck")

	# Wrap-around deck railing (open at stair x in [-0.35, +1.55])
	K.build_fence_run(ext, Vector3(-4.8, deck_y, 4.35), Vector3(-0.4, deck_y, 4.35), m["timber_mid"], 1.02, "rustic")
	K.build_fence_run(ext, Vector3(1.6, deck_y, 4.35), Vector3(5.55, deck_y, 4.35), m["timber_mid"], 1.02, "rustic")
	K.build_fence_run(ext, Vector3(-4.8, deck_y, 1.8), Vector3(-4.8, deck_y, 4.35), m["timber_mid"], 1.02, "rustic")
	K.build_fence_run(ext, Vector3(5.55, deck_y, 0.4), Vector3(5.55, deck_y, 4.35), m["timber_mid"], 1.02, "rustic")

	# --- L-SHAPED WATTLE-AND-DAUB HOUSE ---
	# Main wing: x in [-4.8, +2.0], z in [-3.4, +1.8]
	# Right workshop wing: x in [+2.0, +5.6], z in [-3.4, +0.4]
	K.mesh_box(intr, Vector3(-1.4, fy + 0.02, -0.8), Vector3(6.5, 0.04, 4.9), m["plank_warm"])
	K.mesh_box(intr, Vector3(3.8, fy + 0.02, -1.5), Vector3(3.5, 0.04, 3.5), m["plank_warm"])
	# Ceiling joists & central column (Ref #8/#27 interior view!)
	K.static_box(ext, Vector3(-1.4, fy + wall_h + 0.08, -0.8), Vector3(6.8, 0.16, 5.2), m["timber_dark"])
	K.static_box(ext, Vector3(3.8, fy + wall_h - 0.22, -1.5), Vector3(3.6, 0.16, 3.8), m["timber_dark"])
	K.static_box(intr, Vector3(1.85, fy + wall_h * 0.5, -1.4), Vector3(0.24, wall_h, 0.24), m["timber_dark"])

	# Back continuous wall (-Z = -3.4, x from -4.8 to +5.6 -> center +0.4, len 10.4)
	K.build_wall_segment(ext, Vector3(0.4, fy, -3.4), 10.4, wall_h, 0.26, 0.0, m["daub_ochre"], [
		{"x": -2.4, "w": 1.30, "y0": 1.05, "y1": 2.30},
		{"x": 3.2, "w": 1.25, "y0": 1.05, "y1": 2.25},
	])
	K.build_window(ext, Vector3(-2.0, fy + 1.68, -3.4), PI, 1.30, 1.25, m, abandoned, true, true)
	K.build_window(ext, Vector3(3.6, fy + 1.65, -3.4), PI, 1.25, 1.20, m, abandoned, true, true)

	# Main front wall (+Z = +1.8, x in [-4.8, +2.0] -> center -1.4, len 6.8) with doorway & window
	K.build_wall_segment(ext, Vector3(-1.4, fy, 1.8), 6.8, wall_h, 0.26, 0.0, m["daub_ochre"], [
		{"x": 0.4, "w": 1.38, "y0": 0.0, "y1": 2.36},
		{"x": -1.8, "w": 1.30, "y0": 1.02, "y1": 2.30},
	])
	var door_a := K.build_hinged_door(ext, Vector3(-1.0, fy, 1.8), 0.0, 1.38, 2.36, m, 98.0, "HomesteadFrontDoor")
	doors.append(door_a)
	K.build_window(ext, Vector3(-3.2, fy + 1.66, 1.8), 0.0, 1.30, 1.28, m, abandoned, true, true)

	# Left main wall (-X = -4.8): hearth at z=-1.6, window at z=+0.4 (delta_z=+1.2 -> local ox=-1.2 at yaw=+PI/2)
	K.build_wall_segment(ext, Vector3(-4.8, fy, -0.8), 5.2, wall_h, 0.26, PI * 0.5, m["daub_ochre"], [
		{"x": -1.2, "w": 1.18, "y0": 1.05, "y1": 2.25},
	])
	K.build_window(ext, Vector3(-4.8, fy + 1.65, 0.4), -PI * 0.5, 1.18, 1.20, m, abandoned, true, true)

	# Inner step wall (+X = +2.0, z in [+0.4, +1.8])
	K.build_wall_segment(ext, Vector3(2.0, fy, 1.1), 1.4, wall_h, 0.26, PI * 0.5, m["daub_ochre"])

	# Right wing front wall (+Z = +0.4, x in [+2.0, +5.6] -> center +3.8, len 3.6) with workshop doorway!
	var wing_h := wall_h - 0.30
	K.build_wall_segment(ext, Vector3(3.8, fy, 0.4), 3.6, wing_h, 0.26, 0.0, m["daub_aged"], [
		{"x": 0.0, "w": 1.34, "y0": 0.0, "y1": 2.32},
	])
	var door_b := K.build_hinged_door(ext, Vector3(3.8, fy, 0.4), 0.0, 1.34, 2.32, m, 98.0, "HomesteadWorkshopDoor")
	doors.append(door_b)
	# Right wing end wall (+X = +5.6, z in [-3.4, +0.4])
	K.build_wall_segment(ext, Vector3(5.6, fy, -1.5), 3.8, wing_h, 0.26, PI * 0.5, m["daub_aged"], [
		{"x": 0.0, "w": 1.15, "y0": 1.02, "y1": 2.15},
	])
	K.build_window(ext, Vector3(5.6, fy + 1.58, -1.5), PI * 0.5, 1.15, 1.13, m, abandoned, true, true)

	# Opening-aware half-timber framing across wattle-daub facades (zero beams cutting doors/windows!)
	K.build_timber_frame_face(ext, Vector3(-1.4, fy, 1.94), 6.8, wall_h, 0.0, m["timber_dark"], 4, true, false, 0.16, 0.05, [
		{"x": 0.4, "w": 1.38, "y0": 0.0, "y1": 2.36},
		{"x": -1.8, "w": 1.30, "y0": 1.02, "y1": 2.30},
	])
	K.build_timber_frame_face(ext, Vector3(0.4, fy, -3.54), 10.4, wall_h, PI, m["timber_dark"], 6, true, false, 0.16, 0.05, [
		{"x": 2.4, "w": 1.30, "y0": 1.05, "y1": 2.30},
		{"x": -3.2, "w": 1.25, "y0": 1.05, "y1": 2.25},
	])
	K.build_timber_frame_face(ext, Vector3(-4.94, fy, -0.8), 5.2, wall_h, -PI * 0.5, m["timber_dark"], 3, true, false, 0.16, 0.05, [
		{"x": 1.2, "w": 1.18, "y0": 1.05, "y1": 2.25},
	])
	K.build_timber_frame_face(ext, Vector3(3.8, fy, 0.54), 3.6, wing_h, 0.0, m["timber_dark"], 3, true, false, 0.16, 0.05, [
		{"x": 0.0, "w": 1.34, "y0": 0.0, "y1": 2.32},
	])
	K.build_timber_frame_face(ext, Vector3(5.74, fy, -1.5), 3.8, wing_h, PI * 0.5, m["timber_dark"], 2, true, false, 0.16, 0.05, [
		{"x": 0.0, "w": 1.15, "y0": 1.02, "y1": 2.15},
	])

	# Intersecting Dark Shingle Gable Roofs (Main along X + Wing along X slightly lower, Ref #8 & #28!)
	K.build_gable_roof(
		ext, Vector3(-1.4, fy + wall_h, -0.8), 6.8, 5.2, 2.75, 0.72, 0.55, 0.24,
		true, m["roof_slate"], m["timber_dark"], m["daub_ochre"], false, true
	)
	K.build_gable_roof(
		ext, Vector3(3.8, fy + wing_h, -1.5), 4.0, 3.8, 1.85, 0.62, 0.45, 0.22,
		true, m["roof_slate"], m["timber_dark"], m["daub_aged"], false, false
	)
	# Stone chimney on left wall aligned with hearth
	K.static_box(ext, Vector3(-5.05, fy + 3.2, -1.6), Vector3(1.05, 7.6, 1.25), m["cobble_base"], Vector3.ZERO, "HomesteadChimney")
	K.mesh_box(ext, Vector3(-5.05, fy + 7.12, -1.6), Vector3(1.22, 0.20, 1.40), m["stone_ashlar"])

	# --- EXTERIOR DECK & YARD CLUTTER (Ref #6, #8, #27, #28!) ---
	K.prop_wooden_cart(ext, Vector3(4.3, 0.0, 5.65), -0.45, m, false)
	K.prop_leaning_ladder(ext, Vector3(1.05, deck_y, 2.15), 0.0, 3.1, m)
	# Cloth draped over front deck railing (exact Ref #6 & #8 detail!)
	K.mesh_box(ext, Vector3(-3.2, deck_y + 0.72, 4.42), Vector3(0.92, 0.68, 0.14), m["cloth_blue"])
	K.mesh_box(ext, Vector3(3.6, deck_y + 0.72, 4.42), Vector3(0.86, 0.62, 0.14), m["cloth_linen"])
	K.prop_crate(ext, Vector3(4.5, deck_y, 3.1), 0.12, m, Vector3(0.82, 0.72, 0.82))
	K.prop_barrel(ext, Vector3(-4.1, deck_y, 3.35), m, 0.92, abandoned)
	K.prop_clay_pot(ext, Vector3(2.3, deck_y, 1.15), m, 0.95)
	K.prop_clay_pot(ext, Vector3(2.8, deck_y, 1.05), m, 0.72)
	K.prop_bench(ext, Vector3(-2.6, deck_y, 3.4), 0.0, m, 1.55, abandoned)
	K.prop_wall_lantern(ext, Vector3(0.10, fy + 2.15, 2.02), 0.0, m, abandoned, enable_lights)

	# --- INTERIOR FURNISHINGS (CULLED UNTIL DOOR OPENS!) ---
	# Main living wing
	K.build_stone_hearth(intr, Vector3(-4.15, fy, -1.6), PI * 0.5, m, abandoned, enable_lights, 0.95)
	K.prop_table(intr, Vector3(-1.3, fy, -0.5), 0.0, m, abandoned, 1.85, 0.96, "meal")
	K.prop_chair(intr, Vector3(-1.8, fy, 0.35), PI, m, abandoned, true)
	K.prop_chair(intr, Vector3(-0.8, fy, -1.35), 0.0, m, abandoned, false)
	K.prop_rug(intr, Vector3(-1.3, fy, -0.5), Vector2(2.8, 2.2), m, false)
	K.prop_bed(intr, Vector3(-2.8, fy, -2.05), 0.0, m, "timber")
	K.prop_wardrobe(intr, Vector3(0.4, fy, -2.85), 0.0, m)
	K.prop_chest(intr, Vector3(-3.8, fy, 0.95), PI * 0.5, m)
	K.prop_chandelier(intr, Vector3(-1.3, fy + wall_h, -0.6), m, abandoned, enable_lights)

	# Right artisan / leatherwork & harvest workshop wing
	K.prop_table(intr, Vector3(3.8, fy, -2.2), 0.0, m, abandoned, 1.90, 0.92, "craft")
	K.prop_stool(intr, Vector3(3.6, fy, -1.3), m, abandoned)
	K.prop_drying_rack(intr, Vector3(4.95, fy, -1.4), PI * 0.5, m, "hide")
	K.prop_sack_cluster(intr, Vector3(2.4, fy, -2.65), 0.5, m, 3)
	K.prop_barrel(intr, Vector3(2.55, fy, -0.3), m, 0.90, false)
	K.prop_clay_pot(intr, Vector3(4.9, fy, -2.85), m, 1.0)
	K.add_point_light(intr, Vector3(3.8, fy + 2.55, -1.5), Color(1.0, 0.78, 0.46), 1.5, 8.5, (not abandoned) and enable_lights)

	return {
		"doors": doors,
		"interior_bounds": [
			AABB(Vector3(-4.8, fy - 0.1, -3.4), Vector3(6.8, wall_h + 1.0, 5.2)),
			AABB(Vector3(2.0, fy - 0.1, -3.4), Vector3(3.6, wing_h + 1.0, 3.8)),
		],
	}


# ===========================================================================
# 6. COLONNADE THATCH HALL — Two-Story Thatch & Colonnade House (Ref #5, #7, #18-#21, #25, #26)
# ===========================================================================

static func _build_colonnade_thatch_hall(ext: Node3D, intr: Node3D, m: Dictionary, abandoned: bool, enable_lights: bool) -> Dictionary:
	var doors: Array[Node3D] = []
	var fy1 := 0.36
	var h1 := 3.12
	var fy2 := fy1 + h1 + 0.12 # 3.60m
	var h2 := 3.20

	# --- STONE FOUNDATION (extends to y = -0.65m) ---
	K.static_box(ext, Vector3(0.0, (fy1 - 0.65) * 0.5, 0.0), Vector3(10.5, fy1 + 0.65, 7.1), m["stone_mossy"], Vector3.ZERO, "HallFoundation")
	# Front-left thatched porch pad
	K.static_box(ext, Vector3(-2.8, (fy1 - 0.55) * 0.5, 4.35), Vector3(4.7, fy1 + 0.55, 1.95), m["stone_mossy"])
	K.build_sloped_stair(ext, Vector3(-2.4, 0.0, 6.10), Vector3(-2.4, fy1, 5.32), 2.0, 3, m["stair_stone"], m["stone_mossy"], 0.45, false, null, "SlopedStairPorch")

	# --- GROUND FLOOR (Stone Shop Core x in [-5.1, +1.8] + Open Timber Colonnade x in [+1.8, +5.1]) ---
	K.mesh_box(intr, Vector3(-1.65, fy1 + 0.02, 0.0), Vector3(6.5, 0.04, 6.3), m["plank_floor"])
	# Shop Core walls (Stone masonry ground floor, Ref #5, #25, #26!)
	K.build_wall_segment(ext, Vector3(-1.65, fy1, 3.4), 6.9, h1, 0.30, 0.0, m["stone_mossy"], [
		{"x": -0.75, "w": 1.40, "y0": 0.0, "y1": 2.38},
		{"x": 1.65, "w": 1.32, "y0": 1.00, "y1": 2.28},
	])
	var door_g := K.build_hinged_door(ext, Vector3(-2.4, fy1, 3.4), 0.0, 1.40, 2.38, m, 98.0, "HallShopDoor")
	doors.append(door_g)
	K.build_window(ext, Vector3(0.0, fy1 + 1.64, 3.4), 0.0, 1.32, 1.28, m, abandoned, true, true)

	K.build_wall_segment(ext, Vector3(-1.65, fy1, -3.4), 6.9, h1, 0.30, 0.0, m["stone_mossy"], [
		{"x": -1.5, "w": 1.25, "y0": 1.05, "y1": 2.25},
	])
	K.build_window(ext, Vector3(-3.15, fy1 + 1.65, -3.4), PI, 1.25, 1.20, m, abandoned, true, true)
	K.build_wall_segment(ext, Vector3(-5.1, fy1, 0.0), 6.8, h1, 0.30, PI * 0.5, m["stone_mossy"], [
		{"x": 0.0, "w": 1.25, "y0": 1.05, "y1": 2.25},
	])
	K.build_window(ext, Vector3(-5.1, fy1 + 1.65, 0.0), -PI * 0.5, 1.25, 1.20, m, abandoned, true, true)
	K.build_wall_segment(ext, Vector3(1.8, fy1, 0.0), 6.8, h1, 0.28, PI * 0.5, m["stone_mossy"], [
		{"x": 0.0, "w": 1.25, "y0": 1.05, "y1": 2.25},
	])
	K.build_window(ext, Vector3(1.8, fy1 + 1.65, 0.0), PI * 0.5, 1.25, 1.20, m, abandoned, false, true)

	# Open Timber Colonnade Loggia under Right Side (x in [+1.8, +5.1], Ref #19, #20, #21!)
	for cx in [3.45, 5.0]:
		for cz in [-3.25, 0.0, 3.25]:
			K.static_box(ext, Vector3(cx, fy1 + h1 * 0.5, cz), Vector3(0.26, h1, 0.26), m["timber_dark"])
			# Decorative timber knee-braces supporting upper floor beams
			K.mesh_box(ext, Vector3(cx, fy1 + h1 - 0.38, cz + (0.35 if cz < 0.0 else -0.35)), Vector3(0.14, 0.65, 0.14), m["timber_dark"], Vector3(0.68 if cz < 0.0 else -0.68, 0.0, 0.0))
	K.mesh_box(ext, Vector3(3.45, fy1 + h1 - 0.12, 3.25), Vector3(3.4, 0.24, 0.26), m["timber_dark"])
	K.mesh_box(ext, Vector3(3.45, fy1 + h1 - 0.12, -3.25), Vector3(3.4, 0.24, 0.26), m["timber_dark"])
	K.mesh_box(ext, Vector3(5.0, fy1 + h1 - 0.12, 0.0), Vector3(0.26, 0.24, 6.8), m["timber_dark"])

	# Front-Left Thatched Lean-to Porch (Ref #18, #20!)
	for px in [-5.0, -3.55, -1.25, -0.55]:
		K.static_box(ext, Vector3(px, fy1 + 1.38, 5.15), Vector3(0.20, 2.76, 0.20), m["timber_dark"])
	K.static_box(ext, Vector3(-2.8, fy1 + 2.98, 4.35), Vector3(5.1, 0.26, 2.35), m["roof_thatch"], Vector3(0.26, 0.0, 0.0), "PorchThatchRoof")
	K.build_fence_run(ext, Vector3(-5.0, fy1, 3.4), Vector3(-5.0, fy1, 5.15), m["timber_mid"], 0.96, "rustic")
	K.build_fence_run(ext, Vector3(-5.0, fy1, 5.15), Vector3(-3.5, fy1, 5.15), m["timber_mid"], 0.96, "rustic")

	# --- SECOND FLOOR SLAB (slightly cantilevered jetty +0.12m, classic Tudor/medieval silhouette!) ---
	K.static_box(ext, Vector3(0.0, fy2 - 0.10, 0.0), Vector3(10.6, 0.22, 7.1), m["timber_dark"], Vector3.ZERO, "UpperFloorSlab")
	K.mesh_box(intr, Vector3(0.0, fy2 + 0.02, 0.0), Vector3(9.8, 0.04, 6.3), m["plank_warm"])
	K.static_box(ext, Vector3(0.0, fy2 + h2 + 0.08, 0.0), Vector3(10.3, 0.16, 6.9), m["timber_dark"])

	# --- UPPER FLOOR WALLS (Weathered White Plaster + Dense Half-Timber X-Braces! Ref #5, #7, #25, #26) ---
	K.build_wall_segment(ext, Vector3(0.0, fy2, 3.4), 10.2, h2, 0.26, 0.0, m["plaster_white"], [
		{"x": -3.0, "w": 1.30, "y0": 1.00, "y1": 2.30},
		{"x": 0.2, "w": 1.30, "y0": 1.00, "y1": 2.30},
		{"x": 3.2, "w": 1.30, "y0": 1.00, "y1": 2.30},
	])
	for wx in [-3.0, 0.2, 3.2]:
		K.build_window(ext, Vector3(wx, fy2 + 1.65, 3.4), 0.0, 1.30, 1.30, m, abandoned, true, true)

	K.build_wall_segment(ext, Vector3(0.0, fy2, -3.4), 10.2, h2, 0.26, 0.0, m["plaster_white"], [
		{"x": -2.4, "w": 1.30, "y0": 1.00, "y1": 2.30},
		{"x": 2.4, "w": 1.30, "y0": 1.00, "y1": 2.30},
	])
	K.build_window(ext, Vector3(-2.4, fy2 + 1.65, -3.4), PI, 1.30, 1.30, m, abandoned, true, true)
	K.build_window(ext, Vector3(2.4, fy2 + 1.65, -3.4), PI, 1.30, 1.30, m, abandoned, true, true)

	K.build_wall_segment(ext, Vector3(-5.1, fy2, 0.0), 6.8, h2, 0.26, PI * 0.5, m["plaster_white"], [
		{"x": 0.0, "w": 1.30, "y0": 1.00, "y1": 2.30},
	])
	K.build_window(ext, Vector3(-5.1, fy2 + 1.65, 0.0), -PI * 0.5, 1.30, 1.30, m, abandoned, true, true)

	# Upper right wall (+X = +5.1) with Upper Residence Exterior Door opening onto Balcony!
	K.build_wall_segment(ext, Vector3(5.1, fy2, 0.0), 6.8, h2, 0.26, PI * 0.5, m["plaster_white"], [
		{"x": -0.2, "w": 1.36, "y0": 0.0, "y1": 2.34},
		{"x": 2.0, "w": 1.15, "y0": 1.02, "y1": 2.24},
	])
	var door_u := K.build_hinged_door(ext, Vector3(5.1, fy2, 0.2), PI * 0.5, 1.36, 2.34, m, 98.0, "HallUpperDoor")
	doors.append(door_u)
	K.build_window(ext, Vector3(5.1, fy2 + 1.63, -2.0), PI * 0.5, 1.15, 1.22, m, abandoned, true, false)

	# Opening-aware Tudor Half-Timber X-Brace Framing on ALL upper facades (X-braces strictly in lower apron y<=1.0m, never across glass/doors!)
	K.build_timber_frame_face(ext, Vector3(0.0, fy2, 3.54), 10.2, h2, 0.0, m["timber_dark"], 5, true, true, 0.16, 0.06, [
		{"x": -3.0, "w": 1.30, "y0": 1.00, "y1": 2.30},
		{"x": 0.2, "w": 1.30, "y0": 1.00, "y1": 2.30},
		{"x": 3.2, "w": 1.30, "y0": 1.00, "y1": 2.30},
	], 0.98)
	K.build_timber_frame_face(ext, Vector3(0.0, fy2, -3.54), 10.2, h2, PI, m["timber_dark"], 5, true, true, 0.16, 0.06, [
		{"x": 2.4, "w": 1.30, "y0": 1.00, "y1": 2.30},
		{"x": -2.4, "w": 1.30, "y0": 1.00, "y1": 2.30},
	], 0.98)
	K.build_timber_frame_face(ext, Vector3(-5.24, fy2, 0.0), 6.8, h2, -PI * 0.5, m["timber_dark"], 3, true, true, 0.16, 0.06, [
		{"x": 0.0, "w": 1.30, "y0": 1.00, "y1": 2.30},
	], 0.98)
	K.build_timber_frame_face(ext, Vector3(5.24, fy2, 0.0), 6.8, h2, PI * 0.5, m["timber_dark"], 3, true, false, 0.16, 0.06, [
		{"x": -0.2, "w": 1.36, "y0": 0.0, "y1": 2.34},
		{"x": 2.0, "w": 1.15, "y0": 1.02, "y1": 2.24},
	], 0.98)

	# --- EXTERIOR BALCONY LANDING & SLOPED STAIRCASE UP TO 2ND FLOOR (Ref #5, #7, #18-#21, #25!) ---
	K.static_box(ext, Vector3(6.15, fy2 - 0.10, -0.2), Vector3(2.1, 0.22, 3.2), m["plank_weathered"], Vector3.ZERO, "UpperBalconyDeck")
	for bx in [5.25, 7.05]:
		for bz in [-1.65, 1.25]:
			K.static_box(ext, Vector3(bx, (fy2 - 0.65) * 0.5, bz), Vector3(0.22, fy2 + 0.65, 0.22), m["timber_dark"])
	K.build_fence_run(ext, Vector3(7.1, fy2, -1.7), Vector3(7.1, fy2, 1.3), m["timber_mid"], 1.05, "heavy_dock")
	K.build_fence_run(ext, Vector3(5.2, fy2, -1.7), Vector3(7.1, fy2, -1.7), m["timber_mid"], 1.05, "heavy_dock")
	# Smooth sloped stair climbing up to upper balcony (Sloped-Stair Rule!)
	K.build_sloped_stair(ext, Vector3(6.15, 0.0, 5.75), Vector3(6.15, fy2, 1.35), 1.65, 11, m["stair_wood"], m["timber_dark"], 0.70, true, m["timber_dark"], "SlopedStairUpper")

	# --- CHUNKY GOLDEN THATCHED GABLE ROOF ---
	K.build_gable_roof(
		ext, Vector3(0.0, fy2 + h2, 0.0), 10.2, 6.8, 3.10, 0.85, 0.62, 0.42,
		true, m["roof_thatch"], m["timber_dark"], m["plaster_white"], false, true
	)
	# Chimney stack on back wall aligned with ground hearth
	K.static_box(ext, Vector3(-1.4, 4.9, -3.65), Vector3(1.15, 11.0, 1.15), m["stone_mossy"], Vector3.ZERO, "HallChimney")
	K.mesh_box(ext, Vector3(-1.4, 10.52, -3.65), Vector3(1.32, 0.22, 1.32), m["stone_ashlar"])

	# --- EXTERIOR TRADE & COLONNADE CLUTTER ---
	K.prop_crate(ext, Vector3(3.2, fy1, -2.1), 0.15, m, Vector3(0.92, 0.82, 0.92))
	K.prop_crate(ext, Vector3(4.2, fy1, -2.2), -0.18, m, Vector3(0.76, 0.72, 0.76))
	K.prop_barrel(ext, Vector3(2.6, fy1, 1.85), m, 0.96, false)
	K.prop_barrel(ext, Vector3(3.35, fy1, 2.05), m, 0.90, abandoned)
	K.prop_sack_cluster(ext, Vector3(4.1, fy1, 0.4), 0.6, m, 3)
	K.prop_bench(ext, Vector3(-4.2, fy1, 4.3), 0.0, m, 1.45, abandoned)
	K.prop_wall_lantern(ext, Vector3(-1.25, fy1 + 2.25, 3.62), 0.0, m, abandoned, enable_lights)
	K.prop_wall_lantern(ext, Vector3(5.32, fy2 + 2.20, 1.15), PI * 0.5, m, abandoned, enable_lights)

	# --- INTERIOR FURNISHINGS (BOTH FLOORS CULLED UNTIL EITHER DOOR OPENS!) ---
	# Ground Floor — Semi-public village merchant / apothecary shop
	K.build_stone_hearth(intr, Vector3(-1.4, fy1, -2.75), 0.0, m, abandoned, enable_lights, 0.95)
	K.prop_counter_stall(intr, Vector3(-0.6, fy1, 0.55), 0.0, m, 2.65)
	K.prop_table(intr, Vector3(-3.6, fy1, 0.6), PI * 0.5, m, abandoned, 1.65, 0.90, "meal")
	K.prop_chair(intr, Vector3(-3.0, fy1, 0.6), -PI * 0.5, m, abandoned, true)
	K.prop_bench(intr, Vector3(-4.25, fy1, 2.2), 0.0, m, 1.55, abandoned)
	K.prop_sack_cluster(intr, Vector3(0.85, fy1, -2.4), 0.4, m, 3)
	K.prop_barrel(intr, Vector3(0.95, fy1, 2.35), m, 0.92, false)
	K.prop_crate(intr, Vector3(0.90, fy1, -0.7), 0.2, m, Vector3(0.80, 0.72, 0.80))
	K.prop_clay_pot(intr, Vector3(-4.3, fy1, -2.4), m, 1.0)
	K.prop_chandelier(intr, Vector3(-1.6, fy1 + h1, 0.0), m, abandoned, enable_lights)

	# Upper Floor — Private quarters (bed, desk, bookshelf, wardrobe, rug!)
	K.prop_bed(intr, Vector3(-3.6, fy2, -1.8), 0.0, m, "timber")
	K.prop_wardrobe(intr, Vector3(-4.4, fy2, 1.6), PI * 0.5, m)
	K.prop_table(intr, Vector3(0.4, fy2, -1.8), 0.0, m, abandoned, 1.85, 0.95, "ledger")
	K.prop_chair(intr, Vector3(0.4, fy2, -0.95), PI, m, abandoned, true)
	K.prop_bookshelf(intr, Vector3(2.8, fy2, -2.95), 0.0, m, 1.75)
	K.prop_chest(intr, Vector3(-1.4, fy2, 2.55), PI, m)
	K.prop_rug(intr, Vector3(0.0, fy2, 0.2), Vector2(3.8, 2.6), m, true)
	K.prop_chandelier(intr, Vector3(0.0, fy2 + h2, 0.0), m, abandoned, enable_lights)

	return {
		"doors": doors,
		"interior_bounds": [
			AABB(Vector3(-5.1, fy1 - 0.1, -3.4), Vector3(6.9, h1 + 0.2, 6.8)),
			AABB(Vector3(-5.1, fy2 - 0.1, -3.4), Vector3(10.2, h2 + 1.8, 6.8)),
		],
	}


# ===========================================================================
# 7. CHIMNEY PLASTER COTTAGE — Cobble-Plinth L-Shaped Town Home (Ref #14-#17)
# ===========================================================================

static func _build_chimney_plaster_cottage(ext: Node3D, intr: Node3D, m: Dictionary, abandoned: bool, enable_lights: bool) -> Dictionary:
	var doors: Array[Node3D] = []
	var fy := 0.54
	var wall_h := 3.35

	# --- COBBLE PLINTH FOUNDATION (extends to y = -0.65m, exact Ref #14-#17 signature!) ---
	K.static_box(ext, Vector3(0.0, (fy - 0.65) * 0.5, 0.2), Vector3(11.1, fy + 0.65, 8.7), m["cobble_base"], Vector3.ZERO, "CobblePlinth")
	# Smooth sloped cobblestone entrance stairs up to veranda (Sloped-Stair Rule!)
	K.build_sloped_stair(ext, Vector3(2.5, 0.0, 5.55), Vector3(2.5, fy, 4.45), 2.1, 4, m["stair_stone"], m["cobble_base"], 0.50, false, null, "SlopedStairVeranda")

	# Interior plank floors
	K.mesh_box(intr, Vector3(0.0, fy + 0.02, -1.6), Vector3(10.4, 0.04, 4.5), m["plank_floor"])
	K.mesh_box(intr, Vector3(-2.9, fy + 0.02, 2.5), Vector3(4.7, 0.04, 3.4), m["plank_floor"])
	# Ceiling & interior central support post (Ref #17 interior view!)
	K.static_box(ext, Vector3(0.0, fy + wall_h + 0.08, -1.6), Vector3(10.8, 0.16, 4.8), m["timber_dark"])
	K.static_box(ext, Vector3(-2.9, fy + wall_h + 0.08, 2.6), Vector3(5.0, 0.16, 3.6), m["timber_dark"])
	K.static_box(intr, Vector3(-0.4, fy + wall_h * 0.5, 0.6), Vector3(0.24, wall_h, 0.24), m["timber_dark"])

	# --- L-SHAPED PLASTER & ORDERLY TIMBER GRID WALLS ---
	# Back wall (-Z = -4.0, len 10.8)
	K.build_wall_segment(ext, Vector3(0.0, fy, -4.0), 10.8, wall_h, 0.26, 0.0, m["plaster_white"], [
		{"x": -2.8, "w": 1.35, "y0": 1.05, "y1": 2.35},
		{"x": 0.4, "w": 1.35, "y0": 1.05, "y1": 2.35},
	])
	K.build_window(ext, Vector3(-2.8, fy + 1.70, -4.0), PI, 1.35, 1.30, m, abandoned, true, true)
	K.build_window(ext, Vector3(0.4, fy + 1.70, -4.0), PI, 1.35, 1.30, m, abandoned, true, true)

	# Left continuous wall (-X = -5.4, z in [-4.0, +4.4] -> center +0.2, len 8.4)
	K.build_wall_segment(ext, Vector3(-5.4, fy, 0.2), 8.4, wall_h, 0.26, PI * 0.5, m["plaster_white"], [
		{"x": -1.8, "w": 1.30, "y0": 1.05, "y1": 2.35},
		{"x": 2.0, "w": 1.30, "y0": 1.05, "y1": 2.35},
	])
	K.build_window(ext, Vector3(-5.4, fy + 1.70, -1.8), -PI * 0.5, 1.30, 1.30, m, abandoned, true, true)
	K.build_window(ext, Vector3(-5.4, fy + 1.70, 2.0), -PI * 0.5, 1.30, 1.30, m, abandoned, true, true)

	# Front-left wing end wall (+Z = +4.4, x in [-5.4, -0.4] -> center -2.9, len 5.0)
	K.build_wall_segment(ext, Vector3(-2.9, fy, 4.4), 5.0, wall_h, 0.26, 0.0, m["plaster_white"], [
		{"x": 0.0, "w": 1.40, "y0": 1.05, "y1": 2.35},
	])
	K.build_window(ext, Vector3(-2.9, fy + 1.70, 4.4), 0.0, 1.40, 1.30, m, abandoned, true, true)

	# Front-left inner veranda wall (+X = -0.4, z in [+0.8, +4.4] -> center +2.6, len 3.6)
	K.build_wall_segment(ext, Vector3(-0.4, fy, 2.6), 3.6, wall_h, 0.26, PI * 0.5, m["plaster_white"], [
		{"x": 0.0, "w": 1.30, "y0": 1.05, "y1": 2.35},
	])
	K.build_window(ext, Vector3(-0.4, fy + 1.70, 2.6), PI * 0.5, 1.30, 1.30, m, abandoned, true, true)

	# Main veranda front wall (+Z = +0.8, x in [-0.4, +5.4] -> center +2.5, len 5.8) with Main Door!
	K.build_wall_segment(ext, Vector3(2.5, fy, 0.8), 5.8, wall_h, 0.26, 0.0, m["plaster_white"], [
		{"x": 0.0, "w": 1.42, "y0": 0.0, "y1": 2.38},
		{"x": 1.85, "w": 1.25, "y0": 1.05, "y1": 2.35},
	])
	var main_door := K.build_hinged_door(ext, Vector3(2.5, fy, 0.8), 0.0, 1.42, 2.38, m, 98.0, "TownCottageDoor")
	doors.append(main_door)
	K.build_window(ext, Vector3(4.35, fy + 1.70, 0.8), 0.0, 1.25, 1.30, m, abandoned, true, true)

	# Right wall (+X = +5.4, z in [-4.0, +0.8] -> center -1.6, len 4.8)
	K.build_wall_segment(ext, Vector3(5.4, fy, -1.6), 4.8, wall_h, 0.26, PI * 0.5, m["plaster_white"], [
		{"x": 0.0, "w": 1.28, "y0": 1.05, "y1": 2.35},
	])
	K.build_window(ext, Vector3(5.4, fy + 1.70, -1.6), PI * 0.5, 1.28, 1.30, m, abandoned, true, true)

	# Opening-aware Orderly Rectilinear Town Timber Grid (Ref #14-#17, zero beams crossing windows/doors!)
	K.build_timber_frame_face(ext, Vector3(0.0, fy, -4.14), 10.8, wall_h, PI, m["timber_dark"], 6, true, false, 0.14, 0.05, [
		{"x": 2.8, "w": 1.35, "y0": 1.05, "y1": 2.35},
		{"x": -0.4, "w": 1.35, "y0": 1.05, "y1": 2.35},
	])
	K.build_timber_frame_face(ext, Vector3(-5.54, fy, 0.2), 8.4, wall_h, -PI * 0.5, m["timber_dark"], 5, true, false, 0.14, 0.05, [
		{"x": -2.0, "w": 1.30, "y0": 1.05, "y1": 2.35},
		{"x": 1.8, "w": 1.30, "y0": 1.05, "y1": 2.35},
	])
	K.build_timber_frame_face(ext, Vector3(-2.9, fy, 4.54), 5.0, wall_h, 0.0, m["timber_dark"], 3, true, false, 0.14, 0.05, [
		{"x": 0.0, "w": 1.40, "y0": 1.05, "y1": 2.35},
	])
	K.build_timber_frame_face(ext, Vector3(2.5, fy, 0.94), 5.8, wall_h, 0.0, m["timber_dark"], 3, true, false, 0.14, 0.05, [
		{"x": 0.0, "w": 1.42, "y0": 0.0, "y1": 2.38},
		{"x": 1.85, "w": 1.25, "y0": 1.05, "y1": 2.35},
	])
	K.build_timber_frame_face(ext, Vector3(5.54, fy, -1.6), 4.8, wall_h, PI * 0.5, m["timber_dark"], 3, true, false, 0.14, 0.05, [
		{"x": 0.0, "w": 1.28, "y0": 1.05, "y1": 2.35},
	])

	# --- COVERED PICKET-FENCED VERANDA (x in [-0.4, +5.4], z in [+0.8, +4.4], Ref #15 & #17!) ---
	for px in [1.35, 3.65, 5.25]:
		K.static_box(ext, Vector3(px, fy + 1.50, 4.28), Vector3(0.18, 3.00, 0.18), m["timber_dark"])
	K.mesh_box(ext, Vector3(2.5, fy + 3.00, 4.28), Vector3(5.8, 0.20, 0.20), m["timber_dark"])
	K.static_box(ext, Vector3(2.5, fy + 3.30, 2.65), Vector3(6.2, 0.18, 3.95), m["roof_slate"], Vector3(0.18, 0.0, 0.0), "VerandaRoof")
	K.build_fence_run(ext, Vector3(-0.3, fy, 4.28), Vector3(1.4, fy, 4.28), m["timber_mid"], 0.96, "picket")
	K.build_fence_run(ext, Vector3(3.6, fy, 4.28), Vector3(5.25, fy, 4.28), m["timber_mid"], 0.96, "picket")
	K.build_fence_run(ext, Vector3(5.25, fy, 0.8), Vector3(5.25, fy, 4.28), m["timber_mid"], 0.96, "picket")

	# --- INTERSECTING L-SHAPED SHINGLE ROOFS & PROMINENT COBBLESTONE CHIMNEY (Ref #15, #17!) ---
	K.build_gable_roof(
		ext, Vector3(0.0, fy + wall_h, -1.6), 10.8, 4.8, 2.65, 0.72, 0.55, 0.22,
		true, m["roof_slate"], m["timber_dark"], m["plaster_white"], false, true
	)
	K.build_gable_roof(
		ext, Vector3(-2.9, fy + wall_h, 1.4), 6.2, 5.0, 2.65, 0.65, 0.55, 0.22,
		false, m["roof_slate"], m["timber_dark"], m["plaster_white"], false, false
	)
	# Prominent Cobblestone Chimney rising through back-right slope (aligned with hearth x = +3.2, z = -3.35)
	K.static_box(ext, Vector3(3.2, 4.1, -4.15), Vector3(1.22, 8.6, 1.25), m["cobble_base"], Vector3.ZERO, "TownChimney")
	K.mesh_box(ext, Vector3(3.2, 8.52, -4.15), Vector3(1.42, 0.24, 1.45), m["stone_ashlar"])

	# --- EXTERIOR TOWN VERANDA CLUTTER ---
	K.prop_planter_box(ext, Vector3(-2.9, 0.0, 5.15), 0.0, m)
	K.prop_planter_box(ext, Vector3(0.45, fy, 3.65), 0.0, m)
	K.prop_bench(ext, Vector3(4.35, fy, 2.45), -PI * 0.5, m, 1.65, abandoned)
	K.prop_barrel(ext, Vector3(0.25, fy, 1.45), m, 0.90, false)
	K.prop_crate(ext, Vector3(4.55, fy, 3.55), 0.10, m, Vector3(0.76, 0.70, 0.76))
	K.prop_wall_lantern(ext, Vector3(1.45, fy + 2.25, 1.02), 0.0, m, abandoned, enable_lights)
	K.prop_wall_lantern(ext, Vector3(3.55, fy + 2.25, 1.02), 0.0, m, abandoned, enable_lights)

	# --- INTERIOR FURNISHINGS (CULLED UNTIL DOOR OPENS!) ---
	K.build_stone_hearth(intr, Vector3(3.2, fy, -3.35), 0.0, m, abandoned, enable_lights, 1.05)
	K.prop_table(intr, Vector3(2.2, fy, -1.2), 0.0, m, abandoned, 1.95, 1.02, "meal")
	K.prop_chair(intr, Vector3(1.5, fy, -0.35), PI, m, abandoned, true)
	K.prop_chair(intr, Vector3(2.8, fy, -0.35), PI, m, abandoned, false)
	K.prop_chair(intr, Vector3(2.2, fy, -2.05), 0.0, m, abandoned, false)
	K.prop_rug(intr, Vector3(2.2, fy, -1.2), Vector2(3.4, 2.5), m, true)
	K.prop_bookshelf(intr, Vector3(-1.25, fy, -3.55), 0.0, m, 1.55)
	K.prop_table(intr, Vector3(-3.3, fy, -2.6), 0.0, m, abandoned, 1.65, 0.85, "ledger")
	K.prop_chair(intr, Vector3(-3.3, fy, -1.8), PI, m, abandoned, false)
	K.prop_chandelier(intr, Vector3(2.0, fy + wall_h, -1.3), m, abandoned, enable_lights)

	# Front-left bedroom wing
	K.prop_bed(intr, Vector3(-3.7, fy, 2.65), PI * 0.5, m, "timber")
	K.prop_wardrobe(intr, Vector3(-1.25, fy, 3.65), PI, m)
	K.prop_chest(intr, Vector3(-4.5, fy, 0.2), PI * 0.5, m)
	K.prop_rug(intr, Vector3(-2.7, fy, 2.0), Vector2(2.6, 2.2), m, true)
	K.add_point_light(intr, Vector3(-2.8, fy + 2.85, 2.0), Color(1.0, 0.80, 0.48), 1.65, 9.0, (not abandoned) and enable_lights)

	return {
		"doors": doors,
		"interior_bounds": [
			AABB(Vector3(-5.4, fy - 0.1, -4.0), Vector3(10.8, wall_h + 1.0, 4.8)),
			AABB(Vector3(-5.4, fy - 0.1, 0.8), Vector3(5.0, wall_h + 1.0, 3.6)),
		],
	}


# ===========================================================================
# 8. ARCHWAY BRIDGE MANOR — Twin-Wing Townhouse w/ Bridge & Tower (Ref #2, #10, #35)
# ===========================================================================

static func _build_archway_bridge_manor(ext: Node3D, intr: Node3D, m: Dictionary, abandoned: bool, enable_lights: bool) -> Dictionary:
	var doors: Array[Node3D] = []
	var fy1 := 0.42
	var h1 := 3.10
	var fy2 := fy1 + h1 + 0.14 # 3.66m
	var h2 := 3.25

	# --- GROUND FOUNDATIONS (Left Wing & Right Tower Wing, OPEN Cart Archway x in [-2.5, +3.3]!) ---
	# Left Wing: x in [-9.7, -2.5], z in [-3.4, +2.6] + Front Colonnade Porch z in [+2.6, +4.5]
	K.static_box(ext, Vector3(-6.1, (fy1 - 0.75) * 0.5, 0.55), Vector3(7.4, fy1 + 0.75, 8.1), m["stone_mossy"], Vector3.ZERO, "LeftWingBase")
	# Right Wing: x in [+3.3, +9.7], z in [-3.4, +2.6] + Front Porch z in [+2.6, +4.3]
	K.static_box(ext, Vector3(6.5, (fy1 - 0.75) * 0.5, 0.45), Vector3(6.6, fy1 + 0.75, 7.9), m["stone_mossy"], Vector3.ZERO, "RightWingBase")
	# Cobble roadway floor under the open cart archway (y = 0.0, crisp grey river cobbles)
	K.mesh_box(ext, Vector3(0.4, 0.02, 0.0), Vector3(5.9, 0.04, 7.4), m["cobble_base"])
	# Smooth sloped entry stairs for both wings (Sloped-Stair Rule!)
	K.build_sloped_stair(ext, Vector3(-6.1, 0.0, 5.45), Vector3(-6.1, fy1, 4.55), 2.3, 3, m["stair_stone"], m["stone_mossy"], 0.48, false, null, "SlopedStairLeftWing")
	K.build_sloped_stair(ext, Vector3(6.5, 0.0, 5.25), Vector3(6.5, fy1, 4.35), 2.0, 3, m["stair_stone"], m["stone_mossy"], 0.48, false, null, "SlopedStairRightWing")

	# --- LEFT WING GROUND FLOOR (Grand Guild/Reception Hall, Stone Masonry + Timber Pilasters) ---
	K.mesh_box(intr, Vector3(-6.1, fy1 + 0.02, -0.4), Vector3(6.9, 0.04, 5.7), m["plank_warm"])
	K.build_wall_segment(ext, Vector3(-6.1, fy1, 2.6), 7.2, h1, 0.30, 0.0, m["stone_mossy"], [
		{"x": 0.0, "w": 1.44, "y0": 0.0, "y1": 2.40},
		{"x": -2.15, "w": 1.32, "y0": 0.98, "y1": 2.30},
		{"x": 2.15, "w": 1.32, "y0": 0.98, "y1": 2.30},
	])
	var door_l := K.build_hinged_door(ext, Vector3(-6.1, fy1, 2.6), 0.0, 1.44, 2.40, m, 98.0, "ManorMainDoor")
	doors.append(door_l)
	K.build_window(ext, Vector3(-8.25, fy1 + 1.64, 2.6), 0.0, 1.32, 1.32, m, abandoned, true, true)
	K.build_window(ext, Vector3(-3.95, fy1 + 1.64, 2.6), 0.0, 1.32, 1.32, m, abandoned, true, true)

	K.build_wall_segment(ext, Vector3(-6.1, fy1, -3.4), 7.2, h1, 0.30, 0.0, m["stone_mossy"])
	K.build_wall_segment(ext, Vector3(-9.7, fy1, -0.4), 6.0, h1, 0.30, PI * 0.5, m["stone_mossy"])
	K.build_wall_segment(ext, Vector3(-2.5, fy1, -0.4), 6.0, h1, 0.30, PI * 0.5, m["stone_mossy"])
	# Stone-and-timber decorative pilasters on ground masonry (Ref #2, #10!)
	K.build_timber_frame_face(ext, Vector3(-9.86, fy1, -0.4), 6.0, h1, -PI * 0.5, m["timber_dark"], 2, false, true, 0.18, 0.06)

	# Left Wing Covered Colonnade Porch (z in [+2.6, +4.5])
	for px in [-9.5, -7.4, -4.8, -2.7]:
		K.static_box(ext, Vector3(px, fy1 + 1.46, 4.38), Vector3(0.20, 2.92, 0.20), m["timber_dark"])
	K.mesh_box(ext, Vector3(-6.1, fy1 + 2.92, 4.38), Vector3(7.2, 0.20, 0.20), m["timber_dark"])
	K.static_box(ext, Vector3(-6.1, fy1 + 3.16, 3.60), Vector3(7.6, 0.16, 2.25), m["roof_plank"], Vector3(0.20, 0.0, 0.0), "LeftPorchRoof")

	# --- RIGHT WING GROUND FLOOR (Merchant Storage / Guard Room) ---
	K.mesh_box(intr, Vector3(6.5, fy1 + 0.02, -0.4), Vector3(6.1, 0.04, 5.7), m["plank_floor"])
	K.build_wall_segment(ext, Vector3(6.5, fy1, 2.6), 6.4, h1, 0.30, 0.0, m["stone_mossy"], [
		{"x": 0.0, "w": 1.38, "y0": 0.0, "y1": 2.36},
		{"x": -1.9, "w": 1.24, "y0": 1.00, "y1": 2.28},
		{"x": 1.9, "w": 1.24, "y0": 1.00, "y1": 2.28},
	])
	var door_r := K.build_hinged_door(ext, Vector3(6.5, fy1, 2.6), 0.0, 1.38, 2.36, m, 98.0, "ManorWingDoor")
	doors.append(door_r)
	K.build_window(ext, Vector3(4.6, fy1 + 1.64, 2.6), 0.0, 1.24, 1.28, m, abandoned, true, true)
	K.build_window(ext, Vector3(8.4, fy1 + 1.64, 2.6), 0.0, 1.24, 1.28, m, abandoned, true, true)

	K.build_wall_segment(ext, Vector3(6.5, fy1, -3.4), 6.4, h1, 0.30, 0.0, m["stone_mossy"])
	K.build_wall_segment(ext, Vector3(3.3, fy1, -0.4), 6.0, h1, 0.30, PI * 0.5, m["stone_mossy"])
	K.build_wall_segment(ext, Vector3(9.7, fy1, -0.4), 6.0, h1, 0.30, PI * 0.5, m["stone_mossy"])
	K.build_timber_frame_face(ext, Vector3(9.86, fy1, -0.4), 6.0, h1, PI * 0.5, m["timber_dark"], 2, false, true, 0.18, 0.06)

	# Right Wing Front Porch Canopy
	for px in [3.5, 5.2, 7.8, 9.5]:
		K.static_box(ext, Vector3(px, fy1 + 1.46, 4.18), Vector3(0.20, 2.92, 0.20), m["timber_dark"])
	K.static_box(ext, Vector3(6.5, fy1 + 3.16, 3.45), Vector3(6.8, 0.16, 2.15), m["roof_plank"], Vector3(0.20, 0.0, 0.0), "RightPorchRoof")

	# --- CENTRAL ARCHWAY SUPPORT TRUSSES (Under Elevated 2nd-Floor Bridge! Ref #2, #10, #35) ---
	for bz in [-2.2, 1.8]:
		K.mesh_box(ext, Vector3(0.4, fy2 - 0.24, bz), Vector3(6.0, 0.28, 0.28), m["timber_dark"])
		K.mesh_box(ext, Vector3(-1.6, fy2 - 0.78, bz), Vector3(0.20, 1.55, 0.20), m["timber_dark"], Vector3(0.0, 0.0, -0.78))
		K.mesh_box(ext, Vector3(2.4, fy2 - 0.78, bz), Vector3(0.20, 1.55, 0.20), m["timber_dark"], Vector3(0.0, 0.0, 0.78))

	# --- SECOND FLOOR SLABS (Left Wing with Stairwell Cutout + Elevated Bridge + Right Wing!) ---
	# Left Wing Floor 2 slab: 3 pieces leaving stairwell opening x in [-8.6, -4.1], z in [-3.25, -1.65]
	K.static_box(ext, Vector3(-6.1, fy2 - 0.10, 0.45), Vector3(7.3, 0.20, 4.25), m["timber_dark"]) # Front z in [-1.67, +2.58]
	K.static_box(ext, Vector3(-3.3, fy2 - 0.10, -2.50), Vector3(1.7, 0.20, 1.75), m["timber_dark"]) # Top stair landing x in [-4.15, -2.45]
	K.static_box(ext, Vector3(-9.15, fy2 - 0.10, -2.50), Vector3(1.15, 0.20, 1.75), m["timber_dark"]) # Far-left strip
	K.mesh_box(intr, Vector3(-6.1, fy2 + 0.02, 0.45), Vector3(6.9, 0.04, 4.0), m["plank_warm"])
	K.mesh_box(intr, Vector3(-3.3, fy2 + 0.02, -2.50), Vector3(1.5, 0.04, 1.55), m["plank_warm"])
	# Bridge Floor 2 slab (x in [-2.5, +3.3], z in [-2.4, +2.0])
	K.static_box(ext, Vector3(0.4, fy2 - 0.10, -0.2), Vector3(5.9, 0.22, 4.4), m["timber_dark"], Vector3.ZERO, "BridgeFloorSlab")
	K.mesh_box(intr, Vector3(0.4, fy2 + 0.02, -0.2), Vector3(5.8, 0.04, 4.0), m["plank_warm"])
	# Right Wing Floor 2 slab (x in [+3.3, +9.7], z in [-3.4, +2.6])
	K.static_box(ext, Vector3(6.5, fy2 - 0.10, -0.4), Vector3(6.6, 0.20, 6.2), m["timber_dark"])
	K.mesh_box(intr, Vector3(6.5, fy2 + 0.02, -0.4), Vector3(6.1, 0.04, 5.7), m["plank_warm"])

	# Ceilings for Floor 2
	K.static_box(ext, Vector3(-6.1, fy2 + h2 + 0.08, -0.4), Vector3(7.3, 0.16, 6.1), m["timber_dark"])
	K.static_box(ext, Vector3(0.4, fy2 + h2 - 0.35, -0.2), Vector3(5.9, 0.16, 4.4), m["timber_dark"])
	K.static_box(ext, Vector3(6.5, fy2 + h2 + 0.08, -0.4), Vector3(6.5, 0.16, 6.1), m["timber_dark"])

	# --- SECOND FLOOR WALLS (Weathered White Plaster + Hooded Dormer Bays + Bridge Gallery!) ---
	# Left Wing Upper Walls
	K.build_wall_segment(ext, Vector3(-6.1, fy2, 2.6), 7.2, h2, 0.26, 0.0, m["plaster_white"], [
		{"x": -1.8, "w": 1.45, "y0": 1.05, "y1": 2.40},
		{"x": 1.8, "w": 1.45, "y0": 1.05, "y1": 2.40},
	])
	K.build_window(ext, Vector3(-7.9, fy2 + 1.72, 2.6), 0.0, 1.45, 1.35, m, abandoned, false, true, true)
	K.build_window(ext, Vector3(-4.3, fy2 + 1.72, 2.6), 0.0, 1.45, 1.35, m, abandoned, false, true, true)
	K.build_wall_segment(ext, Vector3(-6.1, fy2, -3.4), 7.2, h2, 0.26, 0.0, m["plaster_white"], [
		{"x": 0.0, "w": 1.40, "y0": 1.05, "y1": 2.38},
	])
	K.build_window(ext, Vector3(-6.1, fy2 + 1.72, -3.4), PI, 1.40, 1.33, m, abandoned, true, true)
	K.build_wall_segment(ext, Vector3(-9.7, fy2, -0.4), 6.0, h2, 0.26, PI * 0.5, m["plaster_white"])
	# Left Wing East Wall (+X = -2.5) with wide open passage into Bridge Gallery!
	K.build_wall_segment(ext, Vector3(-2.5, fy2, -0.4), 6.0, h2, 0.26, PI * 0.5, m["plaster_white"], [
		{"x": -0.2, "w": 1.80, "y0": 0.0, "y1": 2.45},
	])

	# Bridge Gallery Upper Walls (x in [-2.5, +3.3], z in [-2.4, +2.0], height h2 - 0.42)
	var br_h := h2 - 0.42
	K.build_wall_segment(ext, Vector3(0.4, fy2, 2.0), 5.8, br_h, 0.24, 0.0, m["plaster_white"], [
		{"x": -1.4, "w": 1.25, "y0": 1.05, "y1": 2.15},
		{"x": 1.4, "w": 1.25, "y0": 1.05, "y1": 2.15},
	])
	K.build_window(ext, Vector3(-1.0, fy2 + 1.60, 2.0), 0.0, 1.25, 1.10, m, abandoned, false, true)
	K.build_window(ext, Vector3(1.8, fy2 + 1.60, 2.0), 0.0, 1.25, 1.10, m, abandoned, false, true)
	K.build_wall_segment(ext, Vector3(0.4, fy2, -2.4), 5.8, br_h, 0.24, 0.0, m["plaster_white"], [
		{"x": 0.0, "w": 1.40, "y0": 1.05, "y1": 2.15},
	])
	K.build_window(ext, Vector3(0.4, fy2 + 1.60, -2.4), PI, 1.40, 1.10, m, abandoned, false, true)
	# Signature continuous X-brace bridge parapet strictly below window sills (Ref #2, #10, #35!)
	K.build_timber_frame_face(ext, Vector3(0.4, fy2, 2.14), 5.8, br_h, 0.0, m["timber_dark"], 4, true, true, 0.14, 0.06, [
		{"x": -1.4, "w": 1.25, "y0": 1.05, "y1": 2.15},
		{"x": 1.4, "w": 1.25, "y0": 1.05, "y1": 2.15},
	], 1.02)
	K.build_timber_frame_face(ext, Vector3(0.4, fy2, -2.54), 5.8, br_h, PI, m["timber_dark"], 4, true, true, 0.14, 0.06, [
		{"x": 0.0, "w": 1.40, "y0": 1.05, "y1": 2.15},
	], 1.02)

	# Right Tower Wing Upper Walls
	K.build_wall_segment(ext, Vector3(6.5, fy2, 2.6), 6.4, h2, 0.26, 0.0, m["plaster_white"], [
		{"x": -1.5, "w": 1.40, "y0": 1.05, "y1": 2.38},
		{"x": 1.5, "w": 1.40, "y0": 1.05, "y1": 2.38},
	])
	K.build_window(ext, Vector3(5.0, fy2 + 1.72, 2.6), 0.0, 1.40, 1.33, m, abandoned, false, true, true)
	K.build_window(ext, Vector3(8.0, fy2 + 1.72, 2.6), 0.0, 1.40, 1.33, m, abandoned, false, true, true)
	K.build_wall_segment(ext, Vector3(6.5, fy2, -3.4), 6.4, h2, 0.26, 0.0, m["plaster_white"], [
		{"x": 0.0, "w": 1.40, "y0": 1.05, "y1": 2.38},
	])
	K.build_window(ext, Vector3(6.5, fy2 + 1.72, -3.4), PI, 1.40, 1.33, m, abandoned, true, true)
	K.build_wall_segment(ext, Vector3(9.7, fy2, -0.4), 6.0, h2, 0.26, PI * 0.5, m["plaster_white"], [
		{"x": 0.0, "w": 1.38, "y0": 1.05, "y1": 2.38},
	])
	K.build_window(ext, Vector3(9.7, fy2 + 1.72, -0.4), PI * 0.5, 1.38, 1.33, m, abandoned, false, true, true)
	# Right Wing West Wall (+X = +3.3) with matching open passage from Bridge Gallery!
	K.build_wall_segment(ext, Vector3(3.3, fy2, -0.4), 6.0, h2, 0.26, PI * 0.5, m["plaster_white"], [
		{"x": -0.2, "w": 1.80, "y0": 0.0, "y1": 2.45},
	])

	# Upper Wing Opening-Aware Timber Framing (zero studs crossing dormer bays!)
	K.build_timber_frame_face(ext, Vector3(-6.1, fy2, 2.74), 7.2, h2, 0.0, m["timber_dark"], 4, true, true, 0.16, 0.06, [
		{"x": -1.8, "w": 1.45, "y0": 1.05, "y1": 2.40},
		{"x": 1.8, "w": 1.45, "y0": 1.05, "y1": 2.40},
	], 1.00)
	K.build_timber_frame_face(ext, Vector3(-9.84, fy2, -0.4), 6.0, h2, -PI * 0.5, m["timber_dark"], 2, false, false, 0.16, 0.06)
	K.build_timber_frame_face(ext, Vector3(6.5, fy2, 2.74), 6.4, h2, 0.0, m["timber_dark"], 4, true, true, 0.16, 0.06, [
		{"x": -1.5, "w": 1.40, "y0": 1.05, "y1": 2.38},
		{"x": 1.5, "w": 1.40, "y0": 1.05, "y1": 2.38},
	], 1.00)
	K.build_timber_frame_face(ext, Vector3(9.84, fy2, -0.4), 6.0, h2, PI * 0.5, m["timber_dark"], 3, true, true, 0.16, 0.06, [
		{"x": 0.0, "w": 1.38, "y0": 1.05, "y1": 2.38},
	], 1.00)

	# --- ROOFS: Left Main Gable + Lower Bridge Gable + TALL STEEP RIGHT TOWER ROOF (Ref #10 & #35!) ---
	K.build_gable_roof(
		ext, Vector3(-6.1, fy2 + h2, -0.4), 7.4, 6.2, 2.85, 0.72, 0.52, 0.24,
		true, m["roof_plank"], m["timber_dark"], m["plaster_white"], false, true
	)
	K.build_gable_roof(
		ext, Vector3(0.4, fy2 + br_h, -0.2), 6.4, 4.5, 2.05, 0.58, 0.25, 0.22,
		true, m["roof_plank"], m["timber_dark"], null, false, false
	)
	# Tall Dramatic Steep Tower Roof on Right Wing (ridge along Z, ridge_height = 4.1m!)
	K.build_gable_roof(
		ext, Vector3(6.5, fy2 + h2, -0.4), 6.2, 6.4, 4.10, 0.72, 0.55, 0.24,
		false, m["roof_plank"], m["timber_dark"], m["plaster_white"], false, true
	)
	# Tall Grand Chimney rising on Far-Left Wall above Hall Hearth
	K.static_box(ext, Vector3(-10.0, 5.2, 0.4), Vector3(1.25, 11.8, 1.45), m["stone_mossy"], Vector3.ZERO, "ManorChimney")
	K.mesh_box(ext, Vector3(-10.0, 11.22, 0.4), Vector3(1.45, 0.26, 1.65), m["stone_ashlar"])

	# --- EXTERIOR COURTYARD & ARCHWAY CLUTTER (Merchant Wagon Under Bridge! Ref #2, #10, #35) ---
	K.prop_wooden_cart(ext, Vector3(0.6, 0.0, 0.2), 0.18, m, true)
	K.prop_barrel(ext, Vector3(-3.3, fy1, 3.4), m, 0.96, false)
	K.prop_barrel(ext, Vector3(-2.7, fy1, 3.5), m, 0.90, abandoned)
	K.prop_crate(ext, Vector3(-1.8, 0.0, -2.0), 0.12, m, Vector3(0.92, 0.84, 0.92))
	K.prop_crate(ext, Vector3(2.5, 0.0, -2.1), -0.15, m, Vector3(0.86, 0.80, 0.86))
	K.prop_bench(ext, Vector3(-8.2, fy1, 3.55), 0.0, m, 1.65, abandoned)
	K.prop_clay_pot(ext, Vector3(8.5, fy1, 3.45), m, 1.05)
	K.prop_wall_lantern(ext, Vector3(-4.95, fy1 + 2.25, 2.82), 0.0, m, abandoned, enable_lights)
	K.prop_wall_lantern(ext, Vector3(-7.25, fy1 + 2.25, 2.82), 0.0, m, abandoned, enable_lights)
	K.prop_wall_lantern(ext, Vector3(5.35, fy1 + 2.25, 2.82), 0.0, m, abandoned, enable_lights)

	# --- INTERIOR FURNISHINGS (ALL 4 SPACES + BRIDGE CULLED UNTIL EITHER DOOR OPENS!) ---
	# 1. Left Ground Floor — Grand Guild/Reception Hall + Sloped Stair to Floor 2!
	K.build_stone_hearth(intr, Vector3(-9.05, fy1, 0.25), PI * 0.5, m, abandoned, enable_lights, 1.15)
	K.prop_table(intr, Vector3(-5.8, fy1, 0.25), 0.0, m, abandoned, 2.30, 1.02, "ledger")
	K.prop_chair(intr, Vector3(-6.45, fy1, 1.05), PI, m, abandoned, true)
	K.prop_chair(intr, Vector3(-5.15, fy1, 1.05), PI, m, abandoned, false)
	K.prop_chair(intr, Vector3(-6.45, fy1, -0.58), 0.0, m, abandoned, false)
	K.prop_chair(intr, Vector3(-5.15, fy1, -0.58), 0.0, m, abandoned, false)
	K.prop_rug(intr, Vector3(-5.8, fy1, 0.25), Vector2(3.6, 2.5), m, true)
	K.prop_bookshelf(intr, Vector3(-3.0, fy1, 0.6), -PI * 0.5, m, 2.05)
	K.prop_chandelier(intr, Vector3(-6.0, fy1 + h1, 0.3), m, abandoned, enable_lights)
	# Smooth Sloped Interior Staircase ascending along back wall up to Floor 2! (Sloped-Stair Rule!)
	K.build_sloped_stair(
		intr, Vector3(-8.4, fy1, -2.45), Vector3(-4.2, fy2, -2.45), 1.45, 10,
		m["stair_wood"], m["timber_dark"], 0.42, true, m["timber_dark"], "SlopedStairManorInterior"
	)

	# 2. Left 2nd Floor — Study & Stairwell Landing
	K.build_fence_run(intr, Vector3(-8.6, fy2, -1.62), Vector3(-4.1, fy2, -1.62), m["timber_dark"], 0.96, "picket")
	K.prop_table(intr, Vector3(-7.4, fy2, 0.9), 0.0, m, abandoned, 1.85, 0.92, "ledger")
	K.prop_chair(intr, Vector3(-7.4, fy2, 0.05), 0.0, m, abandoned, true)
	K.prop_bookshelf(intr, Vector3(-9.15, fy2, 0.6), PI * 0.5, m, 2.05)
	K.prop_chest(intr, Vector3(-4.6, fy2, 1.8), PI, m)
	K.prop_rug(intr, Vector3(-6.2, fy2, 0.5), Vector2(3.4, 2.4), m, true)
	K.prop_chandelier(intr, Vector3(-6.1, fy2 + h2, 0.3), m, abandoned, enable_lights)

	# 3. Elevated 2nd-Floor Bridge Corridor (x in [-2.5, +3.3], z in [-2.4, +2.0])
	K.prop_rug(intr, Vector3(0.4, fy2, -0.2), Vector2(5.2, 1.65), m, true)
	K.prop_chest(intr, Vector3(-0.8, fy2, -1.75), 0.0, m)
	K.prop_chest(intr, Vector3(1.6, fy2, -1.75), 0.0, m)
	K.prop_clay_pot(intr, Vector3(-1.4, fy2, 1.35), m, 1.0)
	K.prop_clay_pot(intr, Vector3(2.2, fy2, 1.35), m, 0.95)
	K.add_point_light(intr, Vector3(0.4, fy2 + 2.35, -0.2), Color(1.0, 0.80, 0.48), 1.45, 8.0, (not abandoned) and enable_lights)

	# 4. Right Tower 2nd Floor — Master Noble Bedroom & Archive
	K.prop_bed(intr, Vector3(7.5, fy2, -1.4), 0.0, m, "noble")
	K.prop_wardrobe(intr, Vector3(4.5, fy2, -2.75), 0.0, m)
	K.prop_table(intr, Vector3(5.2, fy2, 1.35), 0.0, m, abandoned, 1.65, 0.85, "ledger")
	K.prop_chair(intr, Vector3(5.2, fy2, 0.55), 0.0, m, abandoned, false)
	K.prop_chest(intr, Vector3(8.5, fy2, 1.45), -PI * 0.5, m)
	K.prop_rug(intr, Vector3(6.5, fy2, -0.3), Vector2(3.6, 2.8), m, true)
	K.prop_chandelier(intr, Vector3(6.5, fy2 + h2, -0.3), m, abandoned, enable_lights)

	# 5. Right Ground Floor — Trade Warehouse & Guard Quarters
	K.prop_crate(intr, Vector3(4.4, fy1, -2.4), 0.14, m, Vector3(0.95, 0.86, 0.95))
	K.prop_crate(intr, Vector3(5.5, fy1, -2.5), -0.12, m, Vector3(0.84, 0.76, 0.84))
	K.prop_crate(intr, Vector3(4.5, fy1 + 0.86, -2.35), 0.35, m, Vector3(0.68, 0.62, 0.68))
	K.prop_barrel(intr, Vector3(8.6, fy1, -2.4), m, 1.0, false)
	K.prop_barrel(intr, Vector3(8.5, fy1, -1.5), m, 0.94, abandoned)
	K.prop_sack_cluster(intr, Vector3(8.4, fy1, 1.2), 0.4, m, 3)
	K.prop_table(intr, Vector3(6.5, fy1, -0.2), 0.0, m, abandoned, 1.75, 0.90, "meal")
	K.prop_bench(intr, Vector3(6.5, fy1, 0.65), 0.0, m, 1.50, abandoned)
	K.prop_weapon_rack(intr, Vector3(3.9, fy1, 0.6), PI * 0.5, m)
	K.add_point_light(intr, Vector3(6.5, fy1 + 2.65, -0.2), Color(1.0, 0.76, 0.44), 1.6, 9.0, (not abandoned) and enable_lights)

	return {
		"doors": doors,
		"interior_bounds": [
			AABB(Vector3(-9.7, fy1 - 0.1, -3.4), Vector3(7.2, h1 + h2 + 1.8, 6.0)),
			AABB(Vector3(-2.5, fy2 - 0.1, -2.4), Vector3(5.8, br_h + 1.0, 4.4)),
			AABB(Vector3(3.3, fy1 - 0.1, -3.4), Vector3(6.4, h1 + h2 + 1.8, 6.0)),
		],
	}
