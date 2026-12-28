extends SceneTree

# Generates all 8 atomic standalone PSX Low-Poly Medieval House .tscn prefabs under
# res://scenes/modular/houses/ plus the playable studio gallery showcase at
# res://scenes/levels/house_asset_showcase.tscn.
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/generate_house_pack_scenes.gd

const BASE_DIR := "res://scenes/modular/houses"
const SHOWCASE_PATH := "res://scenes/levels/house_asset_showcase.tscn"
const PROP_SCRIPT_PATH := "res://scripts/modular/psx_house_prop.gd"
const PLAYER_SCENE_PATH := "res://scenes/player/player.tscn"


func _initialize() -> void:
	_run()
	quit(0)


func _run() -> void:
	var abs_dir := ProjectSettings.globalize_path(BASE_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)

	var ids := PsxHouseLibrary.get_all_house_ids()
	var written := 0
	for hid in ids:
		var node_name := _to_pascal(hid)
		var out_path := "%s/%s.tscn" % [BASE_DIR, hid]
		var scene_text := _make_prefab_tscn(node_name, hid)
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			push_error("Failed to write house prefab: " + out_path)
			continue
		f.store_string(scene_text)
		f.close()
		written += 1

	_build_showcase_scene(ids)
	print("Generated %d PSX medieval house prefabs + playable showcase scene at %s" % [written, SHOWCASE_PATH])


func _to_pascal(snake: String) -> String:
	var parts := snake.split("_")
	var out := ""
	for p in parts:
		if p.length() > 0:
			out += p[0].to_upper() + p.substr(1)
	return out


func _make_prefab_tscn(node_name: String, house_id: String) -> String:
	return (
		"[gd_scene load_steps=2 format=3]\n\n"
		+ "[ext_resource type=\"Script\" path=\"%s\" id=\"1_house\"]\n\n" % PROP_SCRIPT_PATH
		+ "[node name=\"%s\" type=\"Node3D\"]\n" % node_name
		+ "script = ExtResource(\"1_house\")\n"
		+ "house_id = \"%s\"\n" % house_id
		+ "occupancy_state = \"lived_in\"\n"
		+ "start_doors_open = false\n"
		+ "cull_interior_when_closed = true\n"
		+ "enable_lights = true\n"
	)


