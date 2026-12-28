@tool
extends StaticBody3D
class_name ModularBoulder

# Reusable drag-and-drop PSX Coastal Boulder / Outcrop prefab for Godot Editor placement across any region.

@export var rock_tint: Color = Color(0.76, 0.80, 0.78):
	set(v):
		rock_tint = v
		_rebuild()
@export var boulder_size: Vector3 = Vector3(2.4, 1.5, 2.2):
	set(v):
		boulder_size = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()

	var rmat := PsxTexturePalette.make_psx_uv_material(rock_tint, "bedrock", Vector2(1.0, 1.0))
	var mi := MeshInstance3D.new()
	mi.name = "BoulderMesh"
	mi.mesh = PsxNatureLibrary.build_mesh("rock_large_01")
	mi.material_override = rmat
	mi.scale = boulder_size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	var col := CollisionShape3D.new()
	col.shape = mi.mesh.create_convex_shape(true, true)
	col.scale = boulder_size
	add_child(col)
