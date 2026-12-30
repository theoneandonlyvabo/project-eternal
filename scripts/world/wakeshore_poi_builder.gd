@tool
extends Object
class_name WakeshorePoiBuilder

# ETERNAFALL — Wakeshore World-Building Orchestrator (16 Lore-Mapped POIs + 30-Second Rule Vignettes)
# Places atomic plug-and-play prefabs from:
#   - PsxHouseLibrary (8 enterable medieval houses; strictly rural/coastal for Wakeshore lore!)
#   - PsxCampLibrary  (33 camp/palisade/watchtower/prop prefabs)
#   - PsxRuinLibrary  (12 stone ruin/abbey/chapel/quarry/village prefabs)
#   - SoulShrine & LampPost world landmarks
#
# Guarantees:
#   1. Zero-float multi-point grounding on the 8.0m faceted PS1 terrain mesh
#   2. Zero tree/boulder clipping via pre-computed clear-zone discs fed into Wakeshore BEFORE forest scatter
#   3. Strict 30-Second World Density Rule compliance (walk_speed = 3.2 m/s -> 30s = 96m):
#        - Every main road/trail point <= 85m from an authored beat (target ~65m)
#        - Every navigable wild plateau point (slope <= 25 deg, y >= 2.5m) <= 96m from a discovery beat

const SOUL_SHRINE_SCENE: PackedScene = preload("res://scenes/props/soul_shrine.tscn")
const LAMP_POST_SCENE: PackedScene = preload("res://scenes/props/lamp_post.tscn")

const ROAD_MAX_GAP_M := 64.0       # Triggers new roadside beat before 85m ceiling (~20s walk)
const WILD_MAX_GAP_M := 76.0       # Triggers subtle wild discovery beat -> guaranteed <= 88m (< 30s / 96m!)


# ---------------------------------------------------------------------------
# PHASE 1: PRE-COMPUTE POI & 30-SECOND VIGNETTE PLAN (Before Forest/Boulder Scatter!)
# Returns:
#   {
#     "beats": Array[Dictionary]        # {pos: Vector2, kind: String, name: String, ...}
#     "clear_zones": Array[Dictionary]  # {pos: Vector2, radius: float}
#     "road_vignettes": Array[Dictionary]
#     "wild_vignettes": Array[Dictionary]
#   }
# ---------------------------------------------------------------------------

static func compute_world_plan(world: Node, seed_val: int = 2026) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val + 7771

	var beats: Array[Dictionary] = []
	var clear_zones: Array[Dictionary] = []
	var road_vignettes: Array[Dictionary] = []
	var wild_vignettes: Array[Dictionary] = []

	var landmarks: Dictionary = world.get("LANDMARKS")

	# 1. Seed all 16 major map POIs with generous clear zones matching actual built footprints
	for k in landmarks.keys():
		var key := str(k)
		var lp: Vector2 = landmarks[key] as Vector2
		var cz_r := 22.0
		if key == "village_d_central_hub":
			cz_r = 38.0
		elif key.begins_with("village_"):
			cz_r = 30.0
		elif key == "fort_ne_coast":
			cz_r = 32.0
		elif key == "mine_c":
			cz_r = 28.0 # Hilltop Abbey & Quarry Summit
		elif key == "ruined_temple_south":
			cz_r = 35.0 # Grand Ruined Gothic Chapel + Cemetery Courtyard!
		elif key == "awakening_cave_overlook":
			cz_r = 20.0
		elif key == "great_bridgehead_north":
			cz_r = 22.0
		elif key.begins_with("lookout_") or key.begins_with("mine_"):
			cz_r = 20.0
		elif key == "sea_cave_cliff_cove":
			cz_r = 16.0
		beats.append({"pos": lp, "kind": "poi", "name": key})
		clear_zones.append({"pos": lp, "radius": cz_r})

	# 2. Seed existing authored world landmarks (bridges, natural rock canyon arch, giant hero trees, rock crowns, graveyard gate, shortcut ladders)
	var static_anchors := [
		["Bridge_NW_A", Vector2(-574.0, -335.0)],
		["Bridge_NW_B", Vector2(-502.0, -300.0)],
		["Bridge_S_A",  Vector2(178.0, 226.0)],
		["Bridge_S_B",  Vector2(176.0, 286.0)],
		["GreatBridge_North", Vector2(34.0, -404.0)],
		["NaturalRockBridge_West", Vector2(-48.0, -50.0)],
		["NaturalRockBridge_East", Vector2(-6.0, -72.0)],
		["GraveyardGate", Vector2(262.0, 106.0)],
		["HeroTree_West",    Vector2(-348.0, -68.0)],
		["HeroTree_Central", Vector2(122.0, -162.0)],
		["HeroTree_South",   Vector2(64.0, 212.0)],
		["RockCrown_East",   Vector2(376.0, -132.0)],
		["RockCrown_West",   Vector2(-426.0, -214.0)],
		["CliffShortcutLadder", Vector2(160.0, -40.0)],
		["AbbeyRidgeShortcutLadder", Vector2(242.0, -112.0)],
	]
	for sa: Array in static_anchors:
		beats.append({"pos": sa[1] as Vector2, "kind": "landmark", "name": str(sa[0])})
	# Keep clear zones around kick-down shortcut ladders, Graveyard Gate canyon, & Mine C climb ramp!
	for lad_p: Vector2 in [Vector2(160.0, -40.0), Vector2(242.0, -112.0), Vector2(262.0, 106.0)]:
		clear_zones.append({"pos": lad_p, "radius": 11.0})

	# 2B. Crossroads Signposts at EVERY major road fork / branching intersection across Wakeshore!
	var crossroads_signposts: Array[Dictionary] = _plan_crossroads_signposts(world, beats, clear_zones)

	# 3. Pass A — Roadside Micro-Vignettes along EVERY dirt road so no road stretch exceeds ROAD_MAX_GAP_M (~20s walk)
	var world_min_x: float = float(world.get("WORLD_MIN_X"))
	var world_max_x: float = float(world.get("WORLD_MAX_X"))
	var world_min_z: float = float(world.get("WORLD_MIN_Z"))
	var world_max_z: float = float(world.get("WORLD_MAX_Z"))

	var road_candidates: Array[Vector2] = []
	var step_r := 14.0
	var rx := world_min_x + 28.0
	while rx < world_max_x - 28.0:
		var rz := world_min_z + 24.0
		while rz < world_max_z - 24.0:
			var rw: float = float(world.call("get_road_weight", rx, rz))
			if rw >= 0.42 and float(world.call("get_land_weight", rx, rz)) >= 0.72:
				var y: float = float(world.call("get_faceted_terrain_height", rx, rz))
				if y >= 1.8 and float(world.call("get_faceted_terrain_slope_y", rx, rz)) >= 0.80:
					road_candidates.append(Vector2(rx, rz))
			rz += step_r
		rx += step_r

	# Deterministic stride ordering so roadside beats distribute evenly along trails
	var r_idx := 0
	for rc: Vector2 in road_candidates:
		if _nearest_beat_dist_sq(beats, rc) < ROAD_MAX_GAP_M * ROAD_MAX_GAP_M:
			continue
		var shoulder := _find_road_shoulder_spot(world, rc)
		if not bool(shoulder["ok"]):
			continue
		var sp: Vector2 = shoulder["pos"] as Vector2
		var yaw: float = float(shoulder["yaw"])
		var preset := r_idx % 8
		var vname := "RoadsideBeat_%02d" % r_idx
		var entry := {"pos": sp, "road_pos": rc, "yaw": yaw, "preset": preset, "name": vname, "kind": "roadside"}
		road_vignettes.append(entry)
		beats.append({"pos": sp, "kind": "roadside", "name": vname})
		clear_zones.append({"pos": sp, "radius": 6.2})
		r_idx += 1

	# 4. Pass B — Wilderness Discovery Micro-Vignettes covering ALL playable flat plateaus (30-Second Rule <= 96m!)
	var w_idx := 0
	var cabins_placed := 0
	var step_w := 16.0
	var wx := world_min_x + 24.0
	while wx < world_max_x - 24.0:
		var wz := world_min_z + 24.0
		while wz < world_max_z - 24.0:
			if float(world.call("get_land_weight", wx, wz)) < 0.82:
				wz += step_w
				continue
			var wy: float = float(world.call("get_faceted_terrain_height", wx, wz))
			if wy < 2.5 or wy > 68.0:
				wz += step_w
				continue
			if float(world.call("get_faceted_terrain_slope_y", wx, wz)) < 0.90:
				wz += step_w
				continue
			if float(world.call("get_river_weight", wx, wz)) > 0.14 or float(world.call("get_road_weight", wx, wz)) > 0.14:
				wz += step_w
				continue

			var wp := Vector2(wx, wz)
			var dist_sq := _nearest_beat_dist_sq(beats, wp)
			if dist_sq < WILD_MAX_GAP_M * WILD_MAX_GAP_M:
				wz += step_w
				continue

			# Pick a lore-fitting subtle wild discovery beat (keep island feeling 70% wild!)
			var w_preset := w_idx % 6
			var cz_rad := 5.8
			# Rare deep-wilderness abandoned woodcutter cabin (max 2 across whole island, flat & >120m from POIs!)
			var far_from_pois := _nearest_poi_dist(beats, wp) >= 130.0
			if cabins_placed < 2 and far_from_pois and wy >= 12.0 and wy <= 38.0 and _is_pad_flat(world, wx, wz, 8.0, 1.35):
				w_preset = 99 # Lone abandoned woodcutter cabin
				cz_rad = 11.5
				cabins_placed += 1
			elif wy >= 42.0 and _is_pad_flat(world, wx, wz, 4.0, 1.1):
				w_preset = 6 # Highland stone cairn / ruined watchpost

			var yaw := rng.randf_range(0.0, TAU)
			var wname := "WildDiscovery_%02d" % w_idx
			var wentry := {"pos": wp, "yaw": yaw, "preset": w_preset, "name": wname, "kind": "wild"}
			wild_vignettes.append(wentry)
			beats.append({"pos": wp, "kind": "wild", "name": wname})
			clear_zones.append({"pos": wp, "radius": cz_rad})
			w_idx += 1
			wz += step_w
		wx += step_w

	return {
		"beats": beats,
		"clear_zones": clear_zones,
		"road_vignettes": road_vignettes,
		"wild_vignettes": wild_vignettes,
		"crossroads_signposts": crossroads_signposts,
	}


# ---------------------------------------------------------------------------
# PHASE 2: BUILD ALL 16 HANDCRAFTED POIs + ROADSIDE & WILDERNESS VIGNETTES
# ---------------------------------------------------------------------------

