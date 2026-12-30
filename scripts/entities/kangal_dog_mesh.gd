class_name KangalDogMesh
extends RefCounted

# Low-Poly PSX Anatolian Kangal Shepherd Dog Builder & 30 TPS Procedural Animator.
# Faithful to uploaded low-poly & Kangal references:
#   - Broad deep fawn/cream chest, athletic sloped back, tall chunky sturdy legs (r >= 0.055m!)
#   - Signature dark charcoal Kangal muzzle mask & dark folded/cropped ears + leather collar
#   - High curled plush Kangal tail arcing over rump
#   - Supports solid flesh-and-blood look (Old Man's projection) & translucent emerald spectral look (Conjure Dog)


static func build_rig(parent: Node3D, spectral: bool = false) -> Dictionary:
	var root := Node3D.new()
	root.name = "KangalRig"
	parent.add_child(root)

	var body_pivot := Node3D.new()
	body_pivot.name = "BodyPivot"
	body_pivot.position = Vector3(0.0, 0.66, 0.0)
	root.add_child(body_pivot)

	var coat_main: Material
	var coat_light: Material
	var mask_dark: Material
	var collar_mat: Material
	var eye_mat: StandardMaterial3D

	if spectral:
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		sm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.albedo_color = Color(0.56, 0.96, 0.74, 0.76)
		sm.emission_enabled = true
		sm.emission = Color(0.32, 0.92, 0.64)
		sm.emission_energy_multiplier = 0.85
		coat_main = sm
		var sm_l := sm.duplicate() as StandardMaterial3D
		sm_l.albedo_color = Color(0.76, 1.0, 0.84, 0.82)
		coat_light = sm_l
		var sm_d := sm.duplicate() as StandardMaterial3D
		sm_d.albedo_color = Color(0.24, 0.56, 0.44, 0.86)
		mask_dark = sm_d
		collar_mat = sm_d
		eye_mat = StandardMaterial3D.new()
		eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		eye_mat.albedo_color = Color(0.92, 1.0, 0.82)
	else:
		coat_main = PsxTexturePalette.make_psx_material(Color(0.84, 0.77, 0.60), "clay", 0.75)
		coat_light = PsxTexturePalette.make_psx_material(Color(0.93, 0.88, 0.74), "clay", 0.75)
		mask_dark = PsxTexturePalette.make_psx_material(Color(0.20, 0.19, 0.18), "ds_dark_loam", 0.80)
		collar_mat = PsxTexturePalette.make_psx_material(Color(0.34, 0.20, 0.12), "psx_dirty_wood", 0.85)
		eye_mat = StandardMaterial3D.new()
		eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		eye_mat.albedo_color = Color(0.14, 0.09, 0.05)

	# 1. Broad muscular Kangal chest, sloped ribcage, tucked loin & rump (local +Z = forward!)
	var chest := _box(body_pivot, Vector3(0.36, 0.36, 0.44), Vector3(0.0, 0.02, 0.22), coat_light)
	chest.rotation_degrees.x = -8.0
	var torso := _box(body_pivot, Vector3(0.31, 0.30, 0.46), Vector3(0.0, 0.03, -0.10), coat_main)
	var rump := _box(body_pivot, Vector3(0.32, 0.30, 0.30), Vector3(0.0, 0.00, -0.34), coat_main)
	rump.rotation_degrees.x = 12.0

	# Thick Kangal ruff neck & leather shepherd collar
	var neck := _box(body_pivot, Vector3(0.26, 0.32, 0.28), Vector3(0.0, 0.20, 0.38), coat_light)
	neck.rotation_degrees.x = 28.0
	var collar := _box(body_pivot, Vector3(0.28, 0.08, 0.29), Vector3(0.0, 0.21, 0.39), collar_mat)
	collar.rotation_degrees.x = 28.0

	# 2. Articulated Head Pivot — Broad Kangal skull, signature black muzzle mask & cropped dark ears!
	var head_pivot := Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, 0.35, 0.48)
	body_pivot.add_child(head_pivot)

	_box(head_pivot, Vector3(0.25, 0.22, 0.26), Vector3(0.0, 0.04, 0.05), coat_main)
	# Signature dark Kangal muzzle + black nose
	_box(head_pivot, Vector3(0.16, 0.14, 0.22), Vector3(0.0, -0.01, 0.22), mask_dark)
	_box(head_pivot, Vector3(0.09, 0.07, 0.06), Vector3(0.0, 0.03, 0.33), mask_dark)
	# Dark folded/cropped ears flanking skull
	for ex in [-0.13, 0.13]:
		var ear := _box(head_pivot, Vector3(0.07, 0.13, 0.09), Vector3(ex, 0.10, -0.02), mask_dark)
		ear.rotation_degrees = Vector3(12.0, 0.0, 18.0 if ex < 0.0 else -18.0)
	# Dark alert eyes
	for ex in [-0.075, 0.075]:
		_box(head_pivot, Vector3(0.038, 0.034, 0.030), Vector3(ex, 0.07, 0.17), eye_mat)

	# 3. Signature High Curled Kangal Tail!
	var tail_pivot := Node3D.new()
	tail_pivot.name = "TailPivot"
	tail_pivot.position = Vector3(0.0, 0.10, -0.46)
	body_pivot.add_child(tail_pivot)
	var t1 := _box(tail_pivot, Vector3(0.11, 0.24, 0.11), Vector3(0.0, 0.10, -0.06), coat_light)
	t1.rotation_degrees.x = -34.0
	var t2 := _box(tail_pivot, Vector3(0.10, 0.22, 0.10), Vector3(0.0, 0.24, -0.05), coat_main)
	t2.rotation_degrees.x = 32.0
	var t3 := _box(tail_pivot, Vector3(0.09, 0.14, 0.09), Vector3(0.0, 0.28, 0.07), mask_dark)
	t3.rotation_degrees.x = 85.0

	# 4. Four Tall Sturdy Chunky Kangal Legs (front L/R, hind L/R)
	var legs: Array[Node3D] = []
	var leg_specs := [
		Vector3(-0.14, 0.56,  0.30), # Front-Left
		Vector3( 0.14, 0.56,  0.30), # Front-Right
		Vector3(-0.14, 0.56, -0.32), # Hind-Left
		Vector3( 0.14, 0.56, -0.32), # Hind-Right
	]
	for i in range(4):
		var lp := Node3D.new()
		lp.name = "Leg_%d" % i
		lp.position = leg_specs[i]
		root.add_child(lp)
		var is_hind := (i >= 2)
		var upper := _box(lp, Vector3(0.125, 0.30, 0.14), Vector3(0.0, -0.14, -0.02 if is_hind else 0.01), coat_light if not is_hind else coat_main)
		upper.rotation_degrees.x = 14.0 if is_hind else -6.0
		var lower := _box(lp, Vector3(0.105, 0.28, 0.11), Vector3(0.0, -0.40, -0.04 if is_hind else 0.02), coat_light)
		lower.rotation_degrees.x = -12.0 if is_hind else 4.0
		_box(lp, Vector3(0.115, 0.08, 0.16), Vector3(0.0, -0.52, 0.02), coat_light)
		legs.append(lp)

	return {
		"root": root,
		"body": body_pivot,
		"head": head_pivot,
		"tail": tail_pivot,
		"legs": legs,
	}


