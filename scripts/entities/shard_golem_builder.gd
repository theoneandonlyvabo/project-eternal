extends RefCounted

# Builds the low-poly PSX Shard Golem boss rig (~5x player bulk, ~6.4m towering hunched boulder silhouette).
# Combines craggy dark basalt stone plates (refs #1 & #2) with glowing embedded Withershard crystal spikes (ref #3).
# Returns a Dictionary of articulated pivot references so shard_golem_boss.gd drives smooth 30 TPS procedural animations.


static func build_golem_rig() -> Dictionary:
	var root := Node3D.new()
	root.name = "GolemRig"

	var stone_dark := _make_mat(Color(0.22, 0.23, 0.25), 0.94, 0.04)
	var stone_mid := _make_mat(Color(0.32, 0.33, 0.35), 0.90, 0.05)
	var stone_light := _make_mat(Color(0.42, 0.41, 0.40), 0.88, 0.04)
	var moss_stone := _make_mat(Color(0.24, 0.28, 0.22), 0.95, 0.0)

	# Glowing Withershard crystal material (necrotic teal-emerald core, shifts hot crimson during attack telegraphs!)
	var shard_mat := StandardMaterial3D.new()
	shard_mat.albedo_color = Color(0.22, 0.88, 0.74)
	shard_mat.roughness = 0.24
	shard_mat.metallic = 0.18
	shard_mat.emission_enabled = true
	shard_mat.emission = Color(0.18, 0.92, 0.74)
	shard_mat.emission_energy_multiplier = 2.0

	# Glowing recessed golem eyes (intense magenta-violet / shifts fiery red during attack!)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.95, 0.28, 0.88)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.98, 0.22, 0.86)
	eye_mat.emission_energy_multiplier = 3.2
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var body_pivot := Node3D.new()
	body_pivot.name = "BodyPivot"
	root.add_child(body_pivot)

	# --- PELVIS / LOWER CORE (y = 2.05m) ---
	var pelvis := Node3D.new()
	pelvis.name = "Pelvis"
	pelvis.position = Vector3(0.0, 2.05, 0.0)
	body_pivot.add_child(pelvis)
	_add_boulder(pelvis, Vector3(0.0, 0.0, 0.0), Vector3(2.35, 1.15, 1.85), stone_dark, Vector3(0.06, 0.0, 0.0))
	_add_boulder(pelvis, Vector3(0.0, -0.35, 0.18), Vector3(1.55, 0.70, 1.50), stone_mid, Vector3(0.12, 0.15, 0.0))

	# --- MASSIVE HUNCHED TORSO & DORSAL WITHERSHARD CROWN ---
	var torso := Node3D.new()
	torso.name = "TorsoPivot"
	torso.position = Vector3(0.0, 0.55, 0.10)
	pelvis.add_child(torso)

	# Core layered boulder chest (broad trapezoid hulking silhouette!)
	_add_boulder(torso, Vector3(0.0, 1.45, 0.18), Vector3(3.65, 2.55, 2.50), stone_mid, Vector3(0.16, 0.0, 0.0))
	_add_boulder(torso, Vector3(-1.15, 1.80, 0.45), Vector3(1.65, 1.75, 1.70), stone_light, Vector3(0.18, -0.22, 0.16))
	_add_boulder(torso, Vector3(1.15, 1.80, 0.45), Vector3(1.65, 1.75, 1.70), stone_light, Vector3(0.18, 0.22, -0.16))
	# Upper rocky back ridge / hunched mountain shoulders
	_add_boulder(torso, Vector3(-1.35, 2.65, -0.25), Vector3(1.90, 1.45, 1.85), stone_light, Vector3(-0.24, 0.14, 0.28))
	_add_boulder(torso, Vector3(1.35, 2.65, -0.25), Vector3(1.90, 1.45, 1.85), stone_light, Vector3(-0.24, -0.14, -0.28))
	_add_boulder(torso, Vector3(0.0, 2.80, -0.45), Vector3(2.30, 1.55, 1.85), stone_dark, Vector3(-0.30, 0.0, 0.0))
	# Craggy abdomen armor slabs
	_add_boulder(torso, Vector3(0.0, 0.45, 0.85), Vector3(2.10, 1.10, 1.05), stone_dark, Vector3(0.10, 0.0, 0.0))

	# Glowing exposed Withershard crystal heart embedded in the chest cavity!
	_add_crystal(torso, Vector3(0.0, 1.42, 1.38), 0.42, 1.15, shard_mat, Vector3(0.45, 0.0, 0.0))
	_add_crystal(torso, Vector3(-0.42, 1.25, 1.28), 0.24, 0.72, shard_mat, Vector3(0.55, -0.35, 0.25))
	_add_crystal(torso, Vector3(0.42, 1.25, 1.28), 0.24, 0.72, shard_mat, Vector3(0.55, 0.35, -0.25))

	# Towering dorsal Withershard crystal spires erupting from shoulders & upper back (ref #3!)
	_add_crystal(torso, Vector3(-1.55, 3.55, -0.35), 0.36, 1.85, shard_mat, Vector3(-0.28, 0.12, 0.42))
	_add_crystal(torso, Vector3(1.55, 3.55, -0.35), 0.36, 1.85, shard_mat, Vector3(-0.28, -0.12, -0.42))
	_add_crystal(torso, Vector3(-0.78, 3.72, -0.62), 0.30, 1.55, shard_mat, Vector3(-0.40, 0.0, 0.22))
	_add_crystal(torso, Vector3(0.78, 3.72, -0.62), 0.30, 1.55, shard_mat, Vector3(-0.40, 0.0, -0.22))
	_add_crystal(torso, Vector3(0.0, 3.65, -0.82), 0.32, 1.45, shard_mat, Vector3(-0.55, 0.0, 0.0))
	_add_crystal(torso, Vector3(-0.95, 2.25, -1.25), 0.26, 1.15, shard_mat, Vector3(-1.05, 0.0, 0.30))
	_add_crystal(torso, Vector3(0.95, 2.25, -1.25), 0.26, 1.15, shard_mat, Vector3(-1.05, 0.0, -0.30))

	# --- RECESSED STONE HEAD & GLOWING EYES (ref #1 & #2) ---
	var head := Node3D.new()
	head.name = "HeadPivot"
	head.position = Vector3(0.0, 2.15, 1.38)
	torso.add_child(head)
	# Heavy craggy brow & cranium
	_add_boulder(head, Vector3(0.0, 0.35, 0.15), Vector3(1.45, 0.92, 1.25), stone_light, Vector3(0.12, 0.0, 0.0))
	_add_boulder(head, Vector3(0.0, 0.56, 0.58), Vector3(1.52, 0.38, 0.55), stone_mid, Vector3(0.24, 0.0, 0.0))
	# Recessed dark eye socket cavity
	_add_box(head, Vector3(0.0, 0.24, 0.64), Vector3(1.22, 0.34, 0.28), stone_dark)
	# Two furious slanted glowing eyes!
	_add_box(head, Vector3(-0.34, 0.24, 0.79), Vector3(0.36, 0.15, 0.10), eye_mat, Vector3(0.0, 0.0, -0.18))
	_add_box(head, Vector3(0.34, 0.24, 0.79), Vector3(0.36, 0.15, 0.10), eye_mat, Vector3(0.0, 0.0, 0.18))
	# Massive jagged underbite boulder jaw + tooth-like stone spikes (ref #1!)
	_add_boulder(head, Vector3(0.0, -0.26, 0.38), Vector3(1.38, 0.64, 1.05), stone_light, Vector3(-0.08, 0.0, 0.0))
	_add_box(head, Vector3(-0.34, 0.05, 0.84), Vector3(0.22, 0.26, 0.18), stone_mid)
	_add_box(head, Vector3(0.0, 0.08, 0.86), Vector3(0.28, 0.30, 0.18), stone_light)
	_add_box(head, Vector3(0.34, 0.05, 0.84), Vector3(0.22, 0.26, 0.18), stone_mid)
	# Glowing mouth fissure behind teeth
	_add_box(head, Vector3(0.0, 0.02, 0.72), Vector3(0.95, 0.16, 0.16), eye_mat)

	# --- COLOSSAL BOULDER ARMS (Left & Right) ---
	var left_arm := _build_arm(-1.0, stone_dark, stone_mid, stone_light, shard_mat)
	left_arm["shoulder"].position = Vector3(-2.35, 2.25, 0.15)
	torso.add_child(left_arm["shoulder"])

	var right_arm := _build_arm(1.0, stone_dark, stone_mid, stone_light, shard_mat)
	right_arm["shoulder"].position = Vector3(2.35, 2.25, 0.15)
	torso.add_child(right_arm["shoulder"])

	# --- HEAVY STOMPING BOULDER LEGS (Left & Right) ---
	var left_leg := _build_leg(-1.0, stone_dark, stone_mid, stone_light, moss_stone, shard_mat)
	left_leg["hip"].position = Vector3(-1.12, -0.15, 0.0)
	pelvis.add_child(left_leg["hip"])

	var right_leg := _build_leg(1.0, stone_dark, stone_mid, stone_light, moss_stone, shard_mat)
	right_leg["hip"].position = Vector3(1.12, -0.15, 0.0)
	pelvis.add_child(right_leg["hip"])

	# Subtle Withershard aura OmniLight on chest crystal
	var core_light := OmniLight3D.new()
	core_light.name = "CoreLight"
	core_light.position = Vector3(0.0, 1.45, 1.75)
	core_light.light_color = Color(0.26, 0.94, 0.76)
	core_light.light_energy = 2.2
	core_light.omni_range = 7.5
	torso.add_child(core_light)

	return {
		"root": root,
		"body_pivot": body_pivot,
		"pelvis": pelvis,
		"torso": torso,
		"head": head,
		"l_shoulder": left_arm["shoulder"],
		"l_forearm": left_arm["forearm"],
		"l_fist": left_arm["fist"],
		"r_shoulder": right_arm["shoulder"],
		"r_forearm": right_arm["forearm"],
		"r_fist": right_arm["fist"],
		"l_hip": left_leg["hip"],
		"l_shin": left_leg["shin"],
		"r_hip": right_leg["hip"],
		"r_shin": right_leg["shin"],
		"shard_mat": shard_mat,
		"eye_mat": eye_mat,
		"core_light": core_light,
	}


