class_name DungeonRunePillar
extends StaticBody3D

# 4-God Pantheon Rotating Stone Glyph Pillar (Pattern-Match Door Lock).
# Cycles cleanly across Witherfeld's 4 dominant gods:
#   0 = CROSSED EYE  (Lucian  — White-Gold Eye struck through with crimson slash)
#   1 = LIGHTNING    (Drael   — Sapphire-Cyan Dragon / Lightning Bolt)
#   2 = FLAME        (Orion   — Fiery Crimson-Orange Flame / Iron Hand)
#   3 = HOURGLASS    (Eterna  — Emerald-Gold Time Hourglass)

signal symbol_changed(pillar_index: int, new_symbol: int)

const SYMBOL_COUNT: int = 4
const SYMBOL_NAMES: Array[String] = ["CROSSED EYE", "LIGHTNING", "FLAME", "HOURGLASS"]
const SYMBOL_COLORS: Array[Color] = [
	Color(0.95, 0.92, 0.80), # 0: Lucian — Pale White-Gold
	Color(0.36, 0.82, 1.00), # 1: Drael  — Arcane Cyan-Blue
	Color(1.00, 0.36, 0.22), # 2: Orion  — Corrupted Crimson-Flame
	Color(0.38, 0.98, 0.66), # 3: Eterna — Emerald Time
]

@export var pillar_index: int = 0
@export var pillar_label: String = "Pillar I"
@export var current_symbol: int = 0
@export var interact_range: float = 2.8

var is_locked: bool = false
var _drum: Node3D = null
var _target_yaw: float = 0.0
var _emblem_mats: Array[StandardMaterial3D] = []


func build_visuals(stone_mat: Material, trim_mat: Material) -> void:
	var plinth := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(1.42, 0.45, 1.42)
	plinth.mesh = pm
	plinth.material_override = trim_mat
	plinth.position = Vector3(0.0, 0.225, 0.0)
	plinth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plinth)

	var cap := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.48, 0.34, 1.48)
	cap.mesh = cm
	cap.material_override = trim_mat
	cap.position = Vector3(0.0, 2.76, 0.0)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cap)

	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(1.40, 2.95, 1.40)
	col.shape = cs
	col.position = Vector3(0.0, 1.475, 0.0)
	add_child(col)

	# 4-sided square stone drum carrying the 4 Pantheon God carvings at 90-degree faces
	var drum := Node3D.new()
	drum.name = "RuneDrum"
	drum.position = Vector3(0.0, 1.52, 0.0)
	add_child(drum)

	var core := MeshInstance3D.new()
	var core_box := BoxMesh.new()
	core_box.size = Vector3(1.16, 2.12, 1.16)
	core.mesh = core_box
	core.material_override = stone_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drum.add_child(core)

	_emblem_mats.clear()
	for si in range(SYMBOL_COUNT):
		var face_root := Node3D.new()
		face_root.rotation.y = -float(si) * (TAU / float(SYMBOL_COUNT))
		drum.add_child(face_root)

		var emat := StandardMaterial3D.new()
		emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		emat.albedo_color = SYMBOL_COLORS[si]
		_emblem_mats.append(emat)

		_build_symbol_relief(face_root, si, emat, Vector3(0.0, 0.0, 0.62))

	_drum = drum
	_target_yaw = float(current_symbol % SYMBOL_COUNT) * (TAU / float(SYMBOL_COUNT))
	_drum.rotation.y = _target_yaw


static func build_static_clue_tablet(parent: Node3D, pos: Vector3, yaw: float, order_num: String, symbol_idx: int, stone_mat: Material) -> OmniLight3D:
	var sidx := symbol_idx % SYMBOL_COUNT
	var tab := Node3D.new()
	tab.name = "ClueTablet_%s_%s" % [order_num, SYMBOL_NAMES[sidx].replace(" ", "_")]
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
	emat.albedo_color = SYMBOL_COLORS[sidx]

	# Order notches along top (1..4 crisp vertical bars so IV is unmistakable at 360p!)
	var notch_count := 4 if order_num == "IV" else mini(4, order_num.length())
	for bi in range(notch_count):
		var bx := (float(bi) - float(notch_count - 1) * 0.5) * 0.30
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.42, 0.12)
		bar.mesh = bm
		bar.material_override = emat
		bar.position = Vector3(bx, 2.38, 0.24)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tab.add_child(bar)

	_build_symbol_relief(tab, sidx, emat, Vector3(0.0, 1.22, 0.25))

	var l := OmniLight3D.new()
	l.position = Vector3(0.0, 1.5, 0.85)
	l.light_color = SYMBOL_COLORS[sidx]
	l.light_energy = 1.65
	l.omni_range = 6.5
	l.shadow_enabled = false
	tab.add_child(l)
	return l


