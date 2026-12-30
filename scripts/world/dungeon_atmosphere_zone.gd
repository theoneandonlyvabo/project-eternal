class_name DungeonAtmosphereZone
extends Node3D

# Reusable subterranean dungeon atmosphere controller reverse-engineered from
# Skyrim Dungeons - Revisited (BleakFallsBarrow01/03 XCLL) + Skyrim Dungeon Ambience.
# Smoothly crossfades WorldEnvironment ambient/fog + attenuates exterior sun when the
# player enters any dungeon volume, making Conjure Light genuinely functional & atmospheric.

signal player_entered_dungeon(zone_name: String)
signal player_exited_dungeon(zone_name: String)

@export var indoor_zone_name: String = "WAKESHORE BARROW"
@export var outdoor_zone_name: String = "WAKESHORE"
@export var transition_speed: float = 2.4

# Exact BleakFallsBarrow03 XCLL-derived palette (low dusty stone ambient + damp teal-slate fog)
@export var indoor_ambient_color: Color = Color(0.24, 0.23, 0.17, 1.0)
@export var indoor_ambient_energy: float = 0.24
@export var indoor_fog_color: Color = Color(0.24, 0.34, 0.33, 1.0)
@export var indoor_fog_begin: float = 2.0
@export var indoor_fog_end: float = 54.0
@export var indoor_fog_curve: float = 0.70
@export var indoor_sun_energy: float = 0.12
@export var show_enter_banner: bool = true

var zone_boxes: Array[AABB] = []
var flicker_lights: Array[OmniLight3D] = []
var _flicker_base_energies: Array[float] = []
var _flicker_phases: Array[float] = []

var is_player_inside: bool = false
var blend_t: float = 0.0

var _world_env: WorldEnvironment = null
var _sun_light: DirectionalLight3D = null
var _ground_bounce_light: DirectionalLight3D = null
var _player: Node3D = null
var _captured_outdoor: bool = false

var _out_ambient_color: Color = Color(0.32, 0.38, 0.32, 1.0)
var _out_ambient_energy: float = 0.74
var _out_fog_enabled: bool = false
var _out_fog_color: Color = Color(0.46, 0.49, 0.38, 1.0)
var _out_fog_begin: float = 44.0
var _out_fog_end: float = 290.0
var _out_fog_curve: float = 1.0
var _out_sun_energy: float = 0.92
var _out_bounce_energy: float = 0.42
var _flicker_time: float = 0.0


func add_volume_box(min_corner: Vector3, max_corner: Vector3) -> void:
	var lo := Vector3(minf(min_corner.x, max_corner.x), minf(min_corner.y, max_corner.y), minf(min_corner.z, max_corner.z))
	var hi := Vector3(maxf(min_corner.x, max_corner.x), maxf(min_corner.y, max_corner.y), maxf(min_corner.z, max_corner.z))
	zone_boxes.append(AABB(lo, hi - lo))


func register_flicker_light(light: OmniLight3D, phase: float = 0.0) -> void:
	if light == null:
		return
	flicker_lights.append(light)
	_flicker_base_energies.append(light.light_energy)
	_flicker_phases.append(phase)


func contains_point(world_pos: Vector3) -> bool:
	var local_pos := to_local(world_pos) if is_inside_tree() else world_pos
	for box in zone_boxes:
		if box.has_point(local_pos):
			return true
	return false


func set_player_inside_immediate(inside: bool) -> void:
	_resolve_scene_refs()
	var changed := (inside != is_player_inside)
	is_player_inside = inside
	blend_t = 1.0 if inside else 0.0
	_apply_blend(blend_t)
	if changed:
		_notify_zone_change(inside)


func sync_outdoor_fog_preset(preset: Dictionary) -> void:
	_resolve_scene_refs()
	if preset.is_empty():
		return
	_out_fog_enabled = bool(preset.get("fog_enabled", true))
	_out_fog_begin = float(preset.get("fog_begin", 55.0))
	_out_fog_end = float(preset.get("fog_end", 185.0))
	_out_fog_curve = float(preset.get("fog_curve", 0.90))
	_captured_outdoor = true
	if not is_player_inside and blend_t <= 0.01:
		_apply_blend(0.0)


