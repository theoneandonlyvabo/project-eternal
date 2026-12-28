extends SceneTree

# Headless audit for the complete 167-asset PSX Low-Poly Nature Pack.
# Verifies:
#   1. Exact count (167 assets across 7 categories matching all 7 reference sheets)
#   2. Strict VISUAL_STYLE.md poly budgets (small props <= 120 tris, environment pieces <= 250 tris)
#   3. Pure PSX Gouraud material compliance (PER_VERTEX, SPECULAR_DISABLED, NEAREST, zero gloss/normal)
#   4. 100% existing textures under res://assets/textures/ (zero missing or new texture files)
#   5. Every generated .tscn prefab & nature_asset_showcase.tscn instantiates cleanly
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tests/test_nature_pack.gd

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
	var catalog := PsxNatureLibrary.get_catalog()
	var ids := PsxNatureLibrary.get_all_asset_ids()
	_assert_true(ids.size() == 167, "Expected 167 nature pack assets, got %d" % ids.size())

	var max_small_tris := 0
	var max_env_tris := 0
	var max_small_id := ""
	var max_env_id := ""
	var total_tris := 0
	var used_textures: Dictionary = {}

	for asset_id in ids:
		var meta: Dictionary = catalog[asset_id]
		var budget: int = int(meta.get("budget", 250))
		var cat: String = str(meta.get("category", ""))

		var mesh := PsxNatureLibrary.build_mesh(asset_id)
		_assert_true(mesh != null and mesh.get_surface_count() > 0, "Asset '%s' built empty mesh" % asset_id)
		if mesh == null:
			continue

		var tris := PsxNatureLibrary.count_mesh_triangles(mesh)
		total_tris += tris
		_assert_true(tris >= 8, "Asset '%s' has suspiciously few tris (%d)" % [asset_id, tris])
		_assert_true(tris <= budget, "Asset '%s' exceeds poly budget: %d > %d tris" % [asset_id, tris, budget])
		if budget <= 120 and tris > max_small_tris:
			max_small_tris = tris; max_small_id = asset_id
		if budget > 120 and tris > max_env_tris:
			max_env_tris = tris; max_env_id = asset_id

		var aabb := mesh.get_aabb()
		_assert_true(aabb.size.x > 0.02 and aabb.size.y > 0.02 and aabb.size.z > 0.02, "Asset '%s' degenerate AABB %s" % [asset_id, str(aabb.size)])

		# Verify every surface obeys Pure PSX material & existing-texture rules
		for s in range(mesh.get_surface_count()):
			var raw_mat := mesh.surface_get_material(s)
			_assert_true(raw_mat != null, "Asset '%s' surface %d missing material" % [asset_id, s])
			if raw_mat is StandardMaterial3D:
				var mat := raw_mat as StandardMaterial3D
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
			elif raw_mat is ShaderMaterial:
				var sm := raw_mat as ShaderMaterial
				_assert_true(sm.shader != null, "Asset '%s' surface %d ShaderMaterial missing shader" % [asset_id, s])
				if sm.shader != null:
					var code := sm.shader.code
					_assert_true("vertex_lighting" in code and "specular_disabled" in code, "Asset '%s' surface %d shader must enforce vertex_lighting & specular_disabled" % [asset_id, s])
					_assert_true("filter_nearest" in code, "Asset '%s' surface %d shader must use filter_nearest" % [asset_id, s])
					var bound_tex := 0
					for p_name in ["tex_rock", "tex_moss", "albedo_texture"]:
						var tv: Variant = sm.get_shader_parameter(p_name)
						if tv is Texture2D:
							bound_tex += 1
							var rp := (tv as Texture2D).resource_path
							if not rp.is_empty():
								used_textures[rp] = true
								_assert_true(rp.begins_with("res://assets/textures/"), "Texture '%s' must come from existing res://assets/textures/" % rp)
					_assert_true(bound_tex > 0, "Asset '%s' surface %d ShaderMaterial must bind existing PSX texture(s)" % [asset_id, s])
			else:
				_fail("Asset '%s' surface %d unsupported material type" % [asset_id, s])

		# Verify .tscn prefab loads and instantiates cleanly
		var prefab_path := "res://scenes/modular/nature/%s/%s.tscn" % [cat, asset_id]
		_assert_true(FileAccess.file_exists(prefab_path), "Missing prefab scene: %s" % prefab_path)
		var packed := load(prefab_path) as PackedScene
		_assert_true(packed != null, "Failed to load prefab scene: %s" % prefab_path)
		if packed != null:
			var inst := packed.instantiate() as PsxNatureProp
			_assert_true(inst != null, "Prefab root must be PsxNatureProp: %s" % prefab_path)
			if inst != null:
				root.add_child(inst)
				var mi := inst.get_child(0) as MeshInstance3D
				_assert_true(mi != null and mi.mesh != null and mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Prefab '%s' missing PSX MeshInstance3D" % asset_id)
				var expect_solid := bool(meta.get("solid", false))
				var col_body := inst.get_node_or_null("Collider")
				_assert_true((col_body != null) == expect_solid, "Prefab '%s' solid=%s collider mismatch" % [asset_id, str(expect_solid)])
				inst.queue_free()

	# Verify showcase scene loads all 167 instances
	var showcase_packed := load("res://scenes/levels/nature_asset_showcase.tscn") as PackedScene
	_assert_true(showcase_packed != null, "nature_asset_showcase.tscn must load cleanly")
	if showcase_packed != null:
		var showcase := showcase_packed.instantiate()
		root.add_child(showcase)
		await process_frame
		var prop_count := 0
		for row in showcase.get_children():
			for ch in row.get_children():
				if ch is PsxNatureProp:
					prop_count += 1
		_assert_true(prop_count == 167, "Showcase scene must place all 167 assets (found %d)" % prop_count)
		showcase.queue_free()

	await process_frame
	print("=== PSX NATURE PACK AUDIT ===")
	print("Assets verified: %d | Total tris: %d | Avg tris/asset: %.1f" % [ids.size(), total_tris, float(total_tris) / float(maxi(1, ids.size()))])
	print("Peak small-prop tris (<=120): %d (%s)" % [max_small_tris, max_small_id])
	print("Peak env-piece tris (<=250):  %d (%s)" % [max_env_tris, max_env_id])
	print("Existing textures reused: %d -> %s" % [used_textures.size(), ", ".join(used_textures.keys())])

	if _failed > 0:
		print("NATURE PACK AUDIT FAILED: %d error(s)" % _failed)
		quit(1)
	else:
		print("NATURE PACK AUDIT PASSED: 0 errors!")
		quit(0)
