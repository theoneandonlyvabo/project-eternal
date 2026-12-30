extends Node3D

signal door_state_changed(is_open: bool)
signal door_fully_closed()

@export var open_angle_deg: float = 138.0
@export var swing_speed: float = 7.5
@export var interact_range: float = 2.8
@export var open_interact_range: float = 1.85
@export var interact_offset: Vector3 = Vector3(0.66, 1.0, 0.0)

var is_open: bool = false
var _target_yaw: float = 0.0
var _notified_closed: bool = true


func _ready() -> void:
	add_to_group("interactable")
	set_physics_process(false)


func get_interact_prompt() -> String:
	return "Close" if is_open else "Open"


func get_interact_range() -> float:
	return open_interact_range if is_open else interact_range


func _set_door_leaf_collision_enabled(enabled: bool) -> void:
	for ch in find_children("*", "CollisionShape3D", true, false):
		var cs := ch as CollisionShape3D
		if cs != null:
			cs.set_deferred("disabled", not enabled)


func get_interact_position() -> Vector3:
	return to_global(interact_offset)


func set_open_immediate(open_state: bool) -> void:
	is_open = open_state
	_target_yaw = deg_to_rad(open_angle_deg) if is_open else 0.0
	rotation.y = _target_yaw
	_notified_closed = not is_open
	_set_door_leaf_collision_enabled(not is_open)
	set_physics_process(false)
	door_state_changed.emit(is_open)
	if not is_open:
		door_fully_closed.emit()


func interact(_actor: Node3D) -> void:
	is_open = not is_open
	_target_yaw = deg_to_rad(open_angle_deg) if is_open else 0.0
	if is_open:
		_notified_closed = false
	_set_door_leaf_collision_enabled(not is_open)
	set_physics_process(true)
	door_state_changed.emit(is_open)


func _physics_process(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, _target_yaw, clampf(swing_speed * delta, 0.0, 1.0))
	if absf(angle_difference(rotation.y, _target_yaw)) < 0.015:
		rotation.y = _target_yaw
		set_physics_process(false)
		if not is_open and not _notified_closed:
			_notified_closed = true
			door_fully_closed.emit()
	elif not is_open and not _notified_closed:
		if absf(angle_difference(rotation.y, 0.0)) < 0.025:
			rotation.y = 0.0
			_notified_closed = true
			set_physics_process(false)
			door_fully_closed.emit()
