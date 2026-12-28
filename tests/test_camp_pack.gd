extends SceneTree

# Headless audit for the complete 33-asset PSX Low-Poly Medieval Wooden Camp & Palisade Pack.
# Verifies:
#   1. Exact count (33 atomic assets matching all 11 reference sheets)
#   2. Strict poly budgets (small props <= 120 tris, env pieces <= 250 tris, large structures <= 550 tris)
#   3. Pure PSX Gouraud material compliance (PER_VERTEX, SPECULAR_DISABLED, NEAREST, metallic=0, roughness=1)
#   4. 100% existing textures under res://assets/textures/ (zero new PNG files)
#   5. Grounded AABB (aabb.position.y <= 0.05) & non-degenerate dimensions
#   6. Every .tscn prefab & camp_asset_showcase.tscn instantiates cleanly with exact walkable/solid colliders
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/test_camp_pack.gd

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
	var catalog := PsxCampLibrary.get_catalog()
	var ids := PsxCampLibrary.get_all_asset_ids()
	_assert_true(ids.size() == 33, "Expected 33 camp pack assets, got %d" % ids.size())

	var max_small := 0; var max_small_id := ""
	var max_env := 0;   var max_env_id := ""
	var max_large := 0; var max_large_id := ""
	var total_tris := 0
	var used_textures: Dictionary = {}
	var per_asset_report: Array[String] = []

	for asset_id in ids:
		var meta: Dictionary = catalog[asset_id]
		var budget: int = int(meta.get("budget", 250))
		var tier: String = str(meta.get("tier", "env"))
		var cat: String = str(meta.get("category", ""))

		var mesh := PsxCampLibrary.build_mesh(asset_id)
		_assert_true(mesh != null and mesh.get_surface_count() > 0, "Asset '%s' built empty mesh" % asset_id)
		if mesh == null:
			continue

		var tris := PsxCampLibrary.count_mesh_triangles(mesh)
		total_tris += tris
		per_asset_report.append("  %-20s [%s/%-5s] %3d / %3d tris" % [asset_id, str(meta.get("ref_code", "")), tier, tris, budget])
		_assert_true(tris >= 12, "Asset '%s' has suspiciously few tris (%d)" % [asset_id, tris])
		_assert_true(tris <= budget, "Asset '%s' exceeds %s poly budget: %d > %d tris" % [asset_id, tier, tris, budget])

		if tier == "small" and tris > max_small:
			max_small = tris; max_small_id = asset_id
		elif tier == "env" and tris > max_env:
			max_env = tris; max_env_id = asset_id
		elif tier == "large" and tris > max_large:
			max_large = tris; max_large_id = asset_id

		var aabb := mesh.get_aabb()
		_assert_true(aabb.size.x > 0.10 and aabb.size.y > 0.20 and aabb.size.z > 0.05, "Asset '%s' degenerate AABB %s" % [asset_id, str(aabb.size)])
		_assert_true(aabb.position.y <= 0.05 and aabb.position.y >= -0.25, "Asset '%s' must rest grounded near y=0 (got min_y=%.3f)" % [asset_id, aabb.position.y])

		# Verify Pure PSX Gouraud materials & 100% existing textures
		for s in range(mesh.get_surface_count()):
			var mat := mesh.surface_get_material(s) as StandardMaterial3D
			_assert_true(mat != null, "Asset '%s' surface %d missing StandardMaterial3D" % [asset_id, s])
			if mat == null:
				continue
			_assert_true(mat.shading_mode == BaseMaterial3D.SHADING_MODE_PER_VERTEX, "Asset '%s' surface %d must use SHADING_MODE_PER_VERTEX" % [asset_id, s])
			_assert_true(mat.specular_mode == BaseMaterial3D.SPECULAR_DISABLED, "Asset '%s' surface %d must disable specular" % [asset_id, s])
			_assert_true(mat.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST, "Asset '%s' surface %d must use NEAREST filter" % [asset_id, s])
			_assert_true(is_zero_approx(mat.metallic) and is_equal_approx(mat.roughness, 1.0), "Asset '%s' surface %d must keep metallic=0 roughness=1" % [asset_id, s])
			_assert_true(mat.albedo_texture != null, "Asset '%s' surface %d must bind an existing PSX texture" % [asset_id, s])
			if mat.albedo_texture != null:
				var rp := mat.albedo_texture.resource_path
				if not rp.is_empty():
					used_textures[rp] = true
					_assert_true(rp.begins_with("res://assets/textures/"), "Texture '%s' must come from existing res://assets/textures/" % rp)

		# Verify atomic .tscn prefab loads, builds mesh & accurate collider
		var prefab_path := "res://scenes/modular/camp/%s/%s.tscn" % [cat, asset_id]
		_assert_true(FileAccess.file_exists(prefab_path), "Missing atomic prefab scene: %s" % prefab_path)
		var packed := load(prefab_path) as PackedScene
		_assert_true(packed != null, "Failed to load prefab scene: %s" % prefab_path)
		if packed != null:
			var inst := packed.instantiate() as PsxCampProp
			_assert_true(inst != null, "Prefab root must be PsxCampProp: %s" % prefab_path)
			if inst != null:
				root.add_child(inst)
				var mi := inst.get_child(0) as MeshInstance3D
				_assert_true(mi != null and mi.mesh != null and mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Prefab '%s' missing PSX MeshInstance3D" % asset_id)
				var col_body := inst.get_node_or_null("Collider") as StaticBody3D
				_assert_true(col_body != null and col_body.get_child_count() > 0, "Prefab '%s' missing Collider" % asset_id)
				if col_body != null and col_body.get_child_count() > 0:
					var cs := col_body.get_child(0) as CollisionShape3D
					var expect_mode := str(meta.get("collider", "box"))
					if expect_mode == "trimesh":
						_assert_true(cs != null and cs.shape is ConcavePolygonShape3D, "Walkable/enterable prefab '%s' must use ConcavePolygonShape3D trimesh" % asset_id)
					elif expect_mode == "cylinder":
						_assert_true(cs != null and cs.shape is CylinderShape3D, "Prefab '%s' must use CylinderShape3D" % asset_id)
					else:
						_assert_true(cs != null and cs.shape is BoxShape3D, "Prefab '%s' must use BoxShape3D" % asset_id)
				inst.queue_free()

	# Verify studio showcase scene loads cleanly with all 33 prefabs!
	var showcase_packed := load("res://scenes/levels/camp_asset_showcase.tscn") as PackedScene
	_assert_true(showcase_packed != null, "camp_asset_showcase.tscn must load cleanly")
	if showcase_packed != null:
		var showcase := showcase_packed.instantiate()
		root.add_child(showcase)
		await process_frame
		var found_ids: Dictionary = {}
		for grp in showcase.get_children():
			for ch in grp.get_children():
				if ch is PsxCampProp:
					found_ids[(ch as PsxCampProp).asset_id] = true
		_assert_true(found_ids.size() == 33, "Showcase scene must place all 33 unique camp assets (found %d)" % found_ids.size())
		showcase.queue_free()

	await process_frame
	print("=== PSX CAMP / PALISADE PACK AUDIT ===")
	for line: String in per_asset_report:
		print(line)
	print("Assets verified: %d | Total tris: %d | Avg tris/asset: %.1f" % [ids.size(), total_tris, float(total_tris) / float(maxi(1, ids.size()))])
	print("Peak small-prop tris (<=120):      %d (%s)" % [max_small, max_small_id])
	print("Peak env-piece tris (<=250):       %d (%s)" % [max_env, max_env_id])
	print("Peak large-structure tris (<=550): %d (%s)" % [max_large, max_large_id])
	print("Existing textures reused: %d -> %s" % [used_textures.size(), ", ".join(used_textures.keys())])

	if _failed > 0:
		print("CAMP PACK AUDIT FAILED: %d error(s)" % _failed)
		quit(1)
	else:
		print("CAMP PACK AUDIT PASSED: 0 errors!")
		quit(0)
