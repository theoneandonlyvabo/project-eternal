@tool
extends Node3D
class_name PsxHouseProp

# Atomic plug-and-play ETERNAFALL Low-Poly PSX Medieval House node (powered by PsxHouseLibrary).
# Features:
#   - 8 unique, structurally authentic, fully enterable medieval houses (rural -> town -> manor)
#   - lived_in vs. abandoned occupancy toggle (switches lighting, shutters, embers & prop neatness)
#   - Strict Door-Gated Interior Culling: Interior contents & interior lights do NOT render until
#     an exterior door is opened, and automatically cull again once all doors close while player is outside!

const GENERATED_NAME := "_GeneratedHouse"

@export_enum(
	"house_woodcutter_cabin",
	"house_stilt_lakehouse",
	"house_stone_hearth_cottage",
	"house_nordic_longhouse",
	"house_raised_daub_homestead",
	"house_colonnade_thatch_hall",
	"house_chimney_plaster_cottage",
	"house_archway_bridge_manor"
) var house_id: String = "house_stone_hearth_cottage":
	set(v):
		house_id = v
		_rebuild()

@export_enum("lived_in", "abandoned") var occupancy_state: String = "lived_in":
	set(v):
		occupancy_state = v
		_rebuild()

@export var start_doors_open: bool = false:
	set(v):
		start_doors_open = v
		_rebuild()

@export var cull_interior_when_closed: bool = true:
	set(v):
		cull_interior_when_closed = v
		_sync_interior_visibility()

@export var enable_lights: bool = true:
	set(v):
		enable_lights = v
		_rebuild()

@export var editor_preview_interior: bool = false:
	set(v):
		editor_preview_interior = v
		_sync_interior_visibility()

var _exterior_root: Node3D = null
var _interior_root: Node3D = null
var _doors: Array[Node3D] = []
var _interior_bounds: Array[AABB] = []


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return

	var existing := get_node_or_null(GENERATED_NAME)
	if existing != null:
		remove_child(existing)
		existing.queue_free()

	_exterior_root = null
	_interior_root = null
	_doors.clear()
	_interior_bounds.clear()

	var holder := Node3D.new()
	holder.name = GENERATED_NAME
	add_child(holder)

	var built := PsxHouseLibrary.build_house_into(holder, house_id, occupancy_state, enable_lights)
	_exterior_root = built.get("exterior") as Node3D
	_interior_root = built.get("interior") as Node3D

	var raw_doors: Array = built.get("doors", [])
	for d in raw_doors:
		if d is Node3D:
			var dn := d as Node3D
			_doors.append(dn)
			if dn.has_signal("door_state_changed"):
				dn.connect("door_state_changed", Callable(self, "_on_door_state_changed"))
			if dn.has_signal("door_fully_closed"):
				dn.connect("door_fully_closed", Callable(self, "_on_door_fully_closed"))

	var raw_bounds: Array = built.get("interior_bounds", [])
	for b in raw_bounds:
		if b is AABB:
			_interior_bounds.append(b as AABB)

	if start_doors_open:
		for dn in _doors:
			if dn.has_method("set_open_immediate"):
				dn.call("set_open_immediate", true)

	_sync_interior_visibility()


func _on_door_state_changed(is_open: bool) -> void:
	if is_open:
		# Reveal interior on frame 0 as soon as ANY exterior door begins swinging open!
		_set_interior_visible(true)
	else:
		_try_cull_interior_if_closed()


func _on_door_fully_closed() -> void:
	_try_cull_interior_if_closed()


func _sync_interior_visibility() -> void:
	if _interior_root == null or not is_instance_valid(_interior_root):
		return
	if Engine.is_editor_hint() and editor_preview_interior:
		_set_interior_visible(true)
		return
	if not cull_interior_when_closed or start_doors_open:
		_set_interior_visible(true)
		return
	if _any_door_open_or_ajar() or _is_player_inside():
		_set_interior_visible(true)
	else:
		_set_interior_visible(false)


func _try_cull_interior_if_closed() -> void:
	if not cull_interior_when_closed:
		_set_interior_visible(true)
		return
	if Engine.is_editor_hint() and editor_preview_interior:
		_set_interior_visible(true)
		return
	if _any_door_open_or_ajar() or _is_player_inside():
		_set_interior_visible(true)
		return
	_set_interior_visible(false)


func _any_door_open_or_ajar() -> bool:
	for dn in _doors:
		if not is_instance_valid(dn):
			continue
		if dn.get("is_open") == true:
			return true
		if absf(angle_difference(dn.rotation.y, 0.0)) > 0.04:
			return true
	return false


func _is_player_inside() -> bool:
	if Engine.is_editor_hint() or not is_inside_tree():
		return false
	var tree := get_tree()
	if tree == null:
		return false
	var players := tree.get_nodes_in_group("player")
	if players.is_empty():
		return false
	for p in players:
		if p is Node3D:
			var local_p := to_local((p as Node3D).global_position) + Vector3(0.0, 0.9, 0.0)
			for box in _interior_bounds:
				var padded := box.grow(0.35)
				if padded.has_point(local_p):
					return true
	return false


func _set_interior_visible(vis: bool) -> void:
	if _interior_root == null or not is_instance_valid(_interior_root):
		return
	_interior_root.visible = vis


# --- Inspection & Audit API ---

func is_interior_rendered() -> bool:
	return _interior_root != null and is_instance_valid(_interior_root) and _interior_root.visible


func get_exterior_root() -> Node3D:
	return _exterior_root


func get_interior_root() -> Node3D:
	return _interior_root


func get_exterior_doors() -> Array[Node3D]:
	return _doors.duplicate()


func get_interior_bounds() -> Array[AABB]:
	return _interior_bounds.duplicate()


func get_house_meta() -> Dictionary:
	return PsxHouseLibrary.get_house_meta(house_id)
