extends StaticBody3D

signal lever_toggled(is_pulled: bool, actor: Node3D)

@export var interact_range: float = 2.5
@export var linked_gate_path: NodePath
@export var gate_lift_height: float = 3.2

var is_pulled: bool = false
var _handle_pivot: Node3D = null
var _gate_node: Node3D = null
var _gate_closed_y: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	_handle_pivot = get_node_or_null("HandlePivot") as Node3D
	if not linked_gate_path.is_empty():
		_gate_node = get_node_or_null(linked_gate_path) as Node3D
		if _gate_node:
			_gate_closed_y = _gate_node.position.y


func get_interact_prompt() -> String:
	return "Reset Lever" if is_pulled else "Pull Lever"


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.9, 0.0)


func interact(actor: Node3D) -> void:
	is_pulled = not is_pulled
	lever_toggled.emit(is_pulled, actor)


func _physics_process(delta: float) -> void:
	if _handle_pivot:
		var target_x := deg_to_rad(42.0) if is_pulled else deg_to_rad(-42.0)
		_handle_pivot.rotation.x = lerp_angle(_handle_pivot.rotation.x, target_x, clampf(9.0 * delta, 0.0, 1.0))

	if _gate_node:
		var target_y := _gate_closed_y + (gate_lift_height if is_pulled else 0.0)
		_gate_node.position.y = move_toward(_gate_node.position.y, target_y, 2.8 * delta)
