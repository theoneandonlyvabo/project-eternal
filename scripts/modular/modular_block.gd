@tool
extends StaticBody3D
class_name ModularBlock

# Reusable modular wall / platform / vault barrier / floor block.
# Set anchor_bottom = true so y = 0 sits flush on the ground automatically.

@export var block_size: Vector3 = Vector3(4.0, 3.0, 0.8):
	set(v):
		block_size = Vector3(maxf(0.05, v.x), maxf(0.05, v.y), maxf(0.05, v.z))
		_rebuild()
@export var anchor_bottom: bool = true:
	set(v):
		anchor_bottom = v
		_rebuild()
@export var albedo_color: Color = Color(0.60, 0.63, 0.68):
	set(v):
		albedo_color = v
		_rebuild()
@export_range(0.0, 1.0) var roughness: float = 0.86:
	set(v):
		roughness = v
		_rebuild()
@export_range(0.0, 1.0) var metallic: float = 0.0:
	set(v):
		metallic = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var mesh_node := get_node_or_null("Mesh") as MeshInstance3D
	if mesh_node == null:
		mesh_node = MeshInstance3D.new()
		mesh_node.name = "Mesh"
		add_child(mesh_node)
	var col_node := get_node_or_null("Collision") as CollisionShape3D
	if col_node == null:
		col_node = CollisionShape3D.new()
		col_node.name = "Collision"
		add_child(col_node)

	var y_off := block_size.y * 0.5 if anchor_bottom else 0.0
	var bm := BoxMesh.new()
	bm.size = block_size
	mesh_node.mesh = bm
	mesh_node.position = Vector3(0.0, y_off, 0.0)

	var tex_pattern := "flagstone_floor" if (block_size.y <= 1.2 and (block_size.x >= 4.0 or block_size.z >= 4.0)) else "ashlar_stone"
	mesh_node.material_override = PsxTexturePalette.make_psx_material(albedo_color, tex_pattern, 0.42)
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var bs := BoxShape3D.new()
	bs.size = block_size
	col_node.shape = bs
	col_node.position = Vector3(0.0, y_off, 0.0)
