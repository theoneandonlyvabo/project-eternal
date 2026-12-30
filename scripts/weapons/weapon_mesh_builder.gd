extends RefCounted
class_name WeaponMeshBuilder

# Modular low-poly PSX weapon mesh & blade-pill hitbox factory for ALL 12 weapon classes:
#   1H / Dual Wield: iron_dagger, curved_falchion, duelist_saber, needle_rapier
#   2H Melee       : broadsword, knight_longsword, dragonslayer, ashen_katana, iron_mace, greataxe
#   Magic 1H       : crater_wand
#   Magic 2H       : elder_staff
#
# Local convention on RightHand -> HandPivot:
#   (0, 0, 0) = Right-hand upper grip center
#   +Y        = Weapon tip / business end
#   -Y        = Lower 2H grip / pommel

const BroadswordBuilder := preload("res://scripts/weapons/broadsword_builder.gd")
const DragonslayerBuilder := preload("res://scripts/weapons/dragonslayer_builder.gd")


static func build_weapon_node(weapon_id: String) -> Node3D:
	match weapon_id:
		"starter_stick":
			return _build_starter_stick()
		"rusted_broadsword":
			return _build_rusted_broadsword()
		"ancient_steel_sword":
			return _build_ancient_steel_sword()
		"broadsword":
			return BroadswordBuilder.build_sword_node()
		"dragonslayer":
			return DragonslayerBuilder.build_sword_node()
		"iron_dagger":
			return _build_dagger()
		"curved_falchion":
			return _build_falchion()
		"duelist_saber":
			return _build_saber()
		"needle_rapier":
			return _build_rapier()
		"knight_longsword":
			return _build_longsword()
		"ashen_katana":
			return _build_katana()
		"iron_mace":
			return _build_mace()
		"greataxe":
			return _build_greataxe()
		"crater_wand":
			return _build_wand()
		"elder_staff":
			return _build_staff()
		"shepherd_crook":
			return _build_shepherd_crook()
		_:
			return BroadswordBuilder.build_sword_node()


