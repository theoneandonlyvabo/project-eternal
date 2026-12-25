@tool
extends Node3D
class_name ModularStairs

# Reusable modular stepped staircase ascending along -X by default (rotate node for any direction).

@export var step_count: int = 8:
	set(v):
		step_count = maxi(1, v)
		_rebuild()
@export var stair_width: float = 3.2:
	set(v):
		stair_width = maxf(0.4, v)
		_rebuild()
@export var step_height: float = 0.30:
	set(v):
		step_height = maxf(0.05, v)
		_rebuild()
@export var step_depth: float = 0.55:
	set(v):
		step_depth = maxf(0.15, v)
		_rebuild()
@export var base_height: float = 0.0:
	set(v):
		base_height = maxf(0.0, v)
		_rebuild()
@export var albedo_color: Color = Color(0.24, 0.62, 0.58):
	set(v):
		albedo_color = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var old := get_node_or_null("_Steps")
	if old:
		remove_child(old)
		old.queue_free()

	var holder := Node3D.new()
	holder.name = "_Steps"
	add_child(holder)

	var mat := PsxTexturePalette.make_psx_material(albedo_color, "ribbed_tread", 0.55)

	for i in range(step_count):
		var total_h := base_height + (float(i) + 1.0) * step_height
		var sb := StaticBody3D.new()
		sb.position = Vector3(-float(i) * step_depth, total_h * 0.5, 0.0)
		holder.add_child(sb)

		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(step_depth + 0.08, total_h, stair_width)
		mi.mesh = bm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sb.add_child(mi)

		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = bm.size
		col.shape = bs
		sb.add_child(col)
