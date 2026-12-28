extends SceneTree

# Headless audit for the 8-Asset PSX Low-Poly Medieval House Pack.
# Verifies:
#   1. All 8 unique atomic .tscn prefabs exist and instantiate as PsxHouseProp
#   2. Strict Door-Gated Interior Culling:
#        - Interior is NOT rendered while exterior doors are closed (both lived_in & abandoned)
#        - Opening ANY exterior door immediately enables interior rendering
#        - Closing all exterior doors while player is outside re-culls interior once fully shut
#        - Closing exterior doors while player is INSIDE keeps interior rendered
#   3. Real-House Richness & Structural Grounding:
#        - Non-empty Exterior architecture + clutter (>= 20 meshes) & lived-in Interior (>= 15 meshes)
#        - Foundations extend below y = -0.35m (zero float on uneven PS1 terrain)
#        - Sloped-Stair Rule (all stairs built via ModularStairs smooth sloped trimesh)
#   4. Pure PSX Compliance:
#        - All MeshInstance3D have cast_shadow == SHADOW_CASTING_SETTING_OFF
#        - All Light3D have shadow_enabled == false
#        - All lit StandardMaterial3D use PER_VERTEX, SPECULAR_DISABLED, NEAREST, metallic=0, roughness=1, existing res://assets/textures/
#   5. Complete Resident & Environment Profile metadata for every house
#   6. Playable house_asset_showcase.tscn loads cleanly with all 8 unique houses
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/test_house_pack.gd

var _failed: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _fail(msg: String) -> void:
	_failed += 1
	push_error("FAIL: " + msg)


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)


func _collect_subtree(node: Node, out_meshes: Array[MeshInstance3D], out_lights: Array[Light3D], out_stairs: Array[Node]) -> void:
	if node is MeshInstance3D:
		out_meshes.append(node as MeshInstance3D)
	elif node is Light3D:
		out_lights.append(node as Light3D)
	if node.name.begins_with("SlopedStair"):
		out_stairs.append(node)
	for ch in node.get_children():
		_collect_subtree(ch, out_meshes, out_lights, out_stairs)


