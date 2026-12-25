extends Node3D

@export var open_angle_deg: float = 98.0
@export var swing_speed: float = 6.5
@export var interact_range: float = 2.8

var is_open: bool = false
var _target_yaw: float = 0.0


func _ready() -> void:
	add_to_group("interactable")


func get_interact_prompt() -> String:
	return "Close" if is_open else "Open"


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return to_global(Vector3(0.66, 1.0, 0.0))


func interact(_actor: Node3D) -> void:
	is_open = not is_open
	_target_yaw = deg_to_rad(open_angle_deg) if is_open else 0.0


func _physics_process(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, _target_yaw, clampf(swing_speed * delta, 0.0, 1.0))
