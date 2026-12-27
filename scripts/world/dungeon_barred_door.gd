class_name DungeonBarredDoor
extends Node3D

# Reusable one-way barred shortcut gate reverse-engineered from Dungeons - Revisited
# (ER_barredDoorMessage / barredDoor). Teased early as "Barred from the Other Side",
# then unbarred permanently from behind after looping through a dungeon wing.

signal door_unbarred(actor: Node3D)

@export var door_title: String = "Barred Crypt Shortcut"
@export var unbar_side_normal: Vector3 = Vector3(-1.0, 0.0, 0.0)
@export var open_lift_height: float = 4.6
@export var interact_range: float = 3.2

var is_unbarred: bool = false
var _gate_leaf: StaticBody3D = null
var _bar_mesh: Node3D = null
var _closed_y: float = 0.0
var _player_ref: Node3D = null


func setup(gate_size: Vector3, gate_mat: Material, bar_mat: Material) -> void:
	var leaf := StaticBody3D.new()
	leaf.name = "BarredGateLeaf"
	leaf.position = Vector3(0.0, gate_size.y * 0.5, 0.0)
	add_child(leaf)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = gate_size
	mi.mesh = bm
	mi.material_override = gate_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaf.add_child(mi)

	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = gate_size
	col.shape = cs
	leaf.add_child(col)

	# Physical timber/iron crossbar mounted strictly on the unbar (back) side
	var n := unbar_side_normal.normalized()
	var bar_root := Node3D.new()
	bar_root.name = "Crossbar"
	var thickness := gate_size.x if absf(n.x) >= absf(n.z) else gate_size.z
	var span := gate_size.z if absf(n.x) >= absf(n.z) else gate_size.x
	bar_root.position = Vector3(n.x * (thickness * 0.5 + 0.14), 1.45, n.z * (thickness * 0.5 + 0.14))
	add_child(bar_root)

	var bar_mi := MeshInstance3D.new()
	var bar_box := BoxMesh.new()
	bar_box.size = Vector3(0.22, 0.26, span * 0.88) if absf(n.x) >= absf(n.z) else Vector3(span * 0.88, 0.26, 0.22)
	bar_mi.mesh = bar_box
	bar_mi.material_override = bar_mat
	bar_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar_root.add_child(bar_mi)

	_gate_leaf = leaf
	_bar_mesh = bar_root
	_closed_y = leaf.position.y


func _ready() -> void:
	add_to_group("interactable")
	if _gate_leaf == null:
		_gate_leaf = get_node_or_null("BarredGateLeaf") as StaticBody3D
		if _gate_leaf:
			_closed_y = _gate_leaf.position.y
	if _bar_mesh == null:
		_bar_mesh = get_node_or_null("Crossbar") as Node3D


func can_interact(_actor: Node3D) -> bool:
	return not is_unbarred


func is_actor_on_unbar_side(actor: Node3D) -> bool:
	if actor == null:
		return false
	var rel := actor.global_position - global_position
	return rel.dot(unbar_side_normal.normalized()) > 0.15


func get_interact_prompt() -> String:
	if is_unbarred:
		return ""
	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().root.find_child("Player", true, false) as Node3D
	if is_actor_on_unbar_side(_player_ref):
		return "Lift Bar & Open %s" % door_title
	return "Barred from the Other Side"


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.4, 0.0)


func interact(actor: Node3D) -> void:
	if is_unbarred:
		return
	if is_actor_on_unbar_side(actor):
		is_unbarred = true
		if _bar_mesh != null:
			_bar_mesh.visible = false
		if actor != null and actor.has_signal("banner_requested"):
			actor.banner_requested.emit(
				"SHORTCUT UNBARRED  ·  %s OPENED" % door_title.to_upper(),
				Color(0.62, 0.96, 0.78),
				95
			)
		door_unbarred.emit(actor)
	else:
		if actor != null and actor.has_signal("banner_requested"):
			actor.banner_requested.emit(
				"DOOR BARRED FROM THE OTHER SIDE  ·  FIND A WAY AROUND",
				Color(1.0, 0.72, 0.34),
				80
			)


func _physics_process(delta: float) -> void:
	if is_unbarred and _gate_leaf != null:
		_gate_leaf.position.y = move_toward(_gate_leaf.position.y, _closed_y + open_lift_height, 3.2 * delta)
