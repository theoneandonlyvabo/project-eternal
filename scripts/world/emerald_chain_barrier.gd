class_name EmeraldChainBarrier
extends Node3D

# Doctor-Doom-style ghostly translucent emerald energy chains across the Great Bridge gate!
# Barely perceptible from afar; as the player approaches within 15m, criss-crossing glowing
# translucent emerald chain links materialize sharply across the doorway. Shatters cleanly on unlock.

@export var span_width: float = 5.6
@export var span_height: float = 5.0
@export var reveal_far_dist: float = 17.0
@export var reveal_near_dist: float = 6.5

var is_broken: bool = false
var _chain_mat: StandardMaterial3D = null
var _chain_light: OmniLight3D = null
var _player_ref: Node3D = null
var _phase: float = 0.0


func build_visuals() -> void:
	_chain_mat = StandardMaterial3D.new()
	_chain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_chain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_chain_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_chain_mat.albedo_color = Color(0.32, 1.0, 0.62, 0.08)

	# 4 criss-crossing diagonal & horizontal ghostly chain strands spanning the gate arch
	var strands := [
		[Vector3(-span_width * 0.48, 0.55, 0.0), Vector3(span_width * 0.48, span_height - 0.55, 0.0)],
		[Vector3(-span_width * 0.48, span_height - 0.55, 0.0), Vector3(span_width * 0.48, 0.55, 0.0)],
		[Vector3(-span_width * 0.48, span_height * 0.36, 0.08), Vector3(span_width * 0.48, span_height * 0.42, 0.08)],
		[Vector3(-span_width * 0.48, span_height * 0.66, -0.08), Vector3(span_width * 0.48, span_height * 0.60, -0.08)],
	]
	for st in strands:
		_build_chain_strand(st[0], st[1])

	# Central glowing ghostly padlock rune knot
	var knot := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(0.68, 0.68, 0.22)
	knot.mesh = km
	knot.material_override = _chain_mat
	knot.position = Vector3(0.0, span_height * 0.5, 0.0)
	knot.rotation.z = PI * 0.25
	knot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(knot)

	_chain_light = OmniLight3D.new()
	_chain_light.position = Vector3(0.0, span_height * 0.5, 0.4)
	_chain_light.light_color = Color(0.32, 1.0, 0.64)
	_chain_light.light_energy = 0.2
	_chain_light.omni_range = 9.5
	_chain_light.shadow_enabled = false
	add_child(_chain_light)


func _build_chain_strand(a: Vector3, b: Vector3) -> void:
	var delta := b - a
	var length := delta.length()
	var dir := delta.normalized()
	var link_step := 0.44
	var count := maxi(4, int(length / link_step))
	var rot_z := atan2(dir.y, dir.x)
	for i in range(count):
		var t := (float(i) + 0.5) / float(count)
		var p := a.lerp(b, t)
		var link := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.38, 0.16 if i % 2 == 0 else 0.09, 0.09 if i % 2 == 0 else 0.16)
		link.mesh = bm
		link.material_override = _chain_mat
		link.position = p
		link.rotation.z = rot_z
		link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(link)


func break_chains() -> void:
	is_broken = true
	visible = false


func _physics_process(delta: float) -> void:
	if is_broken or not visible or Engine.is_editor_hint():
		return
	_phase += delta
	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().root.find_child("Player", true, false) as Node3D
	var prox := 0.12
	if _player_ref != null:
		var dist := _player_ref.global_position.distance_to(global_position)
		prox = 1.0 - smoothstep(reveal_near_dist, reveal_far_dist, dist)
	var pulse := 0.90 + 0.10 * sin(_phase * 3.8)
	if _chain_mat:
		_chain_mat.albedo_color.a = clampf(lerpf(0.05, 0.78, prox) * pulse, 0.04, 0.86)
	if _chain_light:
		_chain_light.light_energy = lerpf(0.15, 2.8, prox) * pulse
