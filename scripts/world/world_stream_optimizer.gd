extends Node
class_name WorldStreamOptimizer

# ETERNAFALL — Open-World Spatial Radius Culling, Sub-Zone Isolation & Entity Sleep/Freeze Manager
# Designed for low-spec / integrated-GPU laptops (Intel HD / dual-core CPUs):
#   1. Live Graphics / Fog Preset Sync from PsxRenderPipeline (fog_begin/end, Camera3D.far, DOOM 2D LODs, grass rug)
#   2. Sub-Zone Isolation: freezes & hides subterranean Catacombs/Cellar while outdoors, and freezes & hides
#      the ENTIRE Overworld while inside Catacombs or Cellar (0 overworld draw calls / physics ticks underground!)
#   3. Hard Radius Render Culling: hides TerrainChunks, ForestChunks, NatureChunks, POIs, Vignettes, Bridges,
#      and Horizon Sightlines outside the active fog/render radius
#   4. Entity Sleep / Freeze with Hysteresis: puts distant enemies, NPCs, bosses, pickups, chests, shrines,
#      ladders, doors, and distant OmniLight3D/PsxLightShafts to sleep (`PROCESS_MODE_DISABLED` + visuals hidden)
#      without ever clobbering gameplay state flags (vanished NPC, collected pickup, dead enemy)
#   5. Spatial Static Collider Bubble: disables distant rock/talus/buttress/timber CollisionShape3Ds in Jolt Physics!

const UPDATE_INTERVAL_TICKS: int = 5 # 6 Hz @ 30 TPS (plus immediate refresh on teleport / preset change)

var _world: Node3D = null
var _player: Node3D = null
var _world_env: WorldEnvironment = null
var _overworld_roots: Array[Node3D] = []
var _subzones: Dictionary = {} # zone_id -> Node3D ("catacombs", "cellar")
var _active_zone: String = "overworld"

var _terrain_chunks: Array[Dictionary] = []   # {mesh: MeshInstance3D, center: Vector2, half_x: float, half_z: float}
var _nature_chunks: Array[Dictionary] = []    # {node: Node3D, center: Vector2, half_x: float, half_z: float, groups: Dictionary}
var _poi_entries: Array[Dictionary] = []      # {node: Node3D, center: Vector2, radius: float, tier: String}
var _light_entries: Array[Dictionary] = []    # {node: Node3D, center: Vector2, lights: Array[Light3D], shafts: Array[Node3D], particles: Array[CPUParticles3D], active: bool}
var _entity_entries: Array[Dictionary] = []   # {node: Node3D, pos: Vector2, awake: bool, kind: String}
var _interactable_entries: Array[Dictionary] = [] # {node: Node3D, pos: Vector2, awake: bool}
var _collider_cells: Array[Dictionary] = []   # {center: Vector2, half_x: float, half_z: float, shapes: Array[CollisionShape3D], enabled: bool}

var _forest_lod: ChunkedForestLOD = null
var _grass_bubble: DynamicGrassBubble = null
var _lightning_bolt_plane: MeshInstance3D = null

var _preset: Dictionary = {}
var _tick_accum: int = 0
var _last_eval_pos: Vector2 = Vector2(999999.0, 999999.0)
var _force_refresh: bool = true

# Telemetry counters (for DebugConsole / automated audits)
var visible_terrain_chunks: int = 0
var visible_nature_chunks: int = 0
var visible_pois: int = 0
var awake_entities: int = 0
var sleeping_entities: int = 0
var active_lights: int = 0
var active_static_collider_cells: int = 0


func setup(world: Node3D, player: Node3D, world_env: WorldEnvironment) -> void:
	_world = world
	_player = player
	_world_env = world_env
	_connect_pipeline()
	var pipe := get_node_or_null("/root/PsxRenderPipeline")
	if pipe != null and pipe.has_method("get_graphics_preset"):
		_preset = pipe.call("get_graphics_preset")
	else:
		_preset = {
			"id": "potato", "fog_enabled": true, "fog_begin": 55.0, "fog_end": 185.0, "fog_curve": 0.90,
			"camera_far": 212.0, "render_radius": 195.0, "building_radius": 195.0, "prop_radius": 105.0,
			"tree_3d_end": 48.0, "tree_2d_end": 192.0, "bush_3d_end": 32.0, "bush_2d_end": 122.0,
			"fern_3d_end": 22.0, "fern_2d_end": 74.0, "small_flora_end": 46.0, "rock_end": 192.0,
			"entity_wake_radius": 85.0, "entity_sleep_radius": 102.0, "light_radius": 52.0, "collider_radius": 115.0,
			"sky_quality": 0,
		}


