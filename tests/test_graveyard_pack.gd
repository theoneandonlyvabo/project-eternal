extends SceneTree

# Headless Audit Test for the 19-Asset PSX Graveyard & Grand Ruined Gothic Chapel Pack.

var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_errors += 1
		push_error("FAIL: " + msg)


func _run() -> void:
	var catalog := PsxGraveyardLibrary.get_catalog()
	var ids := PsxGraveyardLibrary.get_all_asset_ids()
	_assert_true(ids.size() == 19, "Expected 19 graveyard & chapel assets, got %d" % ids.size())

	var total_tris := 0
	var tex_paths: Dictionary = {}

	for asset_id in ids:
		var meta: Dictionary = catalog[asset_id]
		var cat := str(meta["category"])
		var budget := int(meta.get("budget", 250))
		var prefab_path := "res://scenes/modular/graveyard/%s/%s.tscn" % [cat, asset_id]
		_assert_true(ResourceLoader.exists(prefab_path), "Missing graveyard prefab: " + prefab_path)

		var mesh := PsxGraveyardLibrary.build_mesh(asset_id)
		_assert_true(mesh != null and mesh.get_surface_count() > 0, "Empty mesh for " + asset_id)
		var tris := PsxGraveyardLibrary.count_mesh_triangles(mesh)
		total_tris += tris
		print("  %-26s [%-10s] %4d / %4d tris" % [asset_id, cat, tris, budget])
		_assert_true(tris >= 12 and tris <= budget, "Asset '%s' tri count %d out of [12..%d]" % [asset_id, tris, budget])

		var aabb := mesh.get_aabb()
		_assert_true(aabb.size.x > 0.3 and aabb.size.y > 0.15 and aabb.size.z > 0.15, "Asset '%s' degenerate AABB %s" % [asset_id, str(aabb.size)])
		_assert_true(aabb.position.y <= 0.10, "Asset '%s' must be grounded <= 0.10 (got %.3f)" % [asset_id, aabb.position.y])

		for s in range(mesh.get_surface_count()):
			var mat := mesh.surface_get_material(s) as StandardMaterial3D
			_assert_true(mat != null, "Asset '%s' surface %d missing StandardMaterial3D" % [asset_id, s])
			if mat != null:
				_assert_true(mat.shading_mode == BaseMaterial3D.SHADING_MODE_PER_VERTEX, "Asset '%s' must use SHADING_MODE_PER_VERTEX" % asset_id)
				_assert_true(mat.specular_mode == BaseMaterial3D.SPECULAR_DISABLED, "Asset '%s' must use SPECULAR_DISABLED" % asset_id)
				_assert_true(mat.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "Asset '%s' must use TEXTURE_FILTER_NEAREST" % asset_id)
				if mat.albedo_texture != null and not mat.albedo_texture.resource_path.is_empty():
					tex_paths[mat.albedo_texture.resource_path] = true

		# Instantiate atomic .tscn and verify collider + light shafts on Grand Ruined Chapel
		var ps := load(prefab_path) as PackedScene
		_assert_true(ps != null, "Failed to load prefab scene: " + prefab_path)
		if ps != null:
			var inst := ps.instantiate() as Node3D
			root.add_child(inst)
			var exp_col := str(meta.get("collider", "box")) != "none"
			var sb := inst.get_node_or_null("Collider") as StaticBody3D
			if exp_col:
				_assert_true(sb != null, "Solid asset '%s' missing Collider" % asset_id)
			if asset_id == "grand_ruined_chapel":
				_assert_true(inst.get_node_or_null("ChapelLightShafts") != null, "Grand Ruined Chapel must mount ChapelLightShafts")
				_assert_true(aabb.size.x >= 16.0 and aabb.size.z >= 26.0 and aabb.size.y >= 22.0, "Grand Ruined Chapel scale too small: %s" % str(aabb.size))
			root.remove_child(inst)
			inst.queue_free()

	# Verify showcase loads cleanly
	var sc := load("res://scenes/levels/graveyard_asset_showcase.tscn") as PackedScene
	_assert_true(sc != null, "Failed to load graveyard_asset_showcase.tscn")
	if sc != null:
		var sinst := sc.instantiate()
		root.add_child(sinst)
		root.remove_child(sinst)
		sinst.queue_free()

	print("=== PSX GRAVEYARD & GRAND RUINED CHAPEL PACK AUDIT ===")
	print("Assets verified: %d | Total tris: %d | PSX textures used: %d" % [ids.size(), total_tris, tex_paths.size()])
	if _errors == 0:
		print("GRAVEYARD PACK AUDIT PASSED: 0 errors!")
	else:
		push_error("GRAVEYARD PACK AUDIT FAILED with %d errors!" % _errors)
	quit(1 if _errors > 0 else 0)
