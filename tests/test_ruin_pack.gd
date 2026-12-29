extends SceneTree

# Headless audit for the 12-asset PSX Stone Ruin, Abbey, Quarry & Village Prop Kit.
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/test_ruin_pack.gd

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
	var catalog := PsxRuinLibrary.get_catalog()
	var ids := PsxRuinLibrary.get_all_asset_ids()
	_assert_true(ids.size() == 12, "Expected 12 ruin/quarry kit assets, got %d" % ids.size())

	var total_tris := 0
	var used_textures: Dictionary = {}
	for asset_id in ids:
		var meta: Dictionary = catalog[asset_id]
		var budget := int(meta.get("budget", 250))
		var tier := str(meta.get("tier", "env"))
		var cat := str(meta.get("category", ""))

		var mesh := PsxRuinLibrary.build_mesh(asset_id)
		_assert_true(mesh != null and mesh.get_surface_count() > 0, "Ruin asset '%s' built empty mesh" % asset_id)
		if mesh == null:
			continue

		var tris := PsxRuinLibrary.count_mesh_triangles(mesh)
		total_tris += tris
		print("  %-26s [%-5s] %3d / %3d tris" % [asset_id, tier, tris, budget])
		_assert_true(tris >= 12 and tris <= budget, "Asset '%s' tri count %d out of [12..%d]" % [asset_id, tris, budget])

		var aabb := mesh.get_aabb()
		_assert_true(aabb.size.x > 0.3 and aabb.size.y > 0.8 and aabb.size.z > 0.3, "Asset '%s' degenerate AABB %s" % [asset_id, str(aabb.size)])
		_assert_true(aabb.position.y <= 0.05, "Asset '%s' must be grounded <= 0.05 (got %.3f)" % [asset_id, aabb.position.y])

		for s in range(mesh.get_surface_count()):
			var mat := mesh.surface_get_material(s) as StandardMaterial3D
			_assert_true(mat != null, "Asset '%s' surface %d missing StandardMaterial3D" % [asset_id, s])
			if mat == null:
				continue
			_assert_true(mat.shading_mode == BaseMaterial3D.SHADING_MODE_PER_VERTEX, "Asset '%s' surface %d must use PER_VERTEX" % [asset_id, s])
			_assert_true(mat.specular_mode == BaseMaterial3D.SPECULAR_DISABLED, "Asset '%s' surface %d must disable specular" % [asset_id, s])
			_assert_true(mat.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "Asset '%s' surface %d must use NEAREST" % [asset_id, s])
			_assert_true(mat.albedo_texture != null and mat.albedo_texture.resource_path.begins_with("res://assets/textures/"), "Asset '%s' surface %d must bind existing PSX texture" % [asset_id, s])
			if mat.albedo_texture != null:
				used_textures[mat.albedo_texture.resource_path] = true

		var prefab_path := "res://scenes/modular/ruins/%s/%s.tscn" % [cat, asset_id]
		_assert_true(FileAccess.file_exists(prefab_path), "Missing ruin prefab: %s" % prefab_path)
		var packed := load(prefab_path) as PackedScene
		_assert_true(packed != null, "Failed to load ruin prefab: %s" % prefab_path)
		if packed != null:
			var inst := packed.instantiate() as PsxRuinProp
			_assert_true(inst != null, "Prefab root must be PsxRuinProp: %s" % prefab_path)
			if inst != null:
				root.add_child(inst)
				var col_body := inst.get_node_or_null("Collider") as StaticBody3D
				_assert_true(col_body != null and col_body.get_child_count() > 0, "Ruin prefab '%s' missing Collider" % asset_id)
				inst.queue_free()

	var showcase_packed := load("res://scenes/levels/ruin_asset_showcase.tscn") as PackedScene
	_assert_true(showcase_packed != null, "ruin_asset_showcase.tscn must load cleanly")
	if showcase_packed != null:
		var showcase := showcase_packed.instantiate()
		root.add_child(showcase)
		await process_frame
		var found := 0
		for grp in showcase.get_children():
			for ch in grp.get_children():
				if ch is PsxRuinProp:
					found += 1
		_assert_true(found == 12, "ruin_asset_showcase.tscn must place all 12 assets (found %d)" % found)
		showcase.queue_free()

	await process_frame
	print("=== PSX STONE RUIN & QUARRY KIT AUDIT ===")
	print("Assets verified: %d | Total tris: %d | Existing textures reused: %d" % [ids.size(), total_tris, used_textures.size()])
	if _failed > 0:
		print("RUIN PACK AUDIT FAILED: %d error(s)" % _failed)
		quit(1)
	else:
		print("RUIN PACK AUDIT PASSED: 0 errors!")
		quit(0)