static func _build_symbol_relief(parent: Node3D, sym: int, mat: Material, offset: Vector3) -> void:
	if sym == 0:
		# CROSSED EYE (Lucian): Almond eye diamond + central pupil + bold diagonal slash across it!
		var slash_mat := StandardMaterial3D.new()
		slash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		slash_mat.albedo_color = Color(0.95, 0.24, 0.24)
		for seg in [
			{"p": Vector3(0.0, 0.24, 0.0), "s": Vector3(0.76, 0.12, 0.12), "r": 0.0, "m": mat},
			{"p": Vector3(0.0, -0.24, 0.0), "s": Vector3(0.76, 0.12, 0.12), "r": 0.0, "m": mat},
			{"p": Vector3(-0.38, 0.0, 0.0), "s": Vector3(0.12, 0.48, 0.12), "r": 0.0, "m": mat},
			{"p": Vector3(0.38, 0.0, 0.0), "s": Vector3(0.12, 0.48, 0.12), "r": 0.0, "m": mat},
			{"p": Vector3(0.0, 0.0, 0.02), "s": Vector3(0.24, 0.24, 0.14), "r": PI * 0.25, "m": mat},
			{"p": Vector3(0.0, 0.0, 0.06), "s": Vector3(1.06, 0.14, 0.14), "r": 0.72, "m": slash_mat},
		]:
			var m_inst := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = seg["s"]
			m_inst.mesh = bm
			m_inst.material_override = seg["m"]
			m_inst.position = offset + seg["p"]
			m_inst.rotation.z = float(seg["r"])
			m_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(m_inst)
	elif sym == 1:
		# LIGHTNING / DRAGON (Drael): Crisp jagged lightning bolt zig-zag
		for seg in [
			{"p": Vector3(0.14, 0.38, 0.0), "s": Vector3(0.20, 0.56, 0.14), "r": -0.45},
			{"p": Vector3(0.0, 0.04, 0.0), "s": Vector3(0.58, 0.16, 0.14), "r": 0.12},
			{"p": Vector3(-0.14, -0.34, 0.0), "s": Vector3(0.20, 0.58, 0.14), "r": -0.45},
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
	elif sym == 2:
		# FLAME / IRON FIST (Orion): Towering jagged three-tongue flame / clenched gauntlet crest
		for fl in [
			{"p": Vector3(0.0, 0.10, 0.0), "s": Vector3(0.32, 0.96, 0.15), "r": 0.0},
			{"p": Vector3(-0.28, -0.10, 0.0), "s": Vector3(0.22, 0.62, 0.14), "r": 0.24},
			{"p": Vector3(0.28, -0.10, 0.0), "s": Vector3(0.22, 0.62, 0.14), "r": -0.24},
			{"p": Vector3(0.0, -0.42, 0.0), "s": Vector3(0.76, 0.22, 0.16), "r": 0.0},
		]:
			var f_mi := MeshInstance3D.new()
			var fm := BoxMesh.new()
			fm.size = fl["s"]
			f_mi.mesh = fm
			f_mi.material_override = mat
			f_mi.position = offset + fl["p"]
			f_mi.rotation.z = float(fl["r"])
			f_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(f_mi)
	else:
		# HOURGLASS (Eterna — Linear Time): Top & bottom caps + X-crossed glass chambers!
		for hg in [
			{"p": Vector3(0.0, 0.48, 0.0), "s": Vector3(0.78, 0.14, 0.15), "r": 0.0},
			{"p": Vector3(0.0, -0.48, 0.0), "s": Vector3(0.78, 0.14, 0.15), "r": 0.0},
			{"p": Vector3(0.0, 0.0, 0.0), "s": Vector3(0.14, 1.02, 0.14), "r": 0.56},
			{"p": Vector3(0.0, 0.0, 0.0), "s": Vector3(0.14, 1.02, 0.14), "r": -0.56},
			{"p": Vector3(0.0, 0.0, 0.02), "s": Vector3(0.20, 0.20, 0.15), "r": PI * 0.25},
		]:
			var h_mi := MeshInstance3D.new()
			var hm := BoxMesh.new()
			hm.size = hg["s"]
			h_mi.mesh = hm
			h_mi.material_override = mat
			h_mi.position = offset + hg["p"]
			h_mi.rotation.z = float(hg["r"])
			h_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(h_mi)


func _ready() -> void:
	add_to_group("interactable")


func can_interact(_actor: Node3D) -> bool:
	return not is_locked


func get_interact_prompt() -> String:
	if is_locked:
		return ""
	var cur_name := SYMBOL_NAMES[current_symbol % SYMBOL_COUNT]
	var next_name := SYMBOL_NAMES[(current_symbol + 1) % SYMBOL_COUNT]
	return "Rotate %s [%s -> %s]" % [pillar_label, cur_name, next_name]


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.45, 0.0)


func interact(_actor: Node3D) -> void:
	if is_locked:
		return
	current_symbol = (current_symbol + 1) % SYMBOL_COUNT
	_target_yaw = float(current_symbol) * (TAU / float(SYMBOL_COUNT))
	symbol_changed.emit(pillar_index, current_symbol)


func _physics_process(delta: float) -> void:
	if _drum != null:
		_drum.rotation.y = lerp_angle(_drum.rotation.y, _target_yaw, clampf(9.0 * delta, 0.0, 1.0))
