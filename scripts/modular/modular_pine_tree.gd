@tool
extends StaticBody3D
class_name ModularPineTree

# Reusable drag-and-drop PSX Pine Tree prefab for Godot Editor placement across any region.

@export var foliage_tint: Color = Color(0.28, 0.40, 0.30):
	set(v):
		foliage_tint = v
		_rebuild()
@export var tree_scale: float = 1.0:
	set(v):
		tree_scale = clampf(v, 0.4, 3.0)
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()

	var trunk := MeshInstance3D.new()
	trunk.name = "Bark_PineTrunk"
	trunk.mesh = ModularNatureKit.build_pine_trunk_mesh()
	trunk.scale = Vector3.ONE * tree_scale
	trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trunk)

	var crown := MeshInstance3D.new()
	crown.name = "Foliage_PineCrown"
	var fmat := PsxTexturePalette.make_psx_uv_material(foliage_tint, "leaves", Vector2(2.2, 2.0))
	crown.mesh = ModularNatureKit.build_pine_crown_mesh(fmat, false)
	crown.scale = Vector3.ONE * tree_scale
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(crown)

	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.45 * tree_scale
	cs.height = 4.4 * tree_scale
	col.shape = cs
	col.position.y = 2.2 * tree_scale
	add_child(col)
