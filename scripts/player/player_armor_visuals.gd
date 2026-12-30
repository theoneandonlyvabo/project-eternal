extends RefCounted
class_name PlayerArmorVisuals

# Modular PS1/N64 low-poly Gouraud 3D armor visual builder shared identically by:
#   1. Real-world Player (Eterna in Wakeshore / SandboxGym)
#   2. Inventory 3D Player Model live preview SubViewport
#
# Attaches clean, chunky PSX armor pieces directly onto GeneralSkeleton bones via BoneAttachment3D
# for the 4 visual armor slots: "head", "chest", "legs", "feet".
# Talismans are strictly inventory-only and NEVER rendered physically.

const ARMOR_NODE_PREFIX := "EquippedArmor_"
const ARMOR_SLOTS := ["head", "chest", "legs", "feet"]


static func make_psx_armor_material(tex_key: String, tint: Color, uv_scale: Vector3 = Vector3(1.5, 1.5, 1.5)) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	var tex := PsxTexturePalette.get_texture(tex_key)
	if tex != null:
		mat.albedo_texture = tex
	mat.albedo_color = tint
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.metallic = 0.0
	mat.roughness = 1.0
	mat.uv1_triplanar = true
	mat.uv1_scale = uv_scale
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	return mat


static func clear_slot_visuals(skeleton: Skeleton3D, slot: String) -> void:
	if skeleton == null or not is_instance_valid(skeleton):
		return
	var prefix := "%s%s_" % [ARMOR_NODE_PREFIX, slot]
	var to_remove: Array[Node] = []
	for ch in skeleton.get_children():
		if ch.name.begins_with(prefix):
			to_remove.append(ch)
	for node in to_remove:
		skeleton.remove_child(node)
		node.queue_free()


static func clear_all_armor_visuals(skeleton: Skeleton3D) -> void:
	for slot in ARMOR_SLOTS:
		clear_slot_visuals(skeleton, slot)


static func apply_equipped_armor(skeleton: Skeleton3D, equipped: Dictionary) -> void:
	if skeleton == null or not is_instance_valid(skeleton):
		return
	for slot in ARMOR_SLOTS:
		var item_id := str(equipped.get(slot, ""))
		apply_slot_visual(skeleton, slot, item_id)


static func get_active_armor_mesh_count(skeleton: Skeleton3D, slot: String = "") -> int:
	if skeleton == null or not is_instance_valid(skeleton):
		return 0
	var prefix := ("%s%s_" % [ARMOR_NODE_PREFIX, slot]) if not slot.is_empty() else ARMOR_NODE_PREFIX
	var count := 0
	for ch in skeleton.get_children():
		if ch.name.begins_with(prefix):
			count += ch.find_children("*", "MeshInstance3D", true, false).size()
	return count


static func apply_slot_visual(skeleton: Skeleton3D, slot: String, item_id: String) -> void:
	if skeleton == null or not is_instance_valid(skeleton):
		return
	clear_slot_visuals(skeleton, slot)
	if item_id.is_empty():
		return
	match slot:
		"head":
			_build_headgear(skeleton, item_id)
		"chest":
			_build_chestpiece(skeleton, item_id)
		"legs":
			_build_leggings(skeleton, item_id)
		"feet":
			_build_footwear(skeleton, item_id)


# =============================================================================
# BONE ATTACHMENT & LOW-POLY MESH PRIMITIVE HELPERS
# =============================================================================
static func _attach(skeleton: Skeleton3D, slot: String, bone_name: String, tag: String) -> BoneAttachment3D:
	var bi := skeleton.find_bone(bone_name)
	if bi < 0:
		return null
	var ba := BoneAttachment3D.new()
	ba.name = "%s%s_%s_%s" % [ARMOR_NODE_PREFIX, slot, bone_name, tag]
	ba.bone_name = bone_name
	ba.bone_idx = bi
	skeleton.add_child(ba)
	return ba