func _connect_pipeline() -> void:
	var pipe := get_node_or_null("/root/PsxRenderPipeline")
	if pipe != null and pipe.has_signal("graphics_preset_changed"):
		if not pipe.graphics_preset_changed.is_connected(_on_graphics_preset_changed):
			pipe.graphics_preset_changed.connect(_on_graphics_preset_changed)


func register_overworld_root(node: Node3D) -> void:
	if node != null and not _overworld_roots.has(node):
		_overworld_roots.append(node)


func register_subzone(zone_id: String, host: Node3D) -> void:
	if host != null:
		_subzones[zone_id] = host


func set_forest_and_grass(forest: ChunkedForestLOD, grass: DynamicGrassBubble, bolt_plane: MeshInstance3D = null) -> void:
	_forest_lod = forest
	_grass_bubble = grass
	_lightning_bolt_plane = bolt_plane


func register_terrain_chunk(mesh: MeshInstance3D, center: Vector2, half_x: float, half_z: float) -> void:
	if mesh == null:
		return
	_terrain_chunks.append({"mesh": mesh, "center": center, "half_x": half_x, "half_z": half_z})


func register_nature_chunk(chunk_node: Node3D, center: Vector2, half_x: float, half_z: float, groups: Dictionary, sub_nodes: Dictionary = {}) -> void:
	if chunk_node == null:
		return
	_nature_chunks.append({
		"node": chunk_node,
		"sub_nodes": sub_nodes,
		"center": center,
		"half_x": half_x,
		"half_z": half_z,
		"bush_is_3d": true,
		"fern_is_3d": true,
		"groups": groups,
	})


func register_collider_cells(cells: Array[Dictionary]) -> void:
	_collider_cells = cells


func register_poi_group(node: Node3D, center: Vector2, bound_radius: float, tier: String = "building") -> void:
	if node == null:
		return
	_poi_entries.append({
		"node": node,
		"center": center,
		"radius": bound_radius,
		"tier": tier,
	})
	_scan_lights_under(node)


func register_entity(node: Node3D, kind: String = "enemy") -> void:
	if node == null:
		return
	for e in _entity_entries:
		if e["node"] == node:
			return
	_entity_entries.append({
		"node": node,
		"pos": Vector2(node.global_position.x, node.global_position.z) if node.is_inside_tree() else Vector2(node.position.x, node.position.z),
		"awake": true,
		"kind": kind,
	})


func register_overworld_interactable(node: Node3D) -> void:
	if node == null:
		return
	_interactable_entries.append({
		"node": node,
		"pos": Vector2(node.global_position.x, node.global_position.z) if node.is_inside_tree() else Vector2(node.position.x, node.position.z),
		"awake": true,
	})


func _scan_lights_under(root_node: Node3D) -> void:
	if root_node == null:
		return
	# Group LampPosts and SoulShrines (or standalone OmniLight3Ds) so distant lights turn off smoothly
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is Node3D and (cur.name.begins_with("LampPost") or cur.name.begins_with("SoulShrine") or cur is PsxHouseProp):
			var c3 := cur as Node3D
			var lights: Array[Light3D] = []
			var shafts: Array[Node3D] = []
			var parts: Array[CPUParticles3D] = []
			for ch in c3.find_children("*", "", true, false):
				if ch is OmniLight3D or ch is SpotLight3D:
					lights.append(ch as Light3D)
				elif ch is PsxLightShaft:
					shafts.append(ch as Node3D)
				elif ch is CPUParticles3D:
					parts.append(ch as CPUParticles3D)
			if not lights.is_empty() or not shafts.is_empty() or not parts.is_empty():
				var p3 := c3.global_position if c3.is_inside_tree() else c3.position
				var init_active := true
				if "is_kindled" in c3:
					init_active = bool(c3.get("is_kindled"))
				_light_entries.append({
					"node": c3,
					"center": Vector2(p3.x, p3.z),
					"lights": lights,
					"shafts": shafts,
					"particles": parts,
					"active": init_active,
				})
			continue
		for ch in cur.get_children():
			stack.append(ch)


func finalize_and_apply() -> void:
	_apply_preset_parameters()
	_force_refresh = true
	refresh_now()


