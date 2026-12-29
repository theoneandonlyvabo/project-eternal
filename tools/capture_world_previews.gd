extends SceneTree
# Captures 10 curated world-design preview screenshots of ETERNAFALL (Wakeshore)
# with the authentic PS1 render pipeline enabled (`ps1_crisp_360p`: 640x360 virtual grid,
# 15-bit RGB555 color quantization, 4x4 Bayer ordered dithering, GTE vertex snap,
# Gouraud per-vertex shading, and PS1 depth fog).
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 1280x720 --script res://tools/capture_world_previews.gd

const OUTPUT_DIR := "res://docs/assets/world_previews"
const TARGET_WIDTH := 1280
const TARGET_HEIGHT := 720
const PSX_PRESET_ID := "ps1_crisp_360p"
const GRAPHICS_PRESET_ID := "far" # Keeps authentic PS1 depth fog (165..480m) + full 3D/2D LODs & lush grass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var abs_dir := ProjectSettings.globalize_path(OUTPUT_DIR)
	var mk_err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if mk_err != OK:
		push_error("Failed to create output directory: %s (err=%d)" % [abs_dir, mk_err])
		quit(1)
		return

	# 1. Mount the real PsxRenderPipeline autoload BEFORE loading wakeshore.tscn so every node
	#    receives authentic Pure-PSX Gouraud/edge-shadow enforcement + the layer-1 PS1 post-process pass.
	var pipe_script := load("res://scripts/systems/psx_render_pipeline.gd") as Script
	if pipe_script == null:
		push_error("Failed to load psx_render_pipeline.gd")
		quit(1)
		return
	var pipe := pipe_script.new() as CanvasLayer
	pipe.name = "PsxRenderPipeline"
	root.add_child(pipe)
	await process_frame

	pipe.call("set_preset", PSX_PRESET_ID, false)
	pipe.call("set_graphics_preset", GRAPHICS_PRESET_ID, false)

	# 2. Load and instantiate Wakeshore (playable vertical slice with all POIs, bridges, Keeper, Catacombs).
	var packed := load("res://scenes/levels/wakeshore.tscn") as PackedScene
	if packed == null:
		push_error("Failed to load res://scenes/levels/wakeshore.tscn")
		quit(1)
		return

	var world := packed.instantiate()
	root.add_child(world)
	current_scene = world

	for _i in range(6):
		await process_frame
	await physics_frame
	await physics_frame

	# Re-assert PS1 preset & graphics preset after Wakeshore _ready() finishes.
	pipe.call("set_preset", PSX_PRESET_ID, false)
	pipe.call("set_graphics_preset", GRAPHICS_PRESET_ID, false)
	print("PS1 Filter Active: enabled=%s preset=%s snap=%.0f graphics=%s root_size=%s" % [
		str(pipe.call("is_psx_pass_enabled")),
		str(pipe.call("get_preset_id")),
		float(pipe.call("get_vertex_snap")),
		str(pipe.call("get_graphics_preset_id")),
		str(root.size),
	])

	# 3. Freeze runtime storm flash RNG / ocean death checks, keep environment 100% authentic.
	world.set_physics_process(false)
	world.set_process(false)

	var player := world.get_node_or_null("Player") as Node3D
	if player != null:
		player.visible = false
		player.set_physics_process(false)
		player.set_process(false)
		player.set_process_unhandled_input(false)
		player.set_process_input(false)

	# Hide ALL 2D HUD/overlay CanvasLayers EXCEPT PsxRenderPipeline (layer 1)!
	_hide_non_psx_canvas_layers(root, pipe)

	# Freeze enemy & boss AI movement so they keep clean idle silhouettes without chasing the hidden Player.
	_freeze_combat_actors(world)

	var opt := world.call("get_stream_optimizer") as Node
	var grass_bubble := world.find_child("DynamicGrassBubble", true, false) as Node3D
	var catacombs_atmo := world.get("_catacombs_atmo") as Node
	var chains := world.find_child("MainlandEmeraldChains", true, false) as Node3D
	var we := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var sky_mat: ShaderMaterial = null
	if we != null and we.environment != null and we.environment.sky != null:
		sky_mat = we.environment.sky.sky_material as ShaderMaterial

	# Dedicated world-design preview Camera3D rendered directly on root viewport (so layer-1 PS1 filter applies!).
	var cam := Camera3D.new()
	cam.name = "_WorldPreviewCamera"
	cam.fov = 56.0
	cam.near = 0.25
	cam.far = 540.0
	world.add_child(cam)
	cam.current = true

	var shots: Array[Dictionary] = _build_shot_list(world)

	for i in range(shots.size()):
		var s: Dictionary = shots[i]
		var fname := str(s["file"])
		var zone := str(s.get("zone", "overworld"))
		var cam_pos: Vector3 = s["cam_pos"] as Vector3
		var target_pos: Vector3 = s["target_pos"] as Vector3
		var anchor_pos: Vector3 = s.get("anchor_pos", cam_pos) as Vector3
		var fov := float(s.get("fov", 56.0))
		var g_preset := str(s.get("graphics_preset", GRAPHICS_PRESET_ID))
		var lightning := float(s.get("lightning", 0.0))

		cam.fov = fov
		pipe.call("set_graphics_preset", g_preset, false)

		if zone == "catacombs":
			if opt != null:
				opt.call("set_active_zone", "catacombs")
			if catacombs_atmo != null:
				catacombs_atmo.call("set_player_inside_immediate", true)
			cam.far = 145.0
		else:
			if catacombs_atmo != null:
				catacombs_atmo.call("set_player_inside_immediate", false)
			if opt != null:
				opt.call("set_active_zone", "overworld")
			var gp: Dictionary = pipe.call("get_graphics_preset")
			cam.far = float(gp.get("camera_far", 540.0))

		if sky_mat != null:
			sky_mat.set_shader_parameter("lightning_strength", lightning)
			if lightning > 0.01:
				sky_mat.set_shader_parameter("lightning_dir", Vector3(0.15, 0.34, -0.92).normalized())

		if player != null:
			player.global_position = anchor_pos

		if opt != null:
			opt.call("refresh_now")

		if zone == "overworld" and grass_bubble != null and grass_bubble.has_method("_rebuild_around"):
			grass_bubble.call("_rebuild_around", Vector2(anchor_pos.x, anchor_pos.z))

		if bool(s.get("reveal_chains", false)) and chains != null:
			# Materialize the ghostly emerald chain seal across MainlandGreatBridge_B!
			chains.call("_physics_process", 0.05)

		cam.global_position = cam_pos
		cam.look_at(target_pos, Vector3.UP)
		cam.current = true

		# Re-hide any newly toggled HUD/overlay layers while preserving PsxRenderPipeline
		_hide_non_psx_canvas_layers(root, pipe)

		for _f in range(3):
			await process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw

		var img := root.get_texture().get_image()
		if img == null or img.is_empty():
			push_error("Shot %s produced empty image!" % fname)
			quit(1)
			return

		# If macOS Retina HiDPI renders at 2x (e.g. 2560x1440), nearest-downsample to crisp 1280x720
		# (exact 2x2 pixels per 640x360 PS1 virtual pixel, zero blur!).
		if img.get_width() != TARGET_WIDTH or img.get_height() != TARGET_HEIGHT:
			img.resize(TARGET_WIDTH, TARGET_HEIGHT, Image.INTERPOLATE_NEAREST)

		var out_path := abs_dir.path_join(fname)
		var err := img.save_png(out_path)
		if err != OK:
			push_error("Failed to save %s (err=%d)" % [out_path, err])
			quit(1)
			return

		_print_img_stats(fname, img)

	print("Captured %d PS1 world design previews -> %s" % [shots.size(), abs_dir])
	quit(0)


