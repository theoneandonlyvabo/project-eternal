class_name DungeonRelicCradle
extends StaticBody3D

# Puzzle A (Point A — Carry / Escort CTF): Ancient stone cradle holding a physical glowing
# emerald Withershard Conduit Core. Interacting lifts the core so it hovers beside the player
# (casting real light as they navigate traps/loops back to Point B: DungeonRelicSocket).

signal relic_picked_up(actor: Node3D)

const META_KEY := "carried_dungeon_relic"
const ORB_NODE_NAME := "_CarriedDungeonRelicOrb"

@export var relic_id: String = "wakeshore_warden_core"
@export var relic_name: String = "Warden's Conduit Core"
@export var interact_range: float = 2.9

var is_present: bool = true
var is_delivered: bool = false
var _core_visual: Node3D = null
var _core_light: OmniLight3D = null
var _carrier: Node3D = null
var _phase: float = 0.0


func build_visuals(stone_mat: Material, crystal_mat: Material) -> void:
	var ped := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.62
	pm.bottom_radius = 0.88
	pm.height = 1.25
	pm.radial_segments = 6
	ped.mesh = pm
	ped.material_override = stone_mat
	ped.position = Vector3(0.0, 0.625, 0.0)
	ped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ped)

	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.85
	cs.height = 1.35
	col.shape = cs
	col.position = Vector3(0.0, 0.675, 0.0)
	add_child(col)

	var core_root := Node3D.new()
	core_root.name = "RelicCoreVisual"
	core_root.position = Vector3(0.0, 1.65, 0.0)
	add_child(core_root)

	var core_mi := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.46, 0.64, 0.46)
	core_mi.mesh = cm
	core_mi.material_override = crystal_mat
	core_mi.rotation = Vector3(0.45, 0.78, 0.45)
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core_root.add_child(core_mi)

	var light := OmniLight3D.new()
	light.light_color = Color(0.38, 1.0, 0.70)
	light.light_energy = 2.4
	light.omni_range = 9.0
	light.shadow_enabled = false
	core_root.add_child(light)

	_core_visual = core_root
	_core_light = light


func _ready() -> void:
	add_to_group("interactable")


func can_interact(_actor: Node3D) -> bool:
	return is_present and not is_delivered


func get_interact_prompt() -> String:
	return "Carry %s" % relic_name if can_interact(null) else ""


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.3, 0.0)


func mark_delivered() -> void:
	is_delivered = true
	is_present = false
	_carrier = null
	if _core_visual != null:
		_core_visual.visible = false


func reset_to_cradle() -> void:
	if is_delivered:
		return
	is_present = true
	if _carrier != null and is_instance_valid(_carrier):
		if str(_carrier.get_meta(META_KEY, "")) == relic_id:
			_carrier.remove_meta(META_KEY)
		var old_orb := _carrier.get_node_or_null(ORB_NODE_NAME)
		if old_orb != null:
			_carrier.remove_child(old_orb)
			old_orb.queue_free()
	_carrier = null
	if _core_visual != null:
		_core_visual.visible = true


func interact(actor: Node3D) -> void:
	if not can_interact(actor) or actor == null:
		return
	is_present = false
	_carrier = actor
	if _core_visual != null:
		_core_visual.visible = false

	actor.set_meta(META_KEY, relic_id)
	_attach_carried_orb(actor)

	if actor.has_signal("banner_requested"):
		actor.banner_requested.emit(
			"CARRYING %s  ·  BRING IT TO THE ENTRY CONDUIT ALTAR" % relic_name.to_upper(),
			Color(0.46, 1.0, 0.74),
			120
		)
	relic_picked_up.emit(actor)


func _attach_carried_orb(actor: Node3D) -> void:
	var existing := actor.get_node_or_null(ORB_NODE_NAME)
	if existing != null:
		actor.remove_child(existing)
		existing.queue_free()

	var orb := Node3D.new()
	orb.name = ORB_NODE_NAME
	orb.position = Vector3(0.58, 1.62, -0.22)
	actor.add_child(orb)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.32, 0.44, 0.32)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.40, 1.0, 0.72)
	mi.material_override = mat
	mi.rotation = Vector3(0.45, 0.78, 0.45)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orb.add_child(mi)

	var l := OmniLight3D.new()
	l.light_color = Color(0.40, 1.0, 0.72)
	l.light_energy = 2.3
	l.omni_range = 10.5
	l.shadow_enabled = false
	orb.add_child(l)


func _physics_process(delta: float) -> void:
	_phase += delta
	if _core_visual != null and _core_visual.visible:
		_core_visual.position.y = 1.65 + sin(_phase * 2.4) * 0.14
		_core_visual.rotation.y += delta * 1.1
	# Safety: if carrier died before delivering, smoothly restore the core to Point A (zero soft-locks!)
	if not is_present and not is_delivered and _carrier != null and is_instance_valid(_carrier):
		if bool(_carrier.get("_is_dead")):
			reset_to_cradle()
		else:
			var orb := _carrier.get_node_or_null(ORB_NODE_NAME) as Node3D
			if orb != null:
				orb.position.y = 1.62 + sin(_phase * 3.0) * 0.10
				orb.rotation.y += delta * 1.8