static func _build_arm(side: float, stone_dark: Material, stone_mid: Material, stone_light: Material, shard_mat: Material) -> Dictionary:
	var shoulder := Node3D.new()
	shoulder.name = "RightShoulder" if side > 0.0 else "LeftShoulder"

	# Giant boulder pauldron & upper bicep slab
	_add_boulder(shoulder, Vector3(side * 0.35, 0.15, 0.0), Vector3(1.35, 1.35, 1.35), stone_light, Vector3(0.0, 0.0, -side * 0.22))
	_add_boulder(shoulder, Vector3(side * 0.58, -0.95, 0.10), Vector3(1.15, 1.45, 1.15), stone_mid, Vector3(0.12, 0.0, -side * 0.12))
	# Shoulder crystal shard
	_add_crystal(shoulder, Vector3(side * 0.85, 0.65, -0.15), 0.26, 1.10, shard_mat, Vector3(-0.18, 0.0, -side * 0.65))

	# Forearm / colossal gauntlet pivot (hangs down to knee level like ref #1 & #2!)
	var forearm := Node3D.new()
	forearm.name = "Forearm"
	forearm.position = Vector3(side * 0.62, -1.75, 0.18)
	shoulder.add_child(forearm)

	# Huge beveled stone gauntlet
	_add_boulder(forearm, Vector3(side * 0.12, -0.95, 0.16), Vector3(1.52, 1.95, 1.48), stone_light, Vector3(0.18, side * 0.12, 0.0))
	_add_boulder(forearm, Vector3(side * 0.38, -0.45, -0.15), Vector3(1.10, 1.25, 1.15), stone_dark, Vector3(-0.10, 0.0, -side * 0.18))
	# Forearm crystal spikes jutting outward (ref #3!)
	_add_crystal(forearm, Vector3(side * 0.82, -0.45, -0.22), 0.24, 1.05, shard_mat, Vector3(-0.42, 0.0, -side * 0.78))
	_add_crystal(forearm, Vector3(side * 0.78, -1.10, -0.18), 0.20, 0.85, shard_mat, Vector3(-0.35, 0.0, -side * 0.82))

	# Massive segmented boulder fist + knuckle blocks + thumb
	var fist := Marker3D.new()
	fist.name = "FistMarker"
	fist.position = Vector3(side * 0.08, -2.20, 0.28)
	forearm.add_child(fist)

	_add_boulder(fist, Vector3(0.0, 0.0, 0.0), Vector3(1.38, 1.05, 1.28), stone_mid)
	# 3 chunky stone knuckle fingers
	for i in range(3):
		var fx := (float(i) - 1.0) * 0.38
		_add_box(fist, Vector3(fx, -0.45, 0.36), Vector3(0.32, 0.56, 0.50), stone_light, Vector3(0.32, 0.0, 0.0))
	# Thick rock thumb on inner side
	_add_box(fist, Vector3(-side * 0.62, -0.10, 0.42), Vector3(0.42, 0.68, 0.44), stone_dark, Vector3(0.28, 0.0, side * 0.38))

	return {"shoulder": shoulder, "forearm": forearm, "fist": fist}