static func build_world_pois(parent: Node3D, world: Node, plan: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "WakeshorePOIsAndProps"
	parent.add_child(root)

	var landmarks: Dictionary = world.get("LANDMARKS")

	# 1. Area 2 Overworld Exit: Central Lakeside Overlook (-104, -14) — Stone Statue, Torches & Wooded Trail (NO Shrine #1B!)
	_build_awakening_cave_overlook(root, world, landmarks["awakening_cave_overlook"] as Vector2)

	# 2. Central Hub: Village D — The Island Keeper (lone lived_in house!) + Shrine #2 + Abandoned Village
	_build_village_d_hub(root, world, landmarks["village_d_central_hub"] as Vector2)

	# 3. Four Rural & Gravekeeper Villages (A relocated SW, B NW Bay w/ Graveyard Key, C Elevated North Pen, E Gravekeeper Hamlet!)
	_build_village_e_se_beach(root, world, landmarks["village_e_se_beach"] as Vector2)
	_build_village_a_sw(root, world, landmarks["village_a_sw"] as Vector2)
	_build_village_b_nw_bay(root, world, landmarks["village_b_nw_bay"] as Vector2)
	_build_village_c_north_pen(root, world, landmarks["village_c_north_pen"] as Vector2)

	# 4. NE Coastal Palisade Fort (Full 33-asset Camp Pack showcase compound!)
	_build_ne_coastal_fort(root, world, landmarks["fort_ne_coast"] as Vector2)

	# 5. Outer Lookouts (A NW Islet, C East Cape, D Repurposed Optional Treasure Islet) + Elevated North Great Bridgehead!
	_build_lookout_a(root, world, landmarks["lookout_a_nw_islet"] as Vector2)
	_build_great_bridgehead_north(root, world, landmarks["great_bridgehead_north"] as Vector2)
	_build_lookout_c(root, world, landmarks["lookout_c_east_cape"] as Vector2)
	_build_lookout_d_optional_islet(root, world, landmarks["lookout_d_south_islet"] as Vector2)

	# 6. Mine C (Highest Summit y=64m) — Hilltop Abbey & Catacomb Gatehouse
	_build_hilltop_abbey_summit(root, world, landmarks["mine_c"] as Vector2)

	# 7. Three Withershard Quarry Mines (A, B Elevated North, D SE Quarry) + Locked Graveyard Gate Chokepoint!
	_build_quarry_mine(root, world, "MineA_NW", landmarks["mine_a"] as Vector2, 0.35)
	_build_quarry_mine(root, world, "MineB_NorthPen", landmarks["mine_b_north_pen"] as Vector2, 2.35)
	_build_quarry_mine(root, world, "MineD_SE", landmarks["mine_d"] as Vector2, -1.25)
	_build_graveyard_gate_chokepoint(root, world, Vector2(262.0, 106.0))

	# 8. Southern Graveyard Climax — 100% Seamless Grand Ruined Gothic Chapel + Cemetery Grounds!
	_build_ruined_temple_south(root, world, landmarks["ruined_temple_south"] as Vector2)

	# 9. Sea Cave Cliff Cove — Smuggler / Shipwreck Cove Landing
	_build_sea_cave_landing(root, world, landmarks["sea_cave_cliff_cove"] as Vector2)

	# 10. 30-Second Rule Roadside Micro-Vignettes
	var road_root := Node3D.new()
	road_root.name = "RoadsideVignettes"
	root.add_child(road_root)
	for rv: Dictionary in (plan.get("road_vignettes", []) as Array):
		_build_roadside_vignette(road_root, world, rv)

	# 11. 30-Second Rule Wilderness Discovery Vignettes
	var wild_root := Node3D.new()
	wild_root.name = "WildernessDiscoveries"
	root.add_child(wild_root)
	for wv: Dictionary in (plan.get("wild_vignettes", []) as Array):
		_build_wild_vignette(wild_root, world, wv)

	# 12. Crossroads Signposts at EVERY Road Fork & Branching Intersection across Wakeshore!
	_build_crossroads_signposts(root, world, plan.get("crossroads_signposts", []) as Array)

	# 13. Habitable-Island Safety Fences (Cliff Rims, Waterfront Trails, Village Borders & Roadside Drop-Offs!)
	_build_island_safety_fences(root, world, landmarks)

	return root


# ---------------------------------------------------------------------------
# HANDCRAFTED LORE POIs (All 16 Map Locations)
# ---------------------------------------------------------------------------

static func _build_awakening_cave_overlook(parent: Node3D, world: Node, c: Vector2) -> void:
	# Area 2 — Lakeside Overlook (-104, -14, y=14m): Spawn Cave mouth emerging toward the inland lake & woods!
	# NO Soul Shrine here (Central Wakeshore Village holds the player's very first Soul Shrine!).
	# Key POIs: Weathered Stone Statue, torches/lanterns, ruined pillars & wooded forest trailhead toward Village D.
	var grp := _make_group(parent, "POI_AwakeningCaveOverlook")
	# Stone cave portal recessed into the north flank of the 46m hill behind (-104, -1) facing North (PI) toward lake
	_place_ruin(grp, world, "mine_portal_timber", c + Vector2(0.0, 12.2), PI, 1.15, 2.8)
	# Ancient Weathered Stone Statue (chunky PS1 hooded sentinel of Theron on mossy tiered plinth!)
	_build_lakeside_stone_statue(grp, world, c + Vector2(6.8, -1.2), -0.85)
	# Ruined ancient pillars, trailhead signpost & warm flickering torches framing the wooded Lakeside path!
	_place_ruin(grp, world, "ruined_pillar_tall", c + Vector2(-5.4, 7.2), 0.25, 1.0, 0.6)
	_place_ruin(grp, world, "ruined_pillar_broken", c + Vector2(5.6, 7.5), -0.45, 1.0, 1.0)
	_place_ruin(grp, world, "weathered_signpost", c + Vector2(9.2, -5.8), 0.55, 1.0, 0.5)
	_place_ruin(grp, world, "waystone_cairn", c + Vector2(-7.8, -3.5), 0.2, 1.0, 0.5)
	# Torches & mossy stone lantern pillars illuminating the cave exit and wooded Lakeside trailhead
	_place_lamp(grp, world, c + Vector2(4.2, 3.8), 0.15)
	_place_lamp(grp, world, c + Vector2(-4.4, 3.4), -0.20)
	_place_lamp(grp, world, c + Vector2(14.5, -9.2), 0.35)
	_place_lamp(grp, world, Vector2(-62.0, -34.0), 0.10)
	_place_lamp(grp, world, Vector2(46.0, -78.0), -0.25)


static func _build_lakeside_stone_statue(parent: Node3D, world: Node, xz: Vector2, yaw: float) -> void:
	# Chunky low-poly PS1 Weathered Stone Statue (mossy hooded ancient sentinel on stepped plinth).
	var statue := Node3D.new()
	statue.name = "LakesideStoneStatue"
	var y := float(world.call("get_faceted_terrain_height", xz.x, xz.y))
	statue.position = Vector3(xz.x, y - 0.18, xz.y)
	statue.rotation.y = yaw
	parent.add_child(statue)

	var stone_mat := PsxTexturePalette.make_psx_material(Color(0.68, 0.72, 0.66), "cobblestone", 0.55)
	var moss_mat := PsxTexturePalette.make_psx_material(Color(0.48, 0.56, 0.46), "bedrock", 0.62)

	var sb := StaticBody3D.new()
	statue.add_child(sb)
	var parts: Array = [
		# Stepped mossy plinth grounded deep below terrain (-0.5m)
		[Vector3(0.0, 0.30, 0.0), Vector3(2.20, 1.30, 2.20), moss_mat],
		[Vector3(0.0, 1.12, 0.0), Vector3(1.60, 0.42, 1.60), stone_mat],
		# Draped stone robe column & shoulders
		[Vector3(0.0, 2.25, 0.0), Vector3(1.02, 1.92, 0.88), stone_mat],
		[Vector3(0.0, 3.05, 0.02), Vector3(1.24, 0.52, 0.82), moss_mat],
		# Folded arms cradling a weathered stone sword/hilt at chest
		[Vector3(0.0, 2.45, 0.42), Vector3(0.78, 0.40, 0.32), stone_mat],
		[Vector3(0.0, 2.15, 0.56), Vector3(0.18, 1.30, 0.14), moss_mat],
		# Hooded bowed head silhouette
		[Vector3(0.0, 3.60, 0.04), Vector3(0.68, 0.76, 0.72), stone_mat],
	]
	for p: Array in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[1] as Vector3
		mi.mesh = bm
		mi.position = p[0] as Vector3
		mi.material_override = p[2] as Material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sb.add_child(mi)
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(2.15, 4.0, 2.15)
	col.shape = cs
	col.position = Vector3(0.0, 2.0, 0.0)
	sb.add_child(col)


static func _build_lookout_d_optional_islet(parent: Node3D, world: Node, c: Vector2) -> void:
	# Repurposed Optional Treasure Islet at the end of the shortened ~60m South Rope Bridge (176, 298, y=6.5m)!
	var grp := _make_group(parent, "POI_OptionalTreasureIslet_LookoutD")
	_place_camp(grp, world, "tall_tower", c + Vector2(-7.8, 3.2), 0.35, 1.0, 1.6)
	_place_camp(grp, world, "stairs", c + Vector2(-7.8, 4.8), 0.35, 1.0, 0.5)
	_place_ruin(grp, world, "ruined_pillar_tall", c + Vector2(-3.8, -2.5), 0.4, 1.0, 0.6)
	_place_ruin(grp, world, "ruined_pillar_broken", c + Vector2(4.8, 4.2), -0.7, 1.0, 1.0)
	_place_graveyard(grp, world, "headstone_obelisk", c + Vector2(5.8, -1.8), -0.45, 1.0, 0.7)
	_place_graveyard(grp, world, "headstone_cross_stone", c + Vector2(-1.5, 7.4), 0.15, 1.0, 0.6)
	_place_ruin(grp, world, "waystone_cairn", c + Vector2(2.8, -5.5), 0.2, 1.0, 0.5)
	_place_camp(grp, world, "barrel", c + Vector2(-5.2, 4.5), 0.3, 1.0, 0.4)
	_place_camp(grp, world, "open_chest", c + Vector2(-4.0, 5.0), -0.5, 1.0, 0.5)


static func _build_village_d_hub(parent: Node3D, world: Node, c: Vector2) -> void:
	# Organic Niklas-Wistedt Pastoral Crossroads Village oriented to FACE WEST (-X) toward the arriving Awakening Cave trail!
	# Player + Kangal arrive from West into the village square -> Soul Shrine #2 (unlit) sits dead-ahead ->
	# Old Man's enlarged lived_in cottage faces West across the square, flanked by a barren dead crop field!
	var grp := _make_group(parent, "POI_VillageD_CentralHub")

	# 1. THE ISLAND KEEPER'S ENLARGED COTTAGE — Lone intact "lived_in" cottage (1.26x uniform roomy scale!) facing WEST (-PI*0.48)!
	#    Crowned by the ONLY living woodsmoke chimney plume on Wakeshore so players spot it through the mist!
	var keeper_house := _place_house(grp, world, "house_stone_hearth_cottage", "lived_in", c + Vector2(16.5, -3.0), -PI * 0.48, true, Vector3(1.26, 1.26, 1.26))
	PsxBeaconPlume.create_plume(
		grp,
		keeper_house.position + Vector3(1.0, 8.35, -4.6),
		"KeeperChimneySmokePlume",
		19.5,
		Color(0.88, 0.85, 0.76),
		Color(0.68, 0.71, 0.60),
		0.48,
		1.65,
		Vector2(3.2, 1.5),
		10,
		0.13
	)
	# Old Man's porch clutter & warm dark-fantasy candle pillars flanking his front yard
	_place_camp(grp, world, "firewood", c + Vector2(8.8, -8.8), 0.15, 1.0, 0.8)
	_place_camp(grp, world, "bench", c + Vector2(9.2, 0.8), -PI * 0.48, 1.0, 0.8)
	_place_camp(grp, world, "barrel", c + Vector2(9.6, -6.2), 0.4, 1.0, 0.4)
	_place_lamp(grp, world, c + Vector2(7.6, -0.8), 0.0)
	_place_lamp(grp, world, c + Vector2(-8.8, 1.8), 0.25)

	# 1B. BARREN DEAD CROP FIELD (SAWAH / LADANG MATI) beside Old Man's cottage — subtle foreshadowing!
	#     Plowed grey-umber earth furrows, dead withered crop stubs, split-rail fence & scarecrow (ZERO living crops!)
	_build_dead_crop_field(grp, world, c + Vector2(13.5, 13.5), -0.10)

	# 2. SOUL SHRINE #2 — Focal Crossroads Shrine in the West-facing Village Square (starts UNLIT by default!)
	#    Kangal leads Eterna right here; kindling it prompts the Old Man to step out cautiously from his cottage!
	var sh2 := _place_shrine(grp, world, "SoulShrine_2_VillageCrossroads", c + Vector2(-2.0, 4.5), -PI * 0.5, "wakeshore_shrine_2")
	var sh2_plume := PsxBeaconPlume.create_plume(
		grp,
		sh2.position + Vector3(0.0, 1.55, 0.0),
		"Shrine2BeaconPlume",
		11.5,
		Color(0.36, 0.94, 0.66),
		Color(0.56, 0.78, 0.62),
		0.25,
		0.60,
		Vector2(1.2, 0.6),
		7,
		0.17
	)
	sh2_plume.visible = false # Lights up automatically when player kindles Soul Shrine #2!
	sh2.set_meta("linked_plume", sh2_plume)

	# 3. Three Abandoned Rural Houses clustered organically around the square & alleys (ALL facing inward toward road/square!)
	_place_house(grp, world, "house_woodcutter_cabin", "abandoned", c + Vector2(-6.5, -19.5), -0.22, false)
	_place_house(grp, world, "house_raised_daub_homestead", "abandoned", c + Vector2(-10.5, 18.0), PI - 0.32, false)
	_place_house(grp, world, "house_stone_hearth_cottage", "abandoned", c + Vector2(8.5, -21.5), -0.55, false)

	# 4. Organic Village Square Details: Stone Well, Broken Cart, Signpost, Cold Hearth, Crates & Fences
	_place_ruin(grp, world, "stone_village_well", c + Vector2(-3.5, -5.5), 0.3, 1.0, 1.0)
	_place_ruin(grp, world, "broken_wooden_cart", c + Vector2(-11.0, -7.2), 0.78, 1.0, 1.2)
	_place_ruin(grp, world, "weathered_signpost", c + Vector2(-12.5, 0.5), 0.12, 1.0, 0.5)
	_place_camp(grp, world, "bonfire", c + Vector2(1.5, -10.5), 0.0, 1.0, 0.7)
	_place_camp(grp, world, "holder", c + Vector2(1.5, -10.5), 0.45, 1.0, 0.9)
	_place_camp(grp, world, "pot", c + Vector2(2.4, -9.9), 0.2, 1.0, 0.3)
	_place_camp(grp, world, "table", c + Vector2(3.8, -13.2), -0.25, 1.0, 0.9)
	_place_camp(grp, world, "bench", c + Vector2(3.0, -11.8), -0.25, 1.0, 0.9)
	_place_camp(grp, world, "chair_2", c + Vector2(4.8, -14.2), 0.8, 1.0, 0.3)
	_place_camp(grp, world, "closed_chest", c + Vector2(-0.5, -13.5), 0.2, 1.0, 0.6)
	_place_camp(grp, world, "barrel", c + Vector2(-1.6, -12.8), 0.0, 1.0, 0.4)
	_place_camp(grp, world, "fence_1", c + Vector2(-15.5, 11.5), 0.45, 1.0, 1.0)
	_place_camp(grp, world, "fence_2", c + Vector2(-13.4, 10.4), 0.35, 1.0, 1.0)


static func _build_village_e_se_beach(parent: Node3D, world: Node, c: Vector2) -> void:
	# Re-laid out Abandoned Gravekeeper Hamlet facing NORTH (-Z) directly toward the Locked Graveyard Iron Gate!
	var grp := _make_group(parent, "POI_VillageE_GravekeeperHamlet")
	_place_graveyard(grp, world, "cemetery_gate_open", c + Vector2(-13.5, 17.5), 0.52, 1.0, 2.4)
	# Organic horseshoe facing North into the gravekeeper square
	_place_house(grp, world, "house_stone_hearth_cottage", "abandoned", c + Vector2(2.0, 16.5), PI - 0.14, false)
	_place_house(grp, world, "house_raised_daub_homestead", "abandoned", c + Vector2(15.5, -2.5), -1.48, false)
	_place_house(grp, world, "house_woodcutter_cabin", "abandoned", c + Vector2(-14.5, 0.5), 1.38, false)
	_place_ruin(grp, world, "stone_village_well", c + Vector2(-0.8, 1.2), 0.8, 1.0, 1.0)
	_place_ruin(grp, world, "broken_wooden_cart", c + Vector2(4.2, -7.8), -0.65, 1.0, 1.2)
	_place_lamp(grp, world, c + Vector2(-3.6, -5.8), 0.1)
	_place_lamp(grp, world, c + Vector2(4.5, 6.2), -0.2)
	# Gravekeeper's burial plots, coffins, headstones & wrought-iron cemetery fences lining the hamlet!
	_place_graveyard(grp, world, "wooden_coffin_cross", c + Vector2(6.5, -1.8), 0.35, 1.0, 0.9)
	_place_graveyard(grp, world, "wooden_coffin_plain", c + Vector2(7.8, -0.5), 0.15, 1.0, 0.9)
	_place_graveyard(grp, world, "cemetery_fence_old", c + Vector2(-10.5, 8.5), 0.15, 1.0, 1.4)
	_place_graveyard(grp, world, "cemetery_fence_broken", c + Vector2(-6.8, 9.0), -0.10, 1.0, 1.4)
	_place_graveyard(grp, world, "grave_mound_earth", c + Vector2(-9.5, 12.2), 0.15, 1.0, 1.0)
	_place_graveyard(grp, world, "headstone_arched", c + Vector2(-9.5, 10.9), 0.15, 1.0, 0.5)
	_place_graveyard(grp, world, "grave_mound_open", c + Vector2(-6.2, 12.8), -0.10, 1.0, 1.0)
	_place_graveyard(grp, world, "wood_grave_cross", c + Vector2(-6.2, 11.5), -0.10, 1.0, 0.4)
	_place_graveyard(grp, world, "headstone_gothic_spire", c + Vector2(8.5, 6.8), -0.55, 1.0, 0.5)
	_place_graveyard(grp, world, "headstone_broken", c + Vector2(6.8, 8.2), 0.4, 1.0, 0.5)
	_place_graveyard(grp, world, "headstone_tilted_mossy", c + Vector2(-6.2, -7.2), 0.6, 1.0, 0.5)
	_place_camp(grp, world, "barrel", c + Vector2(-5.5, -1.5), 0.0, 1.0, 0.4)
	_place_camp(grp, world, "open_chest", c + Vector2(-4.4, -2.0), 0.6, 1.0, 0.5)


static func _build_village_a_sw(parent: Node3D, world: Node, c: Vector2) -> void:
	# Re-laid out SW Coastal Shepherd Hamlet facing EAST (+X) toward arriving Lakeside Overlook road!
	var grp := _make_group(parent, "POI_VillageA_SW")
	_place_house(grp, world, "house_stone_hearth_cottage", "abandoned", c + Vector2(-13.5, -1.5), PI * 0.46, false)
	_place_house(grp, world, "house_stilt_lakehouse", "abandoned", c + Vector2(-3.5, 14.5), PI - 0.35, false)
	_place_house(grp, world, "house_woodcutter_cabin", "abandoned", c + Vector2(6.5, -14.0), 0.32, false)
	_place_ruin(grp, world, "stone_village_well", c + Vector2(-1.5, 0.5), 0.25, 1.0, 1.0)
	_place_ruin(grp, world, "broken_wooden_cart", c + Vector2(4.2, 6.2), 1.1, 1.0, 1.2)
	_place_ruin(grp, world, "weathered_signpost", c + Vector2(7.5, -1.5), -0.25, 1.0, 0.5)
	_place_lamp(grp, world, c + Vector2(5.2, 1.8), 0.2)
	_place_camp(grp, world, "bonfire", c + Vector2(-4.5, -5.5), 0.0, 1.0, 0.7)
	_place_camp(grp, world, "holder", c + Vector2(-4.5, -5.5), 0.2, 1.0, 0.9)
	_place_camp(grp, world, "pot", c + Vector2(-3.6, -4.9), 0.0, 1.0, 0.3)
	_place_camp(grp, world, "fence_1", c + Vector2(-8.5, 9.2), 0.15, 1.0, 1.0)
	_place_camp(grp, world, "fence_2", c + Vector2(-6.1, 9.6), 0.22, 1.0, 1.0)
	_place_camp(grp, world, "barrel", c + Vector2(-5.5, 2.2), 0.0, 1.0, 0.4)
	_place_camp(grp, world, "open_chest", c + Vector2(-4.4, 2.6), 0.5, 1.0, 0.5)
	_place_camp(grp, world, "firewood", c + Vector2(1.5, -8.5), 0.5, 1.0, 0.8)


static func _build_village_b_nw_bay(parent: Node3D, world: Node, c: Vector2) -> void:
	# Re-laid out NW Bay Fishing & Logging Village facing SOUTH-SOUTHWEST toward arriving trail from Mine A!
	var grp := _make_group(parent, "POI_VillageB_NWBay")
	_place_house(grp, world, "house_stilt_lakehouse", "abandoned", c + Vector2(-14.5, -10.5), 0.52, false)
	_place_house(grp, world, "house_stilt_lakehouse", "abandoned", c + Vector2(9.5, -14.5), -0.35, false)
	_place_house(grp, world, "house_stone_hearth_cottage", "abandoned", c + Vector2(-14.0, 11.5), 1.62, false)
	_place_house(grp, world, "house_woodcutter_cabin", "abandoned", c + Vector2(16.0, 6.5), -1.35, false)
	_place_ruin(grp, world, "stone_village_well", c + Vector2(-0.8, 0.8), 0.4, 1.0, 1.0)
	_place_ruin(grp, world, "broken_wooden_cart", c + Vector2(6.2, -3.5), -0.9, 1.0, 1.2)
	_place_ruin(grp, world, "weathered_signpost", c + Vector2(-6.0, 7.5), 0.45, 1.0, 0.5)
	_place_lamp(grp, world, c + Vector2(-3.8, 5.2), 0.15)
	_place_lamp(grp, world, c + Vector2(5.4, -5.8), -0.2)
	_place_camp(grp, world, "tier_2", c + Vector2(-4.2, -13.0), 0.1, 1.0, 1.4)
	_place_camp(grp, world, "tier_1", c + Vector2(-4.2, -10.4), 0.1, 1.0, 1.4)
	_place_camp(grp, world, "bonfire", c + Vector2(3.5, 6.5), 0.0, 1.0, 0.7)
	_place_camp(grp, world, "table", c + Vector2(6.2, 8.5), -0.5, 1.0, 0.9)
	_place_camp(grp, world, "bench", c + Vector2(5.4, 9.8), -0.5, 1.0, 0.9)
	_place_camp(grp, world, "barrel", c + Vector2(-3.6, -12.6), 0.0, 1.0, 0.4)
	_place_camp(grp, world, "firewood", c + Vector2(10.0, 1.5), 0.3, 1.0, 0.8)
	_place_camp(grp, world, "fence_1", c + Vector2(-4.5, 14.0), 0.1, 1.0, 1.0)
	_place_camp(grp, world, "fence_2", c + Vector2(-2.2, 14.1), -0.1, 1.0, 1.0)
	# Defensive wooden palisade & spike barricade guarding the Graveyard Key cache in Village B!
	_place_camp(grp, world, "wall", c + Vector2(-8.5, 20.5), 0.25, 1.0, 1.2)
	_place_camp(grp, world, "big_spike_1", c + Vector2(-4.8, 21.5), -0.3, 1.0, 0.9)
	_place_camp(grp, world, "spike_short", c + Vector2(-12.2, 19.2), 0.35, 1.0, 1.0)


static func _build_village_c_north_pen(parent: Node3D, world: Node, c: Vector2) -> void:
	# Re-laid out Elevated North Peninsula Hamlet facing EAST/SE toward the coastal climb & Mine B!
	var grp := _make_group(parent, "POI_VillageC_NorthPen")
	_place_house(grp, world, "house_nordic_longhouse", "abandoned", c + Vector2(-15.0, -2.0), 1.48, false)
	_place_house(grp, world, "house_woodcutter_cabin", "abandoned", c + Vector2(6.5, -14.5), -0.28, false)
	_place_house(grp, world, "house_stone_hearth_cottage", "abandoned", c + Vector2(-2.5, 16.0), 2.85, false)
	_place_ruin(grp, world, "stone_village_well", c + Vector2(-1.8, 1.0), 0.15, 1.0, 1.0)
	_place_ruin(grp, world, "weathered_signpost", c + Vector2(8.0, 3.8), -0.15, 1.0, 0.5)
	_place_lamp(grp, world, c + Vector2(4.2, -1.8), 0.0)
	_place_camp(grp, world, "wall", c + Vector2(-4.0, -14.5), 0.1, 1.0, 1.2)
	_place_camp(grp, world, "spike_short", c + Vector2(-4.0, -16.8), PI, 1.0, 1.0)
	_place_camp(grp, world, "big_spike_1", c + Vector2(0.5, -16.2), 0.4, 1.0, 0.9)
	_place_camp(grp, world, "bonfire", c + Vector2(2.5, 2.2), 0.0, 1.0, 0.7)
	_place_camp(grp, world, "holder", c + Vector2(2.5, 2.2), 0.5, 1.0, 0.9)
	_place_camp(grp, world, "pot", c + Vector2(3.4, 2.7), 0.0, 1.0, 0.3)
	_place_camp(grp, world, "closed_chest", c + Vector2(-5.5, 4.5), 0.4, 1.0, 0.6)
	_place_camp(grp, world, "barrel", c + Vector2(-6.5, 3.9), 0.0, 1.0, 0.4)
	_place_camp(grp, world, "firewood", c + Vector2(-6.0, -5.5), 0.2, 1.0, 0.8)


static func _build_ne_coastal_fort(parent: Node3D, world: Node, c: Vector2) -> void:
	# Full Wooden Palisade Coastal Fortress built from the 33-asset Camp Pack + Nordic Longhouse Barracks!
	var grp := _make_group(parent, "POI_Fort_NECoast")

	# Perimeter Palisade Ring (~26m x 22m, open entrance gate facing West toward road!)
	_place_camp(grp, world, "gate", c + Vector2(-13.0, 0.0), PI * 0.5, 1.0, 1.8)
	# West wall flanks north & south of gate
	for dz: float in [-8.2, -5.6, -3.2, 3.2, 5.6, 8.2]:
		_place_camp(grp, world, "pillars_support_1", c + Vector2(-13.0, dz), PI * 0.5, 1.0, 1.2)
	# 4 Corner Palisade Clusters
	_place_camp(grp, world, "corner_post", c + Vector2(-13.0, -10.5), 0.0, 1.0, 0.7)
	_place_camp(grp, world, "corner_post", c + Vector2( 13.0, -10.5), -PI * 0.5, 1.0, 0.7)
	_place_camp(grp, world, "corner_post", c + Vector2( 13.0,  10.5), PI, 1.0, 0.7)
	_place_camp(grp, world, "corner_post", c + Vector2(-13.0,  10.5), PI * 0.5, 1.0, 0.7)
	# North & South Palisade Walls
	for dx: float in [-9.6, -7.2, -4.8, -2.4, 0.0, 2.4, 4.8, 7.2, 9.6]:
		_place_camp(grp, world, "pillars_support_1", c + Vector2(dx, -10.5), 0.0, 1.0, 1.2)
		_place_camp(grp, world, "pillars_support_1", c + Vector2(dx,  10.5), PI, 1.0, 1.2)
	# East Sea-Facing Low Palisade Breastwork
	for dz: float in [-7.6, -5.2, -2.8, 0.0, 2.8, 5.2, 7.6]:
		_place_camp(grp, world, "low_pillars", c + Vector2(13.0, dz), -PI * 0.5, 1.0, 1.2)

	# Outer Anti-Cavalry Defensive Spikes flanking the West Gate (safely inside plateau rim!)
	_place_camp(grp, world, "spike_long", c + Vector2(-14.8, -4.4), -PI * 0.5, 1.0, 1.3)
	_place_camp(grp, world, "spike_long", c + Vector2(-14.8,  4.4), -PI * 0.5, 1.0, 1.3)
	_place_camp(grp, world, "big_spike_1", c + Vector2(-14.6, -7.8), 0.4, 1.0, 0.9)
	_place_camp(grp, world, "big_spike_2", c + Vector2(-14.6,  7.8), -0.4, 1.0, 1.0)

	# Inside Fort Courtyard: Cleanly separated Watchtowers, Ramparts, Garrison Hall, Tents & Camp Hub (zero overlap!)
	_place_camp(grp, world, "big_tower", c + Vector2(-6.6, -5.8), 0.20, 1.0, 2.8)
	_place_camp(grp, world, "tall_tower", c + Vector2(-8.8, 6.8), 0.2, 1.0, 1.8)
	_place_camp(grp, world, "stairs", c + Vector2(-8.8, 8.4), 0.2, 1.0, 0.5)
	_place_camp(grp, world, "tier_2", c + Vector2(9.2, -7.2), 0.0, 1.0, 1.3)
	_place_camp(grp, world, "tier_1", c + Vector2(6.6, -7.2), -PI * 0.5, 1.0, 1.4)
	_place_house(grp, world, "house_nordic_longhouse", "abandoned", c + Vector2(4.8, 2.8), -PI * 0.5, false)
	_place_camp(grp, world, "big_tent", c + Vector2(1.2, -6.8), 0.0, 1.0, 2.0)
	_place_camp(grp, world, "tent", c + Vector2(-4.5, 6.2), -0.6, 1.0, 1.3)

	# Central Garrison Firepit & Command Post
	_place_camp(grp, world, "bonfire", c + Vector2(-2.2, 0.4), 0.0, 1.0, 0.7)
	_place_camp(grp, world, "holder", c + Vector2(-2.2, 0.4), 0.3, 1.0, 0.9)
	_place_camp(grp, world, "pot", c + Vector2(-1.4, 1.0), 0.0, 1.0, 0.3)
	_place_camp(grp, world, "table", c + Vector2(-4.8, -0.5), 0.15, 1.0, 0.9)
	_place_camp(grp, world, "chair", c + Vector2(-4.8, -1.5), 0.15, 1.0, 0.4)
	_place_camp(grp, world, "bench", c + Vector2(-4.8, 0.6), 0.15, 1.0, 0.9)
	_place_camp(grp, world, "barrel", c + Vector2(-8.2, -2.5), 0.0, 1.0, 0.4)
	_place_camp(grp, world, "closed_chest", c + Vector2(-8.2, -3.6), 0.2, 1.0, 0.6)
	_place_camp(grp, world, "open_chest", c + Vector2(-7.0, -3.5), -0.3, 1.0, 0.6)
	_place_camp(grp, world, "firewood", c + Vector2(0.8, -6.2), 0.2, 1.0, 0.8)


static func _build_lookout_a(parent: Node3D, world: Node, c: Vector2) -> void:
	# NW Offshore Islet Watchtower Outpost (Bridge_NW_LookoutA lands at -574, -335)
	var grp := _make_group(parent, "POI_LookoutA_NWIslet")
	_place_camp(grp, world, "big_tower", c + Vector2(-8.0, -4.5), 0.65, 1.0, 3.0)
	_place_camp(grp, world, "low_pillars", c + Vector2(-12.5, 2.0), 0.4, 1.0, 1.2)
	_place_camp(grp, world, "low_pillars", c + Vector2(-10.2, 3.2), 0.4, 1.0, 1.2)
	_place_camp(grp, world, "tent", c + Vector2(-2.5, -8.5), 0.4, 1.0, 1.3)
	_place_camp(grp, world, "bonfire", c + Vector2(-3.5, -2.5), 0.0, 1.0, 0.7)
	_place_camp(grp, world, "holder", c + Vector2(-3.5, -2.5), 0.8, 1.0, 0.9)
	_place_camp(grp, world, "pot", c + Vector2(-2.7, -2.0), 0.0, 1.0, 0.3)
	_place_camp(grp, world, "barrel", c + Vector2(-5.5, 2.5), 0.0, 1.0, 0.4)
	_place_camp(grp, world, "closed_chest", c + Vector2(-4.4, 2.8), 0.3, 1.0, 0.6)
	_place_camp(grp, world, "spike_short", c + Vector2(-12.5, -5.5), -0.9, 1.0, 1.0)
	_place_ruin(grp, world, "waystone_cairn", c + Vector2(2.2, 2.0), 0.0, 1.0, 0.5)


static func _build_great_bridgehead_north(parent: Node3D, world: Node, c: Vector2) -> void:
	# Elevated North Peninsula Monumental Great Bridgehead (y=36m, directly north of Mine B; Lookout B removed!)
	var grp := _make_group(parent, "POI_GreatBridgehead_North")
	_place_camp(grp, world, "tall_tower", c + Vector2(-11.5, 6.5), 0.25, 1.0, 1.8)
	_place_camp(grp, world, "stairs", c + Vector2(-11.5, 8.1), 0.25, 1.0, 0.5)
	_place_camp(grp, world, "wall", c + Vector2(10.5, 6.0), -0.25, 1.0, 1.2)
	_place_camp(grp, world, "bonfire", c + Vector2(-7.8, 9.5), 0.0, 1.0, 0.7)
	_place_camp(grp, world, "barrel", c + Vector2(8.5, 9.5), 0.0, 1.0, 0.4)
	_place_ruin(grp, world, "ruined_pillar_tall", c + Vector2(-6.5, 1.5), 0.0, 1.0, 0.6)
	_place_ruin(grp, world, "ruined_pillar_tall", c + Vector2( 6.5, 1.5), 0.0, 1.0, 0.6)
	_place_lamp(grp, world, c + Vector2(-5.4, 3.2), 0.0)
	_place_lamp(grp, world, c + Vector2( 5.4, 3.2), 0.0)
	_place_ruin(grp, world, "waystone_cairn", c + Vector2(-7.2, 13.5), 0.2, 1.0, 0.5)


static func _build_graveyard_gate_chokepoint(parent: Node3D, world: Node, c: Vector2) -> void:
	# Flanking wrought-iron cemetery fence walls & brick pillars sealing the flat 22.5m canyon throat below Mine D!
	# Center 5.2m roadway gap is sealed by the interactive locked GraveyardGateLockObject (requires graveyard_key!).
	var grp := _make_group(parent, "POI_GraveyardGateChokepoint")
	for dx: float in [-4.6, -8.2, -11.4, 4.6, 8.2, 11.4]:
		_place_graveyard(grp, world, "cemetery_fence_old", c + Vector2(dx, 0.0), 0.0, 1.0, 1.2)
	_place_graveyard(grp, world, "cemetery_pillar", c + Vector2(-12.6, 0.0), 0.0, 1.0, 0.6)
	_place_graveyard(grp, world, "cemetery_pillar", c + Vector2( 12.6, 0.0), 0.0, 1.0, 0.6)
	_place_lamp(grp, world, c + Vector2(-3.5, -2.6), 0.0)
	_place_lamp(grp, world, c + Vector2( 3.5, -2.6), 0.0)
	_place_ruin(grp, world, "weathered_signpost", c + Vector2(-4.4, -5.2), 0.2, 1.0, 0.5)
	_place_graveyard(grp, world, "headstone_obelisk", c + Vector2(-5.8, 4.5), 0.2, 1.0, 0.6)
	_place_graveyard(grp, world, "headstone_cross_stone", c + Vector2(5.6, 5.2), -0.3, 1.0, 0.6)


static func _build_lookout_c(parent: Node3D, world: Node, c: Vector2) -> void:
	# Eastern Cape Watchtower Promontory
	var grp := _make_group(parent, "POI_LookoutC_EastCape")
	_place_camp(grp, world, "big_tower", c + Vector2(3.5, -2.5), -1.35, 1.0, 3.0)
	_place_camp(grp, world, "low_pillars", c + Vector2(-7.5, -5.5), 0.5, 1.0, 1.2)
	_place_camp(grp, world, "corner_post", c + Vector2(-9.5, -4.2), 0.5, 1.0, 0.7)
	_place_camp(grp, world, "tent", c + Vector2(-4.5, 6.5), -2.2, 1.0, 1.3)
	_place_camp(grp, world, "bonfire", c + Vector2(-3.5, 0.5), 0.0, 1.0, 0.7)
	_place_camp(grp, world, "bench", c + Vector2(-6.0, 1.5), 0.8, 1.0, 0.9)
	_place_camp(grp, world, "firewood", c + Vector2(-1.5, 5.5), 0.2, 1.0, 0.8)
	_place_camp(grp, world, "barrel", c + Vector2(-6.5, 4.5), 0.0, 1.0, 0.4)
	_place_camp(grp, world, "big_spike_1", c + Vector2(-10.5, 2.0), 0.3, 1.0, 0.9)


static func _build_hilltop_abbey_summit(parent: Node3D, world: Node, c: Vector2) -> void:
	# Highest Mountain Summit (Mine C, y=64m!) — Looming Hilltop Abbey & Catacomb Gatehouse + Shrine #3!
	var grp := _make_group(parent, "POI_HilltopAbbey_MineC")
	# Monumental Twin-Spire Abbey Gatehouse facing South toward Village D (peak ~80m + Withershard vapor beacon!)
	var abbey := _place_ruin(grp, world, "hilltop_abbey_gatehouse", c + Vector2(0.0, -7.5), 0.0, 1.0, 7.0)
	PsxBeaconPlume.create_plume(
		grp,
		abbey.position + Vector3(0.0, 14.5, 0.0),
		"AbbeySummitBeaconPlume",
		22.0,
		Color(0.42, 0.92, 0.64),
		Color(0.76, 0.78, 0.56),
		0.62,
		2.15,
		Vector2(4.2, 1.8),
		10,
		0.11
	)
	# Strictly 3 canon Soul Shrines in playable Wakeshore: Shrine #3 sits inside the Catacombs
	# right outside the Boss Fog Gate (`Shrine3_PreBossSanctum`); in landscape_only inspection mode
	# keep the exterior Abbey threshold shrine marker, otherwise frame the Abbey doorway with a storm lamp!
	if bool(world.get("landscape_only")):
		_place_shrine(grp, world, "SoulShrine_3_AbbeyThreshold", c + Vector2(-6.8, 5.2), 0.65)
	else:
		_place_lamp(grp, world, c + Vector2(-4.4, 2.2), 0.25)
		_place_lamp(grp, world, c + Vector2( 4.4, 2.2), -0.25)
		_place_ruin(grp, world, "waystone_cairn", c + Vector2(-6.8, 5.2), 0.65, 1.0, 0.5)
	# Stone Gateway Arch framing summit road approach (clean clearance from ruin corner!)
	_place_ruin(grp, world, "stone_gateway_arch", c + Vector2(-1.5, 13.8), 0.15, 1.0, 2.6)
	# Ruined Abbey Courtyard Pillars & Crumbling Wall
	_place_ruin(grp, world, "ruined_pillar_tall", c + Vector2(-9.5, 1.5), 0.2, 1.0, 0.6)
	_place_ruin(grp, world, "ruined_pillar_tall", c + Vector2( 9.5, 1.5), -0.3, 1.0, 0.6)
	_place_ruin(grp, world, "ruined_wall_corner", c + Vector2(-12.2, 6.0), 0.25, 1.0, 1.6)
	# Abandoned Withershard Quarry Excavation Camp beside Abbey
	_place_camp(grp, world, "big_tent", c + Vector2(11.0, 8.5), -1.8, 1.0, 2.0)
	_place_camp(grp, world, "tier_2", c + Vector2(12.0, -1.5), 0.0, 1.0, 1.3)
	_place_camp(grp, world, "tier_1", c + Vector2(12.0, 1.1), 0.0, 1.0, 1.4)
	_place_ruin(grp, world, "broken_wooden_cart", c + Vector2(6.5, 9.8), -0.75, 1.0, 1.2)
	_place_camp(grp, world, "table", c + Vector2(7.5, 4.5), 0.2, 1.0, 0.9)
	_place_camp(grp, world, "open_chest", c + Vector2(6.8, 3.0), 0.4, 1.0, 0.5)
	_place_camp(grp, world, "closed_chest", c + Vector2(8.0, 2.8), -0.2, 1.0, 0.5)
	_place_camp(grp, world, "barrel", c + Vector2(-6.2, 10.5), 0.0, 1.0, 0.4)
	_place_camp(grp, world, "firewood", c + Vector2(-8.2, 11.2), 0.6, 1.0, 0.8)


static func _build_quarry_mine(parent: Node3D, world: Node, node_name: String, c: Vector2, yaw: float) -> void:
	# Abandoned Withershard Quarry / Mine Portal + Timber Ore Scaffolding + Excavation Clutter
	var grp := _make_group(parent, "POI_" + node_name)
	var b := Basis(Vector3.UP, yaw)
	var fwd := Vector2(b.z.x, b.z.z)
	var right := Vector2(b.x.x, b.x.z)

	_place_ruin(grp, world, "mine_portal_timber", c - fwd * 4.5, yaw, 1.0, 2.8)
	_place_camp(grp, world, "tier_2", c + right * 6.8 - fwd * 1.0, yaw, 1.0, 1.3)
	_place_camp(grp, world, "tier_1", c + right * 6.8 + fwd * 1.6, yaw, 1.0, 1.4)
	_place_ruin(grp, world, "broken_wooden_cart", c - right * 4.5 + fwd * 3.8, yaw + 0.65, 1.0, 1.2)
	_place_camp(grp, world, "tent", c - right * 7.8 - fwd * 0.5, yaw + 0.55, 1.0, 1.3)
	_place_camp(grp, world, "bonfire", c - right * 2.5 + fwd * 6.5, 0.0, 1.0, 0.7)
	_place_camp(grp, world, "table", c + right * 3.2 + fwd * 6.2, yaw - 0.3, 1.0, 0.9)
	_place_camp(grp, world, "chair_2", c + right * 2.2 + fwd * 5.2, yaw + 0.4, 1.0, 0.3)
	_place_camp(grp, world, "firewood", c + right * 5.5 - fwd * 5.2, yaw + 0.2, 1.0, 0.8)
	_place_camp(grp, world, "barrel", c - right * 3.4 - fwd * 1.2, 0.0, 1.0, 0.4)
	_place_camp(grp, world, "open_chest", c + right * 3.2 - fwd * 1.6, yaw + 0.3, 1.0, 0.5)
	_place_camp(grp, world, "closed_chest", c + right * 4.2 - fwd * 2.2, yaw - 0.2, 1.0, 0.5)
	_place_camp(grp, world, "wall", c - right * 7.5 + fwd * 5.5, yaw - 0.4, 1.0, 1.2)


static func _build_ruined_temple_south(parent: Node3D, world: Node, c: Vector2) -> void:
	# Grand 100% Seamless Ruined Gothic Chapel + Sprawling Weathered Cemetery Courtyard!
	# Shifted cleanly west of the eastern shallow brook (X <= 0 is 100% dry earth; river runs at X=8..20).
	# Empty upon arrival; lifting Ancient Steel Sword from the High Altar spawns Wraith ambush!
	var grp := _make_group(parent, "POI_RuinedTemple_HiddenChapel")
	var chapel := _place_graveyard(grp, world, "grand_ruined_chapel", c + Vector2(-7.5, 0.0), PI * 0.5, 1.0, 9.0)
	PsxBeaconPlume.create_plume(
		grp,
		chapel.position + Vector3(0.0, 24.0, 0.0),
		"ChapelMistBeaconPlume",
		16.0,
		Color(0.52, 0.78, 0.66),
		Color(0.58, 0.64, 0.60),
		0.45,
		1.55,
		Vector2(2.6, 1.2),
		8,
		0.12
	)
	# Open rusted wrought-iron Cemetery Entrance Gate & flanking old/broken fences on dry west bank (+X approach!)
	_place_graveyard(grp, world, "cemetery_gate_open", c + Vector2(13.5, 0.0), PI * 0.5, 1.0, 2.4)
	_place_graveyard(grp, world, "cemetery_fence_old", c + Vector2(13.5, -5.2), PI * 0.5, 1.0, 1.4)
	_place_graveyard(grp, world, "cemetery_fence_broken", c + Vector2(13.5, 5.2), PI * 0.5, 1.0, 1.4)
	_place_graveyard(grp, world, "cemetery_fence_old", c + Vector2(9.2, -10.8), 0.0, 1.0, 1.4)
	_place_graveyard(grp, world, "cemetery_fence_broken", c + Vector2(9.2, 10.8), 0.0, 1.0, 1.4)
	_place_graveyard(grp, world, "cemetery_pillar", c + Vector2(13.5, -9.2), 0.0, 1.0, 0.6)
	_place_graveyard(grp, world, "cemetery_pillar", c + Vector2(13.5,  9.2), 0.0, 1.0, 0.6)
	# Dense weathered graveyard plots (tombstones, obelisks, mounds, coffins, crosses) encircling the Grand Chapel!
	var tomb_specs := [
		["headstone_obelisk",      Vector2(10.5, -5.2), -0.3],
		["headstone_cross_stone",  Vector2(10.5,  5.5),  0.2],
		["grave_mound_earth",      Vector2( 9.0, -5.2),  PI * 0.5],
		["grave_mound_open",       Vector2( 9.0,  5.5),  PI * 0.5],
		["headstone_gothic_spire", Vector2( 5.0, -13.5), 0.1],
		["headstone_arched",       Vector2( 1.0, -13.8),-0.15],
		["headstone_wide_tablet",  Vector2(-5.0, -14.2), 0.08],
		["headstone_broken",       Vector2(-10.8, -13.6), 0.35],
		["headstone_tilted_mossy", Vector2( 5.2,  13.2),-0.25],
		["wood_grave_cross",       Vector2( 0.8,  13.8), 0.18],
		["wooden_coffin_cross",    Vector2(-5.2,  13.5), 0.25],
		["wooden_coffin_plain",    Vector2(-10.0, 13.8),-0.42],
		["grave_mound_earth",      Vector2( 1.0, -15.4), 0.0],
		["grave_mound_earth",      Vector2( 5.2,  15.0), 0.0],
		["headstone_cross_stone",  Vector2(-20.0, -6.5), PI * 0.5],
		["headstone_obelisk",      Vector2(-20.0,  6.5), PI * 0.5],
		["chapel_candelabra_fallen", Vector2( 8.8, -1.8), 0.4],
	]
	for ts: Array in tomb_specs:
		_place_graveyard(grp, world, str(ts[0]), c + (ts[1] as Vector2), float(ts[2]), 1.0, 0.7)
	_place_lamp(grp, world, c + Vector2(11.4, -3.2), 0.0)
	_place_lamp(grp, world, c + Vector2(11.4,  3.2), 0.0)


static func _build_sea_cave_landing(parent: Node3D, world: Node, c: Vector2) -> void:
	# Dry shoreline smuggler cove landing beside Northern Sea Cave Cliff Cove
	var grp := _make_group(parent, "POI_SeaCave_SmugglerLanding")
	# Find nearest solid dry cove terrace point around sea_cave_cliff_cove
	var anchor := c
	var found := false
	for r: float in [14.0, 22.0, 30.0, 38.0]:
		for s in range(12):
			var ang := (float(s) / 12.0) * TAU
			var tx := c.x + cos(ang) * r
			var tz := c.y + sin(ang) * r
			var ty: float = float(world.call("get_faceted_terrain_height", tx, tz))
			if ty >= 2.0 and ty <= 16.0 and float(world.call("get_faceted_terrain_slope_y", tx, tz)) >= 0.86:
				anchor = Vector2(tx, tz)
				found = true
				break
		if found:
			break
	if not found:
		return
	var yaw := atan2(c.x - anchor.x, c.y - anchor.y)
	_place_camp(grp, world, "tier_2", anchor, yaw, 1.0, 1.3)
	_place_camp(grp, world, "tent", anchor + Vector2(3.6, 2.4), yaw + 0.8, 1.0, 1.3)
	_place_camp(grp, world, "bonfire", anchor + Vector2(-3.2, 2.2), 0.0, 1.0, 0.7)
	_place_camp(grp, world, "barrel", anchor + Vector2(1.8, -2.0), 0.0, 1.0, 0.4)
	_place_camp(grp, world, "closed_chest", anchor + Vector2(2.8, -1.6), 0.3, 1.0, 0.6)
	_place_camp(grp, world, "open_chest", anchor + Vector2(-1.8, -2.2), -0.4, 1.0, 0.6)
	_place_ruin(grp, world, "waystone_cairn", anchor + Vector2(-4.2, -1.5), 0.2, 1.0, 0.5)


# ---------------------------------------------------------------------------
# 30-SECOND RULE ROADSIDE & WILDERNESS MICRO-VIGNETTES
# ---------------------------------------------------------------------------

static func _build_roadside_vignette(parent: Node3D, world: Node, rv: Dictionary) -> void:
	var c: Vector2 = rv["pos"] as Vector2
	var yaw: float = float(rv["yaw"])
	var preset: int = int(rv["preset"])
	var grp := _make_group(parent, str(rv["name"]))
	var b := Basis(Vector3.UP, yaw)
	var fwd := Vector2(b.z.x, b.z.z)
	var right := Vector2(b.x.x, b.x.z)

	# Inside the locked Southern Graveyard Zone (Z >= 106), theme roadside beats as weathered graves & iron fences!
	if c.y >= 106.0 and c.x >= -240.0 and c.x <= 480.0:
		match preset % 4:
			0:
				_place_graveyard(grp, world, "cemetery_fence_broken", c - fwd * 1.2, yaw, 1.0, 1.4)
				_place_graveyard(grp, world, "headstone_arched", c + right * 1.6, yaw + 0.15, 1.0, 0.5)
				_place_graveyard(grp, world, "grave_mound_earth", c + right * 1.6 + fwd * 1.4, yaw, 1.0, 0.9)
			1:
				_place_graveyard(grp, world, "headstone_obelisk", c, yaw, 1.0, 0.6)
				_place_graveyard(grp, world, "headstone_broken", c - right * 1.9 + fwd * 0.5, yaw - 0.3, 1.0, 0.5)
				_place_graveyard(grp, world, "wood_grave_cross", c + right * 1.8 - fwd * 0.4, yaw + 0.2, 1.0, 0.4)
			2:
				_place_graveyard(grp, world, "wooden_coffin_cross", c, yaw + 0.3, 1.0, 0.9)
				_place_graveyard(grp, world, "grave_mound_open", c - right * 2.0, yaw, 1.0, 0.9)
				_place_graveyard(grp, world, "headstone_tilted_mossy", c - right * 2.0 - fwd * 1.3, yaw, 1.0, 0.5)
			_:
				_place_graveyard(grp, world, "cemetery_pillar", c - right * 1.6, yaw, 1.0, 0.6)
				_place_graveyard(grp, world, "headstone_cross_stone", c + right * 1.4, yaw - 0.2, 1.0, 0.6)
				_place_graveyard(grp, world, "headstone_wide_tablet", c - fwd * 1.6, yaw + 0.1, 1.0, 0.7)
		return

	match preset:
		0: # Crossroads Signpost + Waystone + Dead Lantern
			_place_ruin(grp, world, "weathered_signpost", c, yaw, 1.18, 0.5)
			_place_ruin(grp, world, "waystone_cairn", c + right * 2.1 - fwd * 0.8, yaw + 0.4, 1.0, 0.5)
			_place_lamp(grp, world, c - right * 2.0, yaw)
		1: # Abandoned Traveler Camp
			_place_camp(grp, world, "tent", c - fwd * 1.6, yaw, 1.0, 1.3)
			_place_camp(grp, world, "bonfire", c + fwd * 0.9, 0.0, 1.0, 0.7)
			_place_camp(grp, world, "holder", c + fwd * 0.9, yaw, 1.0, 0.9)
			_place_camp(grp, world, "pot", c + fwd * 0.9 + right * 0.7, 0.0, 1.0, 0.3)
			_place_camp(grp, world, "chair_2", c - right * 1.4 + fwd * 0.6, yaw + 0.5, 1.0, 0.3)
			_place_camp(grp, world, "firewood", c + right * 1.8 - fwd * 0.6, yaw + 0.3, 1.0, 0.8)
		2: # Broken Supply Cart Ambush
			_place_ruin(grp, world, "broken_wooden_cart", c, yaw + 0.45, 1.0, 1.2)
			_place_camp(grp, world, "barrel", c + right * 1.8 + fwd * 0.5, 0.0, 1.0, 0.4)
			_place_camp(grp, world, "open_chest", c - right * 1.6 - fwd * 0.4, yaw - 0.3, 1.0, 0.5)
			_place_camp(grp, world, "closed_chest", c - right * 2.4 + fwd * 0.6, yaw + 0.6, 1.0, 0.5)
		3: # Woodcutter Roadside Clearing
			_place_camp(grp, world, "firewood", c - fwd * 1.0, yaw + 0.15, 1.0, 0.8)
			_place_camp(grp, world, "table", c + right * 2.1, yaw - 0.25, 1.0, 0.9)
			_place_camp(grp, world, "bench", c + right * 2.1 + fwd * 1.1, yaw - 0.25, 1.0, 0.9)
			_place_camp(grp, world, "barrel", c - right * 1.6 + fwd * 0.4, 0.0, 1.0, 0.4)
			_place_camp(grp, world, "fence_1", c - fwd * 2.4, yaw, 1.0, 1.0)
		4: # Ancient Roadside Ruin Fragment
			_place_ruin(grp, world, "ruined_wall_corner", c - fwd * 0.8, yaw + 0.3, 1.0, 1.6)
			_place_ruin(grp, world, "ruined_pillar_broken", c + right * 2.4 + fwd * 0.6, yaw - 0.5, 1.0, 1.0)
			_place_ruin(grp, world, "waystone_cairn", c - right * 2.0 + fwd * 1.0, yaw, 1.0, 0.5)
		5: # Abandoned Watchman Checkpost
			_place_camp(grp, world, "wall", c - fwd * 0.8, yaw, 1.0, 1.2)
			_place_camp(grp, world, "big_spike_1", c + right * 2.2, yaw + 0.25, 1.0, 0.9)
			_place_camp(grp, world, "bonfire", c - right * 1.6 - fwd * 1.8, 0.0, 1.0, 0.7)
			_place_camp(grp, world, "chair", c - right * 2.6 - fwd * 1.4, yaw + 0.8, 1.0, 0.4)
			_place_camp(grp, world, "barrel", c + right * 1.0 - fwd * 1.8, 0.0, 1.0, 0.4)
		6: # Shepherd's Rest Pen
			_place_camp(grp, world, "fence_1", c - right * 1.1 - fwd * 1.2, yaw + 0.06, 1.0, 1.0)
			_place_camp(grp, world, "fence_2", c + right * 1.1 - fwd * 1.2, yaw - 0.06, 1.0, 1.0)
			_place_camp(grp, world, "bench", c + fwd * 0.4, yaw, 1.0, 0.9)
			_place_lamp(grp, world, c + right * 2.2, yaw)
			_place_camp(grp, world, "barrel", c - right * 2.0 + fwd * 0.2, 0.0, 1.0, 0.4)
		_: # Ancient Trail Monolith & Forgotten Crate
			_place_ruin(grp, world, "ruined_pillar_tall", c - fwd * 0.6, yaw, 1.0, 0.6)
			_place_ruin(grp, world, "waystone_cairn", c + right * 1.9 + fwd * 0.5, yaw + 0.4, 1.0, 0.5)
			_place_camp(grp, world, "closed_chest", c - right * 1.4 + fwd * 0.4, yaw - 0.3, 1.0, 0.6)


static func _build_wild_vignette(parent: Node3D, world: Node, wv: Dictionary) -> void:
	var c: Vector2 = wv["pos"] as Vector2
	var yaw: float = float(wv["yaw"])
	var preset: int = int(wv["preset"])
	var grp := _make_group(parent, str(wv["name"]))
	var b := Basis(Vector3.UP, yaw)
	var fwd := Vector2(b.z.x, b.z.z)
	var right := Vector2(b.x.x, b.x.z)

	# Inside the locked Southern Graveyard Zone (Z >= 106), scatter eerie weathered graves & broken tombstones!
	if c.y >= 106.0 and c.x >= -240.0 and c.x <= 480.0 and preset != 99:
		match preset % 3:
			0:
				_place_graveyard(grp, world, "headstone_gothic_spire", c, yaw, 1.0, 0.5)
				_place_graveyard(grp, world, "grave_mound_earth", c + fwd * 1.4, yaw, 1.0, 0.9)
				_place_graveyard(grp, world, "headstone_tilted_mossy", c + right * 1.9, yaw - 0.2, 1.0, 0.5)
			1:
				_place_graveyard(grp, world, "wood_grave_cross", c, yaw, 1.0, 0.4)
				_place_graveyard(grp, world, "wooden_coffin_plain", c + right * 1.8, yaw + 0.4, 1.0, 0.9)
				_place_graveyard(grp, world, "headstone_broken", c - right * 1.8, yaw - 0.3, 1.0, 0.5)
			_:
				_place_graveyard(grp, world, "headstone_cross_stone", c, yaw, 1.0, 0.6)
				_place_graveyard(grp, world, "cemetery_fence_broken", c - fwd * 1.8, yaw + 0.15, 1.0, 1.4)
				_place_graveyard(grp, world, "grave_mound_open", c + right * 2.1, yaw, 1.0, 0.9)
		return

	match preset:
		99: # Rare Deep-Wilderness Abandoned Woodcutter Cabin
			_place_house(grp, world, "house_woodcutter_cabin", "abandoned", c, yaw, false)
			_place_camp(grp, world, "firewood", c + right * 6.8 + fwd * 2.0, yaw + 0.3, 1.0, 0.8)
			_place_camp(grp, world, "bonfire", c + fwd * 7.2 - right * 1.8, 0.0, 1.0, 0.7)
			_place_camp(grp, world, "bench", c + fwd * 6.5 + right * 1.4, yaw + 0.4, 1.0, 0.9)
		6: # Highland Summit Ruined Watchpost / Ancient Cairn
			_place_ruin(grp, world, "waystone_cairn", c, yaw, 1.15, 0.6)
			_place_ruin(grp, world, "ruined_pillar_broken", c + right * 2.2 - fwd * 1.0, yaw + 0.8, 1.0, 1.0)
			_place_camp(grp, world, "bonfire", c - right * 1.8 + fwd * 1.4, 0.0, 1.0, 0.7)
		0: # Collapsed Ancient Waystone Shrine
			_place_ruin(grp, world, "waystone_cairn", c, yaw, 1.0, 0.5)
			_place_ruin(grp, world, "ruined_pillar_broken", c + right * 2.0, yaw + 0.5, 1.0, 1.0)
		1: # Hunter's Cold Campfire
			_place_camp(grp, world, "bonfire", c, 0.0, 1.0, 0.7)
			_place_camp(grp, world, "chair_2", c + right * 1.4, yaw, 1.0, 0.3)
			_place_camp(grp, world, "firewood", c - right * 1.6 - fwd * 0.8, yaw + 0.4, 1.0, 0.8)
		2: # Forgotten Supply Cache
			_place_camp(grp, world, "closed_chest", c, yaw, 1.0, 0.6)
			_place_camp(grp, world, "barrel", c + right * 1.1 + fwd * 0.4, 0.0, 1.0, 0.4)
			_place_camp(grp, world, "open_chest", c - right * 1.0 + fwd * 0.6, yaw - 0.5, 1.0, 0.5)
		3: # Lone Wild A-Frame Tent
			_place_camp(grp, world, "tent", c, yaw, 1.0, 1.3)
			_place_camp(grp, world, "barrel", c + right * 1.8 + fwd * 0.6, 0.0, 1.0, 0.4)
			_place_camp(grp, world, "firewood", c - right * 1.8 - fwd * 0.4, yaw + 0.2, 1.0, 0.8)
		4: # Overgrown Ruin Wall & Tall Broken Column
			_place_ruin(grp, world, "ruined_wall_corner", c, yaw, 1.0, 1.6)
			_place_ruin(grp, world, "ruined_pillar_tall", c + right * 2.6 + fwd * 1.8, yaw - 0.3, 1.0, 0.6)
		_: # Broken Shepherd Fence & Cart Remnant
			_place_ruin(grp, world, "broken_wooden_cart", c, yaw, 1.0, 1.2)
			_place_camp(grp, world, "fence_1", c - fwd * 2.0, yaw + 0.15, 1.0, 1.0)
			_place_camp(grp, world, "barrel", c + right * 1.9, 0.0, 1.0, 0.4)


# ---------------------------------------------------------------------------
# ATOMIC PREFAB PLACEMENT & MULTI-POINT GROUNDING HELPERS
# ---------------------------------------------------------------------------

static func _make_group(parent: Node3D, node_name: String) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	parent.add_child(n)
	return n


static func _sample_ground_minmax(world: Node, x: float, z: float, radius: float) -> Vector2:
	var y_c: float = float(world.call("get_faceted_terrain_height", x, z))
	var y_min := y_c
	var y_max := y_c
	if radius > 0.15:
		for off: Vector2 in [
			Vector2(radius, 0.0), Vector2(-radius, 0.0),
			Vector2(0.0, radius), Vector2(0.0, -radius),
		]:
			var hy: float = float(world.call("get_faceted_terrain_height", x + off.x, z + off.y))
			y_min = minf(y_min, hy)
			y_max = maxf(y_max, hy)
	return Vector2(y_min, y_max)


static func _build_dead_crop_field(parent: Node3D, world: Node, center: Vector2, yaw: float) -> void:
	# Barren dead crop field (sawah / ladang mati) beside The Island Keeper's cottage —
	# plowed grey-umber furrows, brittle dead crop stalks, split-rail fence & leaning scarecrow (ZERO healthy crops!).
	var field := Node3D.new()
	field.name = "KeeperDeadCropField"
	var base_y: float = float(world.call("get_faceted_terrain_height", center.x, center.y))
	field.position = Vector3(center.x, base_y, center.y)
	field.rotation.y = yaw
	parent.add_child(field)

	var mat_soil := PsxTexturePalette.make_psx_material(Color(0.54, 0.50, 0.44), "ds_dark_loam", 0.55)
	var mat_dead := PsxTexturePalette.make_psx_material(Color(0.56, 0.50, 0.36), "psx_dirty_wood", 0.80)
	var mat_cloth := PsxTexturePalette.make_psx_material(Color(0.50, 0.47, 0.40), "tunic_cloth", 0.85)

	# 7 parallel plowed dead-soil furrows (11.6m x 8.4m total plot, sunk -0.35m for slope grounding)
	for fi in range(-3, 4):
		var z_off := float(fi) * 1.18
		var ridge := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(11.4, 0.54, 0.78)
		ridge.mesh = bm
		ridge.material_override = mat_soil
		ridge.position = Vector3(0.0, -0.14, z_off)
		ridge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		field.add_child(ridge)
		# Sparse brittle withered stalks along each furrow (clearly dead — zero green!)
		for si in range(-4, 5, 2):
			var st := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.042
			cm.bottom_radius = 0.058
			cm.height = 0.34 + float((absi(fi * 3 + si * 7)) % 3) * 0.09
			cm.radial_segments = 5
			st.mesh = cm
			st.material_override = mat_dead
			st.position = Vector3(float(si) * 1.15 + float((fi * 17) % 5) * 0.08, 0.24, z_off + 0.06)
			st.rotation = Vector3(0.18 * float(((fi + si) % 3) - 1), float(si) * 0.7, 0.22 * float((fi % 2) * 2 - 1))
			st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			field.add_child(st)

	# Chunky leaning wooden scarecrow in the dead field (PS1/N64 chunky minimum radii!)
	var sc := Node3D.new()
	sc.name = "DeadFieldScarecrow"
	sc.position = Vector3(2.8, 0.0, -1.2)
	sc.rotation = Vector3(0.06, -0.85, -0.09)
	field.add_child(sc)
	var post_m := MeshInstance3D.new()
	var post_c := CylinderMesh.new()
	post_c.top_radius = 0.072; post_c.bottom_radius = 0.092; post_c.height = 2.45; post_c.radial_segments = 6
	post_m.mesh = post_c; post_m.material_override = mat_dead; post_m.position = Vector3(0.0, 1.05, 0.0)
	sc.add_child(post_m)
	var arm_m := MeshInstance3D.new()
	var arm_b := BoxMesh.new()
	arm_b.size = Vector3(1.55, 0.13, 0.13)
	arm_m.mesh = arm_b; arm_m.material_override = mat_dead; arm_m.position = Vector3(0.0, 1.72, 0.0)
	sc.add_child(arm_m)
	var torso_m := MeshInstance3D.new()
	var torso_b := BoxMesh.new()
	torso_b.size = Vector3(0.58, 0.82, 0.32)
	torso_m.mesh = torso_b; torso_m.material_override = mat_cloth; torso_m.position = Vector3(0.0, 1.48, 0.0)
	sc.add_child(torso_m)
	var head_m := MeshInstance3D.new()
	var head_b := BoxMesh.new()
	head_b.size = Vector3(0.36, 0.40, 0.34)
	head_m.mesh = head_b; head_m.material_override = mat_cloth; head_m.position = Vector3(0.0, 2.08, 0.0)
	sc.add_child(head_m)

	# Split-rail wooden fences framing 3 sides of the dead field
	var cos_y := cos(yaw); var sin_y := sin(yaw)
	var fence_pts := [
		[Vector2(-4.2, -5.0), 0.0], [Vector2(-1.4, -5.0), 0.04], [Vector2(1.4, -5.0), -0.05], [Vector2(4.2, -5.0), 0.03],
		[Vector2(-4.2,  5.0), 0.05], [Vector2(-1.4,  5.0), -0.04], [Vector2(1.4,  5.0), 0.02], [Vector2(4.2,  5.0), -0.03],
		[Vector2(6.4, -3.2), PI * 0.5], [Vector2(6.4, 0.0), PI * 0.5], [Vector2(6.4, 3.2), PI * 0.5],
	]
	for fp: Array in fence_pts:
		var lp: Vector2 = fp[0] as Vector2
		var wp := center + Vector2(lp.x * cos_y + lp.y * sin_y, -lp.x * sin_y + lp.y * cos_y)
		_place_camp(parent, world, "fence_1" if (int(absf(lp.x + lp.y)) % 2 == 0) else "fence_2", wp, yaw + float(fp[1]), 1.0, 1.0)


static func _place_house(
	parent: Node3D,
	world: Node,
	house_id: String,
	occupancy: String,
	pos_xz: Vector2,
	yaw: float,
	lights_on: bool,
	scale_vec: Vector3 = Vector3(1.16, 1.16, 1.16)
) -> PsxHouseProp:
	var mm := _sample_ground_minmax(world, pos_xz.x, pos_xz.y, 5.8)
	# Houses have -0.65m..-1.80m deep grounded foundations -> rest near lower edge + slight lift for clean doorway step!
	var y := minf(mm.x + 0.32, (mm.x + mm.y) * 0.5)
	var h := PsxHouseProp.new()
	h.name = "%s_%d_%d" % [house_id, int(pos_xz.x), int(pos_xz.y)]
	h.house_id = house_id
	h.occupancy_state = occupancy
	h.enable_lights = lights_on
	h.start_doors_open = false
	h.cull_interior_when_closed = true
	h.position = Vector3(pos_xz.x, y, pos_xz.y)
	h.rotation.y = yaw
	h.scale = scale_vec
	parent.add_child(h)
	return h


static func _place_camp(
	parent: Node3D,
	world: Node,
	asset_id: String,
	pos_xz: Vector2,
	yaw: float = 0.0,
	scale_val: float = 1.0,
	footprint_r: float = 1.0
) -> PsxCampProp:
	var mm := _sample_ground_minmax(world, pos_xz.x, pos_xz.y, footprint_r)
	# Sink slightly below lowest footprint corner so zero posts/legs float on 8m faceted triangles!
	var y := mm.x - 0.05
	var p := PsxCampProp.new()
	p.name = "%s_%d_%d" % [asset_id, int(pos_xz.x), int(pos_xz.y)]
	p.asset_id = asset_id
	p.prop_scale = scale_val
	p.enable_collision = true
	p.position = Vector3(pos_xz.x, y, pos_xz.y)
	p.rotation.y = yaw
	parent.add_child(p)
	return p


static func _place_ruin(
	parent: Node3D,
	world: Node,
	asset_id: String,
	pos_xz: Vector2,
	yaw: float = 0.0,
	scale_val: float = 1.0,
	footprint_r: float = 1.2
) -> PsxRuinProp:
	var mm := _sample_ground_minmax(world, pos_xz.x, pos_xz.y, footprint_r)
	# Ruin foundations extend -0.45m..-1.60m below local 0 -> safely embed on gentle slopes!
	var y := minf(mm.x + 0.18, (mm.x + mm.y) * 0.5) - 0.04
	var p := PsxRuinProp.new()
	p.name = "%s_%d_%d" % [asset_id, int(pos_xz.x), int(pos_xz.y)]
	p.asset_id = asset_id
	p.prop_scale = scale_val
	p.enable_collision = true
	p.position = Vector3(pos_xz.x, y, pos_xz.y)
	p.rotation.y = yaw
	parent.add_child(p)
	return p


static func _place_graveyard(
	parent: Node3D,
	world: Node,
	asset_id: String,
	pos_xz: Vector2,
	yaw: float = 0.0,
	scale_val: float = 1.0,
	footprint_r: float = 1.0
) -> PsxGraveyardProp:
	var mm := _sample_ground_minmax(world, pos_xz.x, pos_xz.y, footprint_r)
	var y := minf(mm.x + 0.16, (mm.x + mm.y) * 0.5) - 0.04
	var p := PsxGraveyardProp.new()
	p.name = "%s_%d_%d" % [asset_id, int(pos_xz.x), int(pos_xz.y)]
	p.asset_id = asset_id
	p.prop_scale = scale_val
	p.enable_collision = true
	p.position = Vector3(pos_xz.x, y, pos_xz.y)
	p.rotation.y = yaw
	parent.add_child(p)
	return p


static func _place_shrine(parent: Node3D, world: Node, node_name: String, pos_xz: Vector2, yaw: float, state_key: String = "") -> Node3D:
	var mm := _sample_ground_minmax(world, pos_xz.x, pos_xz.y, 0.9)
	var sh := SOUL_SHRINE_SCENE.instantiate() as Node3D
	sh.name = node_name
	sh.position = Vector3(pos_xz.x, mm.x - 0.04, pos_xz.y)
	sh.rotation.y = yaw
	if not state_key.is_empty():
		sh.set("state_key", state_key)
	parent.add_child(sh)
	return sh


static func _place_lamp(parent: Node3D, world: Node, pos_xz: Vector2, yaw: float) -> Node3D:
	var mm := _sample_ground_minmax(world, pos_xz.x, pos_xz.y, 0.45)
	var lp := LAMP_POST_SCENE.instantiate() as Node3D
	lp.name = "LampPost_%d_%d" % [int(pos_xz.x), int(pos_xz.y)]
	lp.position = Vector3(pos_xz.x, mm.x - 0.06, pos_xz.y)
	lp.rotation.y = yaw
	parent.add_child(lp)
	return lp


# ---------------------------------------------------------------------------
# SPATIAL QUERY HELPERS (30-Second Rule & Road-Shoulder Search)
# ---------------------------------------------------------------------------

static func _nearest_beat_dist_sq(beats: Array[Dictionary], p: Vector2) -> float:
	var best := 1e18
	for b: Dictionary in beats:
		var d2 := p.distance_squared_to(b["pos"] as Vector2)
		if d2 < best:
			best = d2
	return best


static func _nearest_poi_dist(beats: Array[Dictionary], p: Vector2) -> float:
	var best := 1e18
	for b: Dictionary in beats:
		if str(b.get("kind", "")) != "poi":
			continue
		var d2 := p.distance_squared_to(b["pos"] as Vector2)
		if d2 < best:
			best = d2
	return sqrt(best)


static func _is_pad_flat(world: Node, x: float, z: float, radius: float, max_span: float) -> bool:
	var mm := _sample_ground_minmax(world, x, z, radius)
	return (mm.y - mm.x) <= max_span


static func _find_road_shoulder_spot(world: Node, road_pt: Vector2) -> Dictionary:
	# Find a clean, flat, dry shoulder 7.5m..11.0m off the dirt road so props NEVER block traffic!
	var best_score := -1e9
	var best_pos := road_pt
	var ok := false
	for dist: float in [7.5, 9.5, 11.5]:
		for i in range(12):
			var ang := (float(i) / 12.0) * TAU + 0.25
			var px := road_pt.x + cos(ang) * dist
			var pz := road_pt.y + sin(ang) * dist
			if float(world.call("get_land_weight", px, pz)) < 0.78:
				continue
			var rw: float = float(world.call("get_road_weight", px, pz))
			if rw > 0.10:
				continue
			if float(world.call("get_river_weight", px, pz)) > 0.14:
				continue
			var sy: float = float(world.call("get_faceted_terrain_slope_y", px, pz))
			if sy < 0.84:
				continue
			var py: float = float(world.call("get_faceted_terrain_height", px, pz))
			if py < 2.0:
				continue
			var mm := _sample_ground_minmax(world, px, pz, 2.2)
			var span := mm.y - mm.x
			if span > 1.65:
				continue
			var score := sy * 10.0 - span * 3.0 - rw * 12.0 - dist * 0.25
			if score > best_score:
				best_score = score
				best_pos = Vector2(px, pz)
				ok = true
		if ok:
			break
	if not ok:
		return {"ok": false}
	var face_yaw := atan2(road_pt.x - best_pos.x, road_pt.y - best_pos.y)
	return {"ok": true, "pos": best_pos, "yaw": face_yaw}


# ---------------------------------------------------------------------------
# CROSSROADS SIGNPOSTS AT EVERY ROAD FORK & BRANCHING INTERSECTION
# ---------------------------------------------------------------------------

const CROSSROADS_JUNCTIONS: Array = [
	{"name": "Signpost_SpawnCanyonFork",       "pos": Vector2(-53.5, -52.5),  "major": true},
	{"name": "Signpost_EastCanyonFork",        "pos": Vector2(  9.5, -69.0),  "major": true},
	{"name": "Signpost_CentralValleySplit",    "pos": Vector2( 65.0, -78.0),  "major": false},
	{"name": "Signpost_CentralCrossroads",     "pos": Vector2(157.0, -84.0),  "major": true},
	{"name": "Signpost_AbbeySwitchbackFork",   "pos": Vector2(154.0, -166.0), "major": true},
	{"name": "Signpost_NorthPenFortSplit",     "pos": Vector2(103.5, -296.5), "major": true},
	{"name": "Signpost_NorthPenAscent",        "pos": Vector2( 68.0, -358.0), "major": false},
	{"name": "Signpost_GreatBridgeCrossroads", "pos": Vector2( 35.0, -380.5), "major": true},
	{"name": "Signpost_VillageDEastFork",      "pos": Vector2(252.0, -48.0),  "major": true},
	{"name": "Signpost_EastCapeFork",          "pos": Vector2(429.0, -72.5),  "major": true},
	{"name": "Signpost_MineDGraveyardFork",    "pos": Vector2(256.0,  90.0),  "major": false},
	{"name": "Signpost_WesternBayCrossroads",  "pos": Vector2(-286.0, -97.0), "major": true},
	{"name": "Signpost_MineAFork",             "pos": Vector2(-120.0, -158.0),"major": false},
	{"name": "Signpost_NWLookoutApproach",     "pos": Vector2(-468.0, -280.0),"major": false},
	{"name": "Signpost_GraveyardChapelFork",   "pos": Vector2(176.0,  182.0), "major": true},
	{"name": "Signpost_GraveyardWestSplit",    "pos": Vector2( 86.0,  190.0), "major": false},
]


static func _plan_crossroads_signposts(
	world: Node,
	beats: Array[Dictionary],
	clear_zones: Array[Dictionary]
) -> Array[Dictionary]:
	var planned: Array[Dictionary] = []
	for jspec: Dictionary in CROSSROADS_JUNCTIONS:
		var jp: Vector2 = jspec["pos"] as Vector2
		var spot := _find_junction_signpost_spot(world, jp)
		if not bool(spot["ok"]):
			continue
		var sp: Vector2 = spot["pos"] as Vector2
		var yaw: float = float(spot["yaw"])
		var jname := str(jspec["name"])
		planned.append({
			"name": jname,
			"pos": sp,
			"junction": jp,
			"yaw": yaw,
			"major": bool(jspec["major"]),
		})
		beats.append({"pos": sp, "kind": "crossroads", "name": jname})
		clear_zones.append({"pos": sp, "radius": 4.6})
	return planned


static func _find_junction_signpost_spot(world: Node, jp: Vector2) -> Dictionary:
	# Find the cleanest grassy shoulder corner right beside the road fork (never blocking traffic!)
	# and orient the signpost's directional boards along the actual diverging road branches.
	var best_score := -1e9
	var best_pos := jp
	var ok := false
	for pass_i in range(2):
		var max_rw := 0.42 if pass_i == 0 else 0.62
		var min_sy := 0.82 if pass_i == 0 else 0.70
		var max_span := 1.20 if pass_i == 0 else 1.85
		for dist: float in [4.2, 6.0, 8.0, 10.5, 13.5, 16.5]:
			for i in range(16):
				var ang := (float(i) / 16.0) * TAU + 0.18
				var px := jp.x + cos(ang) * dist
				var pz := jp.y + sin(ang) * dist
				if float(world.call("get_land_weight", px, pz)) < 0.80:
					continue
				var rw: float = float(world.call("get_road_weight", px, pz))
				if rw > max_rw:
					continue
				if float(world.call("get_river_weight", px, pz)) > 0.12:
					continue
				var py: float = float(world.call("get_faceted_terrain_height", px, pz))
				if py < 2.2:
					continue
				var sy: float = float(world.call("get_faceted_terrain_slope_y", px, pz))
				if sy < min_sy:
					continue
				var mm := _sample_ground_minmax(world, px, pz, 1.4)
				var span := mm.y - mm.x
				if span > max_span:
					continue
				# Prefer spots right next to the fork edge (close to road edge without sitting in center of trail)
				var score := sy * 12.0 - span * 3.5 - absf(rw - 0.14) * 14.0 - dist * 0.55
				if score > best_score:
					best_score = score
					best_pos = Vector2(px, pz)
					ok = true
			if ok:
				break
		if ok:
			break
	if not ok:
		return {"ok": false}

	# Sample road exits around junction to align signpost's +X/-X arrow boards along branching roads
	var exit_vec := Vector2.ZERO
	for i in range(16):
		var a := (float(i) / 16.0) * TAU
		var rx := jp.x + cos(a) * 20.0
		var rz := jp.y + sin(a) * 20.0
		if float(world.call("get_road_weight", rx, rz)) > 0.35:
			exit_vec = Vector2(cos(a), sin(a))
			break
	var yaw := atan2(jp.x - best_pos.x, jp.y - best_pos.y)
	if exit_vec.length_squared() > 0.1:
		yaw = atan2(-exit_vec.y, exit_vec.x)
	return {"ok": true, "pos": best_pos, "yaw": yaw}


static func _build_crossroads_signposts(parent: Node3D, world: Node, signposts: Array) -> void:
	var root := _make_group(parent, "CrossroadsSignposts")
	for sp_d: Dictionary in signposts:
		var c: Vector2 = sp_d["pos"] as Vector2
		var yaw: float = float(sp_d["yaw"])
		var is_major: bool = bool(sp_d["major"])
		var grp := _make_group(root, str(sp_d["name"]))
		_place_ruin(grp, world, "weathered_signpost", c, yaw, 1.18, 0.5)
		if is_major:
			# Subtle crossroads corner accent (weathered stone waystone or corner guardrail behind signpost)
			var b := Basis(Vector3.UP, yaw)
			var right := Vector2(b.x.x, b.x.z)
			var back := -Vector2(b.z.x, b.z.z)
			var accent_p := c + right * 1.65 + back * 0.85
			if float(world.call("get_road_weight", accent_p.x, accent_p.y)) <= 0.16 and float(world.call("get_land_weight", accent_p.x, accent_p.y)) >= 0.80:
				if c.y >= 108.0 and c.x >= -240.0 and c.x <= 480.0:
					_place_graveyard(grp, world, "cemetery_pillar", accent_p, yaw, 0.85, 0.5)
				else:
					_place_ruin(grp, world, "waystone_cairn", accent_p, yaw + 0.3, 0.88, 0.5)


# ---------------------------------------------------------------------------
# HABITABLE-ISLAND SAFETY FENCES (CLIFF RIMS, WATERFRONT TRAILS & ROADSIDE DROPS)
# ---------------------------------------------------------------------------

static func _build_island_safety_fences(parent: Node3D, world: Node, landmarks: Dictionary) -> void:
	var fences_root := _make_group(parent, "IslandSafetyFences")
	var blockers := _collect_fence_blockers(parent, landmarks)
	var placed_pts: Array[Vector2] = []
	var cluster_buckets: Dictionary = {} # Vector2i -> {w1: Array, w2: Array, g1: Array, g2: Array, cols: Array}

	var rng := RandomNumberGenerator.new()
	rng.seed = 4099

	# PART A: Handcrafted Hero Guardrail Polylines along high-traffic cliff overlooks, canyon rims,
	# coastal villages, bridge approaches & dramatic water drop-offs!
	var vd: Vector2 = landmarks["village_d_central_hub"] as Vector2
	var va: Vector2 = landmarks["village_a_sw"] as Vector2
	var vb: Vector2 = landmarks["village_b_nw_bay"] as Vector2
	var vc: Vector2 = landmarks["village_c_north_pen"] as Vector2
	var lc: Vector2 = landmarks["lookout_c_east_cape"] as Vector2
	var mc: Vector2 = landmarks["mine_c"] as Vector2

	var hero_polylines: Array = [
		# 1. Lakeside Overlook cliff rim outside Awakening Cave (facing North over the inland lake!)
		{"pts": [Vector2(-118.0, -23.0), Vector2(-109.0, -25.5), Vector2(-99.0, -25.5), Vector2(-89.0, -27.5)], "gap": 0.0},
		# 2. Spawn-to-Canyon Lakeside Trail cliff rim (left/NW side overlooking inland lake)
		{"pts": [Vector2(-82.0, -31.0), Vector2(-73.0, -37.0), Vector2(-64.0, -44.0), Vector2(-58.0, -49.0)], "gap": 0.06},
		# 3. Western Lakeside Ridge — WEST RIM (top cliff lip overlooking deep Inland Lake!)
		{"pts": [Vector2(-60.5, -56.0), Vector2(-62.6, -64.0), Vector2(-65.8, -72.0), Vector2(-68.5, -80.0), Vector2(-68.5, -88.0)], "gap": 0.04},
		# 4. Western Lakeside Ridge — EAST RIM (top cliff lip overlooking the hollowed Natural Rock Canyon Arch & river!)
		{"pts": [Vector2(-54.5, -58.0), Vector2(-57.0, -65.0), Vector2(-60.2, -72.0), Vector2(-61.5, -80.0), Vector2(-61.0, -88.0)], "gap": 0.04},
		# 5. East Canyon Bridgehead cliff rim flanks (right after crossing Natural Rock Canyon Bridge)
		{"pts": [Vector2(-7.5, -62.5), Vector2(0.0, -60.5), Vector2(7.0, -60.0)], "gap": 0.0},
		{"pts": [Vector2(-8.0, -81.5), Vector2(-1.0, -82.5), Vector2(6.5, -82.0)], "gap": 0.0},
		# 6. Village D (Keeper's Crossroads) lived-in settlement roadside & terrace boundary fences
		{"pts": [vd + Vector2(-24.0, -10.0), vd + Vector2(-16.5, -13.0), vd + Vector2(-11.0, -14.5)], "gap": 0.08},
		{"pts": [vd + Vector2(-18.0, 22.5), vd + Vector2(-10.0, 24.0), vd + Vector2(-1.0, 23.5)], "gap": 0.08},
		{"pts": [vd + Vector2(18.0, -18.5), vd + Vector2(24.0, -14.0), vd + Vector2(26.0, -6.5)], "gap": 0.08},
		# 7. Village A (SW Coastal Hamlet) sea-cliff & pasture guardrails
		{"pts": [va + Vector2(-18.5, 11.0), va + Vector2(-11.0, 18.0), va + Vector2(0.0, 19.5), va + Vector2(9.5, 16.5)], "gap": 0.10},
		{"pts": [va + Vector2(-20.0, -11.0), va + Vector2(-13.0, -17.0), va + Vector2(-4.0, -18.0)], "gap": 0.10},
		# 8. Village B (NW Bay Fishing Hamlet) bay-front cliff guardrails
		{"pts": [vb + Vector2(-18.0, -17.5), vb + Vector2(-6.0, -20.0), vb + Vector2(8.0, -19.5), vb + Vector2(18.0, -14.0)], "gap": 0.08},
		# 9. Village C & Elevated North Peninsula (35m sea-cliff guardrails!)
		{"pts": [vc + Vector2(-19.0, -14.0), vc + Vector2(-8.0, -20.0), vc + Vector2(6.0, -21.5), vc + Vector2(18.0, -19.0)], "gap": 0.08},
		{"pts": [Vector2(45.0, -400.0), Vector2(56.0, -394.0), Vector2(66.0, -384.0)], "gap": 0.08},
		{"pts": [Vector2(18.0, -400.0), Vector2(8.0, -396.0), Vector2(-2.0, -392.0)], "gap": 0.08},
		# 10. Lookout C East Cape (17m sheer ocean cliff rim!)
		{"pts": [lc + Vector2(4.0, -15.0), lc + Vector2(12.0, -6.0), lc + Vector2(12.5, 6.0), lc + Vector2(6.0, 14.5)], "gap": 0.06},
		# 11. Hilltop Abbey Summit (64m cliff terrace rims!)
		{"pts": [mc + Vector2(-18.0, 10.0), mc + Vector2(-14.0, 17.5), mc + Vector2(-6.5, 19.5)], "gap": 0.08},
		{"pts": [mc + Vector2(7.0, 19.0), mc + Vector2(15.0, 15.5), mc + Vector2(19.0, 8.0)], "gap": 0.08},
		# 12. NW Rope Bridge & South Rope Bridge headland cliff approaches
		{"pts": [Vector2(-506.0, -290.0), Vector2(-496.0, -284.0), Vector2(-485.0, -280.0)], "gap": 0.0},
		{"pts": [Vector2(-496.0, -309.0), Vector2(-486.0, -303.0), Vector2(-476.0, -297.0)], "gap": 0.0},
		{"pts": [Vector2(169.0, 222.0), Vector2(162.0, 215.0), Vector2(156.0, 208.0)], "gap": 0.0},
		{"pts": [Vector2(186.0, 222.0), Vector2(194.0, 215.0), Vector2(202.0, 208.0)], "gap": 0.0},
	]
	for hp: Dictionary in hero_polylines:
		_emit_fence_polyline(
			world, hp["pts"] as Array, float(hp["gap"]),
			blockers, placed_pts, cluster_buckets, rng, true
		)

	# PART B: Automated Island-Wide Roadside Cliff & Water Drop-Off Safety Fences!
	# Scans every dry road segment across Wakeshore; wherever a steep drop (>= 3.8m) or deep water
	# lies within 16m of the road, traces a clean contour-hugging wooden (or graveyard iron) guardrail!
	var world_min_x: float = float(world.get("WORLD_MIN_X"))
	var world_max_x: float = float(world.get("WORLD_MAX_X"))
	var world_min_z: float = float(world.get("WORLD_MIN_Z"))
	var world_max_z: float = float(world.get("WORLD_MAX_Z"))

	var scan_step := 8.5
	var rx := world_min_x + 30.0
	while rx < world_max_x - 30.0:
		var rz := world_min_z + 28.0
		while rz < world_max_z - 28.0:
			var rw: float = float(world.call("get_road_weight", rx, rz))
			if rw >= 0.40 and float(world.call("get_land_weight", rx, rz)) >= 0.78:
				var ry: float = float(world.call("get_faceted_terrain_height", rx, rz))
				if ry >= 2.2:
					# Find steepest cliff or water drop direction around this road cell
					var best_danger := 0.0
					var danger_dir := Vector2.ZERO
					for di in range(12):
						var a := (float(di) / 12.0) * TAU
						var dv := Vector2(cos(a), sin(a))
						var h11: float = float(world.call("get_faceted_terrain_height", rx + dv.x * 11.0, rz + dv.y * 11.0))
						var h16: float = float(world.call("get_faceted_terrain_height", rx + dv.x * 16.0, rz + dv.y * 16.0))
						var drop := maxf(ry - h11, ry - h16)
						var water_bonus := 3.5 if (h11 <= 0.6 or h16 <= 0.4) else 0.0
						var score := drop + water_bonus
						if score > best_danger:
							best_danger = score
							danger_dir = dv
					if best_danger >= 3.8:
						# March from road centerline toward drop-off to locate exact flat outer road shoulder!
						var sh_found := false
						var sh_pt := Vector2.ZERO
						for dist_s: float in [3.8, 4.8, 5.8, 7.0, 8.4]:
							var cand := Vector2(rx, rz) + danger_dir * dist_s
							var crw: float = float(world.call("get_road_weight", cand.x, cand.y))
							if crw > 0.34:
								continue
							if float(world.call("get_land_weight", cand.x, cand.y)) < 0.78:
								break
							if float(world.call("get_river_weight", cand.x, cand.y)) > 0.14:
								break
							var cy: float = float(world.call("get_faceted_terrain_height", cand.x, cand.y))
							if cy < 1.8 or absf(cy - ry) > 1.45:
								break
							if float(world.call("get_faceted_terrain_slope_y", cand.x, cand.y)) < 0.74:
								break
							sh_pt = cand
							sh_found = true
							break
						if sh_found:
							# Trace a clean 4-segment guardrail tangent to the cliff/water drop!
							var tangent := Vector2(-danger_dir.y, danger_dir.x)
							var run_pts: Array[Vector2] = [
								sh_pt - tangent * 4.4,
								sh_pt - tangent * 2.2,
								sh_pt,
								sh_pt + tangent * 2.2,
								sh_pt + tangent * 4.4,
							]
							_emit_fence_polyline(
								world, run_pts, 0.08,
								blockers, placed_pts, cluster_buckets, rng, false
							)
			rz += scan_step
		rx += scan_step

	# Commit all spatially bucketed fence clusters (1-2 MultiMesh draw calls + 1 StaticBody3D per 64m cluster!)
	var m_w1 := PsxCampLibrary.build_mesh("fence_1")
	var m_w2 := PsxCampLibrary.build_mesh("fence_2")
	var m_g1 := PsxGraveyardLibrary.build_mesh("cemetery_fence_old")
	var m_g2 := PsxGraveyardLibrary.build_mesh("cemetery_fence_broken")

	for ck: Vector2i in cluster_buckets.keys():
		var b: Dictionary = cluster_buckets[ck]
		var w1: Array[Transform3D] = b["w1"]
		var w2: Array[Transform3D] = b["w2"]
		var g1: Array[Transform3D] = b["g1"]
		var g2: Array[Transform3D] = b["g2"]
		var cols: Array[Dictionary] = b["cols"]
		if w1.is_empty() and w2.is_empty() and g1.is_empty() and g2.is_empty():
			continue

		var c_node := Node3D.new()
		c_node.name = "FenceCluster_%d_%d" % [ck.x, ck.y]
		fences_root.add_child(c_node)

		if not w1.is_empty() and m_w1 != null:
			ModularNatureKit.create_multimesh_layer(c_node, m_w1, w1, [], "WoodFences_A")
		if not w2.is_empty() and m_w2 != null:
			ModularNatureKit.create_multimesh_layer(c_node, m_w2, w2, [], "WoodFences_B")
		if not g1.is_empty() and m_g1 != null:
			ModularNatureKit.create_multimesh_layer(c_node, m_g1, g1, [], "IronFences_A")
		if not g2.is_empty() and m_g2 != null:
			ModularNatureKit.create_multimesh_layer(c_node, m_g2, g2, [], "IronFences_B")

		var col_body := StaticBody3D.new()
		col_body.name = "FenceColliders"
		c_node.add_child(col_body)
		for cd: Dictionary in cols:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = cd["size"] as Vector3
			cs.shape = bs
			cs.transform = cd["xf"] as Transform3D
			col_body.add_child(cs)


static func _collect_fence_blockers(poi_root: Node3D, landmarks: Dictionary) -> Array[Dictionary]:
	# Gather all buildings, shrines, portals, gates, bridge landings & shortcut ladders so ZERO safety
	# fences ever clip into houses or block doorways, shrines, bridges, or ladders!
	var blockers: Array[Dictionary] = []
	var stack: Array[Node] = [poi_root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is PsxHouseProp:
			var gp := (cur as Node3D).position
			blockers.append({"pos": Vector2(gp.x, gp.z), "r": 9.2})
		elif cur is PsxRuinProp:
			var aid := (cur as PsxRuinProp).asset_id
			var gp := (cur as Node3D).position
			if aid == "hilltop_abbey_gatehouse":
				blockers.append({"pos": Vector2(gp.x, gp.z), "r": 12.0})
			elif aid == "mine_portal_timber" or aid == "stone_gateway_arch" or aid == "stone_village_well":
				blockers.append({"pos": Vector2(gp.x, gp.z), "r": 5.5})
			elif aid == "weathered_signpost":
				blockers.append({"pos": Vector2(gp.x, gp.z), "r": 2.4})
		elif cur is PsxGraveyardProp:
			var gaid := (cur as PsxGraveyardProp).asset_id
			var gp := (cur as Node3D).position
			if gaid == "grand_ruined_chapel":
				blockers.append({"pos": Vector2(gp.x, gp.z), "r": 16.5})
			elif gaid.begins_with("cemetery_gate"):
				blockers.append({"pos": Vector2(gp.x, gp.z), "r": 5.2})
		elif cur is PsxCampProp:
			var caid := (cur as PsxCampProp).asset_id
			var gp := (cur as Node3D).position
			if caid in ["gate", "gate_with_doors", "big_tower", "tall_tower", "big_tent", "tent", "fence_1", "fence_2"]:
				blockers.append({"pos": Vector2(gp.x, gp.z), "r": 3.4 if caid.begins_with("fence") else 5.2})
		elif cur is Node3D and cur.name.begins_with("SoulShrine"):
			var gp := (cur as Node3D).position
			blockers.append({"pos": Vector2(gp.x, gp.z), "r": 4.2})
		for ch in cur.get_children():
			stack.append(ch)

	# Keep bridge decks/landings, Natural Rock Canyon Bridge, Graveyard Gate throat, Fort courtyard & shortcut ladders clear!
	for static_b: Array in [
		[Vector2(-574.0, -335.0), 8.5], [Vector2(-502.0, -300.0), 8.5],
		[Vector2(178.0, 226.0), 8.5],   [Vector2(176.0, 286.0), 8.5],
		[Vector2(34.0, -404.0), 11.0],
		[Vector2(-48.0, -50.0), 9.5],   [Vector2(-27.0, -61.0), 15.0], [Vector2(-6.0, -72.0), 9.5],
		[Vector2(262.0, 106.0), 13.5],
		[Vector2(160.0, -40.0), 7.5],   [Vector2(242.0, -112.0), 7.5],
		[landmarks["fort_ne_coast"] as Vector2, 22.0],
		[landmarks["awakening_cave_overlook"] as Vector2 + Vector2(0.0, 12.0), 9.0],
	]:
		blockers.append({"pos": static_b[0] as Vector2, "r": float(static_b[1])})
	return blockers


static func _is_blocked_for_fence(p: Vector2, blockers: Array[Dictionary], placed_pts: Array[Vector2], min_spacing: float) -> bool:
	for bl: Dictionary in blockers:
		var r: float = float(bl["r"])
		if p.distance_squared_to(bl["pos"] as Vector2) < r * r:
			return true
	var ms2 := min_spacing * min_spacing
	for pp: Vector2 in placed_pts:
		if p.distance_squared_to(pp) < ms2:
			return true
	return false


static func _emit_fence_polyline(
	world: Node,
	pts: Array,
	gap_chance: float,
	blockers: Array[Dictionary],
	placed_pts: Array[Vector2],
	cluster_buckets: Dictionary,
	rng: RandomNumberGenerator,
	is_hero_rim: bool = false
) -> void:
	if pts.size() < 2:
		return
	var total_len := 0.0
	for i in range(pts.size() - 1):
		total_len += (pts[i] as Vector2).distance_to(pts[i + 1] as Vector2)
	if total_len < 1.8:
		return

	var cur_d := 0.0
	var seg_i := 0
	var max_rw_mid := 0.96 if is_hero_rim else 0.34
	var max_rw_end := 0.98 if is_hero_rim else 0.38
	var min_slope := 0.56 if is_hero_rim else 0.72
	while cur_d + 1.4 <= total_len:
		var p_mid_est := _sample_poly2d(pts, minf(total_len, cur_d + 1.06))
		var is_graveyard := (p_mid_est.y >= 110.0 and p_mid_est.x >= -240.0 and p_mid_est.x <= 480.0)
		var seg_step := 3.55 if is_graveyard else 2.12
		if cur_d + seg_step * 0.72 > total_len:
			break

		var a2 := _sample_poly2d(pts, cur_d)
		var b2 := _sample_poly2d(pts, minf(total_len, cur_d + seg_step))
		cur_d += seg_step
		seg_i += 1

		# Occasional weathered missing rail segment on long abandoned runs (habitable island now deserted!)
		if gap_chance > 0.0 and seg_i > 1 and rng.randf() < gap_chance:
			continue

		var m2 := (a2 + b2) * 0.5
		var spacing := 3.25 if is_graveyard else 1.92
		if _is_blocked_for_fence(m2, blockers, placed_pts, spacing):
			continue

		# Verify BOTH post feet + midpoint sit cleanly on dry, non-road, non-vertical faceted terrain!
		if float(world.call("get_land_weight", a2.x, a2.y)) < 0.76 or float(world.call("get_land_weight", b2.x, b2.y)) < 0.76:
			continue
		if float(world.call("get_river_weight", m2.x, m2.y)) > 0.14:
			continue
		if float(world.call("get_road_weight", m2.x, m2.y)) > max_rw_mid or float(world.call("get_road_weight", a2.x, a2.y)) > max_rw_end or float(world.call("get_road_weight", b2.x, b2.y)) > max_rw_end:
			continue
		if float(world.call("get_faceted_terrain_slope_y", m2.x, m2.y)) < min_slope:
			continue

		var ya: float = float(world.call("get_faceted_terrain_height", a2.x, a2.y))
		var yb: float = float(world.call("get_faceted_terrain_height", b2.x, b2.y))
		var ym: float = float(world.call("get_faceted_terrain_height", m2.x, m2.y))
		if ya < 1.6 or yb < 1.6 or ym < 1.6:
			continue
		if absf(yb - ya) > (1.20 if is_graveyard else 0.96):
			continue
		# Reject fence bridging over a sudden terrain ridge peak or gully dip between its two posts
		if absf(ym - (ya + yb) * 0.5) > 0.48:
			continue

		# Pitch-matched post grounding: BOTH posts sink -0.09m into exact faceted terrain (ZERO floating!)
		var p_a := Vector3(a2.x, ya - 0.09, a2.y)
		var p_b := Vector3(b2.x, yb - 0.09, b2.y)
		var dir3 := p_b - p_a
		if dir3.length_squared() < 0.5:
			continue
		var x_axis := dir3.normalized()
		var z_axis := x_axis.cross(Vector3.UP)
		if z_axis.length_squared() < 0.01:
			continue
		z_axis = z_axis.normalized()
		var y_axis := z_axis.cross(x_axis).normalized()
		var basis := Basis(x_axis, y_axis, z_axis).orthonormalized()
		var mid3 := (p_a + p_b) * 0.5
		var xf := Transform3D(basis, mid3)

		var ck := Vector2i(int(floor(m2.x / 64.0)), int(floor(m2.y / 64.0)))
		if not cluster_buckets.has(ck):
			cluster_buckets[ck] = {
				"w1": [] as Array[Transform3D],
				"w2": [] as Array[Transform3D],
				"g1": [] as Array[Transform3D],
				"g2": [] as Array[Transform3D],
				"cols": [] as Array[Dictionary],
			}
		var bkt: Dictionary = cluster_buckets[ck]
		if is_graveyard:
			if seg_i % 3 == 0:
				(bkt["g2"] as Array[Transform3D]).append(xf)
			else:
				(bkt["g1"] as Array[Transform3D]).append(xf)
			(bkt["cols"] as Array[Dictionary]).append({
				"xf": Transform3D(basis, mid3 + y_axis * 0.92),
				"size": Vector3(3.55, 1.80, 0.34),
			})
		else:
			if seg_i % 2 == 0:
				(bkt["w1"] as Array[Transform3D]).append(xf)
			else:
				(bkt["w2"] as Array[Transform3D]).append(xf)
			(bkt["cols"] as Array[Dictionary]).append({
				"xf": Transform3D(basis, mid3 + y_axis * 0.55),
				"size": Vector3(2.22, 1.12, 0.30),
			})
		placed_pts.append(m2)


static func _sample_poly2d(pts: Array, dist: float) -> Vector2:
	var accum := 0.0
	for i in range(pts.size() - 1):
		var p0: Vector2 = pts[i] as Vector2
		var p1: Vector2 = pts[i + 1] as Vector2
		var seg := p0.distance_to(p1)
		if accum + seg >= dist or i == pts.size() - 2:
			var t := clampf((dist - accum) / maxf(0.001, seg), 0.0, 1.0)
			return p0.lerp(p1, t)
		accum += seg
	return pts[pts.size() - 1] as Vector2
