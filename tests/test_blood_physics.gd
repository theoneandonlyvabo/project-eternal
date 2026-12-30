extends SceneTree
# Automated headless verification for ETERNAFALL's ULTRAKILL-style Dark-Fantasy Blood Physics:
#   1. ZERO floating mid-air splats on CharacterBody3D enemies/player/NPCs or swinging doors
#   2. Real ballistic flight under gravity: splats appear ONLY when flying droplets hit static geometry
#   3. Floor, sloped ramp (conforming 3x3 vertices), and vertical wall splatters + gravity drips
#   4. Narrow fence-post / thin-edge overhang prevention (no giant floating quads on 0.14m posts!)
#   5. High-res 128x128 splats & 64x64 droplets, dark-fantasy desaturated arterial tone, clear_all cleanup
#
# Run:
#   godot --headless --path . -s res://tests/test_blood_physics.gd

var _failed: int = 0


func _initialize() -> void:
	_run_tests.call_deferred()


func _fail(msg: String) -> void:
	_failed += 1
	push_error("FAIL: " + msg)


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)


func _make_static_box(parent: Node3D, node_name: String, pos: Vector3, sz: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.position = pos
	sb.rotation_degrees = rot_deg
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	col.shape = box
	sb.add_child(col)
	parent.add_child(sb)
	return sb


func _run_tests() -> void:
	var t0 := Time.get_ticks_msec()
	var arena := Node3D.new()
	arena.name = "BloodPhysicsTestArena"
	root.add_child(arena)
	current_scene = arena

	# Static ground + vertical wall (at z = +2.2m) + sloped ramp + thin 0.14m fence post
	_make_static_box(arena, "GroundFloor", Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))
	_make_static_box(arena, "StoneWall", Vector3(0.0, 2.0, 2.2), Vector3(12.0, 4.0, 0.5))
	_make_static_box(arena, "SlopedRamp", Vector3(-10.0, 0.5, 0.0), Vector3(6.0, 0.4, 6.0), Vector3(22.0, 0.0, 0.0))
	_make_static_box(arena, "ThinFencePost", Vector3(12.0, 0.8, 0.0), Vector3(0.14, 1.6, 0.14))

	# CharacterBody3D enemy capsule directly in front of open yard (where old bug spawned floating mid-air walls!)
	var enemy_dummy := CharacterBody3D.new()
	enemy_dummy.name = "EnemyCapsuleDummy"
	enemy_dummy.add_to_group("enemies")
	enemy_dummy.add_to_group("damageable")
	enemy_dummy.position = Vector3(0.0, 0.9, -6.0)
	var ecol := CollisionShape3D.new()
	var ecaps := CapsuleShape3D.new()
	ecaps.radius = 0.42
	ecaps.height = 1.80
	ecol.shape = ecaps
	enemy_dummy.add_child(ecol)
	arena.add_child(enemy_dummy)

	# Swinging interactable door directly in front of a second spray test
	var door_pivot := Node3D.new()
	door_pivot.name = "FrontDoorPivot"
	door_pivot.add_to_group("interactable")
	door_pivot.position = Vector3(6.0, 1.0, -6.0)
	arena.add_child(door_pivot)
	var door_body := _make_static_box(door_pivot, "DoorPanelBody", Vector3.ZERO, Vector3(1.3, 2.3, 0.14))
	_assert_true(not PsxBloodDecalPool.is_valid_blood_surface(door_body), "Swinging DoorPanelBody must be rejected as blood surface")
	_assert_true(not PsxBloodDecalPool.is_valid_blood_surface(enemy_dummy), "CharacterBody3D enemy must be rejected as blood surface")

	await process_frame
	await physics_frame
	await physics_frame

	# ------------------------------------------------------------------
	# 1. OPEN YARD HIT RIGHT AT ENEMY CAPSULE -> ZERO FLOATING VERTICAL WALL SPLATS!
	# ------------------------------------------------------------------
	PsxBloodBurst.spawn_at(arena, Vector3(0.0, 1.10, -6.4), Vector3(0.0, 0.05, 1.0), 1.45)
	_assert_true(PsxBloodBurst.get_active_droplet_count(self) >= 16, "Hit must spawn active ballistic droplets in flight")
	# Frame 0 must NOT teleport instant fake splats!
	_assert_true(PsxBloodDecalPool.get_active_splat_count(self) == 0, "Frame 0 must not teleport fake non-physical decals before droplets land")

	# Advance 45 physics ticks (1.5s @ 30 TPS) so all droplets fly through enemy capsule & land on floor
	for _t in range(45):
		await physics_frame

	var yard_total := PsxBloodDecalPool.get_active_splat_count(self)
	var yard_walls := PsxBloodDecalPool.get_wall_splat_count(self)
	_assert_true(yard_total >= 4, "Ballistic droplets must paint floor splatters on arrival (got %d)" % yard_total)
	_assert_true(yard_walls == 0, "Open yard with CharacterBody3D capsule MUST produce 0 floating vertical wall splats (got %d)" % yard_walls)

	# Verify every yard splat sits near the floor (y <= 0.15m), NEVER floating in mid-air!
	var cont := arena.get_node_or_null(PsxBloodDecalPool.CONTAINER_NAME)
	_assert_true(cont != null, "Blood decal pool container must exist")
	if cont != null:
		for c in cont.get_children():
			var mi := c as MeshInstance3D
			if mi != null:
				_assert_true(mi.global_position.y <= 0.15, "Yard floor splat '%s' must stay grounded (y=%.2f)" % [mi.name, mi.global_position.y])

	# ------------------------------------------------------------------
	# 2. HIT DIRECTED AT REAL STATIC STONE WALL -> BALLISTIC DROPLETS PAINT REAL WALL SPLATS!
	# ------------------------------------------------------------------
	PsxBloodDecalPool.clear_all(self)
	_assert_true(PsxBloodDecalPool.get_active_splat_count(self) == 0, "clear_all must wipe decals")
	_assert_true(PsxBloodBurst.get_active_droplet_count(self) == 0, "clear_all must wipe active flying droplets")

	# Spray directly toward StoneWall (at z = +2.2m, front face at z = +1.95m) from z = +0.5m
	PsxBloodBurst.spawn_at(arena, Vector3(0.0, 1.15, 0.5), Vector3(0.0, 0.08, 1.0), 1.55)
	for _t in range(45):
		await physics_frame

	var wall_count := PsxBloodDecalPool.get_wall_splat_count(self)
	var total_after_wall := PsxBloodDecalPool.get_active_splat_count(self)
	_assert_true(wall_count >= 2, "Ballistic jet aimed at real static stone wall must paint wall splatters (got %d)" % wall_count)
	_assert_true(total_after_wall > wall_count, "Parabolic droplets must also paint floor splatters below wall hit")

	# ------------------------------------------------------------------
	# 3. THIN FENCE POST OVERHANG CHECK (0.14m wide post MUST reject giant 0.85m splat!)
	# ------------------------------------------------------------------
	var post_splat := PsxBloodDecalPool.spawn_impact_splat(
		self,
		Vector3(12.0, 0.9, -0.07),
		Vector3(0.0, 0.0, -1.0),
		Vector3(0.0, 0.0, 8.0),
		0.85,
		arena
	)
	if post_splat != null:
		var post_aabb := post_splat.mesh.get_aabb()
		_assert_true(post_aabb.size.x <= 0.26, "Splat on 0.14m fence post must shrink cleanly or be rejected (width=%.2f)" % post_aabb.size.x)

	# ------------------------------------------------------------------
	# 4. SLOPED RAMP CONFORMING 3x3 MESH CHECK
	# ------------------------------------------------------------------
	var space := arena.get_world_3d().direct_space_state
	var ramp_hit := PsxBloodDecalPool.raycast_static_world(space, Vector3(-10.0, 3.0, 0.0), Vector3(-10.0, -2.0, 0.0))
	_assert_true(not ramp_hit.is_empty(), "Ramp static raycast must hit sloped ramp")
	if not ramp_hit.is_empty():
		var ramp_splat := PsxBloodDecalPool.spawn_impact_splat(
			self,
			ramp_hit["position"],
			ramp_hit["normal"],
			Vector3(0.0, -6.0, 2.0),
			0.75,
			arena
		)
		_assert_true(ramp_splat != null, "Sloped ramp must accept conforming splat")
		if ramp_splat != null and ramp_splat.mesh is ArrayMesh:
			var arr := (ramp_splat.mesh as ArrayMesh).surface_get_arrays(0)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			_assert_true(verts.size() == 24, "Medium/large splats must use 3x3 conforming 8-triangle mesh (got %d verts)" % verts.size())
			# Check every vertex hugs the sloped ramp surface closely
			var r_origin := ramp_splat.global_position
			var rn: Vector3 = ramp_hit["normal"]
			for v in verts:
				var world_v := r_origin + v
				var dist_off_plane := absf((world_v - Vector3(ramp_hit["position"])).dot(rn))
				_assert_true(dist_off_plane <= 0.05, "Conforming ramp vertex must hug slope closely (offset=%.3f)" % dist_off_plane)

	# ------------------------------------------------------------------
	# 5. TEXTURE RESOLUTION & DARK-FANTASY TONE CHECK
	# ------------------------------------------------------------------
	PsxBloodDecalPool._ensure_textures_loaded()
	_assert_true(PsxBloodDecalPool._radial_textures.size() == 3, "Must have 3 radial 128x128 splat variants")
	_assert_true(PsxBloodDecalPool._smear_textures.size() == 3, "Must have 3 smear 128x128 splat variants")
	_assert_true(PsxBloodDecalPool._wall_textures.size() == 2, "Must have 2 wall-drip 128x128 splat variants")
	var sample_tex: ImageTexture = PsxBloodDecalPool._radial_textures[0]
	_assert_true(sample_tex.get_width() == 128 and sample_tex.get_height() == 128, "Decal textures must be 128x128 high-res")
	var drop_tex: ImageTexture = PsxBloodBurst._get_droplet_texture()
	_assert_true(drop_tex.get_width() == 64 and drop_tex.get_height() == 64, "Droplet texture must be 64x64 high-res")

	# Check color is muted dark-fantasy crimson (NOT neon pure-red R > 0.75 / G < 0.05!)
	var check_mat := PsxBloodDecalPool._make_splat_material(PsxBloodDecalPool.SPLAT_KIND_RADIAL)
	var fcol: Color = check_mat.get_shader_parameter("fresh_color")
	var dcol: Color = check_mat.get_shader_parameter("dried_color")
	_assert_true(fcol.r <= 0.70 and fcol.r >= 0.45 and fcol.g >= 0.07, "Fresh blood must be desaturated dark-fantasy arterial, not neon (got %s)" % str(fcol))
	_assert_true(dcol.r < fcol.r, "Dried blood must darken relative to fresh blood")

	var elapsed := Time.get_ticks_msec() - t0
	if _failed == 0:
		print("PASS: test_blood_physics (0 failures, %d ms | yard_splats=%d, yard_walls=%d, wall_splats=%d)" % [
			elapsed, yard_total, yard_walls, wall_count
		])
		quit(0)
	else:
		printerr("FAILED: test_blood_physics (%d failures)" % _failed)
		quit(1)
