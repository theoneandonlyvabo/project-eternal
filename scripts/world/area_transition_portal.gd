@tool
class_name AreaTransitionPortal
extends Node3D

# Reusable Non-Euclidean Fade Transition Portal (Hilltop Abbey <-> Subterranean Catacombs,
# Post-Boss One-Way Shortcut Exits, and Future Region/Dungeon Thresholds).
# Strictly adheres to ETERNAFALL Hybrid Transition Policy:
#   - Village houses/churches remain 100% seamless open interiors.
#   - Deep subterranean dungeons & non-Euclidean interiors use a crisp fade-from-black
#     transition via AreaTitleOverlay + immediate atmosphere/collision refresh.

signal teleported(actor: Node3D)

const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")

@export var portal_label: String = "Catacombs Entrance"
@export var prompt_verb: String = "Enter"
@export var destination_pos: Vector3 = Vector3.ZERO
@export var destination_yaw_rad: float = 0.0 # Target CameraYaw Y rotation (-Z = 0, -X = PI/2, +Z = PI)
@export var destination_area_name: String = ""
@export var destination_subtitle: String = ""
@export var interact_range: float = 3.2
@export var required_world_event: String = ""
@export var locked_hint: String = "SEALED  ·  DEFEAT THE GUARDIAN FIRST"
@export var show_shimmer_marker: bool = true:
	set(v):
		show_shimmer_marker = v
		if is_inside_tree():
			build_visuals()
@export var marker_color: Color = Color(0.36, 0.96, 0.66, 0.72):
	set(v):
		marker_color = v
		if is_inside_tree():
			build_visuals()

var _beacon_mesh: MeshInstance3D = null
var _beacon_light: OmniLight3D = null
var _phase: float = 0.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("interactable")
	build_visuals()


func build_visuals() -> void:
	var old := get_node_or_null("_PortalVisuals")
	if old != null:
		remove_child(old)
		old.queue_free()
	_beacon_mesh = null
	_beacon_light = null
	if not show_shimmer_marker:
		return

	var vis := Node3D.new()
	vis.name = "_PortalVisuals"
	add_child(vis)

	# Low-poly PSX floating diamond threshold shimmer (unshaded, shadowless)
	var pm := PrismMesh.new()
	pm.size = Vector3(0.28, 0.44, 0.28)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = marker_color
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

	_beacon_mesh = MeshInstance3D.new()
	_beacon_mesh.name = "ThresholdShimmer"
	_beacon_mesh.mesh = pm
	_beacon_mesh.material_override = mat
	_beacon_mesh.position = Vector3(0.0, 1.35, 0.0)
	_beacon_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vis.add_child(_beacon_mesh)

	_beacon_light = OmniLight3D.new()
	_beacon_light.name = "ThresholdGlow"
	_beacon_light.position = Vector3(0.0, 1.35, 0.0)
	_beacon_light.light_color = Color(marker_color.r, marker_color.g, marker_color.b, 1.0)
	_beacon_light.light_energy = 1.25
	_beacon_light.omni_range = 6.5
	_beacon_light.shadow_enabled = false
	vis.add_child(_beacon_light)


func can_interact(_actor: Node3D) -> bool:
	return true


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.25, 0.0)


func get_interact_prompt() -> String:
	return "%s %s" % [prompt_verb, portal_label]


func interact(actor: Node3D) -> void:
	if actor == null:
		return
	if not required_world_event.is_empty() and not WorldStateBankRef.has_world_event(required_world_event):
		if actor.has_signal("banner_requested"):
			actor.banner_requested.emit(locked_hint, Color(0.94, 0.58, 0.44), 72)
		return

	actor.global_position = destination_pos
	if actor is CharacterBody3D:
		(actor as CharacterBody3D).velocity = Vector3.ZERO

	var cam_yaw := actor.get_node_or_null("CameraYaw") as Node3D
	if cam_yaw != null:
		var cam_h: float = float(actor.get("camera_height")) if "camera_height" in actor else 1.34
		cam_yaw.global_position = destination_pos + Vector3(0.0, cam_h, 0.0)
		cam_yaw.rotation.y = destination_yaw_rad
	if actor.has_method("_set_lock_target"):
		actor.call("_set_lock_target", null)
	if actor.has_method("reset_camera_angles"):
		actor.call("reset_camera_angles")
	var vis := actor.get_node_or_null("Visual") as Node3D
	if vis != null:
		vis.rotation.y = atan2(-sin(destination_yaw_rad), -cos(destination_yaw_rad))

	if not destination_area_name.is_empty():
		if "player_hud" in actor and actor.player_hud != null and actor.player_hud.has_method("set_zone_name"):
			actor.player_hud.set_zone_name(destination_area_name.to_upper())
		var tree := get_tree()
		if tree != null and tree.root != null:
			var overlay := tree.root.find_child("AreaTitleOverlay", true, false) as AreaTitleOverlay
			if overlay != null:
				overlay.show_area_arrival(destination_area_name, true, destination_subtitle, "")

	teleported.emit(actor)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _beacon_mesh == null:
		return
	_phase += delta
	_beacon_mesh.rotation.y = fmod(_phase * 1.6, TAU)
	_beacon_mesh.position.y = 1.35 + sin(_phase * 2.4) * 0.10
	if _beacon_light != null:
		_beacon_light.light_energy = 1.15 + 0.28 * sin(_phase * 3.1)
