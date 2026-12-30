extends SceneTree
# Captures a bright, high-resolution orthographic top-down screenshot of the full Wakeshore 3D game map.
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --path . --windowed --resolution 640x426 --script res://tools/capture_wakeshore_top_view.gd

const OUTPUT_PATH := "res://docs/assets/wakeshore_top_view.png"
const IMAGE_WIDTH := 2400
const IMAGE_HEIGHT := 1600
const ORTHO_HEIGHT_METERS := 1040.0 # Covers Z = [-565, +475] and X = [-780, +780] (1560m x 1040m)
const MAP_CENTER_X := 0.0
const MAP_CENTER_Z := -45.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed := load("res://scenes/levels/wakeshore.tscn") as PackedScene
	if packed == null:
		push_error("Failed to load res://scenes/levels/wakeshore.tscn")
		quit(1)
		return

	var world := packed.instantiate()
	root.add_child(world)
	current_scene = world

	# Wait for _ready(), _rebuild_world(), and deferred _setup_player_spawn() to complete.
	for _i in range(3):
		await process_frame
	await physics_frame

	# Freeze world runtime updates (storm lightning flashes, stream culling, ocean death checks).
	world.set_physics_process(false)
	world.set_process(false)

	var opt := world.call("get_stream_optimizer") as Node
	if opt != null and is_instance_valid(opt):
		opt.set_physics_process(false)
		opt.set_process(false)
		opt.process_mode = Node.PROCESS_MODE_DISABLED

	# Disable distance fog and set bright, clear cartographic daylight for high-visibility visual auditing.
	var we := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var env: Environment = null
	if we != null and we.environment != null:
		env = we.environment
		env.fog_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure = 1.35
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.68, 0.74, 0.64, 1.0)
		env.ambient_light_energy = 2.65

	# Side-angled elevated sunlight (~48 deg from NW-W) for crisp 3D cliff/plateau relief & readable landmarks.
	var sun := world.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if sun != null:
		sun.light_color = Color(1.0, 0.96, 0.85, 1.0)
		sun.light_energy = 4.40
		sun.rotation_degrees = Vector3(-48.0, -35.0, 0.0)

	# Hide Player, HUD, overlays, and subterranean dungeon hosts.
	var player := world.get_node_or_null("Player") as Node3D
	if player != null:
		player.visible = false
		player.process_mode = Node.PROCESS_MODE_DISABLED
	for ch in root.get_children():
		if ch is CanvasLayer:
			(ch as CanvasLayer).visible = false
	for ch in world.get_children():
		if ch is CanvasLayer:
			(ch as CanvasLayer).visible = false

	var gen := world.get_node_or_null("_GeneratedWakeshore") as Node3D
	if gen != null:
		_prepare_overworld_for_top_view(gen)

	# Clean deep-coastal teal ocean with seamless abyss backdrop beyond the 1440m x 928m terrain grid.
	var sea := world.find_child("SeaSurface", true, false) as MeshInstance3D
	if sea != null and sea.material_override is StandardMaterial3D:
		var sm := sea.material_override as StandardMaterial3D
		sm.albedo_color = Color(0.16, 0.28, 0.34, 0.95)

	var abyss := MeshInstance3D.new()
	abyss.name = "_TopViewAbyssFloor"
	var abyss_plane := PlaneMesh.new()
	abyss_plane.size = Vector2(4000.0, 4000.0)
	abyss.mesh = abyss_plane
	var abyss_mat := StandardMaterial3D.new()
	abyss_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	abyss_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	abyss_mat.albedo_color = Color(0.16, 0.24, 0.28, 1.0)
	abyss.material_override = abyss_mat
	abyss.position = Vector3(0.0, -21.0, 0.0)
	abyss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(abyss)

	# Dedicated 2400x1600 orthographic SubViewport sharing the scene's World3D (no 2D HUD overlays).
	var sv := SubViewport.new()
	sv.name = "_TopViewCaptureViewport"
	sv.size = Vector2i(IMAGE_WIDTH, IMAGE_HEIGHT)
	sv.world_3d = root.world_3d
	sv.own_world_3d = false
	sv.transparent_bg = false
	sv.use_hdr_2d = false
	sv.msaa_3d = Viewport.MSAA_DISABLED
	sv.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)

	var cam := Camera3D.new()
	cam.name = "_TopViewOrthoCamera"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = ORTHO_HEIGHT_METERS
	cam.near = 10.0
	cam.far = 560.0
	if env != null:
		cam.environment = env
	sv.add_child(cam)
	# North = -Z (Up on screen), East = +X (Right on screen) — matches ref_13_wakeshore_island_map_v2.jpg 1:1.
	cam.global_position = Vector3(MAP_CENTER_X, 420.0, MAP_CENTER_Z)
	cam.look_at(Vector3(MAP_CENTER_X, 0.0, MAP_CENTER_Z), Vector3(0.0, 0.0, -1.0))
	cam.current = true

	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

	var img := sv.get_texture().get_image()
	if img == null or img.is_empty():
		push_error("Captured image is null or empty!")
		quit(1)
		return

	_print_img_stats("AUDIT_TOP_VIEW", img)

	var abs_out := ProjectSettings.globalize_path(OUTPUT_PATH)
	var err := img.save_png(abs_out)
	if err != OK:
		push_error("Failed to save PNG to %s (err=%d)" % [abs_out, err])
		quit(1)
		return

	print("Saved Wakeshore top-view screenshot (%dx%d) -> %s" % [img.get_width(), img.get_height(), abs_out])
	quit(0)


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


func _prepare_overworld_for_top_view(root_node: Node) -> void:
	var skip_subtrees := {
		"WakeshoreCatacombsHost": true,
		"WakeshoreCellarHost": true,
		"WakeshoreKeeperCellarHost": true,
		"WakeshoreAwakeningHost": true,
		"StormLightningBolt": true,
		"DynamicGrassBubble": true,
		"LOD2_BillboardTrees": true,
		"LOD2_DoomBushes": true,
		"LOD2_DoomFerns": true,
		"bush_2d": true,
		"fern_2d": true,
	}

	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is PsxMistCard or skip_subtrees.has(cur.name) or cur.name.begins_with("LOD2_"):
			if cur is Node3D:
				(cur as Node3D).visible = false
			continue

		if cur is Node3D:
			var n3 := cur as Node3D
			n3.visible = true
		if cur is GeometryInstance3D:
			var gi := cur as GeometryInstance3D
			gi.visibility_range_begin = 0.0
			gi.visibility_range_end = 0.0

		for ch in cur.get_children():
			stack.append(ch)