static func _build_leg(side: float, stone_dark: Material, stone_mid: Material, stone_light: Material, moss_stone: Material, shard_mat: Material) -> Dictionary:
	var hip := Node3D.new()
	hip.name = "RightHip" if side > 0.0 else "LeftHip"

	# Heavy boulder thigh
	_add_boulder(hip, Vector3(side * 0.14, -0.45, 0.08), Vector3(1.22, 1.18, 1.26), stone_mid, Vector3(0.18, 0.0, -side * 0.12))
	# Knee crystal spike (ref #3)
	_add_crystal(hip, Vector3(side * 0.45, -0.78, 0.56), 0.20, 0.72, shard_mat, Vector3(0.68, 0.0, -side * 0.32))

	var shin := Node3D.new()
	shin.name = "Shin"
	shin.position = Vector3(side * 0.16, -0.95, 0.12)
	hip.add_child(shin)

	# Thick column-like shin + mossy ankle base (ref #3!)
	_add_boulder(shin, Vector3(0.0, -0.45, -0.08), Vector3(1.06, 1.05, 1.12), moss_stone)
	# Wide 3-toed stone stomping foot (rests flush at y = 0.0 -> 2.05 - 0.15 - 0.95 - 0.95 = 0.0!)
	_add_boulder(shin, Vector3(0.0, -0.78, 0.16), Vector3(1.22, 0.36, 1.48), stone_dark)
	_add_box(shin, Vector3(-0.38, -0.82, 0.78), Vector3(0.36, 0.28, 0.56), stone_light)
	_add_box(shin, Vector3(0.0, -0.82, 0.86), Vector3(0.38, 0.30, 0.62), stone_mid)
	_add_box(shin, Vector3(0.38, -0.82, 0.78), Vector3(0.36, 0.28, 0.56), stone_light)

	return {"hip": hip, "shin": shin}


static func _add_boulder(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	# Faceted low-poly rock boulder using flattened/squashed low-segment SphereMesh for angular chiseled PSX stone look!
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	mi.mesh = sm
	mi.scale = sz
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _add_crystal(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	# Sharp hexagonal prism Withershard crystal spire tapering to a razor point!
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 5
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _make_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m