static func get_weapon_geometry(weapon_id: String) -> Dictionary:
	# Returns pill hitbox endpoints along weapon local +Y, pill radius, 2H lower-hilt Y, and drawn euler degrees
	match weapon_id:
		"starter_stick":
			return {"start": Vector3(0, 0.16, 0), "end": Vector3(0, 1.06, 0), "radius": 0.24, "lower_hilt_y": -0.09, "drawn_rot_deg": Vector3.ZERO}
		"rusted_broadsword":
			return {"start": Vector3(0, 0.24, 0), "end": Vector3(0, 0.82, 0), "radius": 0.17, "lower_hilt_y": -0.11, "drawn_rot_deg": Vector3(-6.0, 0.0, -12.0)}
		"ancient_steel_sword":
			return {"start": Vector3(0, 0.25, 0), "end": Vector3(0, 0.94, 0), "radius": 0.18, "lower_hilt_y": -0.12, "drawn_rot_deg": Vector3(-6.0, 0.0, -12.0)}
		"iron_dagger":
			return {"start": Vector3(0, 0.14, 0), "end": Vector3(0, 0.44, 0), "radius": 0.14, "lower_hilt_y": -0.06, "drawn_rot_deg": Vector3.ZERO}
		"curved_falchion":
			return {"start": Vector3(0, 0.22, 0), "end": Vector3(0, 0.72, 0), "radius": 0.18, "lower_hilt_y": -0.08, "drawn_rot_deg": Vector3.ZERO}
		"duelist_saber":
			return {"start": Vector3(0, 0.22, 0), "end": Vector3(0, 0.84, 0), "radius": 0.16, "lower_hilt_y": -0.08, "drawn_rot_deg": Vector3.ZERO}
		"needle_rapier":
			return {"start": Vector3(0, 0.22, 0), "end": Vector3(0, 0.96, 0), "radius": 0.13, "lower_hilt_y": -0.08, "drawn_rot_deg": Vector3.ZERO}
		"broadsword":
			return {"start": Vector3(0, 0.24, 0), "end": Vector3(0, 0.82, 0), "radius": 0.17, "lower_hilt_y": -0.11, "drawn_rot_deg": Vector3(-6.0, 0.0, -12.0)}
		"knight_longsword":
			return {"start": Vector3(0, 0.28, 0), "end": Vector3(0, 1.12, 0), "radius": 0.18, "lower_hilt_y": -0.15, "drawn_rot_deg": Vector3(-7.0, 0.0, -14.0)}
		"dragonslayer":
			return {"start": Vector3(0, 0.36, 0), "end": Vector3(0, 1.78, 0), "radius": 0.28, "lower_hilt_y": -0.21, "drawn_rot_deg": Vector3(-8.0, 0.0, -16.0)}
		"ashen_katana":
			return {"start": Vector3(0, 0.26, 0), "end": Vector3(0, 1.06, 0), "radius": 0.16, "lower_hilt_y": -0.16, "drawn_rot_deg": Vector3(-6.0, 0.0, -12.0)}
		"iron_mace":
			return {"start": Vector3(0, 0.50, 0), "end": Vector3(0, 1.04, 0), "radius": 0.24, "lower_hilt_y": -0.19, "drawn_rot_deg": Vector3(-7.0, 0.0, -14.0)}
		"greataxe":
			return {"start": Vector3(0, 0.56, 0), "end": Vector3(0, 1.18, 0), "radius": 0.28, "lower_hilt_y": -0.20, "drawn_rot_deg": Vector3(-8.0, 0.0, -15.0)}
		"crater_wand":
			return {"start": Vector3(0, 0.16, 0), "end": Vector3(0, 0.48, 0), "radius": 0.14, "lower_hilt_y": -0.06, "drawn_rot_deg": Vector3.ZERO}
		"elder_staff":
			return {"start": Vector3(0, 0.35, 0), "end": Vector3(0, 1.30, 0), "radius": 0.20, "lower_hilt_y": -0.22, "drawn_rot_deg": Vector3(-6.0, 0.0, -12.0)}
		"shepherd_crook":
			return {"start": Vector3(0, 0.32, 0), "end": Vector3(0, 1.38, 0), "radius": 0.22, "lower_hilt_y": -0.22, "drawn_rot_deg": Vector3(-6.0, 0.0, -12.0)}
		_:
			return {"start": Vector3(0, 0.24, 0), "end": Vector3(0, 0.82, 0), "radius": 0.17, "lower_hilt_y": -0.11, "drawn_rot_deg": Vector3(-6.0, 0.0, -12.0)}


static func _build_starter_stick() -> Node3D:
	var root := Node3D.new()
	root.name = "WeatheredDriftwoodStick"
	var bark := PsxTexturePalette.make_psx_material(Color(0.58, 0.46, 0.34), "wood", 0.90)
	var knot := PsxTexturePalette.make_psx_material(Color(0.42, 0.33, 0.24), "wood", 1.05)
	var cord := _mat(Color(0.32, 0.26, 0.18), 0.92, 0.0)
	_cyl(root, Vector3(0.0, -0.04, 0.0), 0.036, 0.034, 0.26, cord)
	_cyl(root, Vector3(0.0, 0.30, 0.008), 0.042, 0.038, 0.46, bark)
	_cyl(root, Vector3(0.006, 0.68, -0.010), 0.032, 0.044, 0.42, bark)
	_box(root, Vector3(0.022, 0.56, 0.018), Vector3(0.056, 0.08, 0.052), knot, Vector3(0.22, 0.4, -0.35))
	return root


static func _build_shepherd_crook() -> Node3D:
	var root := Node3D.new()
	root.name = "OldShepherdCrook"
	var wood := PsxTexturePalette.make_psx_material(Color(0.52, 0.40, 0.28), "wood", 0.85)
	var wrap := _mat(Color(0.26, 0.30, 0.24), 0.90, 0.0)
	var iron := _mat(Color(0.34, 0.38, 0.36), 0.65, 0.50)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.44, 0.98, 0.68)
	_cyl(root, Vector3(0.0, 0.46, 0.0), 0.040, 0.044, 1.48, wood)
	_cyl(root, Vector3(0.0, -0.02, 0.0), 0.048, 0.048, 0.28, wrap)
	# Iconic curved shepherd's hook + hanging faint emerald charm
	_box(root, Vector3(0.0, 1.24, 0.07), Vector3(0.068, 0.16, 0.18), wood, Vector3(-0.48, 0.0, 0.0))
	_box(root, Vector3(0.0, 1.32, 0.16), Vector3(0.064, 0.075, 0.16), wood, Vector3(0.18, 0.0, 0.0))
	_box(root, Vector3(0.0, 1.22, 0.22), Vector3(0.062, 0.18, 0.068), wood, Vector3(0.32, 0.0, 0.0))
	_box(root, Vector3(0.0, 1.12, 0.14), Vector3(0.095, 0.13, 0.095), glow, Vector3(0.3, 0.5, 0.2))
	_cyl(root, Vector3(0.0, -0.28, 0.0), 0.036, 0.024, 0.12, iron)
	return root


