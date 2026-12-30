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

	# 2. Seed existing authored world landmarks (bridges, giant hero trees, rock crowns, graveyard gate, shortcut ladders)
	var static_anchors := [
		["Bridge_NW_A", Vector2(-574.0, -335.0)],
		["Bridge_NW_B", Vector2(-502.0, -300.0)],
		["Bridge_S_A",  Vector2(178.0, 226.0)],
		["Bridge_S_B",  Vector2(176.0, 286.0)],
		["GreatBridge_North", Vector2(34.0, -404.0)],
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
	}


# ---------------------------------------------------------------------------
# PHASE 2: BUILD ALL 16 HANDCRAFTED POIs + ROADSIDE & WILDERNESS VIGNETTES
# ---------------------------------------------------------------------------

static func build_world_pois(parent: Node3D, world: Node, plan: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "WakeshorePOIsAndProps"
	parent.add_child(root)

	var landmarks: Dictionary = world.get("LANDMARKS")

	# 1. Zone A Overworld Exit: Central Lakeside Cave Overlook (-104, -14) + Soul Shrine #1B!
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

	return root


# ---------------------------------------------------------------------------
# HANDCRAFTED LORE POIs (All 16 Map Locations)
# ---------------------------------------------------------------------------

static func _build_awakening_cave_overlook(parent: Node3D, world: Node, c: Vector2) -> void:
	# Central Mountain Belly Cave Mouth Exit (-104, -14, y=14m) facing North-Northwest directly over the inland lake!
	var grp := _make_group(parent, "POI_AwakeningCaveOverlook")
	# Stone cave portal recessed into the north flank of the 46m hill behind (-104, -1) facing North (PI) toward lake
	_place_ruin(grp, world, "mine_portal_timber", c + Vector2(0.0, 12.2), PI, 1.15, 2.8)
	# Soul Shrine #1B — Exterior Lakeside Overlook Shrine right outside the cave mouth (starts UNLIT!)
	var sh1b := _place_shrine(grp, world, "SoulShrine_1B_LakesideOverlook", c + Vector2(6.8, -1.2), -0.85, "wakeshore_shrine_1b")
	var sh1b_plume := PsxBeaconPlume.create_plume(
		grp,
		sh1b.position + Vector3(0.0, 1.55, 0.0),
		"Shrine1BBeaconPlume",
		11.5,
		Color(0.36, 0.94, 0.66),
		Color(0.56, 0.78, 0.62),
		0.25,
		0.58,
		Vector2(1.2, 0.5),
		7,
		0.17
	)
	sh1b_plume.visible = false
	sh1b.set_meta("linked_plume", sh1b_plume)
	# Ruined ancient pillars & signpost framing the overlook vista & pulling player's eye right (East) toward Village D!
	_place_ruin(grp, world, "ruined_pillar_tall", c + Vector2(-5.4, 7.2), 0.25, 1.0, 0.6)
	_place_ruin(grp, world, "ruined_pillar_broken", c + Vector2(5.6, 7.5), -0.45, 1.0, 1.0)
	_place_ruin(grp, world, "weathered_signpost", c + Vector2(9.2, -5.8), 0.55, 1.0, 0.5)
	_place_ruin(grp, world, "waystone_cairn", c + Vector2(-7.8, -3.5), 0.2, 1.0, 0.5)
	_place_lamp(grp, world, c + Vector2(4.2, 3.8), 0.15)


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
			_place_ruin(grp, world, "weathered_signpost", c, yaw, 1.0, 0.5)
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
