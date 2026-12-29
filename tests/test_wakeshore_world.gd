extends SceneTree
# Headless verification for Chapter 1: WAKESHORE (Full-Scale 1440m x 928m Open World + Coding Quests Architecture)
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/test_wakeshore_world.gd

var _failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _fail(msg: String) -> void:
	_failed += 1
	push_error("FAIL: " + msg)


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)


func _run() -> void:
	var packed := load("res://scenes/levels/wakeshore.tscn") as PackedScene
	_assert_true(packed != null, "wakeshore.tscn must load cleanly")
	if packed == null:
		quit(1)
		return

	var world := packed.instantiate()
	root.add_child(world)
	current_scene = world
	await process_frame
	await physics_frame
	await physics_frame

	_assert_true(bool(world.get("landscape_only")), "Wakeshore must default to landscape_only=true")
	_assert_true(not bool(world.get("show_fog_and_mist")), "Fog & mist must default to off for clear full-map editor view")

	# 1. Lighting & PSX Ground-Bounce Check
	var we := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_assert_true(we != null and we.environment != null and not we.environment.fog_enabled, "WorldEnvironment fog_enabled must be false")
	if we and we.environment:
		_assert_true(we.environment.fog_depth_end >= 600.0, "Balanced open-world fog_depth_end must keep distant landmarks readable (>=600m)")
	var bounce := world.get_node_or_null("GroundBounceLight") as DirectionalLight3D
	_assert_true(bounce != null and not bounce.shadow_enabled and (-bounce.global_transform.basis.z).y > 0.85, "Upward PSX GroundBounceLight must illuminate tree undersides & shadows cleanly")

	# 2. 24 Chunked Faceted PS1 Terrain (8m coarse grid -> <=50k total tris!) + Player-Centered Terrain Collision Bubble
	var chunks_root := world.find_child("TerrainChunks", true, false)
	_assert_true(chunks_root != null and chunks_root.get_child_count() == 24, "Expected 24 (6x4) chunked terrain nodes")
	_assert_true(float(world.get("cell_size")) >= 8.0, "PS1 landscape must use coarse >=8.0m faceted terrain cells (got %.1f)" % float(world.get("cell_size")))
	var terrain_tris := 0
	if chunks_root != null:
		for ch in chunks_root.get_children():
			var tm := ch.get_node_or_null("TerrainMesh") as MeshInstance3D
			if tm != null and tm.mesh is ArrayMesh:
				terrain_tris += PsxNatureLibrary.count_mesh_triangles(tm.mesh as ArrayMesh)
	_assert_true(terrain_tris > 10000 and terrain_tris <= 50000, "PS1 faceted island terrain must stay strictly low-poly <=50k tris (got %d)" % terrain_tris)
	var active_cols: int = int(world.call("get_active_terrain_collider_count"))
	_assert_true(active_cols >= 2 and active_cols < 24, "Terrain collision bubble must keep nearby chunks active & disable distant chunks (active=%d/24)" % active_cols)

	# 3. Rule-Based Multi-Species Chunked Forest + 3-Tier LODs (Pine/Oak/Birch -> LOD1 -> LOD2 2D Billboard!)
	var forest := world.find_child("ChunkedForestLOD", true, false) as ChunkedForestLOD
	_assert_true(forest != null and forest.total_tree_count >= 1500, "Grid-spaced rule-based forest must populate >=1500 trees across 1.44km island (got %d)" % (forest.total_tree_count if forest else 0))
	_assert_true(forest != null and forest.find_child("LOD0_PineCrowns", true, false) != null, "Forest must include Tall Coastal Pine species")
	_assert_true(forest != null and forest.find_child("LOD0_OakCrowns", true, false) != null, "Forest must include Broadleaf Valley Oak species")
	_assert_true(forest != null and forest.find_child("LOD0_BirchCrowns", true, false) != null, "Forest must include Pale Wind Birch species")
	_assert_true(forest != null and forest.find_child("LOD0_DeadGnarled", true, false) != null, "Forest must include storm-blasted Dead Trees from PsxNatureLibrary")
	_assert_true(forest != null and forest.find_child("LOD0_FrondConifers", true, false) != null, "Forest must include coastal Frond Conifers from PsxNatureLibrary")
	_assert_true(forest != null and forest.find_child("LOD1_SimpleTrees", true, false) != null, "Forest must include LOD1 simplified 3D tier")
	_assert_true(forest != null and forest.find_child("LOD2_BillboardTrees", true, false) != null, "Forest must include LOD2 2D billboard impostor tier")
	_assert_true(forest != null and forest.find_child("DynamicTreeColliderPool", true, false) != null, "Forest must include dynamic player-centered trunk collider pool")

	# 4. Player-Centered Dynamic Moving 68m Grass Bubble + Shallow Rivers + Natural Sightlines + Upgraded PSX Nature Pack Layers!
	var gbubble := world.find_child("DynamicGrassBubble", true, false) as DynamicGrassBubble
	_assert_true(gbubble != null and gbubble.get_active_blade_count() >= 2000, "DynamicGrassBubble must populate dense lush grass around player (got %d)" % (gbubble.get_active_blade_count() if gbubble else 0))
	var rivers := world.find_child("ShallowMountainRivers", true, false) as MeshInstance3D
	_assert_true(rivers != null and rivers.mesh != null and rivers.mesh.get_surface_count() > 0, "ShallowMountainRivers batched mesh must exist")
	_assert_true(world.find_child("GiantHeroTree_WestOverlook", true, false) != null, "Natural sightline Giant Hero Tree must exist")
	_assert_true(world.find_child("RockCrown_EastRidge", true, false) != null, "Natural sightline Standing Rock Crown must exist")
	_assert_true(world.find_child("ForestFerns", true, false) is MultiMeshInstance3D, "Understory ForestFerns MultiMesh must exist")
	for layer_name: String in [
		"MossyBoulders_Round", "ForestStumps_Cut", "ForestStumps_Rooted", "FallenLogs_Plain", "FallenLogs_Branched",
		"WildBerryBushes_Red", "FloweringBushes", "WoodlandMushrooms_Brown",
		"MeadowFlowerClumps_White", "AccentGrassTufts_Tall",
	]:
		var mm := world.find_child(layer_name, true, false) as MultiMeshInstance3D
		_assert_true(mm != null and mm.multimesh != null and mm.multimesh.instance_count > 0, "Upgraded Wakeshore PSX Nature layer '%s' must exist with instances" % layer_name)

	# 4b. Cliff-Face Rock Buttresses, Cliff-Base Talus Piles & Coastal Sea Arches + 100% Solid Rock Colliders + Zero Floating Rocks!
	var buttresses := world.find_child("CliffFaceButtresses", true, false) as MultiMeshInstance3D
	_assert_true(buttresses != null and buttresses.multimesh != null and buttresses.multimesh.instance_count >= 250, "CliffFaceButtresses must populate steep cliffs with craggy rocks (got %d)" % (buttresses.multimesh.instance_count if buttresses and buttresses.multimesh else 0))
	var talus := world.find_child("CliffBaseTalus", true, false) as MultiMeshInstance3D
	_assert_true(talus != null and talus.multimesh != null and talus.multimesh.instance_count >= 250, "CliffBaseTalus must cluster fallen scree boulders at cliff feet & shores (got %d)" % (talus.multimesh.instance_count if talus and talus.multimesh else 0))

	# Verify EVERY solid rock layer has 1:1 matching ConvexPolygonShape3D solid colliders (never penetrable!)
	var rock_col_body := world.find_child("RocksAndOutcropsColliders", true, false) as StaticBody3D
	var talus_col_body := world.find_child("CliffTalusColliders", true, false) as StaticBody3D
	var buttress_col_body := world.find_child("CliffButtressColliders", true, false) as StaticBody3D
	var total_field_rocks := 0
	for r_layer: String in ["MassiveMegalithBoulders", "MassiveMossyOutcrops", "RocksAndOutcrops", "RocksAndOutcrops_Peaked", "MossyBoulders_Round", "MossyBoulders_Peaked", "MossyRockClusters"]:
		var rm := world.find_child(r_layer, true, false) as MultiMeshInstance3D
		if rm != null and rm.multimesh != null:
			total_field_rocks += rm.multimesh.instance_count
	var mega_plain := world.find_child("MassiveMegalithBoulders", true, false) as MultiMeshInstance3D
	var mega_moss := world.find_child("MassiveMossyOutcrops", true, false) as MultiMeshInstance3D
	var total_megas := (mega_plain.multimesh.instance_count if mega_plain and mega_plain.multimesh else 0) + (mega_moss.multimesh.instance_count if mega_moss and mega_moss.multimesh else 0)
	_assert_true(total_megas >= 40, "Wakeshore must feature >=40 massive geological megalith boulders (got %d)" % total_megas)
	_assert_true(rock_col_body != null and rock_col_body.get_child_count() == total_field_rocks, "RocksAndOutcropsColliders must match 1:1 with all %d field/mossy boulders (got %d)" % [total_field_rocks, rock_col_body.get_child_count() if rock_col_body else 0])
	_assert_true(talus_col_body != null and talus != null and talus_col_body.get_child_count() == talus.multimesh.instance_count, "CliffTalusColliders must match 1:1 with CliffBaseTalus")
	_assert_true(buttress_col_body != null and buttresses != null and buttress_col_body.get_child_count() == buttresses.multimesh.instance_count, "CliffButtressColliders must match 1:1 with CliffFaceButtresses")
	if rock_col_body != null and rock_col_body.get_child_count() > 0:
		var first_cs := rock_col_body.get_child(0) as CollisionShape3D
		_assert_true(first_cs != null and first_cs.shape is ConvexPolygonShape3D, "Rock colliders must use exact ConvexPolygonShape3D")

	# Verify ZERO floating rocks across EVERY solid boulder & talus collider (reads real CollisionShape3D transforms,
	# immune to headless DummyRasterizer MultiMesh IDENTITY!)
	var floating_rocks := 0
	for col_body: StaticBody3D in [rock_col_body, talus_col_body]:
		if col_body == null:
			continue
		for ch in col_body.get_children():
			var cs := ch as CollisionShape3D
			if cs == null:
				continue
			var xf := cs.transform
			var p := xf.origin
			var sc := xf.basis.get_scale().x
			var fr := sc * 1.15
			var y_min: float = float(world.call("get_faceted_terrain_height", p.x, p.z))
			for off: Vector2 in [Vector2(fr, 0.0), Vector2(-fr, 0.0), Vector2(0.0, fr), Vector2(0.0, -fr)]:
				y_min = minf(y_min, float(world.call("get_faceted_terrain_height", p.x + off.x, p.z + off.y)))
			# Rock origin MUST be strictly at or below y_min (buried slightly, NEVER floating above surface!)
			if p.y > y_min + 0.02:
				floating_rocks += 1
	_assert_true(floating_rocks == 0, "ALL generated boulders & talus MUST sit on or slightly buried in ground (found %d floating)" % floating_rocks)

	# 4c. River Mesh Containment on 8m Faceted Terrain (ZERO buried dry cuts, ZERO floating ocean water!)
	if rivers != null and rivers.mesh is ArrayMesh:
		var r_arr := (rivers.mesh as ArrayMesh).surface_get_arrays(0)
		var r_verts: PackedVector3Array = r_arr[Mesh.ARRAY_VERTEX]
		var r_buried := 0
		var r_floating := 0
		for i in range(0, r_verts.size(), 3):
			var c := (r_verts[i] + r_verts[i + 1] + r_verts[i + 2]) / 3.0
			var ty: float = float(world.call("get_faceted_terrain_height", c.x, c.z))
			if c.y - ty < -0.15:
				r_buried += 1
			elif c.y - ty > 2.4:
				r_floating += 1
		_assert_true(r_buried == 0, "ShallowMountainRivers must have 0 buried dry-cut triangles (got %d)" % r_buried)
		_assert_true(r_floating == 0, "ShallowMountainRivers must have 0 high-floating triangles >2.4m above bed (got %d)" % r_floating)

	# 4d. Bridge Approach & Dry Landing Continuity (all 3 rope bridges flat & accessible at both ends!)
	for bc in [
		["Bridge_NW_LookoutA", Vector2(-574.0, -335.0), Vector2(-502.0, -300.0)],
		["Bridge_NE_LookoutB", Vector2(100.0, -352.0),  Vector2(168.0, -359.0)],
		["Bridge_South_LookoutD", Vector2(178.0, 230.0), Vector2(176.0, 358.0)],
	]:
		var bn: String = bc[0]
		var ba: Vector2 = bc[1]; var bb: Vector2 = bc[2]
		var bdir := (bb - ba).normalized()
		var ya: float = float(world.call("get_faceted_terrain_height", ba.x, ba.y))
		var yb: float = float(world.call("get_faceted_terrain_height", bb.x, bb.y))
		var yap: float = float(world.call("get_faceted_terrain_height", ba.x - bdir.x * 8.0, ba.y - bdir.y * 8.0))
		var ybp: float = float(world.call("get_faceted_terrain_height", bb.x + bdir.x * 8.0, bb.y + bdir.y * 8.0))
		_assert_true(ya >= 4.0 and yb >= 4.0, "%s endpoints must sit solidly dry >=4m (A=%.2f, B=%.2f)" % [bn, ya, yb])
		_assert_true(absf(ya - yap) <= 2.2 and absf(yb - ybp) <= 2.2, "%s approaches must have smooth level entry (dA=%.2f, dB=%.2f)" % [bn, ya - yap, yb - ybp])

	# 4e. Full Road Network Walkability Check (0 underwater/wet roads, max 8m mesh slope <= 40 deg!)
	var ft_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/terrain/wakeshore_features.png"))
	if ft_img != null:
		ft_img.convert(Image.FORMAT_RGBA8)
		var fw := ft_img.get_width(); var fh := ft_img.get_height(); var ft_raw := ft_img.get_data()
		var wet_roads := 0
		var max_road_deg := 0.0
		for py in range(1, fh - 1):
			for px in range(1, fw - 1):
				var o := (py * fw + px) * 4
				if ft_raw[o] < 120 or ft_raw[o + 3] < 200:
					continue
				var wx := -720.0 + (float(px) / float(fw - 1)) * 1440.0
				var wz := -464.0 + (float(py) / float(fh - 1)) * 928.0
				var yc: float = float(world.call("get_faceted_terrain_height", wx, wz))
				if yc < 0.6:
					wet_roads += 1
				var gx: float = (float(world.call("get_faceted_terrain_height", wx + 4.0, wz)) - float(world.call("get_faceted_terrain_height", wx - 4.0, wz))) / 8.0
				var gz: float = (float(world.call("get_faceted_terrain_height", wx, wz + 4.0)) - float(world.call("get_faceted_terrain_height", wx, wz - 4.0))) / 8.0
				max_road_deg = maxf(max_road_deg, rad_to_deg(atan(sqrt(gx * gx + gz * gz))))
		_assert_true(wet_roads == 0, "Main road network must have 0 underwater/wet spots (<0.6m, got %d)" % wet_roads)
		_assert_true(max_road_deg <= 40.0, "Main road network 8m mesh slope must stay walkable <=40 deg (got %.1f deg)" % max_road_deg)

	for arch_name: String in ["CoastalSeaArch_SeaCaveGate", "CoastalSeaArch_WesternFjord", "CoastalSeaArch_SoutheastBay", "CoastalSeaArch_SouthCove"]:
		_assert_true(world.find_child(arch_name, true, false) != null, "Coastal sea arch '%s' must exist" % arch_name)
	var bolt := world.find_child("StormLightningBolt", true, false) as MeshInstance3D
	_assert_true(bolt != null and bolt.mesh != null, "Horizon PSX StormLightningBolt billboard plane must exist")

	# 5. Pure Landscape Mode Zero NPCs/Enemies + All 4 Reusable Bridges + All 16 Lore POIs & 30-Second Rule Audit!
	_assert_true(get_nodes_in_group("npcs").is_empty(), "Pure landscape mode must have 0 NPCs")
	_assert_true(get_nodes_in_group("enemies").is_empty(), "Pure landscape mode must have 0 enemies")
	for r_name: String in ["Bridge_NW_LookoutA", "Bridge_NE_LookoutB", "Bridge_South_LookoutD"]:
		var rb := world.find_child(r_name, true, false) as ModularRopeBridge
		_assert_true(rb != null and rb.find_child("BridgeCollision", true, false) != null, "Reusable ModularRopeBridge '%s' must exist with smooth collision" % r_name)
	var sb := world.find_child("MainlandGreatBridge_B", true, false) as ModularStoneBridge
	_assert_true(sb != null and sb.find_child("StoneBridgeBody", true, false) != null, "Reusable ModularStoneBridge 'MainlandGreatBridge_B' must exist")

	# 5b. 16 Handcrafted Lore POIs, 3 Soul Shrines, Lore-Accurate Rural Housing & Zero Urban Manors!
	var poi_root := world.find_child("WakeshorePOIsAndProps", true, false) as Node3D
	_assert_true(poi_root != null, "WakeshorePOIsAndProps orchestrator container must exist when show_world_pois=true")
	for poi_name: String in [
		"POI_AwakeningIslet_LookoutD", "POI_VillageD_CentralHub", "POI_VillageE_SEBeach",
		"POI_VillageA_SW", "POI_VillageB_NWBay", "POI_VillageC_NorthPen",
		"POI_Fort_NECoast", "POI_LookoutA_NWIslet", "POI_LookoutB_GreatBridge", "POI_LookoutC_EastCape",
		"POI_HilltopAbbey_MineC", "POI_MineA_NW", "POI_MineB_NorthPen", "POI_MineD_SE",
		"POI_RuinedTemple_HiddenChapel", "POI_SeaCave_SmugglerLanding",
		"RoadsideVignettes", "WildernessDiscoveries",
	]:
		_assert_true(poi_root != null and poi_root.get_node_or_null(poi_name) != null, "Missing orchestrated world group: %s" % poi_name)

	# Verify exact 3 purposeful Soul Shrines
	for sh_name: String in ["SoulShrine_1_Awakening", "SoulShrine_2_VillageCrossroads", "SoulShrine_3_AbbeyThreshold"]:
		_assert_true(world.find_child(sh_name, true, false) != null, "Missing purposeful Wakeshore SoulShrine: %s" % sh_name)

	# Verify Lore-Accurate Housing: exactly 1 lived_in (The Island Keeper), all others abandoned, 0 rich city manors!
	var lived_in_houses := 0
	var abandoned_houses := 0
	var urban_manors := 0
	var stack_nodes: Array[Node] = []
	if poi_root != null:
		stack_nodes.append(poi_root)
	while not stack_nodes.is_empty():
		var cur: Node = stack_nodes.pop_back()
		if cur is PsxHouseProp:
			var hp := cur as PsxHouseProp
			if hp.occupancy_state == "lived_in":
				lived_in_houses += 1
			else:
				abandoned_houses += 1
			if hp.house_id == "house_archway_bridge_manor" or hp.house_id == "house_chimney_plaster_cottage":
				urban_manors += 1
		for ch in cur.get_children():
			stack_nodes.append(ch)
	_assert_true(lived_in_houses == 1, "Wakeshore lore requires EXACTLY 1 lived_in house (The Island Keeper), got %d" % lived_in_houses)
	_assert_true(abandoned_houses >= 12, "Wakeshore 5 villages + fort must include >=12 abandoned rural houses (got %d)" % abandoned_houses)
	_assert_true(urban_manors == 0, "Rural pastoral Wakeshore must NOT place rich urban manors (got %d)" % urban_manors)

	# 5c. AUTOMATED 30-SECOND WORLD DENSITY RULE AUDIT (walk_speed = 3.2 m/s -> 30s = 96.0m; roads <= 85.0m!)
	var beats: Array = world.call("get_world_beats")
	_assert_true(beats.size() >= 45, "Expected rich 30-Second Rule beat coverage across 1.44km island (got %d)" % beats.size())
	var max_road_beat_dist := 0.0
	var worst_road_pt := Vector2.ZERO
	if ft_img != null and not beats.is_empty():
		var fw := ft_img.get_width(); var fh := ft_img.get_height(); var ft_raw := ft_img.get_data()
		for py in range(2, fh - 2, 2):
			for px in range(2, fw - 2, 2):
				var o := (py * fw + px) * 4
				if ft_raw[o] < 120 or ft_raw[o + 3] < 200:
					continue
				var wx := -720.0 + (float(px) / float(fw - 1)) * 1440.0
				var wz := -464.0 + (float(py) / float(fh - 1)) * 928.0
				if float(world.call("get_faceted_terrain_height", wx, wz)) < 1.8:
					continue
				if float(world.call("get_faceted_terrain_slope_y", wx, wz)) < 0.80:
					continue
				var best_d2 := 1e18
				var pt := Vector2(wx, wz)
				for b: Dictionary in beats:
					var d2 := pt.distance_squared_to(b["pos"] as Vector2)
					if d2 < best_d2:
						best_d2 = d2
				var d := sqrt(best_d2)
				if d > max_road_beat_dist:
					max_road_beat_dist = d
					worst_road_pt = pt
	var max_wild_beat_dist := 0.0
	var worst_wild_pt := Vector2.ZERO
	for gx in range(-690, 691, 24):
		for gz in range(-440, 441, 24):
			var wx := float(gx); var wz := float(gz)
			if float(world.call("get_land_weight", wx, wz)) < 0.82:
				continue
			var wy: float = float(world.call("get_faceted_terrain_height", wx, wz))
			if wy < 2.5 or wy > 68.0:
				continue
			if float(world.call("get_faceted_terrain_slope_y", wx, wz)) < 0.90:
				continue
			if float(world.call("get_river_weight", wx, wz)) > 0.14:
				continue
			var best_d2 := 1e18
			var pt := Vector2(wx, wz)
			for b: Dictionary in beats:
				var d2 := pt.distance_squared_to(b["pos"] as Vector2)
				if d2 < best_d2:
					best_d2 = d2
			var d := sqrt(best_d2)
			if d > max_wild_beat_dist:
				max_wild_beat_dist = d
				worst_wild_pt = pt
	print("=== 30-SECOND RULE WORLD DENSITY AUDIT ===")
	print("Total authored beats: %d | Houses: %d lived_in, %d abandoned" % [beats.size(), lived_in_houses, abandoned_houses])
	print("Max road gap: %.1fm (%.1fs walk @ 3.2m/s) at %s [limit <= 85.0m]" % [max_road_beat_dist, max_road_beat_dist / 3.2, str(worst_road_pt)])
	print("Max wild gap: %.1fm (%.1fs walk @ 3.2m/s) at %s [limit <= 96.0m]" % [max_wild_beat_dist, max_wild_beat_dist / 3.2, str(worst_wild_pt)])
	_assert_true(max_road_beat_dist <= 85.0, "30-Second Rule VIOLATION on roads: max gap %.1fm (>85m) at %s" % [max_road_beat_dist, str(worst_road_pt)])
	_assert_true(max_wild_beat_dist <= 96.0, "30-Second Rule VIOLATION on playable wilderness: max gap %.1fm (>96m / 30s) at %s" % [max_wild_beat_dist, str(worst_wild_pt)])

	# 6. 1:1 Heightmap Fidelity Check (All Landmarks Dry, Fjord & Sea Cave Bay Wet, Alpine Peaks > 70m)
	var ws: Script = world.get_script() as Script
	var landmarks: Dictionary = ws.get("LANDMARKS")
	for key in landmarks.keys():
		if key == "sea_cave_cliff_cove":
			continue
		var p2: Vector2 = landmarks[key]
		var hy: float = float(ws.call("get_terrain_height", p2.x, p2.y))
		_assert_true(hy > 2.5, "Landmark '%s' at %s must sit cleanly on dry land (got y=%.2f)" % [key, p2, hy])

	_assert_true(float(ws.call("get_terrain_height", -172.0, -46.0)) < -2.0, "Western Inland Fjord must be deep sea water")
	_assert_true(float(ws.call("get_terrain_height", 38.0, -210.0)) < -2.0, "Sea Cave bay must be open sea water")
	_assert_true(float(ws.call("get_terrain_height", 196.0, -458.0)) < -8.0, "Northern sea beyond Bridge B must be deep sea")

	# 6b. True U-Shaped River Trough Containment Check across inland mountain rivers!
	for r_probe: Dictionary in [
		{"name": "River2_NWValley", "c": Vector2(-172.8, -87.8), "perp": Vector2(-0.85, -0.53)},
		{"name": "River3_MidEast",  "c": Vector2(7.2, -19.7),    "perp": Vector2(-0.78, 0.63)},
		{"name": "River4_UpperVal", "c": Vector2(115.2, -12.5),  "perp": Vector2(-0.79, 0.61)},
		{"name": "River5_SouthVal", "c": Vector2(7.2, 202.4),    "perp": Vector2(-0.96, -0.28)},
		{"name": "River6_SEStream", "c": Vector2(57.6, 166.6),   "perp": Vector2(-0.48, -0.88)},
	]:
		var rc_pt: Vector2 = r_probe["c"]
		var rp_vec: Vector2 = r_probe["perp"]
		var h_bed: float = float(ws.call("get_terrain_height", rc_pt.x, rc_pt.y))
		var h_l: float = maxf(
			float(ws.call("get_terrain_height", rc_pt.x - rp_vec.x * 12.0, rc_pt.y - rp_vec.y * 12.0)),
			float(ws.call("get_terrain_height", rc_pt.x - rp_vec.x * 16.0, rc_pt.y - rp_vec.y * 16.0))
		)
		var h_r: float = maxf(
			float(ws.call("get_terrain_height", rc_pt.x + rp_vec.x * 12.0, rc_pt.y + rp_vec.y * 12.0)),
			float(ws.call("get_terrain_height", rc_pt.x + rp_vec.x * 16.0, rc_pt.y + rp_vec.y * 16.0))
		)
		_assert_true(h_l > h_bed + 1.2 and h_r > h_bed + 1.2, "River '%s' must sit inside concave U-trough (bed=%.2f, bankL=%.2f, bankR=%.2f)" % [r_probe["name"], h_bed, h_l, h_r])

	var max_sampled := -99.0
	var flat_land := 0
	var tabletop_land := 0
	var total_land := 0
	for gx in range(-520, 521, 32):
		for gz in range(-320, 321, 32):
			var hh: float = float(ws.call("get_terrain_height", float(gx), float(gz)))
			max_sampled = maxf(max_sampled, hh)
			if hh > 2.5:
				total_land += 1
				var sy: float = float(ws.call("get_terrain_slope_y", float(gx), float(gz)))
				if sy >= 0.88:
					flat_land += 1
				if sy >= 0.995: # <= ~5.7 deg true flat PS1 tabletop!
					tabletop_land += 1
	_assert_true(max_sampled > 55.0, "Plateau cliff bluffs must rise above 55m (max sampled=%.1f)" % max_sampled)
	_assert_true(total_land > 0 and float(flat_land) / float(total_land) >= 0.50, "Limgrave plateau terrain must keep >=50%% walkable flat plateaus (got %.0f%%)" % (100.0 * float(flat_land) / maxf(1.0, float(total_land))))
	_assert_true(total_land > 0 and float(tabletop_land) / float(total_land) >= 0.45, "PS1 tabletop terrain must keep >=45%% literally flat plateau tops (got %.0f%%)" % (100.0 * float(tabletop_land) / maxf(1.0, float(total_land))))

	# 7. Player Spawn & Unattributed Death Narrator Preserved
	var player := world.get_node_or_null("Player") as Node3D
	_assert_true(player != null and player.global_position.y > 30.0, "Player must spawn dry on Village D central hub")
	var death_ui := player.get_node_or_null("DeathOverlayUI")
	if death_ui != null:
		death_ui.call("start_death_sequence")
		var spk := death_ui.get("speaker_label") as Label
		_assert_true(spk == null or (not spk.visible and spk.text.is_empty()), "Death narrator must NEVER show speaker label")
		death_ui.set("is_active", false)
		var rc := death_ui.get("root_control") as Control
		if rc:
			rc.visible = false

	world.queue_free()
	await process_frame

	# --- PHASE 2: God's Tears Core Systems Integration on Wakeshore v2 (landscape_only = false) ---
	var WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")
	WorldStateBankRef.clear_all()
	var full_world := packed.instantiate()
	full_world.set("landscape_only", false)
	root.add_child(full_world)
	current_scene = full_world
	await process_frame
	await physics_frame
	await physics_frame

	var f_player := full_world.get_node_or_null("Player") as Node3D
	_assert_true(f_player != null, "Phase 2 Player must exist")

	# 1. Old Man physical dialogue choreography + voice pitch + Conjure Light hand-off
	var keeper := full_world.find_child("TheIslandKeeper", true, false)
	_assert_true(keeper != null, "TheIslandKeeper must exist in gameplay mode")
	if keeper:
		_assert_true(bool(keeper.get("enable_voice_grunts")), "Old Man must enable PS1 non-VO voice grunts")
		_assert_true(is_equal_approx(float(keeper.get("voice_pitch_hz")), 114.0), "Old Man voice_pitch_hz must be 114.0")
		var dtree: Dictionary = keeper.get("dialogue_tree")
		_assert_true(str(dtree.get("bridge_seal", {}).get("hold_item", "")) == "spellbook_conjure_light", "Old Man bridge_seal node must physically hold spellbook_conjure_light")
		_assert_true(str(dtree.get("hand_over_book", {}).get("hand_item", "")) == "spellbook_conjure_light", "Old Man hand_over_book node must physically hand off spellbook_conjure_light")
	full_world.call("_on_dialogue_action_requested", "give_conjure_book", keeper)
	_assert_true(WorldStateBankRef.has_world_event("wakeshore_conjure_book_given"), "Giving Conjure Light book must persist wakeshore_conjure_book_given event")
	var inv: InventorySystem = f_player.get("inventory")
	_assert_true(inv != null and inv.get_item_count("tome_conjure_light") == 1, "Old Man hand-off must add tome_conjure_light to inventory")

	# 2. Enemy territory aggro, fodder stumble quirk & Dormant Head-Snap Stalker waking on Ancient Steel Sword!
	var h1 := full_world.find_child("StormwakeHound_1", true, false)
	var vh := full_world.find_child("VillageAHound", true, false)
	var dw := full_world.find_child("DormantChurchWraith", true, false)
	_assert_true(h1 != null and bool(h1.get("can_stumble_fodder")), "StormwakeHound_1 must enable can_stumble_fodder")
	_assert_true(vh != null and bool(vh.get("use_territory_aggro")) and bool(vh.get("can_stumble_fodder")), "VillageAHound must enable territory aggro & fodder stumble")
	_assert_true(dw != null and bool(dw.get("dormant_statue_mode")), "DormantChurchWraith must start in dormant_statue_mode")

	var ancient_pk := full_world.find_child("WakeshoreAncientSteelSword", true, false) as UniversalItemPickup
	_assert_true(ancient_pk != null and ancient_pk.grounded_rest, "WakeshoreAncientSteelSword must use grounded UniversalItemPickup")
	if ancient_pk and dw:
		ancient_pk.interact(f_player)
		await physics_frame
		_assert_true(not bool(dw.call("is_dormant_stalking")), "Lifting Ancient Steel Sword must wake DormantChurchWraith via wake_from_dormant(true)")
		_assert_true(WorldStateBankRef.is_object_activated("wakeshore_ancient_steel_sword"), "Picked up UniversalItemPickup must persist to WorldStateBank")

	# 3. Persistent WorldStateObject (Great Bridge Seal + One-Way Gate) & ShortcutDropLadder!
	var seal := full_world.find_child("MainlandBridgeSealObject", true, false) as WorldStateObject
	var gate := full_world.find_child("PlateauOneWayShortcutGate", true, false) as WorldStateObject
	var ladder := full_world.find_child("PlateauCliffShortcutLadder", true, false) as ShortcutDropLadder
	_assert_true(seal != null and seal.required_item_id == "golem_heart", "MainlandBridgeSealObject must gate Great Bridge on golem_heart")
	_assert_true(gate != null and gate.one_way_side_local_z > 0.0, "PlateauOneWayShortcutGate must enforce one-way side")
	_assert_true(ladder != null and not ladder.is_dropped and ladder.segment_count == 7, "PlateauCliffShortcutLadder must spawn coiled with 7 segments")
	if seal and inv:
		inv.add_world_item("golem_heart", 1)
		seal.interact(f_player)
		_assert_true(seal.is_activated and WorldStateBankRef.has_world_event("wakeshore_bridge_unsealed"), "Unsealing Great Bridge must persist wakeshore_bridge_unsealed")
	if ladder:
		f_player.global_position = ladder.global_position + Vector3(0.0, 0.1, -0.8)
		ladder.interact(f_player)
		_assert_true(ladder.is_dropped and WorldStateBankRef.is_object_activated("wakeshore_plateau_cliff_ladder"), "Kicking down PlateauCliffShortcutLadder must persist to WorldStateBank")

	WorldStateBankRef.clear_all()
	full_world.queue_free()
	await process_frame

	print("Wakeshore v3 Open-World Natural Rules, LOD Bubbles & God's Tears Wiring Results: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)
