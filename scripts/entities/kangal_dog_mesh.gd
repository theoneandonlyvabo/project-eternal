class_name KangalDogMesh
extends RefCounted

# Grim — Authentic PS1/PSX Anatolian Kangal Shepherd Dog (FCI No. 331 / *Karabas*)
# Loads the anatomically reshaped, UV-unwrapped, 15-bone rigged GLB (`assets/models/characters/grim_kangal.glb`)
# paired with our photo-sampled 128x128 Nearest 24-color 15-bit RGB555 CLUT fur & *civili tasma* collar atlas
# (`assets/models/characters/kangal_albedo.png`).
# Supports both physical Grim (`GuideDogNPC`) and ethereal spectral `Conjure Dog` (`ConjuredDog`).

const GRIM_GLB_SCENE: PackedScene = preload("res://assets/models/characters/grim_kangal.glb")
const KANGAL_ALBEDO_TEX: Texture2D = preload("res://assets/models/characters/kangal_albedo.png")

const B_ROOT := 0
const B_PELVIS := 1
const B_CHEST := 2
const B_NECK := 3
const B_HEAD := 4
const B_TAIL_BASE := 5
const B_TAIL_TIP := 6
const B_FL_UPPER := 7
const B_FL_LOWER := 8
const B_FR_UPPER := 9
const B_FR_LOWER := 10
const B_HL_UPPER := 11
const B_HL_LOWER := 12
const B_HR_UPPER := 13
const B_HR_LOWER := 14
const BONE_COUNT := 15

const BONE_NAMES: Array[String] = [
	"Root",
	"Pelvis",
	"Chest",
	"Neck",
	"Head",
	"TailBase",
	"TailTip",
	"FL_Upper",
	"FL_Lower",
	"FR_Upper",
	"FR_Lower",
	"HL_Upper",
	"HL_Lower",
	"HR_Upper",
	"HR_Lower",
]


static func build_rig(parent: Node3D, spectral: bool = false) -> Dictionary:
	var root := Node3D.new()
	root.name = "KangalRig"
	parent.add_child(root)

	var glb_inst := GRIM_GLB_SCENE.instantiate()
	glb_inst.name = "GrimModel"
	root.add_child(glb_inst)

	var skel := _find_first_skeleton(glb_inst)
	var mi := _find_first_mesh_instance(glb_inst)
	var mat := _make_material(spectral)

	if mi != null:
		mi.name = "GrimKangalMesh"
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var bone_ids: Array[int] = []
	bone_ids.resize(BONE_COUNT)
	for i in range(BONE_COUNT):
		bone_ids[i] = skel.find_bone(BONE_NAMES[i]) if skel != null else -1

	var root_rest_pos := Vector3(0.0, 0.56, -0.05)
	if skel != null:
		skel.reset_bone_poses()
		if bone_ids[B_ROOT] >= 0:
			root_rest_pos = skel.get_bone_rest(bone_ids[B_ROOT]).origin

	var bone_eulers: Array[Vector3] = []
	bone_eulers.resize(BONE_COUNT)
	for i in range(BONE_COUNT):
		bone_eulers[i] = Vector3.ZERO

	return {
		"root": root,
		"skeleton": skel,
		"mesh": mi,
		"bone_ids": bone_ids,
		"bone_eulers": bone_eulers,
		"root_rest_pos": root_rest_pos,
		"root_offset": Vector3.ZERO,
	}


static func _find_first_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_first_skeleton(child)
		if found != null:
			return found
	return null


static func _find_first_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_first_mesh_instance(child)
		if found != null:
			return found
	return null


static func _make_material(spectral: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_texture = KANGAL_ALBEDO_TEX
	mat.roughness = 1.0
	mat.metallic = 0.0
	if spectral:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.58, 1.0, 0.78, 0.84)
		mat.emission_enabled = true
		mat.emission = Color(0.24, 0.86, 0.56)
		mat.emission_texture = KANGAL_ALBEDO_TEX
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission_energy_multiplier = 0.78
	else:
		mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	return mat


# ---------------------------------------------------------------------------
# 30 TPS SKELETAL PROCEDURAL ANIMATION (Sleeping, Confused, Running, Cowering, Sitting, Attacking)
# ---------------------------------------------------------------------------