static func animate_rig(rig: Dictionary, state: String, phase: float, delta: float) -> void:
	var body: Node3D = rig.get("body") as Node3D
	var head: Node3D = rig.get("head") as Node3D
	var tail: Node3D = rig.get("tail") as Node3D
	var legs: Array = rig.get("legs", [])
	if body == null:
		return
	var k := clampf(10.0 * delta, 0.0, 1.0)
	var b_y := 0.66
	var b_pitch := 0.0
	var h_pitch := 0.0
	var h_roll := 0.0
	var h_yaw := 0.0
	var t_pitch := 0.0
	var t_yaw := sin(phase * 3.0) * 0.16
	var leg_angles := [0.0, 0.0, 0.0, 0.0]

	match state:
		"sleeping":
			b_y = 0.24 + sin(phase * 1.4) * 0.018
			b_pitch = 0.06
			h_pitch = 0.42
			h_yaw = 0.52
			t_pitch = -0.95
			t_yaw = 0.0
			leg_angles = [-1.25, -1.25, 1.15, 1.15]
		"confused":
			b_y = 0.64
			b_pitch = -0.05
			h_roll = 0.34 # Classic confused dog head-tilt!
			h_pitch = -0.08
			t_yaw = sin(phase * 4.5) * 0.24
		"running":
			b_y = 0.68 + absf(sin(phase)) * 0.09
			b_pitch = sin(phase) * 0.10
			h_pitch = -0.08
			t_yaw = sin(phase * 2.0) * 0.32
			var fl := sin(phase) * 0.78
			var fr := sin(phase + 0.55) * 0.78
			var hl := -sin(phase + 0.25) * 0.82
			var hr := -sin(phase + 0.80) * 0.82
			leg_angles = [fl, fr, hl, hr]
		"cowering":
			b_y = 0.44 + sin(phase * 16.0) * 0.012 # Nervous shiver!
			b_pitch = 0.18
			h_pitch = 0.22
			h_yaw = sin(phase * 2.8) * 0.28
			t_pitch = -1.25 # Tail tucked low in fear!
			t_yaw = sin(phase * 14.0) * 0.08
			leg_angles = [-0.45, -0.45, 0.48, 0.48]
		"waiting":
			# Seated faithfully upright (like low-poly sitting reference!)
			b_y = 0.56
			b_pitch = -0.52
			h_pitch = 0.42
			t_pitch = -0.65
			t_yaw = sin(phase * 3.4) * 0.28
			leg_angles = [0.06, 0.06, -1.05, -1.05]
		"attacking":
			b_y = 0.74
			b_pitch = 0.22
			h_pitch = -0.18
			leg_angles = [-0.85, -0.85, 0.85, 0.85]
		_:
			b_y = 0.66 + sin(phase * 1.8) * 0.015

	body.position.y = lerpf(body.position.y, b_y, k)
	body.rotation.x = lerpf(body.rotation.x, b_pitch, k)
	if head != null:
		head.rotation.x = lerpf(head.rotation.x, h_pitch, k)
		head.rotation.y = lerpf(head.rotation.y, h_yaw, k)
		head.rotation.z = lerpf(head.rotation.z, h_roll, k)
	if tail != null:
		tail.rotation.x = lerpf(tail.rotation.x, t_pitch, k)
		tail.rotation.y = lerpf(tail.rotation.y, t_yaw, k)
	for i in range(mini(4, legs.size())):
		var lp: Node3D = legs[i] as Node3D
		if lp != null:
			lp.rotation.x = lerpf(lp.rotation.x, float(leg_angles[i]), k)


static func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