func _resolve_scene_refs() -> void:
	var tree := get_tree()
	var scene_root: Node = tree.current_scene if (tree != null and tree.current_scene != null) else null
	if scene_root == null:
		var anc: Node = get_parent()
		while anc != null:
			if anc.get_node_or_null("WorldEnvironment") != null or anc.get_node_or_null("Player") != null:
				scene_root = anc
				break
			anc = anc.get_parent()
	if scene_root == null:
		return
	if _world_env == null or not is_instance_valid(_world_env):
		_world_env = scene_root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if _sun_light == null or not is_instance_valid(_sun_light):
		_sun_light = scene_root.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if _ground_bounce_light == null or not is_instance_valid(_ground_bounce_light):
		_ground_bounce_light = scene_root.get_node_or_null("GroundBounceLight") as DirectionalLight3D
	if _player == null or not is_instance_valid(_player):
		_player = scene_root.get_node_or_null("Player") as Node3D

	if not _captured_outdoor and _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		_out_ambient_color = env.ambient_light_color
		_out_ambient_energy = env.ambient_light_energy
		_out_fog_enabled = env.fog_enabled
		_out_fog_color = env.fog_light_color
		_out_fog_begin = env.fog_depth_begin
		_out_fog_end = env.fog_depth_end
		_out_fog_curve = env.fog_depth_curve
		if _sun_light != null:
			_out_sun_energy = _sun_light.light_energy
		if _ground_bounce_light != null:
			_out_bounce_energy = _ground_bounce_light.light_energy
		_captured_outdoor = true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_resolve_scene_refs()
	_step_flicker_lights(delta)

	if _player == null or not is_instance_valid(_player):
		return

	var now_inside := contains_point(_player.global_position)
	if now_inside != is_player_inside:
		is_player_inside = now_inside
		_notify_zone_change(now_inside)

	var target := 1.0 if is_player_inside else 0.0
	if not is_equal_approx(blend_t, target):
		blend_t = move_toward(blend_t, target, transition_speed * delta)
		_apply_blend(blend_t)


func _notify_zone_change(inside: bool) -> void:
	var zone_label := indoor_zone_name if inside else outdoor_zone_name
	if _player != null and "player_hud" in _player and _player.player_hud != null and _player.player_hud.has_method("set_zone_name"):
		_player.player_hud.set_zone_name(zone_label)
	if inside:
		player_entered_dungeon.emit(zone_label)
		if show_enter_banner and _player != null and _player.has_signal("banner_requested"):
			_player.banner_requested.emit(
				"ENTERED %s  ·  USE CONJURE LIGHT IN THE DARK" % indoor_zone_name,
				Color(0.54, 0.86, 0.82),
				105
			)
	else:
		player_exited_dungeon.emit(zone_label)


func _apply_blend(t: float) -> void:
	if not _captured_outdoor:
		return
	var st := t * t * (3.0 - 2.0 * t)
	if _world_env != null and is_instance_valid(_world_env) and _world_env.environment != null:
		var env := _world_env.environment
		env.ambient_light_color = _out_ambient_color.lerp(indoor_ambient_color, st)
		env.ambient_light_energy = lerpf(_out_ambient_energy, indoor_ambient_energy, st)
		env.fog_enabled = true if st > 0.02 else _out_fog_enabled
		env.fog_light_color = _out_fog_color.lerp(indoor_fog_color, st)
		env.fog_depth_begin = lerpf(_out_fog_begin, indoor_fog_begin, st)
		env.fog_depth_end = lerpf(_out_fog_end, indoor_fog_end, st)
		env.fog_depth_curve = lerpf(_out_fog_curve, indoor_fog_curve, st)
	if _sun_light != null and is_instance_valid(_sun_light):
		_sun_light.light_energy = lerpf(_out_sun_energy, indoor_sun_energy, st)
	if _ground_bounce_light != null and is_instance_valid(_ground_bounce_light):
		_ground_bounce_light.light_energy = lerpf(_out_bounce_energy, 0.02, st)


func _step_flicker_lights(delta: float) -> void:
	if flicker_lights.is_empty():
		return
	_flicker_time += delta
	for i in range(flicker_lights.size()):
		var l := flicker_lights[i]
		if l == null or not is_instance_valid(l):
			continue
		var p := _flicker_phases[i]
		var wave := sin(_flicker_time * 5.2 + p) * 0.08 + sin(_flicker_time * 11.7 + p * 1.9) * 0.05
		l.light_energy = maxf(0.15, _flicker_base_energies[i] * (1.0 + wave))