func _audit_materials(hid: String, meshes: Array[MeshInstance3D], used_textures: Dictionary) -> void:
	for mi in meshes:
		_assert_true(mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s mesh '%s' must disable cast_shadow" % [hid, mi.name])
		var mats: Array[Material] = []
		if mi.material_override != null:
			mats.append(mi.material_override)
		elif mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var sm := mi.get_surface_override_material(s)
				if sm == null:
					sm = mi.mesh.surface_get_material(s)
				if sm != null:
					mats.append(sm)
		for mat in mats:
			if mat is StandardMaterial3D:
				var smat := mat as StandardMaterial3D
				_assert_true(smat.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "%s mesh '%s' must use NEAREST filter" % [hid, mi.name])
				if smat.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
					_assert_true(smat.shading_mode == BaseMaterial3D.SHADING_MODE_PER_VERTEX, "%s mesh '%s' must use SHADING_MODE_PER_VERTEX" % [hid, mi.name])
					_assert_true(smat.specular_mode == BaseMaterial3D.SPECULAR_DISABLED, "%s mesh '%s' must disable specular" % [hid, mi.name])
					_assert_true(is_zero_approx(smat.metallic) and is_equal_approx(smat.roughness, 1.0), "%s mesh '%s' must keep metallic=0 roughness=1" % [hid, mi.name])
				_assert_true(smat.albedo_texture != null, "%s mesh '%s' missing existing PSX texture" % [hid, mi.name])
				if smat.albedo_texture != null:
					var rp := smat.albedo_texture.resource_path
					if not rp.is_empty():
						used_textures[rp] = true
						_assert_true(rp.begins_with("res://assets/textures/"), "%s texture '%s' must live under res://assets/textures/" % [hid, rp])


func _run() -> void:
	var ids := PsxHouseLibrary.get_all_house_ids()
	_assert_true(ids.size() == 8, "Expected 8 unique houses, got %d" % ids.size())

	var used_textures: Dictionary = {}
	var dummy_player := Node3D.new()
	dummy_player.name = "AuditDummyPlayer"
	dummy_player.add_to_group("player")
	dummy_player.position = Vector3(0.0, 0.0, 50.0) # Far outside
	root.add_child(dummy_player)

	for hid in ids:
		var meta := PsxHouseLibrary.get_house_meta(hid)
		for req_key in ["title", "category", "stories", "footprint_xz", "occupation", "personality", "wealth", "environment_fit", "vibe_summary"]:
			_assert_true(meta.has(req_key) and not str(meta[req_key]).is_empty(), "%s missing resident/catalog field '%s'" % [hid, req_key])

		var prefab_path := "res://scenes/modular/houses/%s.tscn" % hid
		_assert_true(FileAccess.file_exists(prefab_path), "Missing house prefab: %s" % prefab_path)
		var packed := load(prefab_path) as PackedScene
		_assert_true(packed != null, "Failed to load house prefab: %s" % prefab_path)
		if packed == null:
			continue

		for state in ["lived_in", "abandoned"]:
			var inst := packed.instantiate() as PsxHouseProp
			_assert_true(inst != null, "Prefab root must be PsxHouseProp: %s" % prefab_path)
			if inst == null:
				continue
			inst.occupancy_state = state
			root.add_child(inst)
			await process_frame

			var ext := inst.get_exterior_root()
			var intr := inst.get_interior_root()
			var doors := inst.get_exterior_doors()
			var bounds := inst.get_interior_bounds()
			_assert_true(ext != null and intr != null, "%s (%s) missing Exterior/Interior roots" % [hid, state])
			_assert_true(doors.size() >= 1, "%s (%s) must have >= 1 interactable exterior door" % [hid, state])
			_assert_true(bounds.size() >= 1, "%s (%s) must define interior AABB bounds" % [hid, state])
			if ext == null or intr == null or doors.is_empty() or bounds.is_empty():
				inst.queue_free()
				await process_frame
				continue

			# 1. Door-Gated Interior Culling Test!
			_assert_true(not inst.is_interior_rendered(), "%s (%s) interior MUST NOT render while door is closed!" % [hid, state])
			_assert_true(not intr.is_visible_in_tree(), "%s (%s) Interior node must not be visible_in_tree before door opens!" % [hid, state])

			# Open first exterior door -> interior MUST immediately become visible!
			var d0 := doors[0]
			_assert_true(d0.is_in_group("interactable"), "%s door must be in 'interactable' group" % hid)
			d0.call("interact", dummy_player)
			_assert_true(inst.is_interior_rendered(), "%s (%s) interior MUST render immediately once door opens!" % [hid, state])
			_assert_true(intr.is_visible_in_tree(), "%s (%s) Interior node must be visible_in_tree after door opens!" % [hid, state])

			# Close door while player is OUTSIDE -> step physics until closed -> interior MUST cull again!
			d0.call("interact", dummy_player)
			for _t in range(45):
				d0.call("_physics_process", 1.0 / 30.0)
			_assert_true(not inst.is_interior_rendered(), "%s (%s) interior MUST re-cull once door finishes closing and player is outside!" % [hid, state])

			# Open door, move player INSIDE bounds, close door -> interior MUST stay rendered!
			d0.call("interact", dummy_player)
			var inside_pt := bounds[0].get_center()
			dummy_player.position = inst.to_global(Vector3(inside_pt.x, bounds[0].position.y + 0.1, inside_pt.z))
			d0.call("interact", dummy_player)
			for _t in range(45):
				d0.call("_physics_process", 1.0 / 30.0)
			_assert_true(inst.is_interior_rendered(), "%s (%s) interior MUST remain rendered if player closed door from inside!" % [hid, state])
			dummy_player.position = Vector3(0.0, 0.0, 50.0)

			# 2. Richness, Sloped-Stair, Grounding & Pure PSX Material Audit (check once per state)
			var ext_meshes: Array[MeshInstance3D] = []
			var intr_meshes: Array[MeshInstance3D] = []
			var all_lights: Array[Light3D] = []
			var all_stairs: Array[Node] = []
			_collect_subtree(ext, ext_meshes, all_lights, all_stairs)
			_collect_subtree(intr, intr_meshes, all_lights, all_stairs)

			_assert_true(ext_meshes.size() >= 25, "%s (%s) exterior looks too sparse (%d meshes)" % [hid, state, ext_meshes.size()])
			_assert_true(intr_meshes.size() >= 18, "%s (%s) interior looks empty (%d meshes)" % [hid, state, intr_meshes.size()])
			_assert_true(all_stairs.size() >= 1, "%s (%s) missing ModularStairs sloped entry/floor stairs" % [hid, state])

			for l in all_lights:
				_assert_true(not l.shadow_enabled, "%s (%s) light '%s' must disable shadow_enabled" % [hid, state, l.name])
			if state == "abandoned":
				_assert_true(all_lights.is_empty(), "%s abandoned mode should have zero active warm lights (found %d)" % [hid, all_lights.size()])

			# Verify foundation penetrates well below y = 0 for sloped terrain grounding
			var min_y := 999.0
			for mi in ext_meshes:
				if mi.mesh != null:
					var gaabb := mi.global_transform * mi.mesh.get_aabb()
					min_y = minf(min_y, gaabb.position.y)
			_assert_true(min_y <= -0.35, "%s foundation min_y=%.2f must sink below -0.35m for slope grounding" % [hid, min_y])

			_audit_materials(hid, ext_meshes, used_textures)
			_audit_materials(hid, intr_meshes, used_textures)

			if state == "lived_in":
				print("  [OK] %-30s | Ext:%3d Intr:%3d | Doors:%d Stairs:%d | MinY:%.2fm | %s" % [
					hid, ext_meshes.size(), intr_meshes.size(), doors.size(), all_stairs.size(), min_y, str(meta["title"])
				])

			inst.queue_free()
			await process_frame

	dummy_player.queue_free()

	# 3. Verify Showcase Scene instantiates all 8 unique houses cleanly
	var sc_packed := load("res://scenes/levels/house_asset_showcase.tscn") as PackedScene
	_assert_true(sc_packed != null, "house_asset_showcase.tscn must load cleanly")
	if sc_packed != null:
		var sc := sc_packed.instantiate()
		root.add_child(sc)
		await process_frame
		var found_ids: Dictionary = {}
		var queue: Array[Node] = [sc]
		while not queue.is_empty():
			var cur := queue.pop_back() as Node
			if cur is PsxHouseProp:
				var hp := cur as PsxHouseProp
				found_ids[hp.house_id] = true
				_assert_true(not hp.is_interior_rendered(), "Showcase house '%s' should start with culled interior!" % hp.house_id)
			for ch in cur.get_children():
				queue.append(ch)
		_assert_true(found_ids.size() == 8, "Showcase must include all 8 unique houses (found %d)" % found_ids.size())
		sc.queue_free()
		await process_frame

	print("=== PSX MEDIEVAL HOUSE PACK AUDIT ===")
	print("Houses verified: %d (lived_in + abandoned) | Existing PSX textures reused: %d" % [ids.size(), used_textures.size()])
	if _failed > 0:
		print("HOUSE PACK AUDIT FAILED: %d error(s)" % _failed)
		quit(1)
	else:
		print("HOUSE PACK AUDIT PASSED: 0 errors!")
		quit(0)
