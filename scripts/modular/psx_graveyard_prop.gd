@tool
extends Node3D
class_name PsxGraveyardProp

# Reusable drag-and-drop atomic PSX Graveyard & Grand Ruined Gothic Chapel prefab node.

const LIGHT_SHAFT_SCENE: PackedScene = preload("res://scenes/modular/atmosphere/psx_light_shaft.tscn")

@export var asset_id: String = "headstone_arched":
	set(v):
		asset_id = v
		_rebuild()

@export_range(0.25, 4.0, 0.05) var prop_scale: float = 1.0:
	set(v):
		prop_scale = clampf(v, 0.25, 4.0)
		_rebuild()

@export var stone_tint: Color = Color.WHITE:
	set(v):
		stone_tint = v
		_rebuild()

@export var enable_collision: bool = true:
	set(v):
		enable_collision = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()

	var meta := PsxGraveyardLibrary.get_asset_meta(asset_id)
	var mesh := PsxGraveyardLibrary.build_mesh(asset_id, stone_tint)

	var mi := MeshInstance3D.new()
	mi.name = "GraveyardMesh_" + asset_id
	mi.mesh = mesh
	mi.scale = Vector3.ONE * prop_scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	# Atmospheric volumetric PSX god-rays streaming from Rose Window onto Altar & through collapsed roof!
	if asset_id == "grand_ruined_chapel":
		_mount_chapel_light_shafts()

	if not enable_collision or mesh == null:
		return

	var col_mode := str(meta.get("collider", "box"))
	if col_mode == "none":
		return

	var body := StaticBody3D.new()
	body.name = "Collider"
	add_child(body)

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	match col_mode:
		"trimesh":
			col.shape = mesh.create_trimesh_shape()
			col.scale = Vector3.ONE * prop_scale
		_:
			var bsize: Vector3 = (meta.get("col_box", Vector3(1.2, 1.5, 0.6)) as Vector3) * prop_scale
			var box := BoxShape3D.new()
			box.size = bsize
			col.shape = box
			col.position.y = bsize.y * 0.5
	body.add_child(col)


func _mount_chapel_light_shafts() -> void:
	var shafts_holder := Node3D.new()
	shafts_holder.name = "ChapelLightShafts"
	add_child(shafts_holder)

	# 1. Rose Window -> High Altar diagonal pale golden-sage sunbeam (matching Ref Images 1 & 4!)
	var s1 := LIGHT_SHAFT_SCENE.instantiate() as Node3D
	s1.name = "RoseWindowGodRay"
	s1.position = Vector3(0.0, 10.6, -12.6) * prop_scale
	s1.rotation_degrees = Vector3(24.0, 0.0, 0.0)
	s1.set("shaft_shape", "cone")
	s1.set("light_color", Color(0.92, 0.88, 0.68, 1.0))
	s1.set("beam_alpha", 0.16)
	s1.set("length", 10.8 * prop_scale)
	s1.set("top_size", 1.8 * prop_scale)
	s1.set("bottom_size", 4.6 * prop_scale)
	s1.set("spawn_dust_motes", true)
	shafts_holder.add_child(s1)

	# 2. Collapsed Roof Breach -> Broken Pews diagonal storm-light shaft!
	var s2 := LIGHT_SHAFT_SCENE.instantiate() as Node3D
	s2.name = "CollapsedRoofGodRay"
	s2.position = Vector3(3.4, 10.8, 4.4) * prop_scale
	s2.rotation_degrees = Vector3(-10.0, 0.0, -24.0)
	s2.set("shaft_shape", "frustum")
	s2.set("light_color", Color(0.76, 0.84, 0.78, 1.0))
	s2.set("beam_alpha", 0.13)
	s2.set("length", 10.5 * prop_scale)
	s2.set("top_size", 2.2 * prop_scale)
	s2.set("bottom_size", 4.8 * prop_scale)
	s2.set("spawn_dust_motes", true)
	shafts_holder.add_child(s2)