static func _build_rusted_broadsword() -> Node3D:
	var root := BroadswordBuilder.build_sword_node()
	root.name = "RustedBroadsword"
	var rust_blade := PsxTexturePalette.make_psx_material(Color(0.58, 0.42, 0.32), "blade_steel", 0.95)
	var rust_iron := PsxTexturePalette.make_psx_material(Color(0.32, 0.24, 0.20), "blade_steel", 1.10)
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.name == "BladeMesh":
			mi.set_surface_override_material(0, rust_iron)
			if mi.mesh and mi.mesh.get_surface_count() > 1:
				mi.set_surface_override_material(1, rust_blade)
	return root


static func _build_ancient_steel_sword() -> Node3D:
	var root := Node3D.new()
	root.name = "AncientSteelSword"
	var steel := _mat(Color(0.90, 0.94, 0.98), 0.18, 0.88)
	var fuller := _mat(Color(0.42, 0.48, 0.56), 0.42, 0.72)
	var brass := _mat(Color(0.76, 0.64, 0.34), 0.35, 0.80)
	var grip := _mat(Color(0.18, 0.24, 0.22), 0.88, 0.0)
	_cyl(root, Vector3(0, -0.06, 0), 0.019, 0.016, 0.28, grip)
	_box(root, Vector3(0, 0.090, 0), Vector3(0.038, 0.030, 0.30), brass)
	_box(root, Vector3(0, 0.095, 0.155), Vector3(0.032, 0.044, 0.028), brass)
	_box(root, Vector3(0, 0.095, -0.155), Vector3(0.032, 0.044, 0.028), brass)
	_box(root, Vector3(0, 0.52, 0), Vector3(0.018, 0.82, 0.076), steel)
	_box(root, Vector3(0, 0.46, 0), Vector3(0.024, 0.64, 0.028), fuller)
	_prism_tip(root, Vector3(0, 0.93, 0), 0.018, 0.076, 0.19, steel)
	_cyl(root, Vector3(0, -0.22, 0), 0.032, 0.026, 0.048, brass)
	return root


static func _build_dagger() -> Node3D:
	var root := Node3D.new()
	root.name = "IronDagger"
	var steel := _mat(Color(0.76, 0.80, 0.84), 0.28, 0.80)
	var iron := _mat(Color(0.24, 0.26, 0.30), 0.52, 0.70)
	var grip := _mat(Color(0.22, 0.15, 0.11), 0.90, 0.0)
	_cyl(root, Vector3(0, -0.02, 0), 0.015, 0.014, 0.14, grip)
	_box(root, Vector3(0, 0.065, 0), Vector3(0.028, 0.018, 0.12), iron)
	_box(root, Vector3(0, 0.22, 0), Vector3(0.014, 0.28, 0.044), steel)
	_prism_tip(root, Vector3(0, 0.36, 0), 0.014, 0.044, 0.13, steel)
	_cyl(root, Vector3(0, -0.10, 0), 0.022, 0.018, 0.03, iron)
	return root


