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
	if not Engine.is_editor_hint():
		_interior_root.process_mode = Node.PROCESS_MODE_INHERIT if vis else Node.PROCESS_MODE_DISABLED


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


func get_interior_slots() -> Dictionary:
	# Exact furniture-aligned local interior anchors for placing lore books, pickups, and chests
	# directly under _interior_root (so Door-Gated Interior Culling hides them for 0 draw calls while shut!).
	match house_id:
		"house_stone_hearth_cottage":
			return {
				"table": {"pos": Vector3(-0.15, 1.175, -0.14), "yaw": 0.18},
				"side_table": {"pos": Vector3(-1.26, 1.175, -0.24), "yaw": -0.22},
				"chest": {"pos": Vector3(1.65, 0.34, 0.35), "yaw": -PI * 0.5},
				"floor_stash": {"pos": Vector3(0.45, 0.34, 1.48), "yaw": 0.4},
				"bedside": {"pos": Vector3(0.55, 0.34, -1.65), "yaw": -0.35},
			}
		"house_woodcutter_cabin":
			return {
				"table": {"pos": Vector3(1.86, 1.195, -0.16), "yaw": -0.25},
				"side_table": {"pos": Vector3(0.76, 1.195, -0.26), "yaw": 0.30},
				"chest": {"pos": Vector3(-1.35, 0.36, 1.85), "yaw": PI},
				"floor_stash": {"pos": Vector3(-3.75, 0.36, 0.12), "yaw": 0.45},
				"bedside": {"pos": Vector3(2.85, 0.36, 1.45), "yaw": -0.5},
			}
		"house_stilt_lakehouse":
			return {
				"table": {"pos": Vector3(-0.40, 2.245, -0.58), "yaw": PI * 0.5 - 0.15},
				"side_table": {"pos": Vector3(-0.40, 2.245, -1.80), "yaw": PI * 0.5 + 0.18},
				"chest": {"pos": Vector3(-2.60, 1.41, -3.10), "yaw": 0.0},
				"floor_stash": {"pos": Vector3(-1.85, 1.41, 0.35), "yaw": 0.3},
				"bedside": {"pos": Vector3(-0.35, 1.41, 0.45), "yaw": -0.4},
			}
		"house_nordic_longhouse":
			return {
				"table": {"pos": Vector3(-1.62, 1.255, -0.50), "yaw": 0.14},
				"side_table": {"pos": Vector3(-3.55, 1.255, -0.50), "yaw": -0.20},
				"chest": {"pos": Vector3(2.60, 0.42, -2.45), "yaw": 0.0},
				"floor_stash": {"pos": Vector3(2.35, 0.42, 0.25), "yaw": -0.6},
				"bedside": {"pos": Vector3(-2.45, 0.42, 1.65), "yaw": 0.35},
			}
		"house_raised_daub_homestead":
			return {
				"table": {"pos": Vector3(-0.74, 2.075, -0.52), "yaw": 0.16},
				"side_table": {"pos": Vector3(4.32, 2.075, -2.20), "yaw": -0.18},
				"chest": {"pos": Vector3(-3.80, 1.24, 0.95), "yaw": PI * 0.5},
				"floor_stash": {"pos": Vector3(3.65, 1.24, -0.45), "yaw": 0.25},
				"bedside": {"pos": Vector3(0.35, 1.24, 0.55), "yaw": -0.35},
			}
		_:
			var c := _interior_bounds[0].get_center() if not _interior_bounds.is_empty() else Vector3.ZERO
			var fy := _interior_bounds[0].position.y + 0.10 if not _interior_bounds.is_empty() else 0.36
			return {
				"table": {"pos": Vector3(c.x, fy + 0.835, c.z), "yaw": 0.0},
				"side_table": {"pos": Vector3(c.x + 0.6, fy + 0.835, c.z), "yaw": 0.0},
				"chest": {"pos": Vector3(c.x + 1.2, fy, c.z - 0.8), "yaw": 0.0},
				"floor_stash": {"pos": Vector3(c.x, fy, c.z + 0.8), "yaw": 0.0},
				"bedside": {"pos": Vector3(c.x - 1.0, fy, c.z), "yaw": 0.0},
			}


func claim_decorative_chest_slot() -> Dictionary:
	# Hides & disables collision on the static DecorativeInteriorChest inside _interior_root
	# and returns its exact local {pos, yaw} so a real interactive ModularTreasureChest swaps in cleanly!
	if _interior_root != null and is_instance_valid(_interior_root):
		for ch in _interior_root.get_children():
			if ch is Node3D and ch.name.begins_with("DecorativeInteriorChest"):
				var cn := ch as Node3D
				var res := {"pos": cn.position, "yaw": cn.rotation.y}
				cn.visible = false
				for col in cn.find_children("*", "CollisionShape3D", true, false):
					if col is CollisionShape3D:
						(col as CollisionShape3D).disabled = true
				return res
	var slots := get_interior_slots()
	return slots.get("chest", {"pos": Vector3.ZERO, "yaw": 0.0}) as Dictionary
