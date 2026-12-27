class_name DungeonRelicSocket
extends StaticBody3D

# Puzzle A (Point B — Carry / Escort CTF Receptor Altar): Accepts the carried Warden's
# Conduit Core, raises the linked Sanctum Conduit Portcullis, and illuminates linked rune clues.

signal relic_delivered(actor: Node3D)

@export var required_relic_id: String = "wakeshore_warden_core"
@export var relic_name: String = "Warden's Conduit Core"
@export var gate_lift_height: float = 4.8
@export var interact_range: float = 3.1

var is_powered: bool = false
var linked_cradle: DungeonRelicCradle = null
var linked_gate: Node3D = null
var linked_clue_lights: Array[OmniLight3D] = []

var _gate_closed_y: float = 0.0
var _seated_core: Node3D = null
var _player_ref: Node3D = null
var _phase: float = 0.0


func build_visuals(stone_mat: Material, crystal_mat: Material) -> void:
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.92
	bm.bottom_radius = 1.15
	bm.height = 1.18
	bm.radial_segments = 8
	base.mesh = bm
	base.material_override = stone_mat
	base.position = Vector3(0.0, 0.59, 0.0)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(base)

	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 1.08
	cs.height = 1.25
	col.shape = cs
	col.position = Vector3(0.0, 0.625, 0.0)
	add_child(col)

	var core_root := Node3D.new()
	core_root.name = "SeatedRelicCore"
	core_root.position = Vector3(0.0, 1.62, 0.0)
	core_root.visible = false
	add_child(core_root)

	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.50, 0.70, 0.50)
	mi.mesh = box
	mi.material_override = crystal_mat
	mi.rotation = Vector3(0.45, 0.78, 0.45)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core_root.add_child(mi)

	var l := OmniLight3D.new()
	l.light_color = Color(0.42, 1.0, 0.72)
	l.light_energy = 3.2
	l.omni_range = 14.0
	l.shadow_enabled = false
	core_root.add_child(l)

	_seated_core = core_root


func link_gate(gate_node: Node3D) -> void:
	linked_gate = gate_node
	if linked_gate != null:
		_gate_closed_y = linked_gate.position.y


func _ready() -> void:
	add_to_group("interactable")


func can_interact(_actor: Node3D) -> bool:
	return not is_powered


func _actor_carries_relic(actor: Node3D) -> bool:
	if actor == null:
		return false
	return str(actor.get_meta(DungeonRelicCradle.META_KEY, "")) == required_relic_id


func get_interact_prompt() -> String:
	if is_powered:
		return ""
	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().root.find_child("Player", true, false) as Node3D
	if _actor_carries_relic(_player_ref):
		return "Place %s into Conduit Altar" % relic_name
	return "Empty Conduit Altar (Needs %s)" % relic_name


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.3, 0.0)


func interact(actor: Node3D) -> void:
	if is_powered or actor == null:
		return
	if _actor_carries_relic(actor):
		is_powered = true
		actor.remove_meta(DungeonRelicCradle.META_KEY)
		var orb := actor.get_node_or_null(DungeonRelicCradle.ORB_NODE_NAME)
		if orb != null:
			actor.remove_child(orb)
			orb.queue_free()
		if linked_cradle != null and is_instance_valid(linked_cradle):
			linked_cradle.mark_delivered()
		if _seated_core != null:
			_seated_core.visible = true
		for cl in linked_clue_lights:
			if cl != null and is_instance_valid(cl):
				cl.light_energy = 2.4
		if actor.has_signal("banner_requested"):
			actor.banner_requested.emit(
				"WARDEN CORE SEATED  ·  SANCTUM CONDUIT PORTCULLIS RAISED",
				Color(0.46, 1.0, 0.74),
				120
			)
		relic_delivered.emit(actor)
	else:
		if actor.has_signal("banner_requested"):
			actor.banner_requested.emit(
				"UNLIT CONDUIT ALTAR  ·  RETRIEVE THE WARDEN CORE FROM THE WESTERN CRYPT",
				Color(0.98, 0.78, 0.36),
				95
			)


func _physics_process(delta: float) -> void:
	_phase += delta
	if is_powered and _seated_core != null:
		_seated_core.position.y = 1.62 + sin(_phase * 2.2) * 0.12
		_seated_core.rotation.y += delta * 0.9
	if is_powered and linked_gate != null and is_instance_valid(linked_gate):
		linked_gate.position.y = move_toward(linked_gate.position.y, _gate_closed_y + gate_lift_height, 3.0 * delta)
