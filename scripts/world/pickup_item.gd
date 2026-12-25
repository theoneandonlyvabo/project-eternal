extends Node3D

signal picked_up(item_name: String, actor: Node3D)

@export var item_name: String = "Wither Shard"
@export var interact_range: float = 2.4
@export var respawn_ticks: int = 0

var _collected: bool = false
var _respawn_counter: int = 0
var _tick: int = 0
var _visual: Node3D = null


func _ready() -> void:
	add_to_group("interactable")
	_visual = get_node_or_null("Visual") as Node3D


func can_interact(_actor: Node3D) -> bool:
	return not _collected


func get_interact_prompt() -> String:
	return "Pick Up " + item_name


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.55, 0.0)


func interact(actor: Node3D) -> void:
	if _collected:
		return
	_collected = true
	if _visual:
		_visual.visible = false
	picked_up.emit(item_name, actor)
	if respawn_ticks > 0:
		_respawn_counter = respawn_ticks


func _physics_process(_delta: float) -> void:
	_tick += 1
	if _collected:
		if respawn_ticks > 0:
			_respawn_counter -= 1
			if _respawn_counter <= 0:
				_collected = false
				if _visual:
					_visual.visible = true
		return

	if _visual:
		var t := float(_tick) / 30.0
		_visual.position.y = 0.55 + sin(t * 2.8) * 0.08
		_visual.rotation.y = fmod(t * 1.4, TAU)
