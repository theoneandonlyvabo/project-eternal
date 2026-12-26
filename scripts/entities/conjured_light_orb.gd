extends Node3D
class_name ConjuredLightOrb

# Utility Illumination Spell (30 TPS) taught by The Island Keeper on Wakeshore.
# Hovers gently above Eterna's shoulder, lighting dark subterranean dungeon halls cleanly (zero shadow maps).

var owner_player: Node3D = null
var remaining_ticks: int = 1800 # 60s @ 30 TPS
var light_color: Color = Color(0.86, 0.96, 0.74)

var _phase: float = 0.0
var _core: MeshInstance3D = null
var _halo: MeshInstance3D = null
var _light: OmniLight3D = null


func _ready() -> void:
	add_to_group("conjured_light_orbs")
	_build_visual()


func _build_visual() -> void:
	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = Color(0.96, 1.0, 0.88)
	core_mat.emission_enabled = true
	core_mat.emission = light_color
	core_mat.emission_energy_multiplier = 3.2

	_core = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.01
	cm.bottom_radius = 0.095
	cm.height = 0.22
	cm.radial_segments = 4
	cm.rings = 1
	_core.mesh = cm
	_core.material_override = core_mat
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)

	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.albedo_color = Color(light_color.r, light_color.g, light_color.b, 0.45)

	_halo = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.13
	tm.outer_radius = 0.17
	tm.rings = 6
	tm.ring_segments = 4
	_halo.mesh = tm
	_halo.material_override = halo_mat
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo)

	_light = OmniLight3D.new()
	_light.light_color = light_color
	_light.light_energy = 2.6
	_light.omni_range = 15.0
	_light.shadow_enabled = false
	add_child(_light)


func _physics_process(delta: float) -> void:
	remaining_ticks -= 1
	if remaining_ticks <= 0 or owner_player == null or not is_instance_valid(owner_player):
		queue_free()
		return
	if "_is_dead" in owner_player and bool(owner_player.get("_is_dead")):
		queue_free()
		return

	_phase += delta * 2.2
	var visual: Node3D = owner_player.get_node_or_null("Visual") as Node3D
	var yaw: float = visual.rotation.y if visual else 0.0
	var right_v := Vector3(cos(yaw), 0.0, -sin(yaw))
	var back_v := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var bob := sin(_phase) * 0.10
	var desired := owner_player.global_position + right_v * 0.58 + back_v * 0.22 + Vector3(0.0, 2.08 + bob, 0.0)
	global_position = global_position.lerp(desired, clampf(8.5 * delta, 0.0, 1.0))

	if _core:
		_core.rotation.y += 2.4 * delta
	if _halo:
		_halo.rotation.x += 1.8 * delta
		_halo.rotation.z -= 1.4 * delta
	if _light and remaining_ticks < 90:
		_light.light_energy = 2.6 * (float(remaining_ticks) / 90.0)