func _build_showcase_scene(ids: Array[String]) -> void:
	var ext_lines: Array[String] = []
	var ext_by_id: Dictionary = {}
	var ext_idx := 1

	ext_lines.append("[ext_resource type=\"PackedScene\" path=\"%s\" id=\"ext_player\"]" % PLAYER_SCENE_PATH)
	ext_lines.append("[ext_resource type=\"Texture2D\" path=\"res://assets/textures/nature/psx_grass.png\" id=\"ext_grass\"]")
	ext_lines.append("[ext_resource type=\"Texture2D\" path=\"res://assets/textures/nature/psx_dirt.png\" id=\"ext_dirt\"]")

	for hid in ids:
		var rid := "ext_%d" % ext_idx
		ext_idx += 1
		ext_by_id[hid] = rid
		ext_lines.append("[ext_resource type=\"PackedScene\" path=\"%s/%s.tscn\" id=\"%s\"]" % [BASE_DIR, hid, rid])

	# Row 1 (North side, facing +Z toward boulevard) & Row 2 (South side, facing -Z toward boulevard)
	var row1: Array = [
		["house_woodcutter_cabin", -27.0, -18.0],
		["house_stilt_lakehouse", -9.0, -18.0],
		["house_stone_hearth_cottage", 9.0, -18.0],
		["house_nordic_longhouse", 27.0, -18.0],
	]
	var row2: Array = [
		["house_raised_daub_homestead", -31.0, 18.0],
		["house_colonnade_thatch_hall", -12.0, 18.0],
		["house_chimney_plaster_cottage", 6.5, 18.0],
		["house_archway_bridge_manor", 28.5, 18.0],
	]

	var node_lines: Array[String] = []
	node_lines.append("[node name=\"Row1_RuralHouses\" type=\"Node3D\" parent=\".\"]\n")
	for item in row1:
		var hid: String = str(item[0])
		var x: float = float(item[1])
		var z: float = float(item[2])
		node_lines.append(
			"[node name=\"%s\" parent=\"Row1_RuralHouses\" instance=ExtResource(\"%s\")]\n" % [_to_pascal(hid), ext_by_id[hid]]
			+ "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.2f, 0, %.2f)\n" % [x, z]
		)

	node_lines.append("[node name=\"Row2_TownHouses\" type=\"Node3D\" parent=\".\"]\n")
	for item in row2:
		var hid: String = str(item[0])
		var x: float = float(item[1])
		var z: float = float(item[2])
		# Rotated 180 deg around Y to face -Z toward the central boulevard
		node_lines.append(
			"[node name=\"%s\" parent=\"Row2_TownHouses\" instance=ExtResource(\"%s\")]\n" % [_to_pascal(hid), ext_by_id[hid]]
			+ "transform = Transform3D(-1, 0, 0, 0, 1, 0, 0, 0, -1, %.2f, 0, %.2f)\n" % [x, z]
		)

	node_lines.append("[node name=\"Row3_AbandonedCompare\" type=\"Node3D\" parent=\".\"]\n")
	node_lines.append(
		"[node name=\"AbandonedStoneCottage\" parent=\"Row3_AbandonedCompare\" instance=ExtResource(\"%s\")]\n" % ext_by_id["house_stone_hearth_cottage"]
		+ "transform = Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, -52.00, 0, -8.50)\n"
		+ "occupancy_state = \"abandoned\"\n"
	)
	node_lines.append(
		"[node name=\"AbandonedColonnadeHall\" parent=\"Row3_AbandonedCompare\" instance=ExtResource(\"%s\")]\n" % ext_by_id["house_colonnade_thatch_hall"]
		+ "transform = Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, -52.00, 0, 10.50)\n"
		+ "occupancy_state = \"abandoned\"\n"
	)

	var sub_blocks := """[sub_resource type="ProceduralSkyMaterial" id="sky_mat"]
sky_top_color = Color(0.18, 0.24, 0.26, 1)
sky_horizon_color = Color(0.76, 0.75, 0.63, 1)
ground_bottom_color = Color(0.18, 0.21, 0.17, 1)
ground_horizon_color = Color(0.56, 0.58, 0.48, 1)

[sub_resource type="Sky" id="sky_1"]
sky_material = SubResource("sky_mat")

[sub_resource type="Environment" id="env_1"]
background_mode = 2
sky = SubResource("sky_1")
ambient_light_source = 2
ambient_light_color = Color(0.42, 0.44, 0.46, 1)
ambient_light_energy = 0.82
tonemap_mode = 0
glow_enabled = false
fog_enabled = true
fog_mode = 1
fog_light_color = Color(0.68, 0.69, 0.60, 1)
fog_sun_scatter = 0.0
fog_aerial_perspective = 0.0
fog_depth_begin = 58.0
fog_depth_end = 190.0

[sub_resource type="StandardMaterial3D" id="mat_grass"]
shading_mode = 2
diffuse_mode = 0
specular_mode = 2
albedo_color = Color(0.84, 0.88, 0.66, 1)
albedo_texture = ExtResource("ext_grass")
roughness = 1.0
uv1_scale = Vector3(38, 24, 1)
texture_filter = 0

[sub_resource type="PlaneMesh" id="mesh_grass"]
material = SubResource("mat_grass")
size = Vector2(150, 96)

[sub_resource type="StandardMaterial3D" id="mat_road"]
shading_mode = 2
diffuse_mode = 0
specular_mode = 2
albedo_color = Color(0.96, 0.86, 0.72, 1)
albedo_texture = ExtResource("ext_dirt")
roughness = 1.0
uv1_scale = Vector3(26, 3, 1)
texture_filter = 0

[sub_resource type="PlaneMesh" id="mesh_road"]
material = SubResource("mat_road")
size = Vector2(118, 8.5)

[sub_resource type="BoxShape3D" id="col_ground"]
size = Vector3(150, 1, 96)
"""

	var total_load_steps := ext_lines.size() + 8 + 1
	var header := "[gd_scene load_steps=%d format=3]\n\n" % total_load_steps
	var body := """[node name="HouseAssetShowcase" type="Node3D"]

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]
environment = SubResource("env_1")

[node name="KeySunLight" type="DirectionalLight3D" parent="."]
transform = Transform3D(0.866025, -0.353553, 0.353553, 0, 0.707107, 0.707107, -0.5, -0.612372, 0.612372, 0, 26, 0)
light_color = Color(1, 0.94, 0.82, 1)
light_energy = 1.20
shadow_enabled = false

[node name="GroundBounceLight" type="DirectionalLight3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 0, -1, 0, 1, 0, 0, -5, 0)
light_color = Color(0.48, 0.56, 0.52, 1)
light_energy = 0.42
shadow_enabled = false

[node name="GroundBody" type="StaticBody3D" parent="."]

[node name="FloorGrid" type="MeshInstance3D" parent="GroundBody"]
mesh = SubResource("mesh_grass")
cast_shadow = 0

[node name="RoadStrip" type="MeshInstance3D" parent="GroundBody"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -2, 0.02, 0)
mesh = SubResource("mesh_road")
cast_shadow = 0

[node name="GroundCol" type="CollisionShape3D" parent="GroundBody"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.5, 0)
shape = SubResource("col_ground")

[node name="OverviewCamera" type="Camera3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 0.766044, 0.642788, 0, -0.642788, 0.766044, 0, 32, 48)
fov = 50.0

[node name="Player" parent="." instance=ExtResource("ext_player")]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.15, 0)
"""

	var out_text := header + "\n".join(ext_lines) + "\n\n" + sub_blocks + "\n" + body + "\n" + "\n".join(node_lines)
	var f := FileAccess.open(SHOWCASE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("Failed to write house showcase scene: " + SHOWCASE_PATH)
		return
	f.store_string(out_text)
	f.close()