func _ground(world: Node, x: float, z: float, y_add: float = 0.0) -> Vector3:
	var h: float = float(world.call("get_faceted_terrain_height", x, z))
	return Vector3(x, h + y_add, z)


func _build_shot_list(world: Node) -> Array[Dictionary]:
	var cat_off := Vector3(0.0, -160.0, 0.0)
	var dome_c := cat_off + Vector3(-80.0, 12.0, 52.0)
	var bridge_b_y: float = float(world.call("get_faceted_terrain_height", 196.0, -376.0)) + 0.45
	var south_bridge_y: float = float(world.call("get_faceted_terrain_height", 176.0, 358.0)) + 0.35

	return [
		# 01. Zone A — Awakening Islet, Soul Shrine #1, Coastal Watchtower & 128m South Rope Bridge Vista
		{
			"file": "01_awakening_islet_rope_bridge.png",
			"cam_pos": _ground(world, 184.5, 364.8, 3.3),
			"target_pos": Vector3(176.5, south_bridge_y + 11.5, 290.0),
			"anchor_pos": _ground(world, 178.0, 354.0, 0.5),
			"fov": 58.0,
			"graphics_preset": "far",
		},
		# 02. Keeper's Crossroads (Village D Central Hub) — Lived-in Shepherd Cottage, Smoke, Shrine #2 & Abbey Ridge
		{
			"file": "02_village_d_keepers_crossroads.png",
			"cam_pos": _ground(world, 233.2, -52.2, 4.6),
			"target_pos": _ground(world, 211.0, -69.5, 5.2),
			"anchor_pos": _ground(world, 218.0, -64.0, 0.5),
			"fov": 57.0,
			"graphics_preset": "far",
		},
		# 03. Hilltop Abbey Summit (Mine C, y=64m) — Stone Gateway Arch, Courtyard & Twin-Spire Gothic Gatehouse
		{
			"file": "03_hilltop_abbey_summit.png",
			"cam_pos": _ground(world, 203.0, -117.5, 4.8),
			"target_pos": _ground(world, 198.0, -145.5, 7.2),
			"anchor_pos": _ground(world, 198.0, -134.0, 0.5),
			"fov": 58.0,
			"graphics_preset": "far",
		},
		# 04. Hidden Sunken Gothic Chapel (Ruined Temple) — Sunlit South Flank, Entrance Lantern & Haunted Mist
		{
			"file": "04_sunken_gothic_chapel.png",
			"cam_pos": _ground(world, -0.5, 209.5, 4.6),
			"target_pos": _ground(world, -16.5, 195.0, 3.8),
			"anchor_pos": _ground(world, -10.0, 196.0, 0.5),
			"fov": 56.0,
			"graphics_preset": "balanced",
		},
		# 05. Stormwatch Coastal Palisade Fort (NE Coast) — Spikes, Gate, Watchtowers, Longhouse & Sea Stacks
		{
			"file": "05_stormwatch_palisade_fort.png",
			"cam_pos": _ground(world, 235.5, -203.0, 8.2),
			"target_pos": _ground(world, 265.0, -217.5, 4.0),
			"anchor_pos": _ground(world, 258.0, -214.0, 0.5),
			"fov": 56.0,
			"graphics_preset": "far",
		},
		# 06. Great Bridgehead & Sealed Mainland Stone Great Bridge (Lookout B) — Ghostly Emerald Chains into Wither Storm
		{
			"file": "06_great_bridge_emerald_seal.png",
			"cam_pos": _ground(world, 191.0, -357.5, 3.8),
			"target_pos": Vector3(196.8, bridge_b_y + 3.2, -425.0),
			"anchor_pos": _ground(world, 196.0, -372.0, 0.5),
			"fov": 58.0,
			"graphics_preset": "balanced",
			"reveal_chains": true,
			"lightning": 0.45,
		},
		# 07. Untamed Coastline — Sea Cave Cove & Monumental 34m Coastal Sea Arch
		{
			"file": "07_sea_cave_coastal_arch.png",
			"cam_pos": Vector3(31.5, maxf(18.5, float(world.call("get_faceted_terrain_height", 31.5, -165.0)) + 4.8), -165.0),
			"target_pos": Vector3(42.5, 13.0, -234.0),
			"anchor_pos": _ground(world, 36.0, -174.0, 0.5),
			"fov": 58.0,
			"graphics_preset": "far",
		},
		# 08. Abandoned Coastal Fishing Hamlet (Village B, NW Bay) — Stilt Lakehouses, Well, Pier & Misty Bay
		{
			"file": "08_nw_bay_fishing_village.png",
			"cam_pos": _ground(world, -130.5, -232.0, 6.2),
			"target_pos": _ground(world, -138.0, -269.0, 3.2),
			"anchor_pos": _ground(world, -134.0, -258.0, 0.5),
			"fov": 58.0,
			"graphics_preset": "far",
		},
		# 09. Subterranean Wakeshore Catacombs — Cracked Skylit Shard Golem Boss Dome (Room 5)
		{
			"file": "09_catacombs_boss_dome.png",
			"zone": "catacombs",
			"cam_pos": dome_c + Vector3(-13.6, 3.4, 1.6),
			"target_pos": dome_c + Vector3(4.2, 3.4, -0.3),
			"anchor_pos": dome_c + Vector3(-11.0, 0.4, 0.0),
			"fov": 60.0,
			"graphics_preset": "balanced",
		},
		# 10. Untamed Highland Footpath & Wild Meadow — Organic Dirt Road, 3D Swaying Grass & Multi-Tier Plateaus
		{
			"file": "10_highland_trail_meadow.png",
			"cam_pos": _ground(world, 212.0, 148.0, 3.2),
			"target_pos": _ground(world, 245.0, 102.0, 9.0),
			"anchor_pos": _ground(world, 224.0, 134.0, 0.5),
			"fov": 58.0,
			"graphics_preset": "far",
		},
	]