func set_active_zone(zone_id: String) -> void:
	if _active_zone == zone_id and not _force_refresh:
		return
	_active_zone = zone_id
	_apply_subzone_isolation()
	_apply_camera_and_fog()
	_force_refresh = true
	refresh_now()


func get_active_zone() -> String:
	return _active_zone


func get_active_preset() -> Dictionary:
	return _preset


func _on_graphics_preset_changed(_preset_id: String, preset: Dictionary) -> void:
	_preset = preset
	_apply_preset_parameters()
	_force_refresh = true
	refresh_now()


func _apply_preset_parameters() -> void:
	if _preset.is_empty():
		return
	_apply_camera_and_fog()

	if _forest_lod != null and is_instance_valid(_forest_lod):
		_forest_lod.apply_graphics_preset(_preset)
	if _grass_bubble != null and is_instance_valid(_grass_bubble):
		_grass_bubble.apply_graphics_preset(_preset)

	# Clear per-MultiMesh visibility_range across all NatureChunks so Godot's AABB-center culling
	# NEVER fights atomic chunk-box 3D <-> DOOM 2D billboard swapping or hides close-range foliage!
	for ch: Dictionary in _nature_chunks:
		ch["bush_is_3d"] = true
		ch["fern_is_3d"] = true
		var groups: Dictionary = ch["groups"]
		for gk: String in ["bush_3d", "bush_2d", "fern_3d", "fern_2d", "small_flora", "timber", "rocks"]:
			_set_mmi_ranges(groups.get(gk, []), 0.0, 0.0)


static func _set_mmi_ranges(arr: Array, vis_begin: float, vis_end: float) -> void:
	for mmi in arr:
		if mmi is GeometryInstance3D and is_instance_valid(mmi):
			var gi := mmi as GeometryInstance3D
			gi.visibility_range_begin = vis_begin
			gi.visibility_range_end = vis_end


func _apply_camera_and_fog() -> void:
	if _preset.is_empty():
		return
	var in_subzone := (_active_zone != "overworld")
	var cam_far := 145.0 if in_subzone else float(_preset.get("camera_far", 212.0))

	if _player != null and is_instance_valid(_player):
		var cam := _player.get_node_or_null("CameraYaw/CameraPitch/SpringArm3D/Camera3D") as Camera3D
		if cam != null:
			cam.far = cam_far
		var dcam := _player.get_node_or_null("DialogueCamera") as Camera3D
		if dcam != null:
			dcam.far = cam_far

	# Never overwrite indoor Catacombs/Cellar fog or Chapter-end storm fog!
	var storm_active := false
	if _world != null and is_instance_valid(_world) and "_bridge_storm_active" in _world:
		storm_active = bool(_world.get("_bridge_storm_active"))
	if not in_subzone and not storm_active and _world_env != null and is_instance_valid(_world_env) and _world_env.environment != null:
		var env := _world_env.environment
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_enabled = bool(_preset.get("fog_enabled", true))
		env.fog_depth_begin = float(_preset.get("fog_begin", 55.0))
		env.fog_depth_end = float(_preset.get("fog_end", 185.0))
		env.fog_depth_curve = float(_preset.get("fog_curve", 0.90))
		if env.sky != null and env.sky.sky_material is ShaderMaterial:
			(env.sky.sky_material as ShaderMaterial).set_shader_parameter("sky_quality", int(_preset.get("sky_quality", 0)))

	# Sync DungeonAtmosphereZone cached outdoor fog so exiting a dungeon always restores the active preset!
	if _world != null and is_instance_valid(_world):
		for key: String in ["_catacombs_atmo", "_cellar_atmo", "_awakening_atmo"]:
			if key in _world:
				var atmo = _world.get(key)
				if atmo != null and is_instance_valid(atmo) and atmo.has_method("sync_outdoor_fog_preset"):
					atmo.call("sync_outdoor_fog_preset", _preset)