static func _build_falchion() -> Node3D:
	var root := Node3D.new()
	root.name = "CurvedFalchion"
	var steel := _mat(Color(0.66, 0.70, 0.74), 0.38, 0.72)
	var spine := _mat(Color(0.22, 0.23, 0.26), 0.65, 0.55)
	var grip := _mat(Color(0.26, 0.17, 0.10), 0.90, 0.0)
	_cyl(root, Vector3(0, -0.03, 0), 0.017, 0.015, 0.18, grip)
	_box(root, Vector3(0, 0.075, 0), Vector3(0.034, 0.024, 0.17), spine)
	# Heavy broad cleaving falchion belly flaring toward tip
	_box(root, Vector3(0, 0.28, 0.010), Vector3(0.018, 0.38, 0.078), steel)
	_box(root, Vector3(0, 0.56, 0.032), Vector3(0.016, 0.26, 0.112), steel, Vector3(0.14, 0.0, 0.0))
	_box(root, Vector3(0, 0.42, -0.026), Vector3(0.022, 0.62, 0.022), spine)
	_prism_tip(root, Vector3(0, 0.68, 0.042), 0.016, 0.104, 0.14, steel, Vector3(0.18, 0.0, 0.0))
	_cyl(root, Vector3(0, -0.13, 0), 0.026, 0.022, 0.034, spine)
	return root


static func _build_saber() -> Node3D:
	var root := Node3D.new()
	root.name = "DuelistSaber"
	var steel := _mat(Color(0.84, 0.86, 0.90), 0.24, 0.84)
	var brass := _mat(Color(0.74, 0.58, 0.28), 0.38, 0.78)
	var grip := _mat(Color(0.18, 0.14, 0.14), 0.88, 0.0)
	_cyl(root, Vector3(0, -0.03, 0), 0.016, 0.014, 0.17, grip)
	# Knuckle bow D-guard
	_box(root, Vector3(0, 0.075, 0), Vector3(0.028, 0.020, 0.16), brass)
	_box(root, Vector3(0, -0.015, 0.076), Vector3(0.014, 0.18, 0.016), brass)
	_box(root, Vector3(0, -0.11, 0.034), Vector3(0.020, 0.022, 0.08), brass)
	# Sleek curved single-edged saber blade
	_box(root, Vector3(0, 0.30, 0.010), Vector3(0.014, 0.44, 0.052), steel, Vector3(0.05, 0.0, 0.0))
	_box(root, Vector3(0, 0.66, 0.050), Vector3(0.012, 0.34, 0.046), steel, Vector3(0.15, 0.0, 0.0))
	_prism_tip(root, Vector3(0, 0.82, 0.078), 0.012, 0.044, 0.14, steel, Vector3(0.20, 0.0, 0.0))
	return root


static func _build_rapier() -> Node3D:
	var root := Node3D.new()
	root.name = "NeedleRapier"
	var steel := _mat(Color(0.86, 0.89, 0.93), 0.20, 0.88)
	var silver := _mat(Color(0.68, 0.72, 0.76), 0.32, 0.82)
	var grip := _mat(Color(0.26, 0.14, 0.16), 0.86, 0.0)
	_cyl(root, Vector3(0, -0.03, 0), 0.014, 0.012, 0.16, grip)
	# Swept cup basket hilt + wide thin quillons
	_cyl(root, Vector3(0, 0.08, 0), 0.075, 0.032, 0.075, silver)
	_box(root, Vector3(0, 0.065, 0), Vector3(0.016, 0.014, 0.24), silver)
	_box(root, Vector3(0, -0.02, 0.068), Vector3(0.012, 0.17, 0.012), silver)
	# Long needle blade
	_cyl(root, Vector3(0, 0.56, 0), 0.005, 0.015, 0.96, steel)
	_cyl(root, Vector3(0, -0.125, 0), 0.022, 0.018, 0.038, silver)
	return root


static func _build_longsword() -> Node3D:
	var root := Node3D.new()
	root.name = "KnightLongsword"
	var steel := _mat(Color(0.80, 0.83, 0.88), 0.24, 0.82)
	var fuller := _mat(Color(0.32, 0.35, 0.40), 0.55, 0.62)
	var guard := _mat(Color(0.30, 0.32, 0.36), 0.46, 0.76)
	var grip := _mat(Color(0.20, 0.14, 0.11), 0.90, 0.0)
	_cyl(root, Vector3(0, -0.08, 0), 0.019, 0.016, 0.32, grip)
	_box(root, Vector3(0, 0.095, 0), Vector3(0.038, 0.028, 0.32), guard)
	_box(root, Vector3(0, 0.60, 0), Vector3(0.018, 0.98, 0.072), steel)
	_box(root, Vector3(0, 0.52, 0), Vector3(0.024, 0.78, 0.026), fuller)
	_prism_tip(root, Vector3(0, 1.09, 0), 0.018, 0.072, 0.20, steel)
	_cyl(root, Vector3(0, -0.26, 0), 0.030, 0.024, 0.055, guard)
	return root