func _hide_non_psx_canvas_layers(node: Node, keep_pipe: CanvasLayer) -> void:
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is CanvasLayer and cur != keep_pipe:
			(cur as CanvasLayer).visible = false
		for ch in cur.get_children():
			stack.append(ch)


func _freeze_combat_actors(root_node: Node) -> void:
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur.is_in_group("enemies") or cur.name.begins_with("WakeshoreBoss_"):
			cur.set_physics_process(false)
			cur.set_process(false)
		for ch in cur.get_children():
			stack.append(ch)


func _print_img_stats(label: String, img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var sx := maxi(1, w / 48)
	var sy := maxi(1, h / 48)
	var r_sum := 0.0; var g_sum := 0.0; var b_sum := 0.0
	var max_l := 0.0
	var cnt := 0
	for y in range(0, h, sy):
		for x in range(0, w, sx):
			var c := img.get_pixel(x, y)
			r_sum += c.r; g_sum += c.g; b_sum += c.b
			max_l = maxf(max_l, c.r * 0.299 + c.g * 0.587 + c.b * 0.114)
			cnt += 1
	var inv := 1.0 / float(maxi(1, cnt))
	print("%s (%dx%d): mean=(%.3f, %.3f, %.3f) max_luma=%.3f" % [label, w, h, r_sum * inv, g_sum * inv, b_sum * inv, max_l])
