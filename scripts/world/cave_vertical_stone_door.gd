class_name CaveVerticalStoneDoor
extends Node3D

# Interactive PS1 Vertical Rolling Stone Door ("pintu angkat") for Spawn Cave & subterranean ruins.
# Heavy carved stone slab seated in chunky stone guide jambs with an overhead rolling drum
# and counterweight mechanism (obeys PS1 Chunky Minimum Radius Rule >= 0.08m).

signal door_opened(actor: Node3D)

const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")

@export var door_label: String = "Vertical Rolling Stone Door"
@export var state_key: String = "wakeshore_spawn_cave_stone_door"
@export var lift_height: float = 3.25
@export var lift_speed: float = 2.4
@export var interact_range: float = 3.4

var is_open: bool = false
var _slab_body: StaticBody3D = null
var _slab_col: CollisionShape3D = null
var _roller_drum: Node3D = null
var _closed_slab_y: float = 1.90
var _current_lift: float = 0.0


func build_visuals(slab_mat: Material, frame_mat: Material, wood_mat: Material, iron_mat: Material) -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()

	var slab_w := 3.80
	var slab_h := 3.80
	var slab_d := 0.68
	_closed_slab_y = slab_h * 0.5

	# Chunky flanking guide jambs & lintel housing the vertical rolling stone slab
	for side: float in [-1.0, 1.0]:
		_add_static_box("GuideJamb_" + ("L" if side < 0.0 else "R"), Vector3(side * (slab_w * 0.5 + 0.48), 2.55, 0.0), Vector3(0.96, 5.10, 1.15), frame_mat)
		# Chunky stone pull-wheel pedestal beside the south entry face (+Z)
		if side < 0.0:
			_add_static_box("CounterweightPedestal", Vector3(side * (slab_w * 0.5 + 0.52), 0.72, 0.86), Vector3(0.68, 1.44, 0.58), frame_mat)
			var handle_mi := MeshInstance3D.new()
			var hcyl := CylinderMesh.new()
			hcyl.top_radius = 0.095
			hcyl.bottom_radius = 0.095
			hcyl.height = 0.82
			hcyl.radial_segments = 8
			handle_mi.mesh = hcyl
			handle_mi.position = Vector3(side * (slab_w * 0.5 + 0.52), 1.48, 1.18)
			handle_mi.rotation_degrees = Vector3(38.0, 0.0, 0.0)
			handle_mi.material_override = iron_mat
			handle_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(handle_mi)

	# Upper stone hood beam
	_add_static_box("UpperHousing", Vector3(0.0, 4.72, 0.0), Vector3(slab_w + 1.92, 0.96, 1.25), frame_mat)

	# Rotating overhead stone/timber roller drum (rolls visibly as the door lifts!)
	_roller_drum = Node3D.new()
	_roller_drum.name = "OverheadRollerDrum"
	_roller_drum.position = Vector3(0.0, 4.02, 0.58)
	add_child(_roller_drum)
	var drum_mi := MeshInstance3D.new()
	var dcyl := CylinderMesh.new()
	dcyl.top_radius = 0.24
	dcyl.bottom_radius = 0.24
	dcyl.height = slab_w + 0.60
	dcyl.radial_segments = 10
	drum_mi.mesh = dcyl
	drum_mi.rotation_degrees.z = 90.0
	drum_mi.material_override = wood_mat
	drum_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_roller_drum.add_child(drum_mi)
	for rx: float in [-1.4, 0.0, 1.4]:
		var band := MeshInstance3D.new()
		var bc := CylinderMesh.new()
		bc.top_radius = 0.28
		bc.bottom_radius = 0.28
		bc.height = 0.22
		bc.radial_segments = 10
		band.mesh = bc
		band.position.x = rx
		band.rotation_degrees.z = 90.0
		band.material_override = iron_mat
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_roller_drum.add_child(band)

	# Moving vertical stone slab + iron crossbars + chunky pull ring
	_slab_body = StaticBody3D.new()
	_slab_body.name = "RollingStoneSlab"
	_slab_body.position = Vector3(0.0, _closed_slab_y, 0.0)
	add_child(_slab_body)

	var slab_mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(slab_w, slab_h, slab_d)
	bm.subdivide_width = 2
	bm.subdivide_height = 2
	slab_mi.mesh = bm
	slab_mi.material_override = slab_mat
	slab_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_slab_body.add_child(slab_mi)

	# Heavy carved horizontal iron bands on both faces so the slab reads immediately as a liftable door
	for by: float in [-1.10, 0.0, 1.10]:
		var strap := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(slab_w - 0.16, 0.22, slab_d + 0.12)
		strap.mesh = sb
		strap.position.y = by
		strap.material_override = iron_mat
		strap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_slab_body.add_child(strap)

	_slab_col = CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(slab_w, slab_h, slab_d)
	_slab_col.shape = cs
	_slab_body.add_child(_slab_col)


func _add_static_box(bname: String, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var sb := StaticBody3D.new()
	sb.name = bname
	sb.position = pos
	add_child(sb)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = sz
	col.shape = cs
	sb.add_child(col)


func _ready() -> void:
	add_to_group("interactable")
	if not state_key.is_empty() and WorldStateBankRef.is_object_activated(state_key):
		is_open = true
		_current_lift = lift_height
		if _slab_body != null:
			_slab_body.position.y = _closed_slab_y + lift_height
		if _slab_col != null:
			_slab_col.disabled = true


func can_interact(_actor: Node3D) -> bool:
	return not is_open


func get_interact_prompt() -> String:
	return "" if is_open else "Lift %s" % door_label


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.45, 0.55)


func interact(actor: Node3D) -> void:
	if is_open:
		return
	is_open = true
	if not state_key.is_empty():
		WorldStateBankRef.set_object_state(state_key, true)
	if _slab_col != null:
		_slab_col.set_deferred("disabled", true)
	if actor != null and actor.has_signal("banner_requested"):
		actor.banner_requested.emit(
			"ROLLING STONE DOOR LIFTED  ·  THE CAVE PASSAGE OPENS",
			Color(0.76, 0.92, 0.72),
			96
		)
	door_opened.emit(actor)


func _physics_process(delta: float) -> void:
	if not is_open or _slab_body == null:
		return
	if _current_lift < lift_height:
		var step := lift_speed * delta
		_current_lift = minf(lift_height, _current_lift + step)
		_slab_body.position.y = _closed_slab_y + _current_lift
		if _roller_drum != null:
			_roller_drum.rotation.x -= step * 2.8
