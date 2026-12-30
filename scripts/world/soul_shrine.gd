@tool
extends StaticBody3D

signal shrine_interacted(actor: Node3D)
signal shrine_kindled(shrine: Node3D, actor: Node3D)

const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")

@export_group("State & Persistence")
@export var start_lit: bool = false
@export var state_key: String = ""

@export_group("Breathing Soul Light")
@export var breath_speed: float = 1.65
@export var min_light_energy: float = 1.3
@export var max_light_energy: float = 3.2
@export var min_emission: float = 1.6
@export var max_emission: float = 3.8
@export var min_range: float = 5.5
@export var max_range: float = 7.8
@export var interact_range: float = 2.7

@onready var lantern_light: OmniLight3D = $Lantern/SoulLight
@onready var lantern_core: MeshInstance3D = $Lantern/LanternCore
@onready var soul_motes: CPUParticles3D = get_node_or_null("Lantern/SoulMotes") as CPUParticles3D
@onready var spirit_beam: Node3D = get_node_or_null("SpiritBeam") as Node3D
@onready var shrine_mist: Node3D = get_node_or_null("ShrineMist") as Node3D

var is_kindled: bool = false
var _time: float = 0.0
var _flare_boost: float = 0.0
var _core_mat: StandardMaterial3D = null


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		add_to_group("soul_shrines")
	if lantern_core:
		var base_mat := lantern_core.get_active_material(0)
		if base_mat is StandardMaterial3D:
			_core_mat = base_mat.duplicate() as StandardMaterial3D
			lantern_core.material_override = _core_mat
	_apply_carved_shrine_textures()
	_time = fmod(absf(global_position.x * 0.37 + global_position.z * 0.53), TAU)
	var persisted_lit := (not Engine.is_editor_hint() and not state_key.is_empty() and WorldStateBankRef.is_object_activated(state_key))
	is_kindled = start_lit or persisted_lit
	_apply_lit_visuals()


func _apply_carved_shrine_textures() -> void:
	# Apply dedicated 64x64 carved moss-rune stone & 64x64 slate roof textures to the Hokora shrine
	var stone_mat := PsxTexturePalette.make_psx_prop_material(Color(0.90, 0.94, 0.90), "shrine_carved")
	var dark_stone_mat := PsxTexturePalette.make_psx_prop_material(Color(0.68, 0.72, 0.70), "shrine_carved")
	var roof_mat := PsxTexturePalette.make_psx_material(Color(0.60, 0.72, 0.66), "roof", 0.60)
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == lantern_core or mi.name.contains("LightShaft") or mi.name.contains("Mist"):
			continue
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		if mi.name.contains("Roof"):
			mi.set_surface_override_material(0, roof_mat)
		elif mi.name.contains("Pillar") or mi.name.contains("Cap"):
			mi.set_surface_override_material(0, stone_mat)
		else:
			mi.set_surface_override_material(0, dark_stone_mat)


func get_interact_prompt() -> String:
	return "Rest at Soul Shrine" if is_kindled else "Kindle Soul Shrine"


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.85, 0.0)


func get_respawn_pose(actor_pos: Vector3 = Vector3.ZERO) -> Dictionary:
	var offset := actor_pos - global_position
	offset.y = 0.0
	if offset.length_squared() < 0.25:
		offset = global_transform.basis.z
		offset.y = 0.0
	offset = offset.normalized() if offset.length_squared() > 0.001 else Vector3.BACK
	var spawn_pos := global_position + offset * 1.9 + Vector3(0.0, 0.12, 0.0)
	var face_shrine_dir := (global_position - spawn_pos)
	face_shrine_dir.y = 0.0
	var yaw := atan2(face_shrine_dir.x, face_shrine_dir.z)
	return {"pos": spawn_pos, "yaw": yaw}


func _apply_lit_visuals() -> void:
	if lantern_light:
		lantern_light.visible = is_kindled
		if not is_kindled:
			lantern_light.light_energy = 0.0
	if soul_motes:
		soul_motes.visible = is_kindled
		soul_motes.emitting = is_kindled
	if spirit_beam:
		spirit_beam.visible = is_kindled
	if shrine_mist:
		shrine_mist.visible = is_kindled
	if _core_mat:
		if is_kindled:
			_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_core_mat.albedo_color = Color(0.32, 1.0, 0.58, 1.0)
			_core_mat.emission_enabled = true
			_core_mat.emission = Color(0.28, 0.96, 0.56, 1.0)
		else:
			_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
			_core_mat.albedo_color = Color(0.18, 0.22, 0.20, 1.0)
			_core_mat.emission_enabled = false
	if has_meta("linked_plume"):
		var pl: Variant = get_meta("linked_plume")
		if pl is Node3D and is_instance_valid(pl):
			(pl as Node3D).visible = is_kindled


func interact(actor: Node3D) -> void:
	if not is_kindled:
		# 1st interact: Channel Eterna's energy (free!) to ignite the dead Soul Shrine & activate checkpoint!
		is_kindled = true
		if not state_key.is_empty():
			WorldStateBankRef.set_object_state(state_key, true)
		_flare_boost = 4.2
		_apply_lit_visuals()
		if actor and actor.has_method("kindle_soul_shrine"):
			actor.kindle_soul_shrine(self)
		elif actor and actor.has_method("heal"):
			actor.heal(9999.0)
		shrine_kindled.emit(self, actor)
		shrine_interacted.emit(actor)
		return

	# 2nd+ interact: Already kindled -> full Dark Souls emerald-fog Rest ritual & Soul Shrine menu!
	_flare_boost = 2.8
	if actor and actor.has_method("rest_at_soul_shrine"):
		actor.rest_at_soul_shrine(self, true)
	elif actor and actor.has_method("heal"):
		actor.heal(9999.0)
	shrine_interacted.emit(actor)


func _physics_process(delta: float) -> void:
	if not is_kindled:
		return
	_time += delta * breath_speed
	_flare_boost = maxf(0.0, _flare_boost - delta * 3.8)
	var breath := (sin(_time) + 0.25 * sin(_time * 2.0 - 0.6)) * 0.4 + 0.5
	breath = clampf(breath, 0.0, 1.0)

	if lantern_light:
		lantern_light.light_energy = lerpf(min_light_energy, max_light_energy, breath) + _flare_boost
		lantern_light.omni_range = lerpf(min_range, max_range, breath) + _flare_boost * 1.1

	if _core_mat:
		_core_mat.emission_energy_multiplier = lerpf(min_emission, max_emission, breath) + _flare_boost * 1.4
