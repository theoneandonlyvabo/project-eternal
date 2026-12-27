class_name DungeonBladeTrap
extends Node3D

# Readable 30 TPS swinging pendulum blade corridor trap reverse-engineered from
# Bleak Falls Barrow & Dungeons - Revisited (TrapLever). Damages both the player
# and enemies lured into the corridor, and can be disarmed by a linked TrapLever.

signal trap_triggered_hit(victim: Node3D)

@export var pivot_height: float = 4.9
@export var blade_length: float = 3.95
@export var swing_angle_deg: float = 54.0
@export var swing_speed: float = 2.05
@export var phase_offset: float = 0.0
@export var swing_axis: String = "x" # "x" sweeps along Z; "z" sweeps along X
@export var player_damage: float = 16.0
@export var enemy_damage: float = 36.0
@export var hit_radius: float = 1.25
@export var is_armed: bool = true

var _pivot: Node3D = null
var _blade_tip: Node3D = null
var _time: float = 0.0
var _hit_cooldowns: Dictionary = {} # instance_id -> remaining_ticks


func build_visuals(iron_mat: Material, edge_mat: Material, stone_mat: Material) -> void:
	# Overhead stone/iron ceiling housing + recessed floor track slot for 100% visual readability
	var housing := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(1.1, 0.6, 1.4) if swing_axis == "x" else Vector3(1.4, 0.6, 1.1)
	housing.mesh = hm
	housing.material_override = stone_mat
	housing.position = Vector3(0.0, pivot_height + 0.15, 0.0)
	housing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(housing)

	var slot := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.28, 0.06, 5.2) if swing_axis == "x" else Vector3(5.2, 0.06, 0.28)
	slot.mesh = sm
	slot.material_override = iron_mat
	slot.position = Vector3(0.0, 0.03, 0.0)
	slot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(slot)

	var piv := Node3D.new()
	piv.name = "PendulumPivot"
	piv.position = Vector3(0.0, pivot_height, 0.0)
	add_child(piv)

	# Iron pendulum arm
	var shaft := MeshInstance3D.new()
	var shm := BoxMesh.new()
	shm.size = Vector3(0.18, blade_length, 0.18)
	shaft.mesh = shm
	shaft.material_override = iron_mat
	shaft.position = Vector3(0.0, -blade_length * 0.5, 0.0)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piv.add_child(shaft)

	# Heavy crescent axe-head sweeping through player torso height
	var head := MeshInstance3D.new()
	var bhm := BoxMesh.new()
	bhm.size = Vector3(0.16, 1.05, 1.65) if swing_axis == "x" else Vector3(1.65, 1.05, 0.16)
	head.mesh = bhm
	head.material_override = iron_mat
	head.position = Vector3(0.0, -blade_length + 0.35, 0.0)
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piv.add_child(head)

	# High-contrast unshaded PSX warning glint edge along blade sweep arc
	var edge := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(0.20, 0.18, 1.78) if swing_axis == "x" else Vector3(1.78, 0.18, 0.20)
	edge.mesh = em
	edge.material_override = edge_mat
	edge.position = Vector3(0.0, -blade_length - 0.16, 0.0)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piv.add_child(edge)

	var tip := Node3D.new()
	tip.name = "BladeTip"
	tip.position = Vector3(0.0, -blade_length + 0.10, 0.0)
	piv.add_child(tip)

	_pivot = piv
	_blade_tip = tip


func set_armed(armed: bool) -> void:
	is_armed = armed


func _physics_process(delta: float) -> void:
	if _pivot == null:
		_pivot = get_node_or_null("PendulumPivot") as Node3D
		_blade_tip = get_node_or_null("PendulumPivot/BladeTip") as Node3D
	if _pivot == null:
		return

	# Tick down per-entity hit cooldowns
	for key in _hit_cooldowns.keys():
		var rem: int = int(_hit_cooldowns[key]) - 1
		if rem <= 0:
			_hit_cooldowns.erase(key)
		else:
			_hit_cooldowns[key] = rem

	var angle := 0.0
	if is_armed:
		_time += delta
		angle = sin(_time * swing_speed + phase_offset) * deg_to_rad(swing_angle_deg)
	else:
		var safe_ang := deg_to_rad(swing_angle_deg + 14.0)
		var cur := _pivot.rotation.x if swing_axis == "x" else _pivot.rotation.z
		angle = move_toward(cur, safe_ang, 2.4 * delta)

	if swing_axis == "x":
		_pivot.rotation.x = angle
	else:
		_pivot.rotation.z = angle

	if Engine.is_editor_hint() or not is_armed or _blade_tip == null:
		return

	# Only hit during the active low sweep across the corridor
	if absf(angle) > deg_to_rad(28.0):
		return

	var blade_pos := _blade_tip.global_position
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return

	var player := tree.current_scene.get_node_or_null("Player") as Node3D
	if player != null and is_instance_valid(player):
		_try_hit_entity(player, blade_pos, player_damage)

	for en in tree.get_nodes_in_group("enemies"):
		if en is Node3D and is_instance_valid(en):
			_try_hit_entity(en as Node3D, blade_pos, enemy_damage)


func _try_hit_entity(entity: Node3D, blade_pos: Vector3, dmg: float) -> void:
	var id := entity.get_instance_id()
	if _hit_cooldowns.has(id):
		return
	var target_center := entity.global_position + Vector3(0.0, 1.0, 0.0)
	var horiz := Vector2(target_center.x - blade_pos.x, target_center.z - blade_pos.z).length()
	var vert := absf(target_center.y - blade_pos.y)
	if horiz <= hit_radius and vert <= 1.25:
		_hit_cooldowns[id] = 26
		if entity.has_method("take_hit"):
			entity.take_hit(dmg, self)
			trap_triggered_hit.emit(entity)
