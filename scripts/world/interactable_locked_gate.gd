extends StaticBody3D

# Key-locked iron portcullis gate (used at Point 7 Sealed Mainland Bridge on Wakeshore).
# Checks actor.inventory.get_item_count(required_key_id) > 0; once unlocked, smoothly raises the gate.

signal gate_unlocked(actor: Node3D)

@export var gate_title: String = "Wakeshore Mainland Seal"
@export var required_key_id: String = "golem_heart"
@export var required_key_name: String = "Shard Golem Heart"
@export var locked_hint_banner: String = "SEALED BY MAINLAND WARD  ·  RECOVER THE GOLEM HEART FROM THE DUNGEON"
@export var unlocked_banner: String = "MAINLAND BRIDGE UNSEALED  ·  CROSS TO HEARTHSHORE"
@export var interact_range: float = 3.2
@export var gate_lift_height: float = 4.6
@export var linked_gate_path: NodePath
@export var seal_visual_path: NodePath

var is_unlocked: bool = false
var _gate_node: Node3D = null
var _seal_node: Node3D = null
var _gate_closed_y: float = 0.0
var _player_ref: Node3D = null


func _ready() -> void:
	add_to_group("interactable")
	if not linked_gate_path.is_empty():
		_gate_node = get_node_or_null(linked_gate_path) as Node3D
		if _gate_node:
			_gate_closed_y = _gate_node.position.y
	if not seal_visual_path.is_empty():
		_seal_node = get_node_or_null(seal_visual_path) as Node3D


func can_interact(_actor: Node3D) -> bool:
	return not is_unlocked


func _actor_has_key(actor: Node3D) -> bool:
	if actor == null:
		return false
	if "inventory" in actor and actor.inventory != null and actor.inventory.has_method("get_item_count"):
		return int(actor.inventory.get_item_count(required_key_id)) > 0
	return false


func get_interact_prompt() -> String:
	if is_unlocked:
		return ""
	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().root.find_child("Player", true, false) as Node3D
	if _actor_has_key(_player_ref):
		return "Unlock %s [%s]" % [gate_title, required_key_name]
	return "Locked — %s (Needs %s)" % [gate_title, required_key_name]


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.35, 0.0)


func interact(actor: Node3D) -> void:
	if is_unlocked:
		return
	if _actor_has_key(actor):
		is_unlocked = true
		if _seal_node:
			if _seal_node.has_method("break_chains"):
				_seal_node.call("break_chains")
			else:
				_seal_node.visible = false
		if actor and actor.has_signal("banner_requested"):
			actor.banner_requested.emit(unlocked_banner, Color(0.98, 0.88, 0.44), 90)
		gate_unlocked.emit(actor)
	else:
		if actor and actor.has_signal("banner_requested"):
			actor.banner_requested.emit(locked_hint_banner, Color(1.0, 0.66, 0.30), 76)


func _physics_process(delta: float) -> void:
	if _gate_node and is_unlocked:
		var target_y := _gate_closed_y + gate_lift_height
		_gate_node.position.y = move_toward(_gate_node.position.y, target_y, 3.0 * delta)
