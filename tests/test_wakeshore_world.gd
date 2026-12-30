extends SceneTree
# Headless verification for Chapter 1: WAKESHORE (Playable Vertical Slice + Full-Scale 1440m x 928m Open World)
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/test_wakeshore_world.gd

const AreaTransitionPortalRef := preload("res://scripts/world/area_transition_portal.gd")
const ModularNaturalRockBridgeRef := preload("res://scripts/modular/modular_natural_rock_bridge.gd")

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
	var WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")
	WorldStateBankRef.clear_all()

	var packed := load("res://scenes/levels/wakeshore.tscn") as PackedScene
	_assert_true(packed != null, "wakeshore.tscn must load cleanly")
	if packed == null:
		quit(1)
		return

	# =========================================================================
	# PHASE 1: DEFAULT PLAYABLE CHAPTER 1 VERTICAL SLICE (landscape_only = false)
	# =========================================================================
	var world := packed.instantiate()
	root.add_child(world)
	current_scene = world
	await process_frame
	await physics_frame
	await physics_frame

	_assert_true(not bool(world.get("landscape_only")), "Wakeshore must default to landscape_only=false (full playable Chapter 1 slice)")
	_assert_true(bool(world.get("show_fog_and_mist")), "Fog & render radius must default to enabled for low-spec performance")

	# =========================================================================
	# 0. AREA 1 — SPAWN CAVE (RITUAL HENGE, CROUCH, VERTICAL STONE DOOR, WATER PARKOUR & SPLIT MOBS)
	# =========================================================================
	var player := world.get_node_or_null("Player") as Node3D
	_assert_true(player != null, "Player must exist")
	var opt: WorldStreamOptimizer = world.call("get_stream_optimizer") as WorldStreamOptimizer
	_assert_true(opt != null, "Wakeshore must initialize WorldStreamOptimizer")

	if player != null:
		var awk_dist := player.global_position.distance_to(Vector3(-320.0, -159.82, 22.0))
		_assert_true(awk_dist < 2.5, "Player must spawn on Ritual Henge inside Spawn Cave (got %s)" % str(player.global_position))
		var spawn_cam := player.get_node_or_null("CameraYaw/CameraPitch/SpringArm3D/Camera3D") as Camera3D
		_assert_true(spawn_cam != null and spawn_cam.global_position.distance_to(player.global_position) < 6.0, "Camera3D MUST snap inside Spawn Cave on Frame 1 (never stuck in sky; dist=%.1fm)" % (spawn_cam.global_position.distance_to(player.global_position) if spawn_cam else 999.0))
		_assert_true(player.get("_is_dead") != true, "Spawning inside underground Spawn Cave must NEVER trigger ocean instant-death")
		var resp_pos: Vector3 = player.get("_respawn_pos")
		_assert_true(resp_pos.distance_to(player.global_position) < 0.25, "Player initial _respawn_pos must sync to Spawn Cave henge")
		if opt != null:
			_assert_true(opt.get_active_zone() == "awakening", "Spawning in Spawn Cave must activate 'awakening' stream zone (got '%s')" % opt.get_active_zone())
		var awk_host := world.find_child("WakeshoreAwakeningHost", true, false) as Node3D
		_assert_true(awk_host != null and awk_host.visible, "WakeshoreAwakeningHost must be active and visible on spawn")

		# Early-game Wakeshore locks: ZERO skills, ZERO Paths, unarmed & bare until Cave Stick / Halvard Gift!
		var inv_pre: InventorySystem = player.get("inventory")
		_assert_true(inv_pre != null and not inv_pre.paths_unlocked and not inv_pre.skills_unlocked, "Wakeshore early game must lock Path System and Skills until leaving the island")
		_assert_true(inv_pre != null and not inv_pre.set_active_path("shattered_edge") and inv_pre.active_path_id == "unbound", "Swearing a Path must stay blocked while on Wakeshore")

		# Verify Ritual Henge, ZERO cave Soul Shrine, Crouch passage, Abandoned Camp, Vertical Rolling Stone Door, Water Parkour, Vault Rocks, Starter Stick & Split Spider/Hound Encounters!
		_assert_true(world.find_child("SpawnRitualHenge", true, false) != null, "SpawnRitualHenge must exist in Chamber 1")
		_assert_true(world.find_child("SoulShrine_1A_AwakeningCavern", true, false) == null, "SoulShrine_1A_AwakeningCavern must be removed so Village D holds the player's FIRST Soul Shrine")
		_assert_true(world.find_child("TutorialCrouchTunnel", true, false) != null, "TutorialCrouchTunnel must exist at Ritual Henge exit")
		_assert_true(world.find_child("CaveCampSupplyChest", true, false) != null, "Abandoned camp supply chest must exist in Chamber 2")
		_assert_true(world.find_child("LoreNote_AwakeningTablet", true, false) is LoreNotePickup, "Weathered Camp Journal must exist inside Chamber 2")

		var stone_door := world.find_child("CaveVerticalStoneDoor", true, false) as CaveVerticalStoneDoor
		_assert_true(stone_door != null and not stone_door.is_open, "CaveVerticalStoneDoor must start closed blocking cave depth")
		if stone_door != null:
			stone_door.interact(player)
			_assert_true(stone_door.is_open and WorldStateBankRef.is_object_activated("wakeshore_spawn_cave_stone_door"), "Interacting with CaveVerticalStoneDoor must lift it & persist state")

		_assert_true(world.find_child("CaveWaterPool", true, false) != null, "CaveWaterPool must exist in Chamber 3 parkour basin")
		_assert_true(world.find_child("CaveWaterStashPickup", true, false) != null, "CaveWaterStashPickup must exist on side parkour rock")
		_assert_true(world.find_child("TutorialVaultRock_1", true, false) != null and world.find_child("TutorialVaultRock_2", true, false) != null, "Vaultable stone barriers must exist after water parkour")

		var stick_pk := world.find_child("WakeshoreStarterStick", true, false) as UniversalItemPickup
		_assert_true(stick_pk != null and stick_pk.grounded_rest, "WakeshoreStarterStick must exist grounded near the combat chambers")
		if stick_pk != null:
			_assert_true(stick_pk.find_child("GroundContactShadow", true, false) is MeshInstance3D, "Grounded UniversalItemPickup must include PSX GroundContactShadow disc")

		var tut_spider := world.find_child("TutorialCaveSpider", true, false) as Node3D
		var tut_hound := world.find_child("TutorialFodderHound", true, false) as Node3D
		_assert_true(tut_spider != null and str(tut_spider.get("enemy_archetype")) == "cave_spider", "Chamber 5A must spawn a Cave Spider archetype")
		_assert_true(tut_hound != null and str(tut_hound.get("enemy_archetype")) == "wither_hound", "Chamber 5B must spawn a Wither Hound archetype")
		if tut_spider != null and tut_hound != null:
			_assert_true(tut_spider.global_position.distance_to(tut_hound.global_position) >= 10.0, "Cave Spider and Wither Hound MUST be in separate natural chambers (dist=%.1fm)" % tut_spider.global_position.distance_to(tut_hound.global_position))

		# Verify 5-ray indoor shelter probe detects roofed Spawn Cave at spawn!
		player.call("_update_shelter_probe")
		_assert_true(bool(player.call("is_sheltered_indoors")), "Player spawning inside roofed Spawn Cave must report is_sheltered_indoors() == true")
		world.call("_update_mental_map_district", player)
		_assert_true(str(world.call("get_current_district_name")) == "SPAWN CAVE", "Underground Spawn Cave district name must stay SPAWN CAVE (got %s)" % str(world.call("get_current_district_name")))

		var guide_dog_pre := world.find_child("WakeshoreGuideKangal", true, false) as GuideDogNPC
		_assert_true(guide_dog_pre != null and guide_dog_pre.state == "sleeping", "Grim (WakeshoreGuideKangal) must wait outside Spawn Cave before Eterna exits")

		# Exit portal stays locked until both cave encounters (Cave Spider + Wither Hound) are cleared!
		var awk_exit := world.find_child("AwakeningCaveExitPortal", true, false) as AreaTransitionPortalRef
		var awk_ret := world.find_child("AwakeningCaveReturnPortal", true, false) as AreaTransitionPortalRef
		_assert_true(awk_exit != null and awk_exit.is_in_group("interactable"), "AwakeningCaveExitPortal must exist at top of Spawn Cave stairs")
		_assert_true(awk_ret != null and awk_ret.is_in_group("interactable"), "AwakeningCaveReturnPortal must exist at Lakeside cave mouth")
		if awk_exit != null:
			var pre_exit_pos := player.global_position
			awk_exit.interact(player)
			_assert_true(player.global_position.distance_to(pre_exit_pos) < 0.25, "AwakeningCaveExitPortal must stay locked before clearing Cave Spider & Wither Hound")
			if tut_spider != null and tut_spider.has_signal("enemy_defeated"):
				tut_spider.enemy_defeated.emit(tut_spider)
			if tut_hound != null and tut_hound.has_signal("enemy_defeated"):
				tut_hound.enemy_defeated.emit(tut_hound)
			_assert_true(WorldStateBankRef.has_world_event("wakeshore_spawn_cave_cleared"), "Clearing both Spawn Cave mobs must unlock wakeshore_spawn_cave_cleared")

			awk_exit.interact(player)
			await physics_frame
			await physics_frame
			if opt != null:
				opt.refresh_now()
			var ov_dist := Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(-104.0, -16.0))
			_assert_true(ov_dist < 2.5 and player.global_position.y >= 12.5 and player.global_position.y <= 16.5, "AwakeningCaveExitPortal must emerge at Area 2 Lakeside (got %s)" % str(player.global_position))
			if opt != null:
				_assert_true(opt.get_active_zone() == "overworld", "Exiting Spawn Cave must switch stream zone to 'overworld'")
			_assert_true(awk_host != null and not awk_host.visible and awk_host.process_mode == Node.PROCESS_MODE_DISABLED, "WakeshoreAwakeningHost must freeze & hide once player exits outdoors")
			_assert_true(guide_dog_pre != null and guide_dog_pre.state == "waking", "Exiting Spawn Cave must immediately cut to Grim dialogue ('waking' state)")
			var dlg_ui := player.get_node_or_null("DialogueUI")
			_assert_true(bool(player.get("_in_dialogue")) and dlg_ui != null and bool(dlg_ui.get("is_open")), "Exiting Spawn Cave must immediately open dedicated dialogue with Grim")
			if dlg_ui != null and bool(dlg_ui.get("is_open")) and dlg_ui.has_method("close_dialogue"):
				dlg_ui.call("close_dialogue")

		# Death narrator must NEVER show a speaker label
		var death_ui := player.get_node_or_null("DeathOverlayUI")
		if death_ui != null:
			death_ui.call("start_death_sequence")
			var spk := death_ui.get("speaker_label") as Label
			_assert_true(spk == null or (not spk.visible and spk.text.is_empty()), "Death narrator must NEVER show speaker label")
			death_ui.set("is_active", false)
			var rc := death_ui.get("root_control") as Control
			if rc:
				rc.visible = false

	# 1. Lighting, Default Fog Preset & PSX Ground-Bounce Check
	var we := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_assert_true(we != null and we.environment != null and we.environment.fog_enabled, "WorldEnvironment fog_enabled must default to true (Low · Close Fog preset)")
	if we and we.environment:
		_assert_true(we.environment.fog_depth_begin >= 40.0 and we.environment.fog_depth_end <= 220.0, "Default potato fog preset must enclose render radius cleanly (got %.0f..%.0fm)" % [we.environment.fog_depth_begin, we.environment.fog_depth_end])
	var bounce := world.get_node_or_null("GroundBounceLight") as DirectionalLight3D
	_assert_true(bounce != null and not bounce.shadow_enabled and (-bounce.global_transform.basis.z).y > 0.85, "Upward PSX GroundBounceLight must illuminate tree undersides & shadows cleanly")

	# 2. 24 Chunked Faceted PS1 Terrain (8m coarse grid -> <=50k total tris!) + Dynamic Collision Bubble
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
	_assert_true(active_cols >= 2 and active_cols < 24, "Terrain collision bubble must keep nearby/entity chunks active & disable empty distant chunks (active=%d/24)" % active_cols)

	# 3. Rule-Based Multi-Species Chunked Forest + DOOM-Style 2D Y-Billboard Foliage LODs
	var forest := world.find_child("ChunkedForestLOD", true, false) as ChunkedForestLOD
	_assert_true(forest != null and forest.total_tree_count >= 1500, "Grid-spaced rule-based forest must populate >=1500 trees across 1.44km island (got %d)" % (forest.total_tree_count if forest else 0))
	_assert_true(forest != null and forest.find_child("LOD0_PineCrowns", true, false) != null, "Forest must include Tall Coastal Pine species")
	_assert_true(forest != null and forest.find_child("LOD0_OakCrowns", true, false) != null, "Forest must include Broadleaf Valley Oak species")
	_assert_true(forest != null and forest.find_child("LOD0_BirchCrowns", true, false) != null, "Forest must include Pale Wind Birch species")
	_assert_true(forest != null and forest.find_child("LOD0_DeadGnarled", true, false) != null, "Forest must include storm-blasted Dead Trees from PsxNatureLibrary")
	_assert_true(forest != null and forest.find_child("LOD0_FrondConifers", true, false) != null, "Forest must include coastal Frond Conifers from PsxNatureLibrary")
	_assert_true(forest != null and forest.find_child("LOD2_BillboardTrees", true, false) != null, "Forest must include DOOM 2D billboard tree tier")
	_assert_true(forest != null and forest.find_child("LOD2_DoomPine", true, false) != null and forest.find_child("LOD2_DoomBroadleaf", true, false) != null, "Forest must include species-accurate DOOM 2D pine & broadleaf sprites")
	_assert_true(forest != null and forest.find_child("DynamicTreeColliderPool", true, false) != null, "Forest must include dynamic player-centered trunk collider pool")

	# 4. Grass Bubble, Shallow Rivers, Sightlines, Chunked DOOM 2D Bushes/Ferns, Solid Boulders (0 floating), Bridges & Optimization Audit
	var gbubble := world.find_child("DynamicGrassBubble", true, false) as DynamicGrassBubble
	_assert_true(gbubble != null and gbubble.get_active_blade_count() >= 400, "DynamicGrassBubble must populate lush grass around Lakeside Overlook (got %d)" % (gbubble.get_active_blade_count() if gbubble else 0))
	var rivers := world.find_child("ShallowMountainRivers", true, false) as MeshInstance3D
	_assert_true(rivers != null and rivers.mesh != null and rivers.mesh.get_surface_count() > 0, "ShallowMountainRivers batched mesh must exist")
	_assert_true(world.find_child("GiantHeroTree_WestOverlook", true, false) != null, "Natural sightline Giant Hero Tree must exist")
	_assert_true(world.find_child("RockCrown_EastRidge", true, false) != null, "Natural sightline Standing Rock Crown must exist")
	_assert_true(int(world.call("get_nature_layer_instance_count", "ForestFerns")) >= 500, "Chunked understory ForestFerns must exist")
	_assert_true(int(world.call("get_nature_layer_instance_count", "LOD2_DoomBushes")) >= 500, "DOOM 2D billboard bushes must populate mid-far band")
	_assert_true(int(world.call("get_nature_layer_instance_count", "LOD2_DoomFerns")) >= 500, "DOOM 2D billboard ferns must populate mid-far band")

	var buttress_total: int = int(world.call("get_nature_layer_instance_count", "CliffFaceButtresses"))
	_assert_true(buttress_total >= 250, "CliffFaceButtresses must populate steep cliffs (got %d)" % buttress_total)
	var talus_total: int = int(world.call("get_nature_layer_instance_count", "CliffBaseTalus"))
	_assert_true(talus_total >= 250, "CliffBaseTalus must cluster fallen scree boulders (got %d)" % talus_total)

	var rock_col_body := world.find_child("RocksAndOutcropsColliders", true, false) as StaticBody3D
	var talus_col_body := world.find_child("CliffTalusColliders", true, false) as StaticBody3D
	var buttress_col_body := world.find_child("CliffButtressColliders", true, false) as StaticBody3D
	var total_field_rocks := 0
	for r_layer: String in ["MassiveMegalithBoulders", "MassiveMossyOutcrops", "RocksAndOutcrops", "RocksAndOutcrops_Peaked", "MossyBoulders_Round", "MossyBoulders_Peaked", "MossyRockClusters"]:
		total_field_rocks += int(world.call("get_nature_layer_instance_count", r_layer))
	_assert_true(rock_col_body != null and rock_col_body.get_child_count() == total_field_rocks, "RocksAndOutcropsColliders must match 1:1 with all field boulders")
	_assert_true(talus_col_body != null and talus_col_body.get_child_count() == talus_total, "CliffTalusColliders must match 1:1 with CliffBaseTalus")
	_assert_true(buttress_col_body != null and buttress_col_body.get_child_count() == buttress_total, "CliffButtressColliders must match 1:1 with CliffFaceButtresses")

	# Verify Spatial Radius Culling, Fog Presets & Entity Sleep/Freeze Optimizer!
	if opt != null:
		var s0 := opt.get_stats_summary()
		_assert_true(int(s0["terrain_chunks"]) < 24 and int(s0["terrain_chunks"]) >= 2, "Radius culling must hide distant terrain chunks outside fog (visible=%d/24)" % int(s0["terrain_chunks"]))
		_assert_true(int(s0["sleeping_entities"]) >= 12, "Distant overworld entities must be sleep-frozen on spawn (sleeping=%d)" % int(s0["sleeping_entities"]))
		_assert_true(forest != null and forest.visible_chunk_count < forest.get_total_chunk_count(), "Forest radius culling must hide distant forest chunks outside fog")
		var cat_host := world.find_child("WakeshoreCatacombsHost", true, false) as Node3D
		_assert_true(cat_host != null and not cat_host.visible and cat_host.process_mode == Node.PROCESS_MODE_DISABLED, "Subterranean Catacombs must be frozen & hidden while player is outdoors")
		# Live Fog Preset switching verification (potato -> balanced -> far -> clear -> potato)
		var pipe := root.get_node_or_null("PsxRenderPipeline")
		if pipe != null and pipe.has_method("set_graphics_preset"):
			pipe.call("set_graphics_preset", "balanced", true)
			_assert_true(we.environment.fog_enabled and we.environment.fog_depth_end >= 250.0, "Balanced fog preset must update WorldEnvironment live")
			pipe.call("set_graphics_preset", "clear", true)
			_assert_true(not we.environment.fog_enabled, "Clear preset must disable distance fog live")
			pipe.call("set_graphics_preset", "potato", true)
			_assert_true(we.environment.fog_enabled and we.environment.fog_depth_end <= 200.0, "Potato fog preset must restore tight fog live")

		# Regression: Close-range foliage MUST NEVER be culled by chunk AABB-center visibility_range,
		# and 3D <-> DOOM 2D billboard chunks MUST swap atomically with zero blind spots or close 2D pop!
		var saved_p := world.get_node_or_null("Player") as Node3D
		if saved_p != null and forest != null:
			var orig_pos := saved_p.global_position
			var pset := opt.get_active_preset()
			var lod0_lim := float(forest.lod0_end)
			var bush_lim := float(pset.get("bush_3d_end", 32.0))
			var bush_2d_lim := float(pset.get("bush_2d_end", 122.0))
			var fern_lim := float(pset.get("fern_3d_end", 22.0))
			var fern_2d_lim := float(pset.get("fern_2d_end", 74.0))
			var saw_midfar_2d_trees := false
			var saw_close_3d_trees := false
			var saw_close_3d_bushes := false
			var saw_midfar_2d_bushes := false
			var saw_close_3d_ferns := false
			var saw_midfar_2d_ferns := false
			for probe_xz: Vector2 in [Vector2(120.0, 40.0), Vector2(-80.0, 80.0), Vector2(180.0, -40.0)]:
				var py := float(world.call("get_faceted_terrain_height", probe_xz.x, probe_xz.y))
				saved_p.global_position = Vector3(probe_xz.x, py + 0.5, probe_xz.y)
				opt.refresh_now()
				for rec_v in forest.get("_chunk_records"):
					var rec: Dictionary = rec_v
					var cn: Node3D = rec["node"]
					var l0g: Node3D = rec["lod0_group"]
					var bbg: Node3D = rec["bb_group"]
					var fc: Vector2 = rec["center"]
					var fdx := maxf(0.0, absf(probe_xz.x - fc.x) - float(rec["half_x"]))
					var fdz := maxf(0.0, absf(probe_xz.y - fc.y) - float(rec["half_z"]))
					var fd := sqrt(fdx * fdx + fdz * fdz)
					if cn.visible:
						_assert_true(l0g.visible != bbg.visible, "ForestChunk %s must never overlap or hide both 3D & 2D billboards" % cn.name)
						if bbg.visible:
							saw_midfar_2d_trees = true
					if fd <= lod0_lim:
						saw_close_3d_trees = true
						_assert_true(cn.visible and l0g.visible and not bbg.visible, "Close ForestChunk %s (d=%.1fm) MUST render in 3D (not hidden or 2D!)" % [cn.name, fd])
					for mmi: MultiMeshInstance3D in rec["lod0"]:
						_assert_true(mmi.visibility_range_begin == 0.0 and mmi.visibility_range_end == 0.0, "Forest LOD0 %s must not use AABB-center visibility_range" % mmi.name)
					for mmi: MultiMeshInstance3D in rec["lod2"]:
						_assert_true(mmi.visibility_range_begin == 0.0 and mmi.visibility_range_end == 0.0, "Forest LOD2 %s must not use AABB-center visibility_range" % mmi.name)
				for nc_v in opt.get("_nature_chunks"):
					var nc: Dictionary = nc_v
					var nnode: Node3D = nc["node"]
					var subs: Dictionary = nc["sub_nodes"]
					var grps: Dictionary = nc["groups"]
					var ncc: Vector2 = nc["center"]
					var ndx := maxf(0.0, absf(probe_xz.x - ncc.x) - float(nc["half_x"]))
					var ndz := maxf(0.0, absf(probe_xz.y - ncc.y) - float(nc["half_z"]))
					var nd := sqrt(ndx * ndx + ndz * ndz)
					for mmi: MultiMeshInstance3D in grps.get("bush_3d", []):
						_assert_true(mmi.visibility_range_end == 0.0, "NatureChunk bush_3d must not use AABB-center visibility_range")
					for mmi: MultiMeshInstance3D in grps.get("fern_3d", []):
						_assert_true(mmi.visibility_range_end == 0.0, "NatureChunk fern_3d must not use AABB-center visibility_range")
					if nd <= bush_lim:
						saw_close_3d_bushes = true
						_assert_true(nnode.visible and (subs["bush_3d"] as Node3D).visible and not (subs["bush_2d"] as Node3D).visible, "Close bush chunk %s (d=%.1fm) MUST render in 3D!" % [nnode.name, nd])
					elif nd > bush_lim + 6.0 and nd <= bush_2d_lim:
						saw_midfar_2d_bushes = true
						_assert_true(nnode.visible and (subs["bush_2d"] as Node3D).visible and not (subs["bush_3d"] as Node3D).visible, "Mid-far bush chunk %s (d=%.1fm) MUST render as DOOM 2D sprite!" % [nnode.name, nd])
					if nd <= fern_lim:
						saw_close_3d_ferns = true
						_assert_true(nnode.visible and (subs["fern_3d"] as Node3D).visible and not (subs["fern_2d"] as Node3D).visible, "Close fern chunk %s (d=%.1fm) MUST render in 3D!" % [nnode.name, nd])
					elif nd > fern_lim + 6.0 and nd <= fern_2d_lim:
						saw_midfar_2d_ferns = true
						_assert_true(nnode.visible and (subs["fern_2d"] as Node3D).visible and not (subs["fern_3d"] as Node3D).visible, "Mid-far fern chunk %s (d=%.1fm) MUST render as DOOM 2D sprite!" % [nnode.name, nd])
			_assert_true(saw_close_3d_trees and saw_midfar_2d_trees, "Wakeshore forest must render close trees in 3D AND mid-far trees as DOOM 2D sprites (close_3d=%s midfar_2d=%s)" % [str(saw_close_3d_trees), str(saw_midfar_2d_trees)])
			_assert_true(saw_close_3d_bushes and saw_midfar_2d_bushes, "Wakeshore understory must render close bushes in 3D AND mid-far bushes as DOOM 2D sprites")
			_assert_true(saw_close_3d_ferns and saw_midfar_2d_ferns, "Wakeshore understory must render close ferns in 3D AND mid-far ferns as DOOM 2D sprites")
			saved_p.global_position = orig_pos
			opt.refresh_now()

	var floating_rocks := 0
	for col_body: StaticBody3D in [rock_col_body, talus_col_body]:
		if col_body == null:
			continue
		for ch in col_body.get_children():
			var cs := ch as CollisionShape3D
			if cs == null:
				continue
			var p := cs.transform.origin
			var sc := cs.transform.basis.get_scale().x
			var fr := sc * 1.15
			var y_min: float = float(world.call("get_faceted_terrain_height", p.x, p.z))
			for off: Vector2 in [Vector2(fr, 0.0), Vector2(-fr, 0.0), Vector2(0.0, fr), Vector2(0.0, -fr)]:
				y_min = minf(y_min, float(world.call("get_faceted_terrain_height", p.x + off.x, p.z + off.y)))
			if p.y > y_min + 0.02:
				floating_rocks += 1
	_assert_true(floating_rocks == 0, "ALL generated boulders & talus MUST sit grounded (found %d floating)" % floating_rocks)

	for r_name: String in ["Bridge_NW_LookoutA", "Bridge_South_LookoutD"]:
		var rb := world.find_child(r_name, true, false) as ModularRopeBridge
		_assert_true(rb != null and rb.find_child("BridgeCollision", true, false) != null, "Reusable ModularRopeBridge '%s' must exist" % r_name)
	_assert_true(world.find_child("Bridge_NE_LookoutB", true, false) == null, "Removed Bridge_NE_LookoutB must NOT exist in Wakeshore v3")
	var sb := world.find_child("MainlandGreatBridge_North", true, false) as ModularStoneBridge
	_assert_true(sb != null and sb.find_child("StoneBridgeBody", true, false) != null and sb.grand_monumental, "Monumental ModularStoneBridge 'MainlandGreatBridge_North' must exist with grand_monumental=true")
	# Old twin colliding spawn stone bridges MUST be replaced by one Natural Karst Rock Land-Bridge Canyon + edge fences!
	_assert_true(world.find_child("Bridge_LakeRiverCrossing_Main", true, false) == null, "Old awkward Bridge_LakeRiverCrossing_Main must be removed")
	_assert_true(world.find_child("Bridge_LakeRiverCrossing_NorthFork", true, false) == null, "Old awkward Bridge_LakeRiverCrossing_NorthFork must be removed")
	var nrb := world.find_child("NaturalRockBridge_LakesideCanyon", true, false) as ModularNaturalRockBridgeRef
	_assert_true(nrb != null and nrb.find_child("NaturalRockBridgeCollision", true, false) != null, "NaturalRockBridge_LakesideCanyon must span the central river canyon with walkable trimesh collision")
	_assert_true(nrb != null and nrb.include_fences and nrb.find_child("BridgeEdgeFences", true, false) != null, "NaturalRockBridge_LakesideCanyon must include solid wooden safety fences along both edges")
	# Verify rerouted Western Lakeside Ridge road (Mine A fork) is 100% dry & walkable!
	_assert_true(float(world.call("get_road_weight", -63.0, -75.0)) >= 0.35 and float(world.call("get_faceted_terrain_height", -63.0, -75.0)) >= 11.5, "Rerouted Western Lakeside Ridge road must stay dry and walkable above river canyon")
	# Verify North Peninsula elevation (35m+) & Mine C walkable switchback climb (35m -> 64m)!
	_assert_true(float(world.call("get_faceted_terrain_height", 34.0, -404.0)) >= 34.0, "North Great Bridgehead (34,-404) must sit on elevated North Peninsula >= 34m")
	_assert_true(float(world.call("get_faceted_terrain_height", -14.0, -374.0)) >= 33.5, "Village C (-14,-374) must sit on elevated North Peninsula >= 33.5m")
	_assert_true(float(world.call("get_faceted_terrain_height", 29.0, -378.0)) >= 33.5, "Mine B (29,-378) must sit on elevated North Peninsula >= 33.5m")
	_assert_true(float(world.call("get_faceted_terrain_height", 198.0, -364.0)) < -4.0, "Deleted Lookout B islet (198,-364) must be submerged ocean")
	_assert_true(float(world.call("get_faceted_terrain_height", -486.0, 48.0)) < -4.0, "Shortened old SW finger tip (-486,48) must be submerged ocean")
	_assert_true(float(world.call("get_faceted_terrain_height", -346.0, -12.0)) >= 12.0, "Relocated Village A (-346,-12) must sit on flat dry plateau")

	# 5. Handcrafted Lore POIs, 4 Canon Soul Shrines (#1A inside hill, #1B lakeside, #2 Village D, #3 Catacombs), Lore-Accurate Rural Housing & 30-Second Rule!
	var poi_root := world.find_child("WakeshorePOIsAndProps", true, false) as Node3D
	_assert_true(poi_root != null, "WakeshorePOIsAndProps orchestrator container must exist")
	for poi_name: String in [
		"POI_AwakeningCaveOverlook", "POI_OptionalTreasureIslet_LookoutD",
		"POI_VillageD_CentralHub", "POI_VillageE_GravekeeperHamlet",
		"POI_VillageA_SW", "POI_VillageB_NWBay", "POI_VillageC_NorthPen",
		"POI_Fort_NECoast", "POI_LookoutA_NWIslet", "POI_GreatBridgehead_North", "POI_GraveyardGateChokepoint", "POI_LookoutC_EastCape",
		"POI_HilltopAbbey_MineC", "POI_MineA_NW", "POI_MineB_NorthPen", "POI_MineD_SE",
		"POI_RuinedTemple_HiddenChapel", "POI_SeaCave_SmugglerLanding",
		"RoadsideVignettes", "WildernessDiscoveries", "CrossroadsSignposts", "IslandSafetyFences",
	]:
		_assert_true(poi_root != null and poi_root.get_node_or_null(poi_name) != null, "Missing orchestrated world group: %s" % poi_name)
	_assert_true(poi_root != null and poi_root.get_node_or_null("POI_LookoutB_GreatBridge") == null, "Removed POI_LookoutB_GreatBridge must NOT exist")

	# Verify expanded Crossroads Signposts at road forks & Habitable-Island Safety Fences!
	var sp_root := poi_root.get_node_or_null("CrossroadsSignposts") if poi_root != null else null
	_assert_true(sp_root != null and sp_root.get_child_count() >= 12, "Expected >= 12 branching-road CrossroadsSignposts across Wakeshore (got %d)" % (sp_root.get_child_count() if sp_root else 0))
	var fn_root := poi_root.get_node_or_null("IslandSafetyFences") if poi_root != null else null
	var total_safety_fences := 0
	if fn_root != null:
		for fc in fn_root.get_children():
			for fch in fc.get_children():
				if fch is MultiMeshInstance3D and (fch as MultiMeshInstance3D).multimesh != null:
					total_safety_fences += (fch as MultiMeshInstance3D).multimesh.instance_count
	print("Habitable-island safety fences placed: %d segments across %d clusters | Crossroads signposts: %d" % [total_safety_fences, fn_root.get_child_count() if fn_root else 0, sp_root.get_child_count() if sp_root else 0])
	_assert_true(total_safety_fences >= 120, "Habitable Wakeshore must place >= 120 cliff/water safety fence segments (got %d)" % total_safety_fences)

	# Strictly 2 canon Soul Shrines across playable Wakeshore: Village D (Player's FIRST Shrine!) & Pre-Boss Catacombs Sanctum!
	_assert_true(world.find_child("SoulShrine_1B_LakesideOverlook", true, false) == null, "SoulShrine_1B_LakesideOverlook must be removed so Village D holds the player's FIRST Soul Shrine")
	_assert_true(world.find_child("LakesideStoneStatue", true, false) != null, "Area 2 Lakeside must feature the weathered LakesideStoneStatue landmark")
	for sh_name: String in ["SoulShrine_2_VillageCrossroads", "Shrine3_PreBossSanctum"]:
		_assert_true(world.find_child(sh_name, true, false) != null, "Missing canon Wakeshore SoulShrine: %s" % sh_name)
	_assert_true(world.find_child("SoulShrine_3_AbbeyThreshold", true, false) == null, "Duplicate exterior Abbey shrine must NOT spawn when Catacombs Shrine #3 is active")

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

	# Automated 30-Second World Density Audit
	var ft_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/terrain/wakeshore_features.png"))
	var beats: Array = world.call("get_world_beats")
	_assert_true(beats.size() >= 45, "Expected rich 30-Second Rule beat coverage (got %d)" % beats.size())
	var max_road_beat_dist := 0.0
	var worst_road_pt := Vector2.ZERO
	if ft_img != null and not beats.is_empty():
		ft_img.convert(Image.FORMAT_RGBA8)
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
	_assert_true(max_road_beat_dist <= 85.0, "30-Second Rule VIOLATION on roads: %.1fm at %s" % [max_road_beat_dist, str(worst_road_pt)])
	_assert_true(max_wild_beat_dist <= 96.0, "30-Second Rule VIOLATION on wilderness: %.1fm at %s" % [max_wild_beat_dist, str(worst_wild_pt)])

	# 6. Ground Contact Shadows & Registered Bridge Stream Centers
	if player != null:
		# Verify ChunkedForestLOD builds baked PSX Ground Contact Shadows for nearby 3D trees!
		var tree_sh := world.find_child("LOD0_TreeShadows", true, false) as MultiMeshInstance3D
		_assert_true(tree_sh != null and tree_sh.multimesh != null and tree_sh.multimesh.instance_count > 0, "ChunkedForestLOD must build LOD0_TreeShadows ground contact shadow MultiMesh")

		var spawn_opt := world.find_child("WorldStreamOptimizer", true, false)
		if spawn_opt != null:
			var pois_arr: Array = spawn_opt.get("_poi_entries")
			for br_check: Array in [
				["Bridge_South_LookoutD", Vector2(177.0, 256.0)],
				["Bridge_NW_LookoutA", Vector2(-538.0, -317.5)],
				["MainlandGreatBridge_North", Vector2(34.0, -484.0)],
				["NaturalRockBridge_LakesideCanyon", Vector2(-27.0, -61.0)],
			]:
				var found_br := false
				for pe_v in pois_arr:
					var pe: Dictionary = pe_v
					if pe["node"] != null and (pe["node"] as Node).name == str(br_check[0]):
						found_br = true
						var d_err := (pe["center"] as Vector2).distance_to(br_check[1] as Vector2)
						_assert_true(d_err < 14.0, "%s registered stream center %s must match true world midpoint %s (err=%.1fm)" % [str(br_check[0]), str(pe["center"]), str(br_check[1]), d_err])
						break
				_assert_true(found_br, "%s must be registered in WorldStreamOptimizer" % str(br_check[0]))

	# 7. ZONE B — Unlit Soul Shrines, Projected Kangal Guide Dog, 2 Road Mini-Hordes, Hollowed Ghouls, Shrine #2 -> Old Man Reveal, Dead Crop Field, Hidden Cellar & Conjure Dog!
	var qsys: QuestSystem = player.get("quests") as QuestSystem
	_assert_true(qsys != null and qsys.tracked_quest_id == "wakeshore_main", "Wakeshore must replace Sandbox Gym Proving Grounds quest with wakeshore_main")
	if qsys != null:
		var hud_q: Dictionary = qsys.get_hud_tracker_data()
		_assert_true(str(hud_q.get("title", "")) == "Beyond the Withered Isle", "HUD quest tracker must show Beyond the Withered Isle (got '%s')" % str(hud_q.get("title", "")))

	# Verify Grim (Conjured Kangal) & 2 Natural Single-Category Forest Encounters (NEVER mixed species!) + Graveyard Ghouls!
	var guide_dog := world.find_child("WakeshoreGuideKangal", true, false) as GuideDogNPC
	_assert_true(guide_dog != null and guide_dog.state == "waking", "Grim must be awake ('waking') after Eterna emerges from Spawn Cave")
	for hm_name: String in ["RoadEncounter1_Ghoul1", "RoadEncounter1_Ghoul2", "RoadEncounter2_Hound1", "RoadEncounter2_Hound2"]:
		_assert_true(world.find_child(hm_name, true, false) != null, "Missing Area 2 natural forest encounter mob: %s" % hm_name)
	_assert_true(world.find_child("RoadHorde1_Hound", true, false) == null and world.find_child("RoadHorde2_Ghoul1", true, false) == null, "Area 2 forest encounters MUST NEVER mix unrelated mob types")
	var passive_ghoul := world.find_child("GraveyardGhoul_VillageE_1", true, false)
	var frenzied_ghoul := world.find_child("GraveyardFrenziedGhoul_1", true, false)
	_assert_true(passive_ghoul != null and bool(passive_ghoul.get("provoke_only")) and not bool(passive_ghoul.get("aggressive_shard_variant")), "Standard Hollowed Ghoul must be passive until provoked")
	_assert_true(frenzied_ghoul != null and not bool(frenzied_ghoul.get("provoke_only")) and bool(frenzied_ghoul.get("aggressive_shard_variant")), "Frenzied Hollowed Ghoul must be aggressive shard-eyed variant")
	if guide_dog != null:
		world.call("_on_dialogue_action_requested", "dog_begin_escort", guide_dog)
		_assert_true(guide_dog.state == "running" and WorldStateBankRef.has_world_event("wakeshore_dog_met"), "Grim symbol dialogue action must begin Follow Grim forest escort")

	# Verify Barren Dead Crop Field & Central Wakeshore Village lootables!
	_assert_true(world.find_child("KeeperDeadCropField", true, false) != null, "Neglected dead farm plot (KeeperDeadCropField) must exist in Central Wakeshore Village")
	_assert_true(world.find_child("VillageD_SquareSupplyChest", true, false) != null, "VillageD_SquareSupplyChest must exist in Central Wakeshore Village")
	var pouch_pk := world.find_child("VillageD_AbandonedPouch", true, false) as UniversalItemPickup
	_assert_true(pouch_pk != null, "VillageD_AbandonedPouch must rest in Central Wakeshore Village")
	var has_outline := false
	var has_cone := false
	if pouch_pk != null:
		for m_ch in pouch_pk.find_children("*", "MeshInstance3D", true, false):
			var mi := m_ch as MeshInstance3D
			if mi.material_overlay is ShaderMaterial and (mi.material_overlay as ShaderMaterial).shader == PsxInteractOutline.OUTLINE_SHADER:
				has_outline = true
			if mi.name == "GlintBeacon" or mi.mesh is PrismMesh:
				has_cone = true
	_assert_true(has_outline and not has_cone, "UniversalItemPickup must use glowing breathing PsxInteractOutline shader overlay (not floating PrismMesh cone!)")

	# Verify Village Soul Shrine (Player's FIRST Shrine!) starts UNLIT & Old Man Halvard stays hidden until imbued!
	var sh2 := world.find_child("SoulShrine_2_VillageCrossroads", true, false)
	var sh2_plume := world.find_child("Shrine2BeaconPlume", true, false) as Node3D
	_assert_true(sh2 != null and not bool(sh2.get("is_kindled")), "Central Wakeshore Village Soul Shrine must start unlit by default")
	_assert_true(sh2_plume != null and not sh2_plume.visible, "Shrine2BeaconPlume must stay hidden while Village Soul Shrine is unlit")

	var keeper := world.find_child("TheIslandKeeper", true, false) as Node3D
	_assert_true(keeper != null and str(keeper.get("npc_name")) == "Old Man Halvard", "Village NPC must be named Old Man Halvard")
	_assert_true(keeper != null and not keeper.visible and not keeper.is_in_group("interactable"), "Old Man Halvard must stay hidden until Eterna imbues the Village Soul Shrine")

	# 1st interact imbues Village Soul Shrine -> plays interact anim ("imbuing"), displays SHRINE IMBUED, reveals Halvard & jumps straight into dialogue!
	if sh2 != null:
		sh2.call("interact", player)
		await physics_frame
		_assert_true(bool(sh2.get("is_kindled")), "1st interact on Central Wakeshore Village Soul Shrine must imbue it")
		_assert_true(str(player.get("_shrine_phase")) == "imbuing", "Imbuing Soul Shrine must play player interact animation ('imbuing' phase)")
		_assert_true(sh2_plume != null and sh2_plume.visible, "Imbuing Village Soul Shrine must ignite Shrine2BeaconPlume")
		_assert_true(WorldStateBankRef.has_world_event("wakeshore_village_shrine_kindled"), "Imbuing Village Soul Shrine must persist wakeshore_village_shrine_kindled")
		_assert_true(keeper != null and keeper.visible and keeper.is_in_group("interactable"), "Imbuing Village Soul Shrine must reveal Old Man Halvard")
		# Advance remaining imbue ticks (36 ticks total) -> MUST automatically cut straight into Old Man Halvard dialogue!
		for _t in range(38):
			await physics_frame
		var halvard_dlg := player.get_node_or_null("DialogueUI")
		_assert_true(bool(player.get("_in_dialogue")) and halvard_dlg != null and bool(halvard_dlg.get("is_open")), "Finishing SHRINE IMBUED animation must immediately cut into dialogue with Old Man Halvard")
		if halvard_dlg != null and bool(halvard_dlg.get("is_open")) and halvard_dlg.has_method("close_dialogue"):
			halvard_dlg.call("close_dialogue")
	if keeper != null:
		_assert_true(Vector2(keeper.global_position.x, keeper.global_position.z).distance_to(Vector2(223.6, -64.6)) < 5.5, "Old Man Halvard must step out into Central Wakeshore Village square (got %s)" % str(keeper.global_position))
		_assert_true(bool(keeper.get("enable_voice_grunts")), "Old Man Halvard must enable PS1 non-VO voice grunts")
		_assert_true(is_equal_approx(float(keeper.get("voice_pitch_hz")), 114.0), "Old Man Halvard voice_pitch_hz must be 114.0")
		var dtree: Dictionary = keeper.get("dialogue_tree")
		for req_node: String in ["start", "forty_five_years", "who_are_you", "what_happened", "the_door", "pure_soul", "bridge_seal", "hand_over_book"]:
			_assert_true(dtree.has(req_node), "Old Man Halvard Area 3 dialogue tree missing node: %s" % req_node)
		_assert_true(str(dtree.get("bridge_seal", {}).get("hold_item", "")) == "spellbook_conjure_light", "Halvard bridge_seal must hold spellbook_conjure_light")
		_assert_true(str(dtree.get("hand_over_book", {}).get("hand_item", "")) == "spellbook_conjure_light", "Halvard hand_over_book must hand off spellbook_conjure_light")
	world.call("_on_dialogue_action_requested", "give_halvard_survival_kit", keeper)
	_assert_true(WorldStateBankRef.has_world_event("wakeshore_conjure_book_given") and WorldStateBankRef.has_world_event("wakeshore_halvard_kit_given"), "Halvard survival kit action must persist gift flags")
	var inv: InventorySystem = player.get("inventory")
	_assert_true(inv != null and inv.gear_items.has("rusted_broadsword") and inv.equipped["main_hand"] == "rusted_broadsword", "Halvard survival kit must gift and equip Rusted Broadsword")
	_assert_true(inv != null and inv.gear_items.has("homespun_shirt") and inv.gear_items.has("homespun_trousers") and inv.gear_items.has("drifter_boots"), "Halvard survival kit must gift minor starter clothing & boots")
	_assert_true(inv != null and inv.get_item_count("crimson_vial") >= 3 and inv.get_item_count("arcane_draught") >= 2, "Halvard survival kit must gift survival potions")
	_assert_true(inv != null and inv.get_item_count("tome_conjure_light") == 1, "Halvard survival kit must add tome_conjure_light to inventory")
	world.call("_on_player_spell_cast", "conjure_light")
	_assert_true(WorldStateBankRef.has_world_event("wakeshore_conjure_practiced"), "Casting Conjure Light must persist wakeshore_conjure_practiced")

	# Verify PauseMenuUI centered layout & AreaTitleOverlay weathered parchment texture!
	var pause_ui := player.get_node_or_null("PauseMenuUI")
	if pause_ui != null:
		var p_rc := pause_ui.get("root_control") as Control
		var hboxes := p_rc.find_children("*", "HBoxContainer", true, false) if p_rc != null else []
		var centered_hb := false
		for hb in hboxes:
			if hb is HBoxContainer and (hb as HBoxContainer).alignment == BoxContainer.ALIGNMENT_CENTER:
				centered_hb = true
				break
		_assert_true(centered_hb, "PauseMenuUI (ESC/Options) must be centered horizontally on screen")
	var area_ov := world.find_child("AreaTitleOverlay", true, false) as AreaTitleOverlay
	_assert_true(area_ov != null and FileAccess.file_exists("res://assets/ui/parchment_note.png"), "Weathered parchment_note.png texture must exist for lore popups")

	# Secret Underground Cellar Basement beneath Old Shepherd's Cottage -> Wither Lantern Easter Egg!
	var cellar_entry := world.find_child("KeeperCellarEntryPortal", true, false) as AreaTransitionPortalRef
	var cellar_exit := world.find_child("KeeperCellarExitPortal", true, false) as AreaTransitionPortalRef
	var cellar_atmo := world.find_child("KeeperCellarAtmosphere", true, false) as DungeonAtmosphereZone
	var lantern_pk := world.find_child("WakeshoreWitherLanternGrimoire", true, false) as UniversalItemPickup
	_assert_true(cellar_entry != null and cellar_exit != null and cellar_atmo != null, "Old Shepherd's hidden underground cellar portals & atmosphere must exist")
	_assert_true(lantern_pk != null, "Secret WakeshoreWitherLanternGrimoire must rest inside Old Shepherd's hidden cellar")
	if cellar_entry != null and cellar_exit != null and cellar_atmo != null and lantern_pk != null:
		cellar_entry.interact(player)
		await physics_frame
		await physics_frame
		_assert_true(player.global_position.y < -100.0 and cellar_atmo.contains_point(player.global_position), "Descending into Old Shepherd's Cellar must place player cleanly inside underground cellar volume")
		_assert_true(player.get("_is_dead") != true, "Exploring Old Shepherd's Cellar must NEVER trigger ocean instant-death")
		lantern_pk.interact(player)
		await physics_frame
		_assert_true(inv != null and inv.has_spell("wither_lantern"), "Picking up WakeshoreWitherLanternGrimoire must teach wither_lantern spell")
		cellar_exit.interact(player)
		await physics_frame
		_assert_true(player.global_position.y > 20.0 and not cellar_atmo.is_player_inside, "Ascending from Old Shepherd's Cellar must return player cleanly to cottage interior")

	# Verify 5 readable lore notes (3 overworld + 1 Catacombs Room 1 + 1 Cellar confession) & quest progress!
	for note_name: String in ["LoreNote_VillageE_Evacuation", "LoreNote_VillageD_ShepherdWarning", "LoreNote_Fort_WatchLog", "LoreNote_CatacombDigLedger", "LoreNote_KeeperCellarJournal"]:
		_assert_true(world.find_child(note_name, true, false) is LoreNotePickup, "Missing readable LoreNotePickup: %s" % note_name)
	var note_ve := world.find_child("LoreNote_VillageE_Evacuation", true, false) as LoreNotePickup
	if note_ve != null and qsys != null:
		note_ve.interact(player)
		var q_chron: Dictionary = qsys.get_quest("wakeshore_chronicles")
		_assert_true(int(q_chron.get("objectives", [{}])[0].get("current", 0)) >= 1, "Reading a Wakeshore lore note must progress Echoes of Wakeshore quest")

	# Verify All Exploration POIs have interactive chests/guardians (including Lookout D Optional Treasure Islet!)
	for chest_name: String in [
		"LookoutDTreasureChest", "FortGarrisonChest", "LookoutASupplyChest", "LookoutCSupplyChest",
		"VillageAChest", "VillageBChest", "MineAQuarryChest",
		"MineBQuarryChest", "MineDQuarryChest", "SeaCaveSmugglerChest",
	]:
		_assert_true(world.find_child(chest_name, true, false) != null, "Missing POI exploration chest: %s" % chest_name)
	for guard_name: String in ["LookoutAHound", "LookoutCWraith", "MineBHound", "SeaCaveWraith", "VillageBWraithWarden"]:
		_assert_true(world.find_child(guard_name, true, false) != null, "Missing POI territory guardian: %s" % guard_name)

	# Verify Graveyard Key in Village B -> Locked Iron Graveyard Gate below Mine D (262, 106)!
	var gy_key_pk := world.find_child("WakeshoreGraveyardKey", true, false) as UniversalItemPickup
	var gy_gate_lock := world.find_child("GraveyardGateLockObject", true, false) as WorldStateObject
	var gy_gate_open := world.find_child("GraveyardGateOpenVisual", true, false) as Node3D
	_assert_true(gy_key_pk != null and gy_key_pk.grounded_rest, "WakeshoreGraveyardKey must rest grounded in Village B")
	_assert_true(gy_gate_lock != null and gy_gate_lock.required_item_id == "graveyard_key", "GraveyardGateLockObject must lock Southern Graveyard behind graveyard_key")
	_assert_true(gy_gate_open != null and not gy_gate_open.visible, "GraveyardGateOpenVisual must start hidden while gate is locked")
	if gy_key_pk != null and gy_gate_lock != null and inv != null:
		gy_gate_lock.interact(player)
		_assert_true(not gy_gate_lock.is_activated, "GraveyardGateLockObject must stay locked before player collects graveyard_key")
		gy_key_pk.interact(player)
		await physics_frame
		_assert_true(inv.get_item_count("graveyard_key") >= 1, "Picking up WakeshoreGraveyardKey must add graveyard_key to inventory")
		gy_gate_lock.interact(player)
		await physics_frame
		_assert_true(gy_gate_lock.is_activated and WorldStateBankRef.has_world_event("wakeshore_graveyard_unlocked"), "Unlocking GraveyardGateLockObject with graveyard_key must open Southern Graveyard")
		_assert_true(gy_gate_open != null and gy_gate_open.visible, "Unlocking GraveyardGateLockObject must reveal GraveyardGateOpenVisual")

	# Verify territory aggro, fodder stumble quirk & EMPTY Grand Ruined Chapel -> Wraith Ambush on sword pickup!
	var h1 := world.find_child("StormwakeHound_1", true, false)
	var vh := world.find_child("VillageAHound", true, false)
	var ah := world.find_child("AwakeningIsletHound", true, false)
	_assert_true(h1 != null and bool(h1.get("can_stumble_fodder")) and bool(h1.get("use_territory_aggro")), "StormwakeHound_1 must use territory aggro & fodder stumble")
	_assert_true(vh != null and bool(vh.get("use_territory_aggro")) and bool(vh.get("can_stumble_fodder")), "VillageAHound must use territory aggro & fodder stumble")
	_assert_true(ah != null and bool(ah.get("use_territory_aggro")) and bool(ah.get("can_stumble_fodder")), "AwakeningIsletHound must exist near South Rope Bridge")
	_assert_true(world.find_child("DormantChurchWraith", true, false) == null, "Grand Ruined Chapel must start EMPTY (no pre-spawned wraith)")
	_assert_true(world.find_child("ChapelAmbushWraith_1", true, false) == null and world.find_child("ChapelAmbushWraith_2", true, false) == null, "Chapel ambush wraiths must NOT spawn before Ancient Steel Sword is lifted")

	var ancient_pk := world.find_child("WakeshoreAncientSteelSword", true, false) as UniversalItemPickup
	_assert_true(ancient_pk != null and ancient_pk.grounded_rest, "WakeshoreAncientSteelSword must rest grounded on Grand Ruined Chapel High Altar")
	if ancient_pk != null:
		ancient_pk.interact(player)
		await physics_frame
		_assert_true(world.find_child("ChapelAmbushWraith_1", true, false) != null, "Lifting Ancient Steel Sword must spawn ChapelAmbushWraith_1")
		_assert_true(world.find_child("ChapelAmbushWraith_2", true, false) != null, "Lifting Ancient Steel Sword must spawn ChapelAmbushWraith_2")
		_assert_true(WorldStateBankRef.is_object_activated("wakeshore_ancient_steel_sword"), "Picked up Ancient Steel Sword must persist to WorldStateBank")

	# 8. ZONE C — Non-Euclidean Hilltop Abbey <-> Subterranean Catacombs, Shard Golem & Shortcut Exit!
	var entry_portal := world.find_child("AbbeyCatacombsEntryPortal", true, false) as AreaTransitionPortalRef
	var return_portal := world.find_child("CatacombsReturnPortal", true, false) as AreaTransitionPortalRef
	var shortcut_portal := world.find_child("CatacombsShortcutExitPortal", true, false) as AreaTransitionPortalRef
	var atmo := world.find_child("WakeshoreCatacombsAtmosphere", true, false) as DungeonAtmosphereZone
	var fog_gate := world.find_child("BossEmeraldFogGate", true, false) as DungeonBossFogGate
	var shard_boss := world.find_child("WakeshoreBoss_ShardGolem", true, false) as Node3D
	_assert_true(entry_portal != null and entry_portal.is_in_group("interactable"), "AbbeyCatacombsEntryPortal must exist in 'interactable' group")
	_assert_true(return_portal != null and return_portal.is_in_group("interactable"), "CatacombsReturnPortal must exist in 'interactable' group")
	_assert_true(shortcut_portal != null and shortcut_portal.is_in_group("interactable"), "CatacombsShortcutExitPortal must exist in 'interactable' group")
	_assert_true(atmo != null, "WakeshoreCatacombsAtmosphere must exist inside underground Catacombs")
	_assert_true(fog_gate != null, "BossEmeraldFogGate must exist outside Shard Golem arena")
	_assert_true(shard_boss != null, "WakeshoreBoss_ShardGolem must exist inside Room 5 Dome")
	_assert_true(world.find_child("DungeonFireballSpellTome", true, false) != null, "Fireball spell tome must exist inside Catacombs Room 2 alcove")
	_assert_true(world.find_child("CatacombSanctumKeyPickup", true, false) != null, "Sanctum Key must exist inside Catacombs Room 3 quarry")
	_assert_true(world.find_child("PuzzleB_SanctumSymbolLock", true, false) != null, "4-God Pantheon Symbol Lock must exist in Catacombs Room 4")

	# Descend into Catacombs through Hilltop Abbey doorway portal!
	if entry_portal != null and atmo != null:
		entry_portal.interact(player)
		await physics_frame
		await physics_frame
		await physics_frame
		_assert_true(player.global_position.y < -100.0, "AbbeyCatacombsEntryPortal must teleport player cleanly underground into Catacombs (got y=%.2f)" % player.global_position.y)
		_assert_true(atmo.contains_point(player.global_position) and atmo.is_player_inside, "DungeonAtmosphereZone must detect player inside offset underground Catacombs")
		_assert_true(player.get("_is_dead") != true, "Exploring underground Catacombs must NEVER trigger ocean instant-death!")
		if opt != null:
			_assert_true(opt.get_active_zone() == "catacombs", "Entering Catacombs must switch WorldStreamOptimizer zone to catacombs")
			var tc_root := world.find_child("TerrainChunks", true, false) as Node3D
			_assert_true(tc_root != null and not tc_root.visible and tc_root.process_mode == Node.PROCESS_MODE_DISABLED, "Overworld TerrainChunks must freeze & hide while inside Catacombs")

	# Verify post-boss shortcut stays locked until Shard Golem falls, then unlocks + grants golem_heart!
	if shortcut_portal != null:
		var pre_pos := player.global_position
		shortcut_portal.interact(player)
		_assert_true(player.global_position.distance_to(pre_pos) < 0.25, "CatacombsShortcutExitPortal must stay locked before Shard Golem is defeated")

	world.call("_on_shard_golem_defeated", shard_boss)
	await physics_frame
	_assert_true(WorldStateBankRef.has_world_event("wakeshore_shard_golem_defeated"), "Defeating Shard Golem must persist wakeshore_shard_golem_defeated")
	_assert_true(inv != null and inv.get_item_count("golem_heart") == 1, "Defeating Shard Golem must grant golem_heart")
	if keeper != null:
		var post_tree: Dictionary = keeper.get("dialogue_tree")
		_assert_true(post_tree.has("testament"), "TheIslandKeeper dialogue must advance to post-Shard Golem testament")
		_assert_true(str(post_tree.get("testament", {}).get("action", "")) == "give_conjure_dog_book", "Old Man farewell testament must grant Book of Conjure Dog")
	# Test Old Man gifting Book of Conjure Dog + learning & casting Conjure Dog to summon ConjuredDog!
	world.call("_on_dialogue_action_requested", "give_conjure_dog_book", keeper)
	_assert_true(WorldStateBankRef.has_world_event("wakeshore_conjure_dog_book_given"), "Farewell action must persist wakeshore_conjure_dog_book_given")
	_assert_true(inv != null and inv.get_item_count("tome_conjure_dog") >= 1, "Farewell gift must add tome_conjure_dog to inventory")
	if inv != null:
		inv.learn_spell("conjure_dog", true)
		_assert_true(inv.has_spell("conjure_dog"), "Reading tome_conjure_dog must teach conjure_dog spell")
		var dog_spell: Dictionary = inv.get_active_spell()
		var cast_res := SpellSystem.execute_spell(player, dog_spell, 1.0, 1.0)
		_assert_true(str(cast_res.get("type", "")) == "conjure_dog" and cast_res.get("node", null) is ConjuredDog, "Casting conjure_dog must summon spectral ConjuredDog companion")
		var c_dog := cast_res.get("node", null) as Node
		if c_dog != null:
			c_dog.queue_free()

	if shortcut_portal != null and atmo != null:
		shortcut_portal.interact(player)
		await physics_frame
		_assert_true(player.global_position.y > 10.0, "Post-boss CatacombsShortcutExitPortal must return player cleanly to overworld highland trail (got y=%.2f)" % player.global_position.y)
		_assert_true(not atmo.is_player_inside, "Exiting Catacombs shortcut must restore outdoor atmosphere")
		await physics_frame
		if gbubble != null:
			_assert_true(gbubble.get_active_blade_count() >= 2000, "DynamicGrassBubble must populate dense lush grass (>=2000 blades) on mainland highland plateau (got %d)" % gbubble.get_active_blade_count())

	# 9. ZONE D — Great Bridge Emerald Seal, Old Man Vanish + Lootable Gear & Chapter I Complete Handover!
	var seal := world.find_child("MainlandBridgeSealObject", true, false) as WorldStateObject
	var gate := world.find_child("PlateauOneWayShortcutGate", true, false) as WorldStateObject
	var ladder := world.find_child("PlateauCliffShortcutLadder", true, false) as ShortcutDropLadder
	_assert_true(seal != null and seal.required_item_id == "golem_heart", "MainlandBridgeSealObject must gate Great Bridge on golem_heart")
	_assert_true(gate != null and gate.one_way_side_local_z > 0.0, "PlateauOneWayShortcutGate must enforce one-way side")
	_assert_true(ladder != null and not ladder.is_dropped and ladder.segment_count == 7, "PlateauCliffShortcutLadder must spawn coiled with 7 segments")

	if seal != null:
		seal.interact(player)
		await physics_frame
		_assert_true(seal.is_activated and WorldStateBankRef.has_world_event("wakeshore_bridge_unsealed"), "Unsealing Great Bridge must persist wakeshore_bridge_unsealed")
		# PIVOT NOTE: Old Man Halvard is cursed to Wakeshore (semi-undead) — skipping his optional Graveyard quest leaves him waiting on Wakeshore so players can return later!
		_assert_true(not WorldStateBankRef.has_world_event("wakeshore_keeper_vanished"), "Unsealing Great Bridge must NOT auto-vanish Halvard before his optional liberation quest")
		_assert_true(keeper != null and keeper.visible and keeper.is_in_group("interactable"), "Old Man Halvard must remain waiting on Wakeshore if optional quest is skipped")

	# Push halfway across elevated MainlandGreatBridge_North (X=34, Y=36.5, Z=-482) -> CHAPTER I COMPLETE Storm Handover!
	player.global_position = Vector3(34.0, 36.5, -482.0)
	await physics_frame
	await physics_frame
	_assert_true(WorldStateBankRef.has_world_event("wakeshore_chapter1_complete"), "Crossing unsealed North Great Bridge into storm must trigger CHAPTER I COMPLETE")
	if qsys != null:
		_assert_true(bool(qsys.get_quest("wakeshore_main").get("completed", false)), "Completing Chapter I bridge handover must complete wakeshore_main quest")
		_assert_true(bool(qsys.get_quest("wakeshore_chapel").get("completed", false)), "Claiming Ancient Steel Sword must complete wakeshore_chapel quest")

	if ladder:
		player.global_position = ladder.global_position + Vector3(0.0, 0.1, -0.8)
		ladder.interact(player)
		_assert_true(ladder.is_dropped and WorldStateBankRef.is_object_activated("wakeshore_plateau_cliff_ladder"), "Kicking down PlateauCliffShortcutLadder must persist to WorldStateBank")

	# Verify Gara Small-Open-World additions: 4 rising PSX beacon plumes (Shrine 1B removed!), Abbey shortcut ladder & Mental-Map District Discovery!
	for plume_name: String in [
		"KeeperChimneySmokePlume", "Shrine2BeaconPlume",
		"AbbeySummitBeaconPlume", "ChapelMistBeaconPlume",
	]:
		var pl := world.find_child(plume_name, true, false) as PsxBeaconPlume
		_assert_true(pl != null and pl.find_child("BeaconPlumeMMI", true, false) is MultiMeshInstance3D, "Missing 1-draw-call PsxBeaconPlume landmark cue: %s" % plume_name)
	_assert_true(world.find_child("Shrine1BBeaconPlume", true, false) == null, "Shrine1BBeaconPlume must be removed alongside SoulShrine_1B")

	var abbey_lad := world.find_child("AbbeyRidgeShortcutLadder", true, false) as ShortcutDropLadder
	_assert_true(abbey_lad != null and not abbey_lad.is_dropped and abbey_lad.segment_count == 8, "AbbeyRidgeShortcutLadder must exist coiled with 8 segments")
	_assert_true(world.find_child("SouthQuarryShortcutLadder", true, false) == null, "SouthQuarryShortcutLadder must be removed so players cannot bypass GraveyardGateLockObject")

	# Test Mental-Map District Discovery: stepping into Grand Ruined Chapel updates district name & persists in WorldStateBank
	player.global_position = Vector3(-14.0, 15.0, 195.0)
	world.call("_update_mental_map_district", player)
	_assert_true(str(world.call("get_current_district_name")) == "GRAND RUINED CHAPEL", "Entering Ruined Temple must update Mental-Map district to GRAND RUINED CHAPEL (got %s)" % str(world.call("get_current_district_name")))
	_assert_true(WorldStateBankRef.has_world_event("wakeshore_discovered_ruined_temple_south"), "First visit to Sunken Chapel must persist wakeshore_discovered_ruined_temple_south")
	_assert_true(int(world.call("get_discovered_landmark_count")) >= 2, "Discovered landmark counter must track discovered Wakeshore districts")

	# Verify ALL 20 Enterable Houses contain door-gated interior discoveries (Loot Chests, Pickups & Lore Books)!
	var house_list: Array[PsxHouseProp] = []
	var h_stack: Array[Node] = []
	if poi_root != null:
		h_stack.append(poi_root)
	while not h_stack.is_empty():
		var hcur: Node = h_stack.pop_back()
		if hcur is PsxHouseProp:
			house_list.append(hcur as PsxHouseProp)
		for hch in hcur.get_children():
			h_stack.append(hch)
	_assert_true(house_list.size() >= 18, "Expected >= 18 enterable houses across Wakeshore (got %d)" % house_list.size())
	var populated_houses := 0
	var house_books := 0
	var house_chests := 0
	var house_pickups := 0
	var abandoned_indoor_lights := 0
	var sample_book_house: PsxHouseProp = null
	var sample_book: LoreNotePickup = null
	var sample_chest_house: PsxHouseProp = null
	var sample_chest: ModularTreasureChest = null
	for hp in house_list:
		var intr := hp.get_interior_root()
		_assert_true(intr != null, "House %s missing Interior root" % hp.name)
		if intr == null:
			continue
		var has_disc := false
		for ich in intr.get_children():
			if ich is LoreNotePickup:
				var ln := ich as LoreNotePickup
				house_books += 1
				has_disc = true
				_assert_true(ln.visual_style in ["book", "journal", "ledger"], "House lore device %s must use book/journal/ledger style (got %s)" % [ln.name, ln.visual_style])
				if sample_book == null:
					sample_book_house = hp
					sample_book = ln
			elif ich is ModularTreasureChest:
				house_chests += 1
				has_disc = true
				if sample_chest == null:
					sample_chest_house = hp
					sample_chest = ich as ModularTreasureChest
			elif ich is UniversalItemPickup:
				house_pickups += 1
				has_disc = true
		if has_disc:
			populated_houses += 1
		if hp.occupancy_state == "abandoned":
			for lt in intr.find_children("*", "OmniLight3D", true, false):
				abandoned_indoor_lights += 1
	_assert_true(populated_houses == house_list.size(), "EVERY enterable house on Wakeshore must hold loot or a lore book (%d/%d populated)" % [populated_houses, house_list.size()])
	_assert_true(house_books >= 10, "Wakeshore houses must contain >= 10 readable lore books/journals/ledgers (got %d)" % house_books)
	_assert_true(house_chests >= 10, "Wakeshore houses must contain >= 10 openable interior chests (got %d)" % house_chests)
	_assert_true(house_pickups >= 10, "Wakeshore houses must contain >= 10 tabletop/floor loot pickups (got %d)" % house_pickups)
	_assert_true(abandoned_indoor_lights == 0, "Abandoned house interiors must add ZERO OmniLight3D nodes (found %d)" % abandoned_indoor_lights)

	# Verify Door-Gated Interior Culling + Reading a House Book -> Journal Lore Codex + Opening a House Chest!
	if sample_book_house != null and sample_book != null:
		# Move player near the house first so parent POI isn't radius-culled
		player.global_position = sample_book_house.global_position + Vector3(0.0, 0.5, 4.0)
		if opt != null:
			opt.refresh_now()
		_assert_true(not sample_book.is_visible_in_tree(), "House lore book must stay culled/invisible while exterior door is closed")
		var b_doors := sample_book_house.get_exterior_doors()
		_assert_true(not b_doors.is_empty(), "Sample book house must have exterior door")
		b_doors[0].call("interact", player)
		_assert_true(sample_book.is_visible_in_tree(), "Opening house door must immediately reveal interior lore book")
		sample_book.interact(player)
		_assert_true(sample_book.has_been_read, "Interacting with house book must mark has_been_read = true")
		_assert_true(WorldStateBankRef.is_object_activated("lore_read_" + sample_book.note_id), "Reading house book must persist lore_read_* in WorldStateBank")
		_assert_true(qsys != null and not qsys.get_lore_entry(sample_book.note_id).is_empty(), "Reading house book must record entry into QuestSystem Journal Lore Codex")
		var overlay_n := world.find_child("AreaTitleOverlay", true, false) as AreaTitleOverlay
		if overlay_n != null and overlay_n.is_note_open():
			overlay_n.close_lore_note()

	if sample_chest_house != null and sample_chest != null:
		player.global_position = sample_chest_house.global_position + Vector3(0.0, 0.5, 4.0)
		if opt != null:
			opt.refresh_now()
		var c_doors := sample_chest_house.get_exterior_doors()
		if not c_doors.is_empty() and not sample_chest_house.is_interior_rendered():
			c_doors[0].call("interact", player)
		_assert_true(sample_chest.is_visible_in_tree() and not sample_chest.is_open, "House chest must be visible and unopened once door opens")
		var coins_before := int(inv.coins) if inv != null else 0
		sample_chest.interact(player)
		_assert_true(sample_chest.is_open and WorldStateBankRef.is_object_activated(sample_chest.state_key), "Opening house chest must persist state_key in WorldStateBank")
		_assert_true(inv == null or int(inv.coins) >= coins_before + sample_chest.bonus_coins, "Opening house chest must award bonus coins & loot")

	# Verify Seed + Delta-Only Save/Load snapshot round-trip (Coding Quests "It has to save")
	var saved_coins := int(inv.coins) if inv != null else 0
	var saved_pos := player.global_position
	var delta_snap := DeltaSaveManager.build_delta_snapshot(world, player)
	_assert_true(int(delta_snap.get("world_seed", 0)) == int(world.get("world_seed")), "Delta snapshot must record deterministic world_seed")
	WorldStateBankRef.clear_all()
	if inv != null:
		inv.coins = 9999
	player.global_position = Vector3.ZERO
	_assert_true(DeltaSaveManager.apply_delta_snapshot(world, player, delta_snap), "DeltaSaveManager.apply_delta_snapshot must succeed")
	_assert_true(player.global_position.distance_to(saved_pos) < 0.05, "Delta restore must restore exact player position")
	_assert_true(inv == null or int(inv.coins) == saved_coins, "Delta restore must restore exact currency delta")
	_assert_true(WorldStateBankRef.has_world_event("wakeshore_discovered_ruined_temple_south"), "Delta restore must restore WorldStateBank events")

	# 10. 1:1 Heightmap & River Containment Integrity Check
	var ws: Script = world.get_script() as Script
	var landmarks: Dictionary = ws.get("LANDMARKS")
	for key in landmarks.keys():
		if key == "sea_cave_cliff_cove":
			continue
		var p2: Vector2 = landmarks[key]
		var hy: float = float(ws.call("get_terrain_height", p2.x, p2.y))
		_assert_true(hy > 2.5, "Landmark '%s' at %s must sit cleanly on dry land (got y=%.2f)" % [key, p2, hy])

	world.queue_free()
	await process_frame

	# =========================================================================
	# PHASE 2: LANDSCAPE-ONLY TOGGLE AUDIT (landscape_only = true)
	# =========================================================================
	WorldStateBankRef.clear_all()
	var land_world := packed.instantiate()
	land_world.set("landscape_only", true)
	root.add_child(land_world)
	current_scene = land_world
	await process_frame
	await physics_frame
	await physics_frame

	_assert_true(get_nodes_in_group("npcs").is_empty(), "landscape_only=true mode must have 0 NPCs")
	_assert_true(get_nodes_in_group("enemies").is_empty(), "landscape_only=true mode must have 0 enemies")
	_assert_true(land_world.find_child("SoulShrine_3_AbbeyThreshold", true, false) != null, "landscape_only=true mode must preserve exterior Abbey shrine marker")

	WorldStateBankRef.clear_all()
	land_world.queue_free()
	await process_frame

	print("Wakeshore Chapter 1 Vertical Slice, Catacombs, 30-Second Rule & Landscape Toggle Results: %d failed" % _failed)
	quit(1 if _failed > 0 else 0)