static func animate_rig(rig: Dictionary, state: String, phase: float, delta: float) -> void:
	var skel: Skeleton3D = rig.get("skeleton") as Skeleton3D
	if skel == null:
		return
	var cur_eulers: Array = rig.get("bone_eulers", [])
	var bone_ids: Array = rig.get("bone_ids", [])
	if cur_eulers.size() < BONE_COUNT or bone_ids.size() < BONE_COUNT:
		return

	var k := clampf(10.0 * delta, 0.0, 1.0)
	var targets: Array[Vector3] = []
	targets.resize(BONE_COUNT)
	for i in range(BONE_COUNT):
		targets[i] = Vector3.ZERO

	var root_off := Vector3.ZERO

	match state:
		"sleeping":
			# Naturally curled on the ground: torso gently curved sideways, paws tucked, head lowered!
			root_off = Vector3(0.0, -0.35 + sin(phase * 1.3) * 0.010, 0.0)
			targets[B_ROOT]      = Vector3(0.02, 0.0, 0.12)
			targets[B_PELVIS]    = Vector3(-0.04, 0.38, 0.0)
			targets[B_CHEST]     = Vector3(0.04, -0.24, 0.0)
			targets[B_NECK]      = Vector3(0.42, 0.40, 0.12)
			targets[B_HEAD]      = Vector3(0.22, 0.32, 0.14)
			targets[B_TAIL_BASE] = Vector3(-0.55, 0.48, 0.0)
			targets[B_TAIL_TIP]  = Vector3(-0.24, 0.28, 0.0)
			targets[B_FL_UPPER]  = Vector3(-1.26, 0.0, 0.0)
			targets[B_FL_LOWER]  = Vector3( 0.22, 0.0, 0.0)
			targets[B_FR_UPPER]  = Vector3(-1.26, 0.0, 0.0)
			targets[B_FR_LOWER]  = Vector3( 0.22, 0.0, 0.0)
			targets[B_HL_UPPER]  = Vector3(-1.14, 0.0,  0.22)
			targets[B_HL_LOWER]  = Vector3(-0.28, 0.0, 0.0)
			targets[B_HR_UPPER]  = Vector3(-1.14, 0.0, -0.22)
			targets[B_HR_LOWER]  = Vector3(-0.28, 0.0, 0.0)
		"confused":
			# Alert stance with unmistakable curious dog head-tilt!
			root_off = Vector3(0.0, -0.01, 0.0)
			targets[B_CHEST]     = Vector3(-0.04, 0.0, 0.0)
			targets[B_NECK]      = Vector3(-0.06, 0.05, 0.08)
			targets[B_HEAD]      = Vector3(-0.05, 0.08, 0.34)
			targets[B_TAIL_BASE] = Vector3(0.0, sin(phase * 4.2) * 0.24, 0.0)
			targets[B_TAIL_TIP]  = Vector3(0.0, sin(phase * 4.2 - 0.5) * 0.28, 0.0)
		"running":
			# Athletic bounding Kangal lope with spine flex & knee/hock articulation!
			var stride := sin(phase)
			var stride2 := sin(phase + 0.55)
			var h_stride := -sin(phase + 0.22)
			var h_stride2 := -sin(phase + 0.78)
			root_off = Vector3(0.0, absf(stride) * 0.075, 0.0)
			targets[B_ROOT]      = Vector3(stride * 0.08, 0.0, 0.0)
			targets[B_PELVIS]    = Vector3(-stride * 0.11, 0.0, 0.0)
			targets[B_CHEST]     = Vector3(stride * 0.07, 0.0, 0.0)
			targets[B_NECK]      = Vector3(-0.10, 0.0, 0.0)
			targets[B_HEAD]      = Vector3(0.05, 0.0, 0.0)
			targets[B_TAIL_BASE] = Vector3(-0.22, sin(phase * 2.0) * 0.26, 0.0)
			targets[B_FL_UPPER]  = Vector3(stride * 0.62, 0.0, 0.0)
			targets[B_FL_LOWER]  = Vector3(maxf(0.0, -stride) * 0.48, 0.0, 0.0)
			targets[B_FR_UPPER]  = Vector3(stride2 * 0.62, 0.0, 0.0)
			targets[B_FR_LOWER]  = Vector3(maxf(0.0, -stride2) * 0.48, 0.0, 0.0)
			targets[B_HL_UPPER]  = Vector3(h_stride * 0.64, 0.0, 0.0)
			targets[B_HL_LOWER]  = Vector3(-maxf(0.0, h_stride) * 0.46, 0.0, 0.0)
			targets[B_HR_UPPER]  = Vector3(h_stride2 * 0.64, 0.0, 0.0)
			targets[B_HR_LOWER]  = Vector3(-maxf(0.0, h_stride2) * 0.46, 0.0, 0.0)
		"cowering":
			# Low trembling defensive crouch with tail tucked in fear during mini-hordes!
			root_off = Vector3(0.0, -0.15 + sin(phase * 18.0) * 0.010, 0.0)
			targets[B_ROOT]      = Vector3(0.12, 0.0, 0.0)
			targets[B_NECK]      = Vector3(0.22, sin(phase * 2.6) * 0.20, 0.0)
			targets[B_HEAD]      = Vector3(-0.12, sin(phase * 2.6) * 0.14, 0.0)
			targets[B_TAIL_BASE] = Vector3(-1.25, sin(phase * 14.0) * 0.08, 0.0)
			targets[B_TAIL_TIP]  = Vector3(-0.48, 0.0, 0.0)
			targets[B_FL_UPPER]  = Vector3(-0.38, 0.0, 0.0)
			targets[B_FL_LOWER]  = Vector3( 0.46, 0.0, 0.0)
			targets[B_FR_UPPER]  = Vector3(-0.38, 0.0, 0.0)
			targets[B_FR_LOWER]  = Vector3( 0.46, 0.0, 0.0)
			targets[B_HL_UPPER]  = Vector3( 0.40, 0.0, 0.0)
			targets[B_HL_LOWER]  = Vector3(-0.48, 0.0, 0.0)
			targets[B_HR_UPPER]  = Vector3( 0.40, 0.0, 0.0)
			targets[B_HR_LOWER]  = Vector3(-0.48, 0.0, 0.0)
		"waiting":
			# Faithful upright seated Kangal guardian pose!
			root_off = Vector3(0.0, -0.10, 0.0)
			targets[B_ROOT]      = Vector3(-0.40, 0.0, 0.0)
			targets[B_PELVIS]    = Vector3(-0.20, 0.0, 0.0)
			targets[B_CHEST]     = Vector3( 0.08, 0.0, 0.0)
			targets[B_NECK]      = Vector3( 0.22, 0.0, 0.0)
			targets[B_HEAD]      = Vector3( 0.12, 0.0, 0.0)
			targets[B_TAIL_BASE] = Vector3(-0.62, sin(phase * 3.2) * 0.24, 0.0)
			targets[B_FL_UPPER]  = Vector3( 0.38, 0.0, 0.0)
			targets[B_FL_LOWER]  = Vector3(-0.04, 0.0, 0.0)
			targets[B_FR_UPPER]  = Vector3( 0.38, 0.0, 0.0)
			targets[B_FR_LOWER]  = Vector3(-0.04, 0.0, 0.0)
			targets[B_HL_UPPER]  = Vector3(-0.56, 0.0, 0.0)
			targets[B_HL_LOWER]  = Vector3( 1.22, 0.0, 0.0)
			targets[B_HR_UPPER]  = Vector3(-0.56, 0.0, 0.0)
			targets[B_HR_LOWER]  = Vector3( 1.22, 0.0, 0.0)
		"attacking":
			# Fierce lunging bite!
			root_off = Vector3(0.0, 0.06, 0.09)
			targets[B_ROOT]      = Vector3( 0.16, 0.0, 0.0)
			targets[B_NECK]      = Vector3( 0.18, 0.0, 0.0)
			targets[B_HEAD]      = Vector3(-0.16, 0.0, 0.0)
			targets[B_FL_UPPER]  = Vector3(-0.78, 0.0, 0.0)
			targets[B_FR_UPPER]  = Vector3(-0.78, 0.0, 0.0)
			targets[B_HL_UPPER]  = Vector3( 0.72, 0.0, 0.0)
			targets[B_HR_UPPER]  = Vector3( 0.72, 0.0, 0.0)
		_:
			# Proud alert standing idle with gentle breathing & tail wag
			root_off = Vector3(0.0, sin(phase * 1.8) * 0.008, 0.0)
			targets[B_TAIL_BASE] = Vector3(0.0, sin(phase * 2.8) * 0.18, 0.0)
			targets[B_TAIL_TIP]  = Vector3(0.0, sin(phase * 2.8 - 0.5) * 0.22, 0.0)

	var prev_off: Vector3 = rig.get("root_offset", Vector3.ZERO) as Vector3
	var new_off := prev_off.lerp(root_off, k)
	rig["root_offset"] = new_off

	var root_id: int = int(bone_ids[B_ROOT])
	if root_id >= 0:
		var root_rest_pos: Vector3 = rig.get("root_rest_pos", Vector3.ZERO) as Vector3
		skel.set_bone_pose_position(root_id, root_rest_pos + new_off)

	for i in range(BONE_COUNT):
		var ce: Vector3 = cur_eulers[i] as Vector3
		var ne := ce.lerp(targets[i], k)
		cur_eulers[i] = ne
		var bid: int = int(bone_ids[i])
		if bid >= 0:
			skel.set_bone_pose_rotation(bid, Quaternion.from_euler(ne))
