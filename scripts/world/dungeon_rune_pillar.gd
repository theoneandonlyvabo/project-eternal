class_name DungeonRunePillar
extends StaticBody3D

# Bleak Falls Barrow-inspired rotating stone glyph pillar for Puzzle B (Pattern-Match Door Lock).
# Cycles cleanly across 3 unmistakable low-poly 3D totems:
#   0 = STORM (Gold Diamond Crest)
#   1 = SERPENT (Emerald Coiled Rune)
#   2 = SPIRE (Cyan Twin-Obelisk)

signal symbol_changed(pillar_index: int, new_symbol: int)

const SYMBOL_NAMES: Array[String] = ["STORM", "SERPENT", "SPIRE"]
const SYMBOL_COLORS: Array[Color] = [
	Color(0.98, 0.84, 0.32), # STORM: Gold
	Color(0.36, 0.98, 0.66), # SERPENT: Emerald
	Color(0.42, 0.84, 1.00), # SPIRE: Ice-Cyan
]

@export var pillar_index: int = 0
@export var pillar_label: String = "Left Pillar"
@export var current_symbol: int = 0
@export var interact_range: float = 2.8

var is_locked: bool = false
var _drum: Node3D = null
var _target_yaw: float = 0.0
var _emblem_mats: Array[StandardMaterial3D] = []


func build_visuals(stone_mat: Material, trim_mat: Material) -> void:
	# Fixed square stone plinth & cap
	var plinth := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.45, 0.45, 1.45)
	plinth.mesh = pm
	plinth.material_override = trim_mat
	plinth.position = Vector3(0.0, 0.225, 0.0)
	plinth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plinth)

	var cap := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.50, 0.36, 1.50)
	cap.mesh = cm
	cap.material_override = trim_mat
	cap.position = Vector3(0.0, 2.78, 0.0)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cap)

	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(1.42, 2.95, 1.42)
	col.shape = cs
	col.position = Vector3(0.0, 1.475, 0.0)
	add_child(col)

	# Rotating 3-sided hexagonal stone drum carrying the 3 distinct 3D carved reliefs
	var drum := Node3D.new()
	drum.name = "RuneDrum"
	drum.position = Vector3(0.0, 1.52, 0.0)
	add_child(drum)

	var core := MeshInstance3D.new()
	var core_cyl := CylinderMesh.new()
	core_cyl.top_radius = 0.62
	core_cyl.bottom_radius = 0.66
	core_cyl.height = 2.15
	core_cyl.radial_segments = 6
	core.mesh = core_cyl
	core.material_override = stone_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drum.add_child(core)

	# Mount each of the 3 carved totems at 120-degree steps around the drum so the active one faces +Z (front)
	_emblem_mats.clear()
	for si in range(3):
		var face_root := Node3D.new()
		face_root.rotation.y = -float(si) * (TAU / 3.0)
		drum.add_child(face_root)

		var emat := StandardMaterial3D.new()
		emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		emat.albedo_color = SYMBOL_COLORS[si]
		_emblem_mats.append(emat)

		_build_symbol_relief(face_root, si, emat, Vector3(0.0, 0.0, 0.62))

	_drum = drum
	_target_yaw = float(current_symbol) * (TAU / 3.0)
	_drum.rotation.y = _target_yaw


