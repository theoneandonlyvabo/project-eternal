extends Node3D
class_name WitherLanternAura

# Secret Wakeshore Basement Easter Egg Spell: WITHER LANTERN
# Summons a floating emerald-black spirit lantern orbiting the caster for 22s (660 ticks @ 30 TPS),
# emitting an eerie lantern glow + pulsing AoE decay damage-over-time (DPS) to all nearby enemies.

var owner_player: Node3D = null
var remaining_ticks: int = 660
var aura_radius: float = 4.8
var tick_damage: float = 7.5
var tick_interval: int = 15 # Every 0.5s -> 15 DPS base (scaled by Arcane!)
var tint_color: Color = Color(0.32, 0.96, 0.58)

var _tick: int = 0
var _lantern_body: Node3D = null
var _ring_mesh: MeshInstance3D = null
var _light: OmniLight3D = null


func _ready() -> void:
	add_to_group("wither_lantern_auras")
	_build_visuals()


func _build_visuals() -> void:
	_lantern_body = Node3D.new()
	add_child(_lantern_body)

	var iron_mat := StandardMaterial3D.new()
	iron_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	iron_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	iron_mat.albedo_color = Color(0.18, 0.20, 0.20)

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = tint_color

	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.16
	cm.height = 0.12
	cm.radial_segments = 6
	cap.mesh = cm
	cap.material_override = iron_mat
	cap.position.y = 0.18
	_lantern_body.add_child(cap)

	var glass := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.16, 0.24, 0.16)
	glass.mesh = gm
	glass.material_override = core_mat
	_lantern_body.add_child(glass)

	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.20, 0.06, 0.20)
	base.mesh = bm
	base.material_override = iron_mat
	base.position.y = -0.15
	_lantern_body.add_child(base)

	_light = OmniLight3D.new()
	_light.light_color = tint_color
	_light.light_energy = 2.6
	_light.omni_range = aura_radius + 3.2
	_light.shadow_enabled = false
	_lantern_body.add_child(_light)

	# Ground-projected spectral decay ring
	_ring_mesh = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = aura_radius - 0.16
	tm.outer_radius = aura_radius
	tm.rings = 16
	tm.ring_segments = 4
	_ring_mesh.mesh = tm
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rmat.albedo_color = Color(tint_color.r, tint_color.g, tint_color.b, 0.34)
	_ring_mesh.material_override = rmat
	_ring_mesh.scale = Vector3(1.0, 0.14, 1.0)
	_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring_mesh)


func _physics_process(_delta: float) -> void:
	_tick += 1
	remaining_ticks -= 1
	if remaining_ticks <= 0 or owner_player == null or not is_instance_valid(owner_player):
		queue_free()
		return

	global_position = owner_player.global_position
	var t := float(_tick) / 30.0
	if _lantern_body:
		_lantern_body.position = Vector3(cos(t * 1.9) * 0.65, 1.85 + sin(t * 3.1) * 0.12, sin(t * 1.9) * 0.65)
		_lantern_body.rotation.y = -t * 1.4
	if _ring_mesh:
		_ring_mesh.position = Vector3(0.0, 0.14, 0.0)
		_ring_mesh.rotation.y = t * 0.75
		var pulse := 0.24 + 0.18 * (0.5 + 0.5 * sin(t * 6.0))
		if _ring_mesh.material_override is StandardMaterial3D:
			(_ring_mesh.material_override as StandardMaterial3D).albedo_color.a = pulse

	if _tick % tick_interval == 0:
		_pulse_decay_damage()


func _pulse_decay_damage() -> void:
	if get_tree() == null:
		return
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node3D) or not is_instance_valid(node) or not node.has_method("take_hit"):
			continue
		if node.has_method("is_dead") and bool(node.is_dead()):
			continue
		var en := node as Node3D
		var rel := en.global_position - global_position
		if Vector2(rel.x, rel.z).length() <= aura_radius + 0.45 and absf(rel.y) <= 3.0:
			var push_dir := Vector3(rel.x, 0.0, rel.z).normalized() if Vector2(rel.x, rel.z).length_squared() > 0.001 else Vector3.FORWARD
			var impact := {
				"hit_stop_ticks": 0,
				"pushed": false,
				"push_vel": Vector3.ZERO,
				"push_ticks": 0,
				"poise_dmg": 3.0,
				"mini_stagger": false,
				"can_open_riposte": false,
			}
			en.take_hit(tick_damage, owner_player, impact, en.global_position + Vector3(0.0, 1.0, 0.0), push_dir)
