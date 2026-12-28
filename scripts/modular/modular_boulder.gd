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

	var rmat := PsxTexturePalette.make_psx_material(rock_tint, "bedrock", 0.30)
	var mi := MeshInstance3D.new()
	mi.name = "BoulderMesh"
	mi.mesh = ModularNatureKit.build_boulder_mesh(rmat, false)
	mi.scale = boulder_size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(boulder_size.x * 1.35, boulder_size.y * 1.0, boulder_size.z * 1.35)
	col.shape = bs
	add_child(col)