static func _build_katana() -> Node3D:
	var root := Node3D.new()
	root.name = "AshenKatana"
	var steel := _mat(Color(0.86, 0.88, 0.92), 0.18, 0.88)
	var spine := _mat(Color(0.22, 0.24, 0.28), 0.52, 0.68)
	var bronze := _mat(Color(0.58, 0.46, 0.24), 0.42, 0.74)
	var wrap := _mat(Color(0.14, 0.14, 0.18), 0.92, 0.0)
	var diamond := _mat(Color(0.56, 0.18, 0.18), 0.86, 0.0)
	# Long 2H wrapped tsuka (-0.28 .. +0.08)
	_cyl(root, Vector3(0, -0.10, 0), 0.018, 0.016, 0.36, wrap)
	for wy in [-0.22, -0.14, -0.06, 0.02]:
		_box(root, Vector3(0, wy, 0), Vector3(0.039, 0.022, 0.026), diamond)
	# Octagonal tsuba guard
	_cyl(root, Vector3(0, 0.09, 0), 0.058, 0.058, 0.016, bronze)
	# Gracefully curved slender single-edged blade
	_box(root, Vector3(0, 0.38, 0.012), Vector3(0.012, 0.58, 0.044), steel, Vector3(0.04, 0.0, 0.0))
	_box(root, Vector3(0, 0.86, 0.052), Vector3(0.010, 0.42, 0.038), steel, Vector3(0.11, 0.0, 0.0))
	_box(root, Vector3(0, 0.58, -0.004), Vector3(0.015, 0.88, 0.014), spine, Vector3(0.06, 0.0, 0.0))
	_prism_tip(root, Vector3(0, 1.06, 0.076), 0.010, 0.038, 0.14, steel, Vector3(0.15, 0.0, 0.0))
	return root


static func _build_mace() -> Node3D:
	var root := Node3D.new()
	root.name = "IronWarMace"
	var iron := _mat(Color(0.28, 0.30, 0.34), 0.48, 0.78)
	var steel := _mat(Color(0.68, 0.72, 0.76), 0.32, 0.84)
	var wood := _mat(Color(0.28, 0.19, 0.12), 0.90, 0.0)
	var grip := _mat(Color(0.18, 0.12, 0.09), 0.92, 0.0)
	# Heavy 2H haft (-0.32 .. +0.76)
	_cyl(root, Vector3(0, 0.22, 0), 0.024, 0.022, 1.08, wood)
	_cyl(root, Vector3(0, -0.14, 0), 0.027, 0.025, 0.38, grip)
	_cyl(root, Vector3(0, -0.35, 0), 0.034, 0.026, 0.06, iron)
	# Reinforced collar + 6-flanged heavy iron warhead (+0.74 .. +1.12)
	_cyl(root, Vector3(0, 0.78, 0), 0.056, 0.044, 0.16, iron)
	_cyl(root, Vector3(0, 0.94, 0), 0.072, 0.058, 0.24, iron)
	for i in range(6):
		var a := (float(i) / 6.0) * TAU
		_box(root, Vector3(cos(a) * 0.095, 0.94, sin(a) * 0.095), Vector3(0.095, 0.26, 0.022), steel, Vector3(0.0, -a, 0.0))
	_prism_tip(root, Vector3(0, 1.06, 0), 0.048, 0.048, 0.15, steel)
	return root


