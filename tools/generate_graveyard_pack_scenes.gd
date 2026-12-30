extends SceneTree

# Generates all 19 atomic drag-and-drop PSX Graveyard & Grand Ruined Gothic Chapel .tscn prefabs under
#   res://scenes/modular/graveyard/<category>/<asset_id>.tscn
# plus the showcase gallery at res://scenes/levels/graveyard_asset_showcase.tscn.

const BASE_DIR := "res://scenes/modular/graveyard"
const SHOWCASE_PATH := "res://scenes/levels/graveyard_asset_showcase.tscn"
const PROP_SCRIPT_PATH := "res://scripts/modular/psx_graveyard_prop.gd"


func _initialize() -> void:
	_run()
	quit(0)


func _run() -> void:
	var catalog := PsxGraveyardLibrary.get_catalog()
	var ids := PsxGraveyardLibrary.get_all_asset_ids()
	for cat: String in ["headstones", "graves", "fences", "chapel"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BASE_DIR + "/" + cat))

	var written := 0
	for asset_id in ids:
		var meta: Dictionary = catalog[asset_id]
		var cat := str(meta["category"])
		var out_path := "%s/%s/%s.tscn" % [BASE_DIR, cat, asset_id]
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			push_error("Failed to write graveyard prefab: " + out_path)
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
	print("Generated %d PSX graveyard & chapel prefabs + showcase scene at %s" % [written, SHOWCASE_PATH])


func _to_pascal(snake: String) -> String:
	var parts := snake.split("_")
	var out := ""
	for p in parts:
		if p.length() > 0:
			out += p[0].to_upper() + p.substr(1)
	return out


func _build_showcase_scene(catalog: Dictionary) -> void:
	var placements: Array = [
		["Row0_GrandChapel", "grand_ruined_chapel", Vector3(0.0, 0.0, -18.0)],
		["Row1_FencesAndGates", "cemetery_fence_old",      Vector3(-12.0, 0.0, 2.0)],
		["Row1_FencesAndGates", "cemetery_fence_broken",   Vector3( -7.5, 0.0, 2.0)],
		["Row1_FencesAndGates", "cemetery_pillar",         Vector3( -4.2, 0.0, 2.0)],
		["Row1_FencesAndGates", "cemetery_gate_closed",    Vector3(  0.0, 0.0, 2.0)],
		["Row1_FencesAndGates", "cemetery_gate_open",      Vector3(  7.2, 0.0, 2.0)],
		["Row1_FencesAndGates", "chapel_candelabra_fallen",Vector3( 12.2, 0.0, 2.0)],
		["Row2_Headstones", "headstone_arched",            Vector3(-10.5, 0.0, 8.0)],
		["Row2_Headstones", "headstone_gothic_spire",      Vector3( -7.5, 0.0, 8.0)],
		["Row2_Headstones", "headstone_obelisk",           Vector3( -4.5, 0.0, 8.0)],
		["Row2_Headstones", "headstone_cross_stone",       Vector3( -1.5, 0.0, 8.0)],
		["Row2_Headstones", "headstone_wide_tablet",       Vector3(  2.0, 0.0, 8.0)],
		["Row2_Headstones", "headstone_broken",            Vector3(  5.5, 0.0, 8.0)],
		["Row2_Headstones", "headstone_tilted_mossy",      Vector3(  8.5, 0.0, 8.0)],
		["Row2_Headstones", "wood_grave_cross",            Vector3( 11.2, 0.0, 8.0)],
		["Row3_GravesAndCoffins", "grave_mound_earth",     Vector3( -6.5, 0.0, 14.0)],
		["Row3_GravesAndCoffins", "grave_mound_open",      Vector3( -2.2, 0.0, 14.0)],
		["Row3_GravesAndCoffins", "wooden_coffin_plain",   Vector3(  2.5, 0.0, 14.0)],
		["Row3_GravesAndCoffins", "wooden_coffin_cross",   Vector3(  6.5, 0.0, 14.0)],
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
background_color = Color(0.32, 0.36, 0.38, 1)
ambient_light_source = 2
ambient_light_color = Color(0.42, 0.44, 0.46, 1)
ambient_light_energy = 0.88
tonemap_mode = 0
fog_enabled = false

[sub_resource type="StandardMaterial3D" id="mat_floor"]
shading_mode = 2
diffuse_mode = 0
specular_mode = 2
albedo_color = Color(0.36, 0.38, 0.36, 1)
roughness = 1.0
texture_filter = 0

[sub_resource type="PlaneMesh" id="mesh_floor"]
material = SubResource("mat_floor")
size = Vector2(72, 72)
"""
	var header := "[gd_scene load_steps=%d format=3]\n\n" % (ext_id + 3)
	var body := """[node name="GraveyardAssetShowcase" type="Node3D"]

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]
environment = SubResource("env_1")

[node name="KeySunLight" type="DirectionalLight3D" parent="."]
transform = Transform3D(0.866025, -0.353553, 0.353553, 0, 0.707107, 0.707107, -0.5, -0.612372, 0.612372, 0, 26, 0)
light_color = Color(0.95, 0.92, 0.84, 1)
light_energy = 1.25
shadow_enabled = false

[node name="GroundBounceLight" type="DirectionalLight3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 0, -1, 0, 1, 0, 0, -5, 0)
light_color = Color(0.48, 0.52, 0.56, 1)
light_energy = 0.44
shadow_enabled = false

[node name="FloorStudio" type="MeshInstance3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.02, -2)
mesh = SubResource("mesh_floor")
cast_shadow = 0

[node name="OverviewCamera" type="Camera3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 0.82, 0.57, 0, -0.57, 0.82, 0, 16, 26)
fov = 48.0
current = true
"""
	var f := FileAccess.open(SHOWCASE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(header + "\n".join(ext_lines) + "\n\n" + sub_blocks + "\n" + body + "\n" + "\n".join(node_lines))
		f.close()
