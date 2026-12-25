@tool
extends StaticBody3D

signal shrine_interacted(actor: Node3D)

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

var is_kindled: bool = false
var _time: float = 0.0
var _flare_boost: float = 0.0
var _core_mat: StandardMaterial3D = null


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("interactable")
	if lantern_core:
		var base_mat := lantern_core.get_active_material(0)
		if base_mat is StandardMaterial3D:
			# Duplicate per instance so multiple Soul Shrines can breathe independently
			_core_mat = base_mat.duplicate() as StandardMaterial3D
			lantern_core.material_override = _core_mat
	# Slight phase offset based on world position so shrines don't pulse in robotic unison
	_time = fmod(absf(global_position.x * 0.37 + global_position.z * 0.53), TAU)


func get_interact_prompt() -> String:
	return "Rest at Soul Shrine" if is_kindled else "Kindle Soul Shrine"


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.85, 0.0)


func interact(actor: Node3D) -> void:
	is_kindled = true
	_flare_boost = 2.6
	if actor and actor.has_method("heal"):
		actor.heal(9999.0)
	shrine_interacted.emit(actor)


func _physics_process(delta: float) -> void:
	_time += delta * breath_speed
	_flare_boost = maxf(0.0, _flare_boost - delta * 3.8)
	# Smooth organic breathing curve (inhale slightly slower than exhale)
	var breath := (sin(_time) + 0.25 * sin(_time * 2.0 - 0.6)) * 0.4 + 0.5
	breath = clampf(breath, 0.0, 1.0)

	if lantern_light:
		lantern_light.light_energy = lerpf(min_light_energy, max_light_energy, breath) + _flare_boost
		lantern_light.omni_range = lerpf(min_range, max_range, breath) + _flare_boost * 1.1

	if _core_mat:
		_core_mat.emission_energy_multiplier = lerpf(min_emission, max_emission, breath) + _flare_boost * 1.4