static func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = sz
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, segs: int, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bot_r
	m.height = h
	m.radial_segments = segs
	m.rings = 1
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scale_v
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_sphere(parent: Node3D, rad: float, h: float, segs: int, pos: Vector3, mat: Material, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = rad
	m.height = h
	m.radial_segments = segs
	m.rings = 5
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_v
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# =============================================================================
# 1. HEADGEAR ("head") — Head bone (+Y up, +Z forward) + UpperChest collar
# =============================================================================
static func _build_headgear(skeleton: Skeleton3D, item_id: String) -> void:
	var head_ba := _attach(skeleton, "head", "Head", "main")
	if head_ba == null:
		return

	if item_id == "greymore_helm":
		var steel := make_psx_armor_material("armor_plate", Color(0.68, 0.70, 0.74), Vector3(2.2, 2.2, 2.2))
		var trim := make_psx_armor_material("psx_riveted_iron", Color(0.46, 0.44, 0.40), Vector3(2.5, 2.5, 2.5))
		# Faceted medieval sallet/kettle dome
		_add_sphere(head_ba, 0.128, 0.215, 10, Vector3(0.0, 0.128, -0.008), steel, Vector3(0.96, 0.96, 1.08))
		# Forehead browband & visor ridge
		_add_cyl(head_ba, 0.126, 0.132, 0.044, 10, Vector3(0.0, 0.118, -0.004), trim, Vector3.ZERO, Vector3(0.97, 1.0, 1.12))
		_add_box(head_ba, Vector3(0.205, 0.032, 0.088), Vector3(0.0, 0.124, 0.088), trim, Vector3(14.0, 0.0, 0.0))
		# Flared rear neck tail (sallet guard)
		_add_box(head_ba, Vector3(0.225, 0.105, 0.095), Vector3(0.0, 0.056, -0.105), steel, Vector3(22.0, 0.0, 0.0))
		# Left & right riveted cheek guards
		_add_box(head_ba, Vector3(0.040, 0.118, 0.112), Vector3(0.104, 0.058, 0.014), steel, Vector3(0.0, 8.0, -7.0))
		_add_box(head_ba, Vector3(0.040, 0.118, 0.112), Vector3(-0.104, 0.058, 0.014), steel, Vector3(0.0, -8.0, 7.0))
		# Central crest comb
		_add_box(head_ba, Vector3(0.028, 0.046, 0.225), Vector3(0.0, 0.215, -0.010), trim)
	else:
		# Weathered Pilgrim Hood OR Old Shepherd's Cowl
		var is_shepherd := (item_id == "shepherd_hood")
		var main_col := Color(0.46, 0.52, 0.43) if is_shepherd else Color(0.38, 0.42, 0.45)
		var trim_col := Color(0.34, 0.30, 0.24) if is_shepherd else Color(0.26, 0.28, 0.30)
		var cloth := make_psx_armor_material("tunic_cloth", main_col, Vector3(2.4, 2.4, 2.4))
		var trim := make_psx_armor_material("psx_jute", trim_col, Vector3(2.5, 2.5, 2.5))

		# Draped hood crown + cleanly framed cowl brow (keeps face/eyes clearly visible!)
		_add_sphere(head_ba, 0.136, 0.238, 10, Vector3(0.0, 0.128, -0.022), cloth, Vector3(1.04, 1.0, 1.12))
		_add_box(head_ba, Vector3(0.220, 0.026, 0.105), Vector3(0.0, 0.214, 0.042), trim, Vector3(8.0, 0.0, 0.0))
		# Side hood drapes framing cheekbones
		_add_box(head_ba, Vector3(0.044, 0.175, 0.155), Vector3(0.114, 0.104, -0.014), cloth, Vector3(0.0, 6.0, -5.0))
		_add_box(head_ba, Vector3(0.044, 0.175, 0.155), Vector3(-0.114, 0.104, -0.014), cloth, Vector3(0.0, -6.0, 5.0))
		# Rear hood tail point
		_add_cyl(head_ba, 0.036, 0.115, 0.165, 7, Vector3(0.0, 0.092, -0.142), cloth, Vector3(-56.0, 0.0, 0.0))

		# Draped cowl collar seated snugly onto UpperChest
		var uc_ba := _attach(skeleton, "head", "UpperChest", "collar")
		if uc_ba != null:
			_add_cyl(uc_ba, 0.152, 0.236, 0.122, 10, Vector3(0.0, 0.122, -0.006), cloth, Vector3.ZERO, Vector3(1.10, 1.0, 0.80))
			_add_cyl(uc_ba, 0.136, 0.165, 0.046, 10, Vector3(0.0, 0.162, -0.004), trim, Vector3.ZERO, Vector3(1.04, 1.0, 0.86))


# =============================================================================
# 2. CHESTPIECE ("chest") — UpperChest, Chest, Spine, Hips, UpperArms, LowerArms
# =============================================================================
static func _build_chestpiece(skeleton: Skeleton3D, item_id: String) -> void:
	var uc_ba := _attach(skeleton, "chest", "UpperChest", "uc")
	var ch_ba := _attach(skeleton, "chest", "Chest", "ch")
	var sp_ba := _attach(skeleton, "chest", "Spine", "sp")
	var hip_ba := _attach(skeleton, "chest", "Hips", "skirt")
	var lua_ba := _attach(skeleton, "chest", "LeftUpperArm", "lua")
	var rua_ba := _attach(skeleton, "chest", "RightUpperArm", "rua")
	var lla_ba := _attach(skeleton, "chest", "LeftLowerArm", "lla")
	var rla_ba := _attach(skeleton, "chest", "RightLowerArm", "rla")

	if item_id == "greymore_plate":
		var steel := make_psx_armor_material("armor_plate", Color(0.72, 0.74, 0.78), Vector3(2.0, 2.0, 2.0))
		var dark_iron := make_psx_armor_material("psx_riveted_iron", Color(0.42, 0.44, 0.48), Vector3(2.4, 2.4, 2.4))
		var mail := make_psx_armor_material("psx_diamond_grate", Color(0.36, 0.37, 0.39), Vector3(3.6, 3.6, 3.6))
		var brass := make_psx_armor_material("psx_riveted_iron", Color(0.66, 0.58, 0.40), Vector3(2.4, 2.4, 2.4))

		if uc_ba:
			# Upper iron cuirass + gorget collar (wide shoulder coverage)
			_add_cyl(uc_ba, 0.214, 0.198, 0.218, 10, Vector3(0.0, 0.046, 0.004), steel, Vector3.ZERO, Vector3(1.08, 1.0, 0.78))
			# Center sternum keel ridge
			_add_box(uc_ba, Vector3(0.056, 0.205, 0.056), Vector3(0.0, 0.040, 0.132), brass)
			# High gorget neck rim
			_add_cyl(uc_ba, 0.124, 0.158, 0.072, 10, Vector3(0.0, 0.155, -0.004), dark_iron, Vector3.ZERO, Vector3(1.02, 1.0, 0.92))
		if ch_ba:
			# Mid breastplate / rib armor
			_add_cyl(ch_ba, 0.194, 0.172, 0.225, 10, Vector3(0.0, 0.048, 0.004), steel, Vector3.ZERO, Vector3(1.04, 1.0, 0.78))
			_add_box(ch_ba, Vector3(0.320, 0.036, 0.245), Vector3(0.0, -0.030, 0.004), dark_iron)
		if sp_ba:
			# Fauld waist plates & heavy leather-iron belt
			_add_cyl(sp_ba, 0.168, 0.172, 0.165, 10, Vector3(0.0, 0.038, 0.004), mail, Vector3.ZERO, Vector3(1.02, 1.0, 0.82))
			_add_cyl(sp_ba, 0.176, 0.176, 0.048, 10, Vector3(0.0, -0.005, 0.004), dark_iron, Vector3.ZERO, Vector3(1.04, 1.0, 0.84))
			_add_box(sp_ba, Vector3(0.072, 0.058, 0.045), Vector3(0.0, -0.005, 0.134), brass)
		if hip_ba:
			# Armored steel hip tassets (left, right, rear)
			_add_box(hip_ba, Vector3(0.058, 0.215, 0.215), Vector3(0.170, -0.065, 0.008), steel, Vector3(0.0, 0.0, -10.0))
			_add_box(hip_ba, Vector3(0.058, 0.215, 0.215), Vector3(-0.170, -0.065, 0.008), steel, Vector3(0.0, 0.0, 10.0))
			_add_box(hip_ba, Vector3(0.270, 0.195, 0.058), Vector3(0.0, -0.058, -0.112), dark_iron, Vector3(10.0, 0.0, 0.0))
		for arm_ba in [lua_ba, rua_ba]:
			if arm_ba:
				# Layered steel pauldrons + upper rerebrace (local +Y = toward elbow)
				_add_sphere(arm_ba, 0.116, 0.195, 8, Vector3(0.0, 0.018, 0.0), steel, Vector3(1.06, 0.94, 1.08))
				_add_cyl(arm_ba, 0.082, 0.092, 0.070, 8, Vector3(0.0, 0.100, 0.0), dark_iron)
				_add_cyl(arm_ba, 0.072, 0.080, 0.170, 8, Vector3(0.0, 0.185, 0.0), mail)
		for fore_ba in [lla_ba, rla_ba]:
			if fore_ba:
				# Riveted steel vambrace & elbow cop
				_add_sphere(fore_ba, 0.068, 0.110, 7, Vector3(0.0, 0.015, 0.0), dark_iron)
				_add_cyl(fore_ba, 0.056, 0.066, 0.220, 8, Vector3(0.0, 0.135, 0.0), steel)
				_add_cyl(fore_ba, 0.060, 0.060, 0.036, 8, Vector3(0.0, 0.230, 0.0), brass)

	elif item_id == "shepherd_cloak":
		var wool := make_psx_armor_material("tunic_cloth", Color(0.42, 0.48, 0.40), Vector3(2.0, 2.0, 2.0))
		var mantle := make_psx_armor_material("psx_worn_curtain", Color(0.35, 0.41, 0.34), Vector3(1.8, 1.8, 1.8))
		var leather := make_psx_armor_material("hilt_wrapped", Color(0.38, 0.30, 0.22), Vector3(2.4, 2.4, 2.4))
		var clasp := make_psx_armor_material("psx_riveted_iron", Color(0.64, 0.56, 0.40), Vector3(2.2, 2.2, 2.2))

		if uc_ba:
			# Broad storm-proof shepherd shoulder mantle + rear heavy cloak slab
			_add_cyl(uc_ba, 0.182, 0.242, 0.195, 10, Vector3(0.0, 0.065, -0.008), mantle, Vector3.ZERO, Vector3(1.16, 1.0, 0.78))
			_add_box(uc_ba, Vector3(0.068, 0.052, 0.045), Vector3(0.0, 0.105, 0.128), clasp)
			# Heavy draped back cape hanging smoothly down behind torso
			_add_box(uc_ba, Vector3(0.440, 0.580, 0.058), Vector3(0.0, -0.205, -0.158), mantle, Vector3(8.0, 0.0, 0.0))
		if ch_ba:
			_add_cyl(ch_ba, 0.180, 0.162, 0.235, 10, Vector3(0.0, 0.042, 0.004), wool, Vector3.ZERO, Vector3(1.02, 1.0, 0.74))
			# Diagonal leather shepherd sling strap
			_add_box(ch_ba, Vector3(0.052, 0.340, 0.235), Vector3(0.0, 0.040, 0.006), leather, Vector3(0.0, 0.0, 34.0))
		if sp_ba:
			_add_cyl(sp_ba, 0.158, 0.165, 0.165, 10, Vector3(0.0, 0.036, 0.004), wool, Vector3.ZERO, Vector3(1.02, 1.0, 0.78))
			_add_cyl(sp_ba, 0.168, 0.168, 0.052, 10, Vector3(0.0, -0.008, 0.004), leather, Vector3.ZERO, Vector3(1.04, 1.0, 0.80))
		if hip_ba:
			# Layered pastoral coat skirt panels
			_add_cyl(hip_ba, 0.172, 0.210, 0.245, 10, Vector3(0.0, -0.075, 0.002), wool, Vector3.ZERO, Vector3(1.04, 1.0, 0.80))
		for arm_ba in [lua_ba, rua_ba]:
			if arm_ba:
				_add_cyl(arm_ba, 0.074, 0.088, 0.255, 8, Vector3(0.0, 0.130, 0.0), wool)
		for fore_ba in [lla_ba, rla_ba]:
			if fore_ba:
				_add_cyl(fore_ba, 0.056, 0.068, 0.215, 8, Vector3(0.0, 0.125, 0.0), leather)

	else:
		# Witherfeld Drifter Coat (default weathered charcoal-slate wool & riveted leather traveler's coat)
		var coat := make_psx_armor_material("tunic_cloth", Color(0.32, 0.35, 0.39), Vector3(2.2, 2.2, 2.2))
		var leather := make_psx_armor_material("hilt_wrapped", Color(0.30, 0.24, 0.19), Vector3(2.4, 2.4, 2.4))
		var buckle := make_psx_armor_material("psx_riveted_iron", Color(0.62, 0.54, 0.38), Vector3(2.4, 2.4, 2.4))

		if uc_ba:
			_add_cyl(uc_ba, 0.206, 0.194, 0.214, 10, Vector3(0.0, 0.048, 0.004), coat, Vector3.ZERO, Vector3(1.08, 1.0, 0.78))
			# Turned-up traveler's leather shoulder yoke & collar
			_add_cyl(uc_ba, 0.162, 0.224, 0.090, 10, Vector3(0.0, 0.118, -0.004), leather, Vector3.ZERO, Vector3(1.10, 1.0, 0.80))
			# Short traveler half-cape on upper back
			_add_box(uc_ba, Vector3(0.375, 0.320, 0.052), Vector3(0.0, -0.065, -0.142), coat, Vector3(10.0, 0.0, 0.0))
		if ch_ba:
			_add_cyl(ch_ba, 0.190, 0.168, 0.230, 10, Vector3(0.0, 0.045, 0.005), coat, Vector3.ZERO, Vector3(1.04, 1.0, 0.78))
			# Front leather lapel/cross-harness
			_add_box(ch_ba, Vector3(0.048, 0.295, 0.236), Vector3(0.0, 0.045, 0.006), leather, Vector3(0.0, 0.0, -28.0))
		if sp_ba:
			_add_cyl(sp_ba, 0.164, 0.168, 0.165, 10, Vector3(0.0, 0.038, 0.005), coat, Vector3.ZERO, Vector3(1.04, 1.0, 0.82))
			_add_cyl(sp_ba, 0.174, 0.174, 0.048, 10, Vector3(0.0, -0.005, 0.005), leather, Vector3.ZERO, Vector3(1.05, 1.0, 0.84))
			_add_box(sp_ba, Vector3(0.064, 0.052, 0.044), Vector3(0.0, -0.005, 0.132), buckle)
		if hip_ba:
			# Split drifter coat tails (left, right, back — open in front so leggings remain visible!)
			_add_box(hip_ba, Vector3(0.056, 0.285, 0.210), Vector3(0.166, -0.105, -0.004), coat, Vector3(0.0, 0.0, -8.0))
			_add_box(hip_ba, Vector3(0.056, 0.285, 0.210), Vector3(-0.166, -0.105, -0.004), coat, Vector3(0.0, 0.0, 8.0))
			_add_box(hip_ba, Vector3(0.300, 0.310, 0.056), Vector3(0.0, -0.115, -0.112), coat, Vector3(9.0, 0.0, 0.0))
		for arm_ba in [lua_ba, rua_ba]:
			if arm_ba:
				_add_sphere(arm_ba, 0.098, 0.155, 8, Vector3(0.0, 0.018, 0.0), leather, Vector3(1.02, 0.94, 1.04))
				_add_cyl(arm_ba, 0.074, 0.084, 0.250, 8, Vector3(0.0, 0.140, 0.0), coat)
		for fore_ba in [lla_ba, rla_ba]:
			if fore_ba:
				_add_cyl(fore_ba, 0.056, 0.066, 0.210, 8, Vector3(0.0, 0.125, 0.0), leather)


# =============================================================================
# 3. LEGGINGS ("legs") — Hips, Left/RightUpperLeg (+Y down), Left/RightLowerLeg (+Y down, -Z forward)
# =============================================================================
static func _build_leggings(skeleton: Skeleton3D, item_id: String) -> void:
	var hip_ba := _attach(skeleton, "legs", "Hips", "pelvis")
	var lul_ba := _attach(skeleton, "legs", "LeftUpperLeg", "lul")
	var rul_ba := _attach(skeleton, "legs", "RightUpperLeg", "rul")
	var lll_ba := _attach(skeleton, "legs", "LeftLowerLeg", "lll")
	var rll_ba := _attach(skeleton, "legs", "RightLowerLeg", "rll")

	if item_id == "iron_greaves":
		var steel := make_psx_armor_material("armor_plate", Color(0.64, 0.66, 0.70), Vector3(2.2, 2.2, 2.2))
		var dark_iron := make_psx_armor_material("psx_riveted_iron", Color(0.38, 0.40, 0.44), Vector3(2.4, 2.4, 2.4))
		var leather := make_psx_armor_material("hilt_wrapped", Color(0.28, 0.24, 0.20), Vector3(2.5, 2.5, 2.5))
		if hip_ba:
			_add_cyl(hip_ba, 0.172, 0.178, 0.160, 10, Vector3(0.0, 0.010, 0.010), leather, Vector3.ZERO, Vector3(1.06, 1.0, 0.88))
		for u_ba in [lul_ba, rul_ba]:
			if u_ba:
				# Riveted thigh cuisses (local +Y = down toward knee, +Z = forward -> clean full wrap!)
				_add_cyl(u_ba, 0.114, 0.094, 0.375, 8, Vector3(0.0, 0.188, 0.012), steel, Vector3.ZERO, Vector3(1.02, 1.0, 1.12))
				_add_cyl(u_ba, 0.118, 0.112, 0.038, 8, Vector3(0.0, 0.110, 0.012), dark_iron, Vector3.ZERO, Vector3(1.02, 1.0, 1.12))
		for l_ba in [lll_ba, rll_ba]:
			if l_ba:
				# Sculpted iron knee poleyn (-Z is forward on LowerLeg!)
				_add_sphere(l_ba, 0.084, 0.132, 8, Vector3(0.0, 0.020, -0.026), dark_iron, Vector3(0.98, 1.0, 0.90))
				# Heavy steel shin greave
				_add_cyl(l_ba, 0.082, 0.072, 0.295, 8, Vector3(0.0, 0.175, 0.002), steel)
				_add_box(l_ba, Vector3(0.048, 0.245, 0.040), Vector3(0.0, 0.175, -0.072), dark_iron)
	else:
		var is_shepherd := (item_id == "shepherd_wraps")
		var fabric_col := Color(0.42, 0.37, 0.29) if is_shepherd else Color(0.28, 0.27, 0.25)
		var wrap_col := Color(0.32, 0.26, 0.20) if is_shepherd else Color(0.22, 0.20, 0.18)
		var cloth := make_psx_armor_material("tunic_cloth", fabric_col, Vector3(2.4, 2.4, 2.4))
		var leather := make_psx_armor_material("hilt_wrapped", wrap_col, Vector3(2.6, 2.6, 2.6))

		if hip_ba:
			_add_cyl(hip_ba, 0.172, 0.178, 0.165, 10, Vector3(0.0, 0.008, 0.010), cloth, Vector3.ZERO, Vector3(1.06, 1.0, 0.88))
		for u_ba in [lul_ba, rul_ba]:
			if u_ba:
				_add_cyl(u_ba, 0.112, 0.092, 0.375, 8, Vector3(0.0, 0.188, 0.012), cloth, Vector3.ZERO, Vector3(1.02, 1.0, 1.12))
		for l_ba in [lll_ba, rll_ba]:
			if l_ba:
				# Reinforced stitched knee patch (-Z forward) + wrapped lower leggings
				_add_box(l_ba, Vector3(0.100, 0.100, 0.046), Vector3(0.0, 0.028, -0.058), leather)
				_add_cyl(l_ba, 0.080, 0.070, 0.285, 8, Vector3(0.0, 0.165, 0.002), cloth)
				_add_cyl(l_ba, 0.083, 0.078, 0.040, 8, Vector3(0.0, 0.110, 0.002), leather)
				_add_cyl(l_ba, 0.078, 0.074, 0.036, 8, Vector3(0.0, 0.215, 0.002), leather)


# =============================================================================
# 4. FOOTWEAR ("feet") — Left/RightLowerLeg cuff + Left/RightFoot (+Y forward, +Z up)
# =============================================================================
static func _build_footwear(skeleton: Skeleton3D, item_id: String) -> void:
	var lll_ba := _attach(skeleton, "feet", "LeftLowerLeg", "cuff_l")
	var rll_ba := _attach(skeleton, "feet", "RightLowerLeg", "cuff_r")
	var lf_ba := _attach(skeleton, "feet", "LeftFoot", "foot_l")
	var rf_ba := _attach(skeleton, "feet", "RightFoot", "foot_r")

	if item_id == "greymore_sabatons":
		var steel := make_psx_armor_material("armor_plate", Color(0.68, 0.70, 0.74), Vector3(2.4, 2.4, 2.4))
		var dark_iron := make_psx_armor_material("psx_riveted_iron", Color(0.36, 0.38, 0.42), Vector3(2.6, 2.6, 2.6))
		for cuff_ba in [lll_ba, rll_ba]:
			if cuff_ba:
				# Steel ankle guard & boot cuff near bottom of shin (local y ~ 0.31..0.40)
				_add_cyl(cuff_ba, 0.076, 0.070, 0.125, 8, Vector3(0.0, 0.338, 0.0), steel)
				_add_cyl(cuff_ba, 0.080, 0.078, 0.032, 8, Vector3(0.0, 0.282, 0.0), dark_iron)
		for f_ba in [lf_ba, rf_ba]:
			if f_ba:
				# Foot local axes: +Y = forward toward toes, +Z = up, X = width
				_add_box(f_ba, Vector3(0.130, 0.255, 0.095), Vector3(0.0, 0.078, -0.044), steel)
				# Armored toe cap & thick iron sole
				_add_box(f_ba, Vector3(0.124, 0.092, 0.078), Vector3(0.0, 0.175, -0.052), dark_iron, Vector3(-12.0, 0.0, 0.0))
				_add_box(f_ba, Vector3(0.136, 0.275, 0.032), Vector3(0.0, 0.082, -0.086), dark_iron)
	else:
		var is_shepherd := (item_id == "shepherd_boots")
		var boot_col := Color(0.42, 0.32, 0.23) if is_shepherd else Color(0.28, 0.22, 0.17)
		var cuff_col := Color(0.48, 0.42, 0.34) if is_shepherd else Color(0.36, 0.29, 0.22)
		var leather := make_psx_armor_material("hilt_wrapped", boot_col, Vector3(2.5, 2.5, 2.5))
		var cuff := make_psx_armor_material("psx_jute", cuff_col, Vector3(2.6, 2.6, 2.6))
		var sole := make_psx_armor_material("psx_riveted_iron", Color(0.18, 0.16, 0.14), Vector3(2.5, 2.5, 2.5))

		for cuff_ba in [lll_ba, rll_ba]:
			if cuff_ba:
				_add_cyl(cuff_ba, 0.076, 0.068, 0.135, 8, Vector3(0.0, 0.334, 0.0), leather)
				_add_cyl(cuff_ba, 0.082, 0.078, 0.044, 8, Vector3(0.0, 0.274, 0.0), cuff)
		for f_ba in [lf_ba, rf_ba]:
			if f_ba:
				# Chunky stitched leather boot vamp + rounded toe + rugged sole
				_add_box(f_ba, Vector3(0.126, 0.245, 0.092), Vector3(0.0, 0.074, -0.045), leather)
				_add_box(f_ba, Vector3(0.116, 0.082, 0.070), Vector3(0.0, 0.172, -0.056), leather, Vector3(-10.0, 0.0, 0.0))
				_add_box(f_ba, Vector3(0.132, 0.265, 0.030), Vector3(0.0, 0.080, -0.086), sole)