func _apply_subzone_isolation() -> void:
	var overworld_active := (_active_zone == "overworld")
	for r: Node3D in _overworld_roots:
		if r == null or not is_instance_valid(r):
			continue
		r.visible = overworld_active
		r.process_mode = Node.PROCESS_MODE_INHERIT if overworld_active else Node.PROCESS_MODE_DISABLED

	for zid: String in _subzones.keys():
		var host: Node3D = _subzones[zid] as Node3D
		if host == null or not is_instance_valid(host):
			continue
		var z_on := (_active_zone == zid)
		host.visible = z_on
		host.process_mode = Node.PROCESS_MODE_INHERIT if z_on else Node.PROCESS_MODE_DISABLED
		# Also sync any entities inside the subzone cleanly
		for ch in host.find_children("*", "", true, false):
			if ch.has_method("set_sleep_frozen"):
				ch.call("set_sleep_frozen", not z_on)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _player == null or not is_instance_valid(_player):
		return

	# Auto-detect zone transitions if player was moved outside portals (e.g., respawn / debug teleport)
	var py := _player.global_position.y
	var desired_zone := "overworld"
	if py < -60.0:
		if _player.global_position.x > 30.0:
			desired_zone = "cellar"
		elif _player.global_position.x < -220.0 and _subzones.has("awakening"):
			desired_zone = "awakening"
		else:
			desired_zone = "catacombs"
	if desired_zone != _active_zone:
		set_active_zone(desired_zone)
		return

	var p2 := Vector2(_player.global_position.x, _player.global_position.z)
	var moved_sq := p2.distance_squared_to(_last_eval_pos)
	# Instant tick-0 refresh on teleport / fast-travel / respawn (>= 16m jump); otherwise throttle to 5 Hz!
	if _force_refresh or moved_sq >= 256.0:
		_tick_accum = 0
		refresh_now()
		return

	_tick_accum += 1
	if _tick_accum < UPDATE_INTERVAL_TICKS:
		return
	_tick_accum = 0
	if moved_sq < 6.25: # < 2.5m movement skips full sweep
		return
	refresh_now()


