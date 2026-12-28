extends Node3D
class_name WorldStateObject

# Generalized Item-Reactive Persistent World Object (inspired by God's Tears StateObject).
# One single scalable component handles:
#   - Key-item doors & portcullises
#   - Water gates & rising stone pillars
#   - Toppling fallen-tree bridges & collapsed walkways
#   - One-way shortcut gates & mechanical shrine locks
# Checks ANY assigned required_item_id from InventorySystem (or none for one-way levers/doors),
# triggers an optional AnimationPlayer OR built-in deterministic 30 TPS transform tween,
# optionally consumes the key item, and persists its activated state in WorldStateBank!

signal activated(actor: Node3D)
signal activation_denied(actor: Node3D, missing_item_id: String)
signal activation_finished

const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")
const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")

@export var state_key: String = "" # Unique persistence key in WorldStateBank (empty -> session-local only)
@export var object_label: String = "Ancient Mechanism"
@export var prompt_verb: String = "Activate"
@export var required_item_id: String = "" # Optional InventorySystem item id (e.g. "golem_heart", "sanctum_key")
@export var required_item_label: String = "" # Human-readable name shown when locked
@export var consume_required_item: bool = false
@export var required_world_event: String = "" # Optional WorldStateBank event gate
@export var sets_world_event: String = "" # Optional WorldStateBank event written on activation
@export var interact_range: float = 2.8
@export var one_way_side_local_z: float = 0.0 # >0: must interact from +Z side; <0: must interact from -Z side; 0: both sides

# Built-in transform transition (used automatically if animation_player_path is empty)
@export var target_node_path: NodePath = NodePath(".")
@export var move_offset: Vector3 = Vector3(0.0, 3.2, 0.0)
@export var rotate_degrees_offset: Vector3 = Vector3.ZERO
@export var transition_ticks: int = 36 # 1.2s @ 30 TPS
@export var disable_collision_on_activate: bool = false
@export var hide_nodes_on_activate: Array[NodePath] = []
@export var animation_player_path: NodePath = NodePath("")
@export var activate_animation: StringName = &"activate"

var is_activated: bool = false
var _is_transitioning: bool = false
var _trans_tick: int = 0
var _start_pos: Vector3 = Vector3.ZERO
var _start_rot: Vector3 = Vector3.ZERO
var _target_node: Node3D = null


func _ready() -> void:
	add_to_group("interactable")
	_target_node = get_node_or_null(target_node_path) as Node3D
	if _target_node == null:
		_target_node = self
	_start_pos = _target_node.position
	_start_rot = _target_node.rotation_degrees

	if not state_key.is_empty() and WorldStateBankRef.is_object_activated(state_key):
		apply_activated_state_immediately()


func can_interact(_actor: Node3D) -> bool:
	return not is_activated and not _is_transitioning


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.15, 0.0)


func get_interact_prompt() -> String:
	if is_activated:
		return ""
	if not required_item_id.is_empty():
		var item_lbl := required_item_label if not required_item_label.is_empty() else required_item_id.replace("_", " ").capitalize()
		return "%s %s (Requires %s)" % [prompt_verb, object_label, item_lbl]
	return "%s %s" % [prompt_verb, object_label]


func _actor_has_required_item(actor: Node3D) -> bool:
	if required_item_id.is_empty():
		return true
	if actor == null:
		return false
	var inv: Variant = actor.get("inventory")
	if inv != null and inv.has_method("get_item_count"):
		return int(inv.get_item_count(required_item_id)) > 0
	return false


func _is_actor_on_allowed_side(actor: Node3D) -> bool:
	if is_zero_approx(one_way_side_local_z) or actor == null:
		return true
	var local_p := to_local(actor.global_position)
	return (local_p.z >= 0.0) if one_way_side_local_z > 0.0 else (local_p.z <= 0.0)


func interact(actor: Node3D) -> void:
	if is_activated or _is_transitioning:
		return

	if not _is_actor_on_allowed_side(actor):
		if actor and actor.has_method("show_banner"):
			actor.show_banner("BARRED FROM THE OTHER SIDE", Color(0.92, 0.68, 0.44), 54)
		activation_denied.emit(actor, "wrong_side")
		return

	if not required_world_event.is_empty() and not WorldStateBankRef.has_world_event(required_world_event):
		if actor and actor.has_method("show_banner"):
			actor.show_banner("DOES NOT RESPOND YET", Color(0.86, 0.72, 0.50), 54)
		activation_denied.emit(actor, required_world_event)
		return

	if not _actor_has_required_item(actor):
		var item_lbl := required_item_label if not required_item_label.is_empty() else required_item_id.replace("_", " ").capitalize()
		if actor and actor.has_method("show_banner"):
			actor.show_banner("REQUIRES %s" % item_lbl.to_upper(), Color(0.96, 0.54, 0.42), 60)
		activation_denied.emit(actor, required_item_id)
		return

	if consume_required_item and not required_item_id.is_empty() and actor != null:
		var inv: Variant = actor.get("inventory")
		if inv != null and inv.has_method("consume_item"):
			inv.consume_item(required_item_id, 1)

	activate_object(actor)


func activate_object(actor: Node3D = null) -> void:
	if is_activated:
		return
	is_activated = true
	if not state_key.is_empty():
		WorldStateBankRef.set_object_state(state_key, true)
	if not sets_world_event.is_empty():
		WorldStateBankRef.set_world_event(sets_world_event, 1)

	for hp in hide_nodes_on_activate:
		var n := get_node_or_null(hp) as Node3D
		if n:
			n.visible = false

	if disable_collision_on_activate:
		_set_child_collisions_disabled(true)

	var anim_player := get_node_or_null(animation_player_path) as AnimationPlayer
	if anim_player != null and anim_player.has_animation(activate_animation):
		anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		anim_player.play(activate_animation)
		_is_transitioning = false
		activation_finished.emit()
	elif transition_ticks <= 0:
		apply_activated_state_immediately()
		activation_finished.emit()
	else:
		_is_transitioning = true
		_trans_tick = 0

	HitboxDebug.log("WORLD", "WorldStateObject activated: %s (key=%s)" % [object_label, state_key])
	activated.emit(actor)


func apply_activated_state_immediately() -> void:
	is_activated = true
	_is_transitioning = false
	if _target_node != null:
		_target_node.position = _start_pos + move_offset
		_target_node.rotation_degrees = _start_rot + rotate_degrees_offset
	for hp in hide_nodes_on_activate:
		var n := get_node_or_null(hp) as Node3D
		if n:
			n.visible = false
	if disable_collision_on_activate:
		_set_child_collisions_disabled(true)


func _set_child_collisions_disabled(disabled: bool) -> void:
	for child in find_children("*", "CollisionShape3D", true, false):
		var col := child as CollisionShape3D
		if col:
			col.disabled = disabled


func _physics_process(_delta: float) -> void:
	if not _is_transitioning or _target_node == null:
		return
	_trans_tick += 1
	var t := clampf(float(_trans_tick) / float(maxi(1, transition_ticks)), 0.0, 1.0)
	# Smoothstep ease-in-out curve for weighty stone/timber movement
	var ease_t := t * t * (3.0 - 2.0 * t)
	_target_node.position = _start_pos.lerp(_start_pos + move_offset, ease_t)
	_target_node.rotation_degrees = _start_rot.lerp(_start_rot + rotate_degrees_offset, ease_t)
	if _trans_tick >= transition_ticks:
		_is_transitioning = false
		activation_finished.emit()
