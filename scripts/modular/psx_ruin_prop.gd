@tool
extends Node3D
class_name PsxRuinProp

# Reusable drag-and-drop atomic PSX Stone Ruin / Abbey / Quarry / Village prefab node (PsxRuinLibrary).

@export var asset_id: String = "waystone_cairn":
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

	var meta := PsxRuinLibrary.get_asset_meta(asset_id)
	var mesh := PsxRuinLibrary.build_mesh(asset_id, stone_tint)

	var mi := MeshInstance3D.new()
	mi.name = "RuinMesh_" + asset_id
	mi.mesh = mesh
	mi.scale = Vector3.ONE * prop_scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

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
		"cylinder":
			var r := float(meta.get("col_r", 0.45)) * prop_scale
			var h := float(meta.get("col_h", 2.0)) * prop_scale
			var cyl := CylinderShape3D.new()
			cyl.radius = r
			cyl.height = h
			col.shape = cyl
			col.position.y = h * 0.5
		_:
			var bsize: Vector3 = (meta.get("col_box", Vector3(1.5, 1.5, 1.5)) as Vector3) * prop_scale
			var box := BoxShape3D.new()
			box.size = bsize
			col.shape = box
			col.position.y = bsize.y * 0.5
	body.add_child(col)