func refresh_now() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_force_refresh = false

	# Keep subzone isolation locked
	_apply_subzone_isolation()
	if _active_zone != "overworld":
		visible_terrain_chunks = 0
		visible_nature_chunks = 0
		visible_pois = 0
		awake_entities = 0
		sleeping_entities = _entity_entries.size()
		active_lights = 0
		active_static_collider_cells = 0
		return

	var center := Vector2(_player.global_position.x, _player.global_position.z)
	_last_eval_pos = center

	var render_r := float(_preset.get("render_radius", 195.0))
	var building_r := float(_preset.get("building_radius", 195.0))
	var prop_r := float(_preset.get("prop_radius", 105.0))
	var wake_r := float(_preset.get("entity_wake_radius", 85.0))
	var sleep_r := float(_preset.get("entity_sleep_radius", 102.0))
	var light_r := float(_preset.get("light_radius", 52.0))
	var col_r := float(_preset.get("collider_radius", 115.0))

	# 1. Terrain Chunk Visual Culling
	var t_r2 := (render_r + 18.0) * (render_r + 18.0)
	visible_terrain_chunks = 0
	for tc: Dictionary in _terrain_chunks:
		var mi: MeshInstance3D = tc["mesh"]
		if mi == null or not is_instance_valid(mi):
			continue
		var d2 := _dist_sq_point_box(center, tc["center"] as Vector2, float(tc["half_x"]), float(tc["half_z"]))
		var show := d2 <= t_r2
		if mi.visible != show:
			mi.visible = show
		if show:
			visible_terrain_chunks += 1

	# 2. Forest Chunk Hard Radius Culling (2D DOOM billboards handle mid-far inside render_r)
	if _forest_lod != null and is_instance_valid(_forest_lod):
		_forest_lod.apply_radius_culling(center, render_r)

	# 3. Chunked Nature Scatter (Bushes, Ferns, Flowers, Decay, Rocks, Cliff Buttresses/Talus)
	#    Culls entire chunks outside render_radius AND atomically swaps 3D <-> DOOM 2D billboards
	#    with 4m hysteresis via exact point-to-chunk-box distance (ZERO missing close foliage / gaps!)
	var n_r2 := (render_r + 10.0) * (render_r + 10.0)
	var bush_3d_end := float(_preset.get("bush_3d_end", 32.0))
	var b2_r2 := pow(float(_preset.get("bush_2d_end", 122.0)) + 8.0, 2.0)
	var fern_3d_end := float(_preset.get("fern_3d_end", 22.0))
	var f2_r2 := pow(float(_preset.get("fern_2d_end", 74.0)) + 8.0, 2.0)
	var sf_r2 := pow(float(_preset.get("small_flora_end", 46.0)) + 6.0, 2.0)
	var rk_end := float(_preset.get("rock_end", 192.0))
	var rk_r2 := pow(rk_end + 10.0, 2.0)
	var tb_r2 := pow(minf(rk_end, prop_r + 25.0) + 6.0, 2.0)
	visible_nature_chunks = 0
	for nc: Dictionary in _nature_chunks:
		var cn: Node3D = nc["node"]
		if cn == null or not is_instance_valid(cn):
			continue
		var d2 := _dist_sq_point_box(center, nc["center"] as Vector2, float(nc["half_x"]), float(nc["half_z"]))
		var show := d2 <= n_r2
		if cn.visible != show:
			cn.visible = show
		if show:
			visible_nature_chunks += 1
			var subs: Dictionary = nc.get("sub_nodes", {})
			if not subs.is_empty():
				var was_b3 := bool(nc.get("bush_is_3d", true))
				var b3_lim := (bush_3d_end + 4.0) if was_b3 else bush_3d_end
				var show_b3 := d2 <= b3_lim * b3_lim
				nc["bush_is_3d"] = show_b3
				_set_sub_vis(subs, "bush_3d", show_b3)
				_set_sub_vis(subs, "bush_2d", (not show_b3) and (d2 <= b2_r2))

				var was_f3 := bool(nc.get("fern_is_3d", true))
				var f3_lim := (fern_3d_end + 4.0) if was_f3 else fern_3d_end
				var show_f3 := d2 <= f3_lim * f3_lim
				nc["fern_is_3d"] = show_f3
				_set_sub_vis(subs, "fern_3d", show_f3)
				_set_sub_vis(subs, "fern_2d", (not show_f3) and (d2 <= f2_r2))

				_set_sub_vis(subs, "small_flora", d2 <= sf_r2)
				_set_sub_vis(subs, "timber", d2 <= tb_r2)
				_set_sub_vis(subs, "rocks", d2 <= rk_r2)

	# 4. POIs, Roadside/Wilderness Vignettes, Bridges & Sightlines
	visible_pois = 0
	for pe: Dictionary in _poi_entries:
		var pn: Node3D = pe["node"]
		if pn == null or not is_instance_valid(pn):
			continue
		var base_r := prop_r if str(pe["tier"]) == "prop" else building_r
		var lim := base_r + float(pe["radius"])
		var d2 := center.distance_squared_to(pe["center"] as Vector2)
		var show := d2 <= lim * lim
		if pn.visible != show:
			pn.visible = show
			pn.process_mode = Node.PROCESS_MODE_INHERIT if show else Node.PROCESS_MODE_DISABLED
		if show:
			visible_pois += 1

	# 5. Nearby Lights, Light Shafts & Dust Particles (kills distant OpenGL OmniLight3D + CPUParticles3D cost!)
	var l_r2 := light_r * light_r
	active_lights = 0
	for le: Dictionary in _light_entries:
		var owner_n: Node3D = le["node"]
		if owner_n == null or not is_instance_valid(owner_n):
			continue
		# If parent POI is hidden OR this is an unlit SoulShrine, keep its light/beam/particles OFF!
		var shrine_lit := true
		if "is_kindled" in owner_n:
			shrine_lit = bool(owner_n.get("is_kindled"))
		var in_range := owner_n.is_visible_in_tree() and shrine_lit and (center.distance_squared_to(le["center"] as Vector2) <= l_r2)
		if bool(le["active"]) != in_range:
			le["active"] = in_range
			for l: Light3D in le["lights"]:
				if is_instance_valid(l):
					l.visible = in_range
			for sh: Node3D in le["shafts"]:
				if is_instance_valid(sh):
					sh.visible = in_range
					sh.process_mode = Node.PROCESS_MODE_INHERIT if in_range else Node.PROCESS_MODE_DISABLED
			for pt: CPUParticles3D in le["particles"]:
				if is_instance_valid(pt):
					pt.visible = in_range
					pt.emitting = in_range
		if in_range:
			active_lights += 1

	# 6. Overworld Entities (Enemies & NPCs) Sleep / Freeze with Hysteresis!
	var wake_r2 := wake_r * wake_r
	var sleep_r2 := sleep_r * sleep_r
	var awake_positions: Array[Vector2] = []
	awake_entities = 0
	sleeping_entities = 0

	for ee: Dictionary in _entity_entries:
		var ent: Node3D = ee["node"]
		if ent == null or not is_instance_valid(ent):
			continue
		# Respect permanently vanished NPCs (e.g. Old Shepherd after unsealing Great Bridge)
		if ent.get_meta("permanently_vanished", false):
			sleeping_entities += 1
			continue
		var ep := Vector2(ent.global_position.x, ent.global_position.z)
		ee["pos"] = ep
		var d2 := center.distance_squared_to(ep)
		var was_awake := bool(ee["awake"])
		var should_wake := was_awake
		if was_awake:
			# Keep engaged/alerted combat enemies awake slightly longer so fights never drop mid-chase
			var engaged := ent.has_method("is_engaged_with_player") and bool(ent.call("is_engaged_with_player"))
			var cutoff_r2 := (sleep_r * 1.55) * (sleep_r * 1.55) if engaged else sleep_r2
			if d2 > cutoff_r2:
				should_wake = false
		else:
			if d2 <= wake_r2:
				should_wake = true

		if should_wake != was_awake or (ent.has_method("is_sleep_frozen") and bool(ent.call("is_sleep_frozen")) == should_wake):
			ee["awake"] = should_wake
			if ent.has_method("set_sleep_frozen"):
				ent.call("set_sleep_frozen", not should_wake)
			else:
				ent.process_mode = Node.PROCESS_MODE_INHERIT if should_wake else Node.PROCESS_MODE_DISABLED

		if should_wake:
			awake_entities += 1
			awake_positions.append(ep)
		else:
			sleeping_entities += 1

	# 7. Overworld Interactables (Pickups, Chests, Lore Notes, Ladders, Seals) Sleep / Freeze!
	var i_wake_r2 := (prop_r + 12.0) * (prop_r + 12.0)
	for ie: Dictionary in _interactable_entries:
		var nd: Node3D = ie["node"]
		if nd == null or not is_instance_valid(nd):
			continue
		var d2 := center.distance_squared_to(ie["pos"] as Vector2)
		var show := d2 <= i_wake_r2
		if bool(ie["awake"]) != show:
			ie["awake"] = show
			nd.process_mode = Node.PROCESS_MODE_INHERIT if show else Node.PROCESS_MODE_DISABLED
			if nd.has_method("set_stream_culled"):
				nd.call("set_stream_culled", not show)
			elif not (nd is WorldStateObject):
				nd.visible = show

	# 8. Spatial Static Collider Bubble (disables distant rock/talus/buttress/timber CollisionShape3Ds in Jolt!)
	var c_r2 := col_r * col_r
	active_static_collider_cells = 0
	for cell: Dictionary in _collider_cells:
		var cpos: Vector2 = cell["center"]
		var hx: float = float(cell["half_x"])
		var hz: float = float(cell["half_z"])
		var keep := _dist_sq_point_box(center, cpos, hx, hz) <= c_r2
		if not keep and not awake_positions.is_empty():
			for ap: Vector2 in awake_positions:
				if _dist_sq_point_box(ap, cpos, hx, hz) <= 32.0 * 32.0:
					keep = true
					break
		if bool(cell["enabled"]) != keep:
			cell["enabled"] = keep
			var dis := not keep
			for cs: CollisionShape3D in cell["shapes"]:
				if is_instance_valid(cs):
					cs.disabled = dis
		if keep:
			active_static_collider_cells += 1


func get_active_lightning_distance() -> float:
	var cf := float(_preset.get("camera_far", 212.0))
	return clampf(cf * 0.84, 155.0, 760.0)


func get_stats_summary() -> Dictionary:
	return {
		"preset": str(_preset.get("id", "potato")),
		"zone": _active_zone,
		"terrain_chunks": visible_terrain_chunks,
		"forest_chunks": _forest_lod.visible_chunk_count if _forest_lod else 0,
		"nature_chunks": visible_nature_chunks,
		"pois": visible_pois,
		"awake_entities": awake_entities,
		"sleeping_entities": sleeping_entities,
		"active_lights": active_lights,
		"collider_cells": active_static_collider_cells,
	}


static func _set_sub_vis(subs: Dictionary, key: String, vis: bool) -> void:
	var n: Node3D = subs.get(key, null) as Node3D
	if n != null and is_instance_valid(n) and n.visible != vis:
		n.visible = vis


static func _dist_sq_point_box(p: Vector2, c: Vector2, hx: float, hz: float) -> float:
	var dx := maxf(0.0, absf(p.x - c.x) - hx)
	var dz := maxf(0.0, absf(p.y - c.y) - hz)
	return dx * dx + dz * dz
