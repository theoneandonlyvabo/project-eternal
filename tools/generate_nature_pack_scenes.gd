extends SceneTree

# Generates all 167 drag-and-drop PSX low-poly nature .tscn prefabs under scenes/modular/nature/<category>/
# plus the complete gallery showcase scene at scenes/levels/nature_asset_showcase.tscn.
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/generate_nature_pack_scenes.gd

const BASE_DIR := "res://scenes/modular/nature"
const SHOWCASE_PATH := "res://scenes/levels/nature_asset_showcase.tscn"
const PROP_SCRIPT_PATH := "res://scripts/modular/psx_nature_prop.gd"


func _initialize() -> void:
	_run()
	quit(0)


func _run() -> void:
	var catalog := PsxNatureLibrary.get_catalog()
	var ids := PsxNatureLibrary.get_all_asset_ids()
	var categories := ["trees", "bushes", "wood", "rocks", "grass", "flowers", "mushrooms"]

	for cat in categories:
		var abs_dir := ProjectSettings.globalize_path(BASE_DIR + "/" + cat)
		DirAccess.make_dir_recursive_absolute(abs_dir)

	var written := 0
	for asset_id in ids:
		var meta: Dictionary = catalog[asset_id]
		var cat := str(meta["category"])
		var node_name := _to_pascal(asset_id)
		var scene_text := _make_prefab_tscn(node_name, asset_id)
		var out_path := "%s/%s/%s.tscn" % [BASE_DIR, cat, asset_id]
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			push_error("Failed to write prefab: " + out_path)
			continue
		f.store_string(scene_text)
		f.close()
		written += 1

	_build_showcase_scene(catalog)
	print("Generated %d PSX nature prefabs + showcase scene at %s" % [written, SHOWCASE_PATH])


func _to_pascal(snake: String) -> String:
	var parts := snake.split("_")
	var out := ""
	for p in parts:
		if p.length() > 0:
			out += p[0].to_upper() + p.substr(1)
	return out


func _make_prefab_tscn(node_name: String, asset_id: String) -> String:
	return (
		"[gd_scene load_steps=2 format=3]\n\n"
		+ "[ext_resource type=\"Script\" path=\"%s\" id=\"1_prop\"]\n\n" % PROP_SCRIPT_PATH
		+ "[node name=\"%s\" type=\"Node3D\"]\n" % node_name
		+ "script = ExtResource(\"1_prop\")\n"
		+ "asset_id = \"%s\"\n" % asset_id
	)