static func build_static_clue_tablet(parent: Node3D, pos: Vector3, yaw: float, order_num: String, symbol_idx: int, stone_mat: Material) -> OmniLight3D:
	var tab := Node3D.new()
	tab.name = "ClueTablet_%s_%s" % [order_num, SYMBOL_NAMES[symbol_idx]]
	tab.position = pos
	tab.rotation.y = yaw
	parent.add_child(tab)

	var slab := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(2.2, 2.8, 0.42)
	slab.mesh = sm
	slab.material_override = stone_mat
	slab.position = Vector3(0.0, 1.4, 0.0)
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tab.add_child(slab)

	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.albedo_color = SYMBOL_COLORS[symbol_idx]

	# Order notches along top (I, II, or III vertical gold bars — readable at 360p!)
	var n_bars := order_num.length()
	for bi in range(n_bars):
		var bx := (float(bi) - float(n_bars - 1) * 0.5) * 0.34
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.44, 0.12)
		bar.mesh = bm
		bar.material_override = emat
		bar.position = Vector3(bx, 2.38, 0.24)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tab.add_child(bar)

	_build_symbol_relief(tab, symbol_idx, emat, Vector3(0.0, 1.25, 0.25))

	var l := OmniLight3D.new()
	l.position = Vector3(0.0, 1.5, 0.85)
	l.light_color = SYMBOL_COLORS[symbol_idx]
	l.light_energy = 1.65
	l.omni_range = 6.5
	l.shadow_enabled = false
	tab.add_child(l)
	return l


static func _build_symbol_relief(parent: Node3D, sym: int, mat: Material, offset: Vector3) -> void:
	if sym == 0:
		# STORM: Crisp diamond star + lightning crossbars
		var d1 := MeshInstance3D.new()
		var m1 := BoxMesh.new()
		m1.size = Vector3(0.68, 0.68, 0.14)
		d1.mesh = m1
		d1.material_override = mat
		d1.position = offset
		d1.rotation.z = PI * 0.25
		d1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(d1)
		var bar := MeshInstance3D.new()
		var mb := BoxMesh.new()
		mb.size = Vector3(0.95, 0.16, 0.16)
		bar.mesh = mb
		bar.material_override = mat
		bar.position = offset
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(bar)
	elif sym == 1:
		# SERPENT: Z-shaped stacked coiled rune
		for seg in [
			{"p": Vector3(0.0, 0.42, 0.0), "s": Vector3(0.84, 0.16, 0.14), "r": 0.0},
			{"p": Vector3(0.0, 0.0, 0.0), "s": Vector3(0.88, 0.16, 0.14), "r": -0.68},
			{"p": Vector3(0.0, -0.42, 0.0), "s": Vector3(0.84, 0.16, 0.14), "r": 0.0},
		]:
			var s_mi := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = seg["s"]
			s_mi.mesh = sm
			s_mi.material_override = mat
			s_mi.position = offset + seg["p"]
			s_mi.rotation.z = float(seg["r"])
			s_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(s_mi)
	else:
		# SPIRE: Tall central obelisk flanked by twin short pillars
		for ob in [
			{"p": Vector3(0.0, 0.06, 0.0), "s": Vector3(0.24, 1.15, 0.16)},
			{"p": Vector3(-0.34, -0.22, 0.0), "s": Vector3(0.18, 0.58, 0.14)},
			{"p": Vector3(0.34, -0.22, 0.0), "s": Vector3(0.18, 0.58, 0.14)},
		]:
			var o_mi := MeshInstance3D.new()
			var om := BoxMesh.new()
			om.size = ob["s"]
			o_mi.mesh = om
			o_mi.material_override = mat
			o_mi.position = offset + ob["p"]
			o_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(o_mi)


func _ready() -> void:
	add_to_group("interactable")


func can_interact(_actor: Node3D) -> bool:
	return not is_locked


func get_interact_prompt() -> String:
	if is_locked:
		return ""
	var cur_name := SYMBOL_NAMES[current_symbol]
	var next_name := SYMBOL_NAMES[(current_symbol + 1) % 3]
	return "Rotate %s [%s -> %s]" % [pillar_label, cur_name, next_name]


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.45, 0.0)


func interact(_actor: Node3D) -> void:
	if is_locked:
		return
	current_symbol = (current_symbol + 1) % 3
	_target_yaw = float(current_symbol) * (TAU / 3.0)
	symbol_changed.emit(pillar_index, current_symbol)


func _physics_process(delta: float) -> void:
	if _drum != null:
		_drum.rotation.y = lerp_angle(_drum.rotation.y, _target_yaw, clampf(9.0 * delta, 0.0, 1.0))