static func _build_greataxe() -> Node3D:
	var root := Node3D.new()
	root.name = "BeardedGreataxe"
	var iron := _mat(Color(0.22, 0.24, 0.28), 0.56, 0.72)
	var edge := _mat(Color(0.76, 0.80, 0.84), 0.28, 0.84)
	var wood := _mat(Color(0.25, 0.17, 0.11), 0.90, 0.0)
	var grip := _mat(Color(0.36, 0.24, 0.14), 0.92, 0.0)
	# Long 2H battle haft (-0.36 .. +1.18)
	_cyl(root, Vector3(0, 0.40, 0), 0.025, 0.022, 1.52, wood)
	_cyl(root, Vector3(0, -0.14, 0), 0.028, 0.026, 0.40, grip)
	_cyl(root, Vector3(0, -0.38, 0), 0.034, 0.026, 0.07, iron)
	# Heavy axe socket + twin bearded crescent axe heads along Z
	_box(root, Vector3(0, 0.94, 0), Vector3(0.075, 0.24, 0.12), iron)
	for s in [-1.0, 1.0]:
		var sz: float = float(s)
		_box(root, Vector3(0, 0.92, sz * 0.16), Vector3(0.036, 0.34, 0.22), iron)
		_box(root, Vector3(0, 0.88, sz * 0.28), Vector3(0.016, 0.44, 0.09), edge)
		_box(root, Vector3(0, 0.68, sz * 0.22), Vector3(0.020, 0.16, 0.12), edge, Vector3(sz * 0.35, 0.0, 0.0))
	_prism_tip(root, Vector3(0, 1.15, 0), 0.036, 0.056, 0.18, edge)
	return root


static func _build_wand() -> Node3D:
	var root := Node3D.new()
	root.name = "CraterWand"
	var bone := _mat(Color(0.26, 0.24, 0.28), 0.78, 0.20)
	var silver := _mat(Color(0.62, 0.70, 0.76), 0.36, 0.80)
	var crystal := _emissive(Color(0.32, 0.92, 0.98), 2.8)
	_cyl(root, Vector3(0, 0.18, 0), 0.010, 0.018, 0.46, bone)
	_cyl(root, Vector3(0, 0.38, 0), 0.024, 0.016, 0.05, silver)
	_prism_tip(root, Vector3(0, 0.41, 0), 0.036, 0.036, 0.12, crystal)
	return root


static func _build_staff() -> Node3D:
	var root := Node3D.new()
	root.name = "ElderScepter"
	var wood := _mat(Color(0.20, 0.16, 0.18), 0.84, 0.18)
	var iron := _mat(Color(0.34, 0.38, 0.44), 0.44, 0.76)
	var crystal := _emissive(Color(0.28, 0.94, 0.88), 3.2)
	# Tall 2H staff (-0.42 .. +1.18)
	_cyl(root, Vector3(0, 0.36, 0), 0.024, 0.020, 1.56, wood)
	_cyl(root, Vector3(0, -0.44, 0), 0.028, 0.016, 0.09, iron)
	_cyl(root, Vector3(0, 1.12, 0), 0.048, 0.028, 0.12, iron)
	# Forged arcane crescent cradle + floating luminous Withershard prism at tip!
	_box(root, Vector3(0, 1.28, 0.095), Vector3(0.028, 0.26, 0.028), iron, Vector3(0.25, 0.0, 0.0))
	_box(root, Vector3(0, 1.28, -0.095), Vector3(0.028, 0.26, 0.028), iron, Vector3(-0.25, 0.0, 0.0))
	_box(root, Vector3(0, 1.44, 0.0), Vector3(0.028, 0.028, 0.18), iron)
	var shard := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.005
	sm.bottom_radius = 0.055
	sm.height = 0.22
	sm.radial_segments = 5
	shard.mesh = sm
	shard.material_override = crystal
	shard.position = Vector3(0, 1.28, 0)
	root.add_child(shard)
	return root


static func _mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	# 64x64 Nearest forged steel & leather-wrapped hilt textures (zero modern specular!)
	var pat := "blade_steel" if metal >= 0.45 else "hilt_wrapped"
	var sc := 2.0 if metal >= 0.45 else 4.2
	return PsxTexturePalette.make_psx_material(col, pat, sc)


static func _emissive(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)


static func _cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 8
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


static func _prism_tip(parent: Node3D, base_pos: Vector3, sx: float, sz: float, h: float, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.002
	cm.bottom_radius = maxf(sx, sz) * 0.55
	cm.height = h
	cm.radial_segments = 4
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = base_pos + Vector3(0.0, h * 0.5, 0.0)
	mi.rotation = rot
	mi.scale = Vector3(clampf(sx / maxf(0.008, maxf(sx, sz)), 0.25, 1.0), 1.0, clampf(sz / maxf(0.008, maxf(sx, sz)), 0.25, 1.0))
	parent.add_child(mi)
