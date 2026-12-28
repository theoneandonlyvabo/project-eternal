extends SceneTree

# Generates all 33 atomic drag-and-drop PSX low-poly Camp / Palisade .tscn prefabs under
#   res://scenes/modular/camp/<category>/<asset_id>.tscn
# plus the complete studio showcase gallery mirroring Reference Images 1-3 at:
#   res://scenes/levels/camp_asset_showcase.tscn
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/generate_camp_pack_scenes.gd

const BASE_DIR := "res://scenes/modular/camp"
const SHOWCASE_PATH := "res://scenes/levels/camp_asset_showcase.tscn"
const PROP_SCRIPT_PATH := "res://scripts/modular/psx_camp_prop.gd"


func _initialize() -> void:
	_run()
	quit(0)


func _run() -> void:
	var catalog := PsxCampLibrary.get_catalog()
	var ids := PsxCampLibrary.get_all_asset_ids()
	var categories := ["palisades", "structures", "props", "defenses", "towers"]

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
	print("Generated %d PSX camp prefabs + showcase scene at %s" % [written, SHOWCASE_PATH])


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
	# Clean studio showcase arranged directly mirroring Overview Reference Images 1-3!
	# Entry format: [group_name, asset_id, Vector3(x, y, z), Vector3(rx, ry, rz)]
	var placements: Array = [
		# Top Row — Hero Structures & Watchtowers
		["TopRow_Structures", "tall_tower",      Vector3(-12.0, 0.0, -7.5), Vector3.ZERO],
		["TopRow_Structures", "big_tent",        Vector3( -6.8, 0.0, -6.5), Vector3.ZERO],
		["TopRow_Structures", "gate",            Vector3( -1.8, 0.0, -6.5), Vector3.ZERO],
		["TopRow_Structures", "gate_with_doors", Vector3(  3.0, 0.0, -6.5), Vector3.ZERO],
		["TopRow_Structures", "tent",            Vector3(  7.2, 0.0, -6.2), Vector3.ZERO],
		["TopRow_Structures", "big_tower",       Vector3( 12.8, 0.0, -7.0), Vector3.ZERO],

		# Left Zone — Palisade Wall Pieces
		["Left_Palisades", "pillars_support_1",  Vector3(-12.4, 0.0, -1.6), Vector3(0.0, 1.5708, 0.0)],
		["Left_Palisades", "pillars_support_2",  Vector3( -9.8, 0.0, -1.6), Vector3(0.0, 1.5708, 0.0)],
		["Left_Palisades", "one_pillar",         Vector3(-10.2, 0.0,  1.2), Vector3.ZERO],
		["Left_Palisades", "cross_post",         Vector3(-13.2, 0.0,  2.2), Vector3.ZERO],
		["Left_Palisades", "corner_post",        Vector3(-13.8, 0.0,  5.4), Vector3.ZERO],
		["Left_Palisades", "low_pillars",        Vector3(-11.2, 0.0,  5.4), Vector3(0.0, 1.5708, 0.0)],

		# Mid-Left — Defensive Spikes
		["MidLeft_Defenses", "spike_long",       Vector3( -7.4, 0.0,  0.4), Vector3(0.0, 1.5708, 0.0)],
		["MidLeft_Defenses", "big_spike_1",      Vector3( -4.8, 0.0,  0.4), Vector3.ZERO],
		["MidLeft_Defenses", "spike_short",      Vector3( -7.4, 0.0,  4.4), Vector3(0.0, 1.5708, 0.0)],
		["MidLeft_Defenses", "big_spike_2",      Vector3( -4.8, 0.0,  4.4), Vector3.ZERO],

		# Center — Cooking, Campfire, Fences & Furniture
		["Center_Props", "holder",               Vector3( -1.2, 0.0, -1.4), Vector3.ZERO],
		["Center_Props", "bonfire",              Vector3( -1.2, 0.0,  0.8), Vector3.ZERO],
		["Center_Props", "pot",                  Vector3( -1.2, 0.0,  2.4), Vector3.ZERO],
		["Center_Props", "fence_1",              Vector3( -1.2, 0.0,  4.0), Vector3.ZERO],
		["Center_Props", "fence_2",              Vector3( -1.2, 0.0,  5.4), Vector3.ZERO],
		["Center_Props", "chair",                Vector3(  1.6, 0.0, -1.0), Vector3.ZERO],
		["Center_Props", "chair_2",              Vector3(  1.6, 0.0,  1.0), Vector3.ZERO],
		["Center_Props", "barrel",               Vector3(  1.6, 0.0,  3.2), Vector3.ZERO],
		["Center_Props", "table",                Vector3(  4.6, 0.0, -1.0), Vector3.ZERO],
		["Center_Props", "bench",                Vector3(  4.6, 0.0,  1.0), Vector3.ZERO],
		["Center_Props", "open_chest",           Vector3(  3.8, 0.0,  3.4), Vector3.ZERO],
		["Center_Props", "closed_chest",         Vector3(  5.6, 0.0,  3.4), Vector3.ZERO],
		# Wooden ladder laid flat horizontally across the foreground matching Overview Images 1-3!
		["Center_Props", "stairs",               Vector3(  1.8, 0.05, 5.8), Vector3(-1.5708, 0.0, -1.5708)],

		# Right Zone — Barricade Wall, Firewood & Modular Platforms
		["Right_Platforms", "wall",              Vector3(  8.8, 0.0, -0.8), Vector3(0.0, 1.5708, 0.0)],
		["Right_Platforms", "firewood",          Vector3(  9.2, 0.0,  2.6), Vector3(0.0, 1.5708, 0.0)],
		["Right_Platforms", "tier_2",            Vector3( 12.6, 0.0,  2.2), Vector3.ZERO],
		["Right_Platforms", "tier_1",            Vector3( 15.8, 0.0,  2.2), Vector3(0.0, 1.5708, 0.0)],
	]

	var ext_lines: Array[String] = []
	var node_lines: Array[String] = []
	var groups_created: Dictionary = {}
	var ext_id := 1

	for entry: Array in placements:
		var gname: String = str(entry[0])
		var aid: String = str(entry[1])
		var pos: Vector3 = entry[2] as Vector3
		var rot: Vector3 = entry[3] as Vector3
		if not groups_created.has(gname):
			groups_created[gname] = true
			node_lines.append("[node name=\"%s\" type=\"Node3D\" parent=\".\"]\n" % gname)

		var cat := str((catalog[aid] as Dictionary)["category"])
		var res_path := "%s/%s/%s.tscn" % [BASE_DIR, cat, aid]
		var rid := "ext_%d" % ext_id
		ext_id += 1
		ext_lines.append("[ext_resource type=\"PackedScene\" path=\"%s\" id=\"%s\"]" % [res_path, rid])

		var b := Basis.from_euler(rot)
		var xf_str := "Transform3D(%.4f, %.4f, %.4f, %.4f, %.4f, %.4f, %.4f, %.4f, %.4f, %.2f, %.2f, %.2f)" % [
			b.x.x, b.y.x, b.z.x,
			b.x.y, b.y.y, b.z.y,
			b.x.z, b.y.z, b.z.z,
			pos.x, pos.y, pos.z,
		]
		node_lines.append(
			"[node name=\"%s\" parent=\"%s\" instance=ExtResource(\"%s\")]\n" % [_to_pascal(aid), gname, rid]
			+ "transform = %s\n" % xf_str
		)

	var sub_blocks := """[sub_resource type="Environment" id="env_1"]
background_mode = 1
background_color = Color(0.46, 0.48, 0.50, 1)
ambient_light_source = 2
ambient_light_color = Color(0.42, 0.44, 0.48, 1)
ambient_light_energy = 0.88
tonemap_mode = 0
fog_enabled = false

[sub_resource type="StandardMaterial3D" id="mat_floor"]
shading_mode = 2
diffuse_mode = 0
specular_mode = 2
albedo_color = Color(0.47, 0.49, 0.51, 1)
roughness = 1.0
texture_filter = 0

[sub_resource type="PlaneMesh" id="mesh_floor"]
material = SubResource("mat_floor")
size = Vector2(56, 36)
"""

	var header := "[gd_scene load_steps=%d format=3]\n\n" % (ext_id + 3)
	var body := """[node name="CampAssetShowcase" type="Node3D"]

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]
environment = SubResource("env_1")

[node name="KeySunLight" type="DirectionalLight3D" parent="."]
transform = Transform3D(0.866025, -0.353553, 0.353553, 0, 0.707107, 0.707107, -0.5, -0.612372, 0.612372, 0, 18, 0)
light_color = Color(1, 0.96, 0.88, 1)
light_energy = 1.25
shadow_enabled = false

[node name="GroundBounceLight" type="DirectionalLight3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 0, -1, 0, 1, 0, 0, -5, 0)
light_color = Color(0.52, 0.58, 0.64, 1)
light_energy = 0.44
shadow_enabled = false

[node name="FloorStudio" type="MeshInstance3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -0.02, 0)
mesh = SubResource("mesh_floor")
cast_shadow = 0

[node name="OverviewCamera" type="Camera3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 0.743145, 0.669131, 0, -0.669131, 0.743145, 0.4, 16.5, 19.5)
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
