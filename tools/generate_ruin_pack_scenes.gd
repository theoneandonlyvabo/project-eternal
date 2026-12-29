extends SceneTree

# Generates all 12 atomic drag-and-drop PSX Stone Ruin, Abbey, Quarry & Village .tscn prefabs under
#   res://scenes/modular/ruins/<category>/<asset_id>.tscn
# plus the showcase gallery at res://scenes/levels/ruin_asset_showcase.tscn.
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/generate_ruin_pack_scenes.gd

const BASE_DIR := "res://scenes/modular/ruins"
const SHOWCASE_PATH := "res://scenes/levels/ruin_asset_showcase.tscn"
const PROP_SCRIPT_PATH := "res://scripts/modular/psx_ruin_prop.gd"


func _initialize() -> void:
	_run()
	quit(0)


func _run() -> void:
	var catalog := PsxRuinLibrary.get_catalog()
	var ids := PsxRuinLibrary.get_all_asset_ids()
	for cat: String in ["landmarks", "quarry", "ruins", "village"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BASE_DIR + "/" + cat))

	var written := 0
	for asset_id in ids:
		var meta: Dictionary = catalog[asset_id]
		var cat := str(meta["category"])
		var out_path := "%s/%s/%s.tscn" % [BASE_DIR, cat, asset_id]
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			push_error("Failed to write ruin prefab: " + out_path)
			continue
		f.store_string(
			"[gd_scene load_steps=2 format=3]\n\n"
			+ "[ext_resource type=\"Script\" path=\"%s\" id=\"1_prop\"]\n\n" % PROP_SCRIPT_PATH
			+ "[node name=\"%s\" type=\"Node3D\"]\n" % _to_pascal(asset_id)
			+ "script = ExtResource(\"1_prop\")\n"
			+ "asset_id = \"%s\"\n" % asset_id
		)
		f.close()
		written += 1

	_build_showcase_scene(catalog)
	print("Generated %d PSX ruin/quarry prefabs + showcase scene at %s" % [written, SHOWCASE_PATH])


func _to_pascal(snake: String) -> String:
	var parts := snake.split("_")
	var out := ""
	for p in parts:
		if p.length() > 0:
			out += p[0].to_upper() + p.substr(1)
	return out


func _build_showcase_scene(catalog: Dictionary) -> void:
	var placements: Array = [
		["Row1_Landmarks", "awakening_altar_chamber", Vector3(-16.0, 0.0, -8.0)],
		["Row1_Landmarks", "hilltop_abbey_gatehouse", Vector3(  0.0, 0.0, -9.0)],
		["Row1_Landmarks", "ruined_gothic_chapel",    Vector3( 17.5, 0.0, -8.5)],
		["Row2_QuarryAndArch", "mine_portal_timber",  Vector3(-12.0, 0.0,  6.5)],
		["Row2_QuarryAndArch", "stone_gateway_arch",  Vector3( -3.5, 0.0,  6.5)],
		["Row2_QuarryAndArch", "stone_village_well",  Vector3(  4.5, 0.0,  6.5)],
		["Row2_QuarryAndArch", "broken_wooden_cart",  Vector3( 10.5, 0.0,  6.5)],
		["Row3_MicroRuins", "ruined_pillar_tall",     Vector3(-10.0, 0.0, 14.0)],
		["Row3_MicroRuins", "ruined_pillar_broken",   Vector3( -5.0, 0.0, 14.0)],
		["Row3_MicroRuins", "ruined_wall_corner",     Vector3(  1.0, 0.0, 14.0)],
		["Row3_MicroRuins", "waystone_cairn",         Vector3(  7.0, 0.0, 14.0)],
		["Row3_MicroRuins", "weathered_signpost",     Vector3( 11.5, 0.0, 14.0)],
	]

	var ext_lines: Array[String] = []
	var node_lines: Array[String] = []
	var groups_created: Dictionary = {}
	var ext_id := 1
	for entry: Array in placements:
		var gname := str(entry[0])
		var aid := str(entry[1])
		var pos: Vector3 = entry[2] as Vector3
		if not groups_created.has(gname):
			groups_created[gname] = true
			node_lines.append("[node name=\"%s\" type=\"Node3D\" parent=\".\"]\n" % gname)
		var cat := str((catalog[aid] as Dictionary)["category"])
		var rid := "ext_%d" % ext_id
		ext_id += 1
		ext_lines.append("[ext_resource type=\"PackedScene\" path=\"%s/%s/%s.tscn\" id=\"%s\"]" % [BASE_DIR, cat, aid, rid])
		node_lines.append(
			"[node name=\"%s\" parent=\"%s\" instance=ExtResource(\"%s\")]\n" % [_to_pascal(aid), gname, rid]
			+ "transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.2f, %.2f, %.2f)\n" % [pos.x, pos.y, pos.z]
		)

	var sub_blocks := """[sub_resource type="Environment" id="env_1"]
background_mode = 1
background_color = Color(0.46, 0.50, 0.52, 1)
ambient_light_source = 2
ambient_light_color = Color(0.44, 0.46, 0.50, 1)
ambient_light_energy = 0.88
tonemap_mode = 0
fog_enabled = false

[sub_resource type="StandardMaterial3D" id="mat_floor"]
shading_mode = 2
diffuse_mode = 0
specular_mode = 2
albedo_color = Color(0.48, 0.50, 0.50, 1)
roughness = 1.0
texture_filter = 0

[sub_resource type="PlaneMesh" id="mesh_floor"]
material = SubResource("mat_floor")
size = Vector2(64, 44)
"""
	var header := "[gd_scene load_steps=%d format=3]\n\n" % (ext_id + 3)
	var body := """[node name="RuinAssetShowcase" type="Node3D"]

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]
environment = SubResource("env_1")

[node name="KeySunLight" type="DirectionalLight3D" parent="."]
transform = Transform3D(0.866025, -0.353553, 0.353553, 0, 0.707107, 0.707107, -0.5, -0.612372, 0.612372, 0, 22, 0)
light_color = Color(1, 0.96, 0.88, 1)
light_energy = 1.25
shadow_enabled = false

[node name="GroundBounceLight" type="DirectionalLight3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 0, -1, 0, 1, 0, 0, -5, 0)
light_color = Color(0.52, 0.58, 0.64, 1)
light_energy = 0.44
shadow_enabled = false

[node name="FloorStudio" type="MeshInstance3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.02, 2)
mesh = SubResource("mesh_floor")
cast_shadow = 0

[node name="OverviewCamera" type="Camera3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 0.766044, 0.642788, 0, -0.642788, 0.766044, 0, 18, 28)
fov = 48.0
current = true
"""
	var f := FileAccess.open(SHOWCASE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(header + "\n".join(ext_lines) + "\n\n" + sub_blocks + "\n" + body + "\n" + "\n".join(node_lines))
		f.close()