func _build_showcase_scene(catalog: Dictionary) -> void:
	# Clean studio showcase arranged in readable rows mirroring Reference Image 1!
	var ext_lines: Array[String] = []
	var node_lines: Array[String] = []
	var ext_id := 1

	# Row definitions: [row_name, z_pos, spacing_x, asset_ids]
	var rows: Array = [
		["Row1_LargeTrees", -20.0, 5.4, [
			"tree_dead_tall", "tree_cluster_tall_01", "tree_cluster_tall_02",
			"tree_dead_gnarled", "tree_broadleaf_med_02", "tree_broadleaf_med_03",
			"tree_rugged_med", "tree_rugged_tall",
		]],
		["Row2_MedTreesAndBirch", -12.5, 4.0, [
			"tree_dead_med", "tree_dead_small", "tree_broadleaf_small_01", "tree_broadleaf_small_02",
			"tree_broadleaf_med_01", "tree_dead_forked", "tree_forked_01", "tree_forked_02",
			"tree_birch_dead", "tree_birch_01",
		]],
		["Row3_PinesFrondsSaplings", -5.5, 3.0, [
			"pine_small_01", "pine_small_02", "pine_med_01", "pine_med_02",
			"pine_large_01", "pine_large_02", "tree_frond_small", "tree_frond_med", "tree_frond_tall",
			"sapling_bare_01", "sapling_bare_02", "sapling_bare_03",
			"sapling_round", "sapling_spire", "sapling_young_01", "sapling_young_02",
		]],
		["Row4_BushesFernsBrambles", 2.0, 2.2, [
			"fern_small", "fern_med", "fern_large",
			"rosette_small", "rosette_med", "rosette_large",
			"bramble_bare", "bramble_leafy_01", "bramble_leafy_02", "bramble_flowering",
			"shrub_dead_small", "shrub_dead_med", "shrub_dead_large",
			"bush_round_small", "bush_round_med", "bush_round_large",
			"bush_clump_small", "bush_clump_double", "bush_clump_triple",
		]],
		["Row5_BerryAndFlowerBushes", 6.2, 2.3, [
			"bush_flower_small", "bush_flower_med", "bush_flower_large",
			"bush_berry_blue_small", "bush_berry_blue_med", "bush_berry_blue_large",
			"bush_berry_red_small", "bush_berry_red_med", "bush_berry_red_large",
		]],
		["Row6_Stumps", 10.2, 2.3, [
			"stump_post_01", "stump_post_02", "stump_post_hollow", "stump_post_tall",
			"stump_med_01", "stump_med_02", "stump_med_hollow", "stump_med_tall",
			"stump_large_01", "stump_large_02", "stump_large_hollow", "stump_large_tall",
		]],
		["Row6b_LogsAndBranches", 13.6, 4.1, [
			"log_med_plain", "log_med_branched", "log_med_hollow",
			"log_large_plain", "log_large_branched", "log_large_hollow",
			"branch_twig_bare", "branch_twig_leafy", "branch_med_bare", "branch_large_bare",
			"branch_med_leafy", "branch_large_leafy",
		]],
		["Row7_RocksPlainAndMossy", 17.6, 2.5, [
			"rock_small_01", "rock_small_02", "rock_small_03", "rock_cluster_small",
			"rock_med_01", "rock_med_02", "rock_med_03", "rock_cluster_med",
			"rock_large_01", "rock_large_02", "rock_large_03", "rock_cluster_large",
			"rock_moss_small_01", "rock_moss_small_02", "rock_moss_small_03", "rock_moss_cluster_small",
			"rock_moss_med_01", "rock_moss_med_02", "rock_moss_med_03", "rock_moss_cluster_med",
			"rock_moss_large_01", "rock_moss_large_02", "rock_moss_large_03", "rock_moss_cluster_large",
		]],
		["Row8_GrassAndFlowers", 21.6, 1.35, [
			"grass_tuft_tall_01", "grass_tuft_tall_02", "grass_tuft_wide_01", "grass_tuft_wide_02",
			"grass_patch_tall_01", "grass_patch_tall_02", "grass_patch_short_01", "grass_patch_short_02",
			"flower_clump_red", "flower_clump_blue", "flower_clump_white", "flower_clump_violet", "flower_clump_yellow",
			"flower_spire_yellow", "flower_spire_violet", "flower_spire_red", "flower_spire_white", "flower_spire_blue",
			"flower_sprout_red", "flower_sprout_blue", "flower_sprout_white", "flower_sprout_violet", "flower_sprout_yellow",
		]],
		["Row9_Mushrooms", 24.4, 0.95, [
			"mushroom_round_brown", "mushroom_round_red", "mushroom_round_yellow", "mushroom_round_white",
			"mushroom_round_cluster_brown", "mushroom_round_cluster_red", "mushroom_round_cluster_yellow", "mushroom_round_cluster_white",
			"mushroom_flat_brown", "mushroom_flat_red", "mushroom_flat_yellow", "mushroom_flat_white",
			"mushroom_flat_cluster_brown", "mushroom_flat_cluster_red", "mushroom_flat_cluster_yellow", "mushroom_flat_cluster_white",
			"mushroom_amanita_single", "mushroom_amanita_cluster",
			"mushroom_small_brown", "mushroom_small_red", "mushroom_small_yellow", "mushroom_small_white",
			"mushroom_small_cluster_brown", "mushroom_small_cluster_red", "mushroom_small_cluster_yellow", "mushroom_small_cluster_white",
			"mushroom_cone_brown", "mushroom_cone_red", "mushroom_cone_yellow", "mushroom_cone_white",
			"mushroom_cone_cluster_brown", "mushroom_cone_cluster_red", "mushroom_cone_cluster_yellow", "mushroom_cone_cluster_white",
		]],
	]

	for row in rows:
		var r_name: String = row[0]
		var z_pos: float = float(row[1])
		var step_x: float = float(row[2])
		var items: Array = row[3]
		node_lines.append("[node name=\"%s\" type=\"Node3D\" parent=\".\"]\n" % r_name)
		var total_w := float(maxi(0, items.size() - 1)) * step_x
		var start_x := -total_w * 0.5
		for i in range(items.size()):
			var aid: String = str(items[i])
			var cat := str((catalog[aid] as Dictionary)["category"])
			var res_path := "%s/%s/%s.tscn" % [BASE_DIR, cat, aid]
			var rid := "ext_%d" % ext_id
			ext_id += 1
			ext_lines.append("[ext_resource type=\"PackedScene\" path=\"%s\" id=\"%s\"]" % [res_path, rid])
			var x_pos := start_x + float(i) * step_x
			node_lines.append(
				"[node name=\"%s\" parent=\"%s\" instance=ExtResource(\"%s\")]\n" % [_to_pascal(aid), r_name, rid]
				+ "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.2f, 0, %.2f)\n" % [x_pos, z_pos]
			)

	var sub_blocks := """[sub_resource type="Environment" id="env_1"]
background_mode = 1
background_color = Color(0.58, 0.62, 0.64, 1)
ambient_light_source = 2
ambient_light_color = Color(0.46, 0.48, 0.52, 1)
ambient_light_energy = 0.85
tonemap_mode = 0
fog_enabled = false

[sub_resource type="StandardMaterial3D" id="mat_floor"]
shading_mode = 2
diffuse_mode = 0
specular_mode = 2
albedo_color = Color(0.62, 0.64, 0.62, 1)
roughness = 1.0
texture_filter = 0

[sub_resource type="PlaneMesh" id="mesh_floor"]
material = SubResource("mat_floor")
size = Vector2(110, 74)
"""

	var header := "[gd_scene load_steps=%d format=3]\n\n" % (ext_id + 3)
	var body := """[node name="NatureAssetShowcase" type="Node3D"]

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]
environment = SubResource("env_1")

[node name="KeySunLight" type="DirectionalLight3D" parent="."]
transform = Transform3D(0.866025, -0.353553, 0.353553, 0, 0.707107, 0.707107, -0.5, -0.612372, 0.612372, 0, 20, 0)
light_color = Color(1, 0.96, 0.88, 1)
light_energy = 1.25
shadow_enabled = false

[node name="GroundBounceLight" type="DirectionalLight3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 0, -1, 0, 1, 0, 0, -5, 0)
light_color = Color(0.54, 0.62, 0.68, 1)
light_energy = 0.42
shadow_enabled = false

[node name="FloorGrid" type="MeshInstance3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.02, 2)
mesh = SubResource("mesh_floor")
cast_shadow = 0

[node name="OverviewCamera" type="Camera3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 0.788011, 0.615661, 0, -0.615661, 0.788011, 0, 26, 39)
fov = 48.0
current = true
"""

	var out_text := header + "\n".join(ext_lines) + "\n\n" + sub_blocks + "\n" + body + "\n" + "\n".join(node_lines)
	var f := FileAccess.open(SHOWCASE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("Failed to write showcase scene: " + SHOWCASE_PATH)
		return
	f.store_string(out_text)
	f.close()
