@tool
extends Node3D
class_name ModularStoneBridge

# Reusable monumental British-style multi-arch stone bridge prefab (for Great Bridges & river crossings).
# Spans along +Z from (0,0,0) to (0, end_height_offset, span_length). Batched into clean PSX stone meshes.

@export var span_length: float = 68.0:
	set(v):
		span_length = maxf(8.0, v)
		_rebuild()
@export var bridge_width: float = 6.4:
	set(v):
		bridge_width = clampf(v, 2.5, 14.0)
		_rebuild()
@export var end_height_offset: float = 0.0:
	set(v):
		end_height_offset = v
		_rebuild()
@export var arch_count: int = 5:
	set(v):
		arch_count = clampi(v, 1, 16)
		_rebuild()
@export var pier_depth: float = 30.0:
	set(v):
		pier_depth = clampf(v, 6.0, 75.0)
		_rebuild()
@export var include_parapets: bool = true:
	set(v):
		include_parapets = v
		_rebuild()
@export var grand_monumental: bool = false:
	set(v):
		grand_monumental = v
		_rebuild()

const HOLDER_NAME := "_StoneBridgeVisuals"


func _ready() -> void:
	_rebuild()


static func create_between(
	parent: Node3D,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float = 6.4,
	arches: int = 5,
	node_name: String = "ModularStoneBridge",
	monumental: bool = false,
	p_depth: float = 30.0
) -> ModularStoneBridge:
	var br := ModularStoneBridge.new()
	br.name = node_name
	var dx := end_pos.x - start_pos.x
	var dz := end_pos.z - start_pos.z
	var horiz := maxf(8.0, sqrt(dx * dx + dz * dz))
	br.position = start_pos
	br.rotation = Vector3(0.0, atan2(dx, dz), 0.0)
	br.span_length = horiz
	br.bridge_width = width
	br.end_height_offset = end_pos.y - start_pos.y
	br.arch_count = arches
	br.pier_depth = p_depth
	br.grand_monumental = monumental
	parent.add_child(br)
	return br


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var old := get_node_or_null(HOLDER_NAME)
	if old:
		remove_child(old)
		old.queue_free()

	var holder := Node3D.new()
	holder.name = HOLDER_NAME
	add_child(holder)

	var mat_deck := PsxTexturePalette.make_psx_material(Color(1.42, 1.38, 1.26), "psx_mossy_cobble", 0.52)
	var mat_light := PsxTexturePalette.make_psx_material(Color(1.46, 1.42, 1.32), "psx_cracked_ashlar", 0.36)
	var mat_dark := PsxTexturePalette.make_psx_material(Color(1.10, 1.16, 1.16), "psx_slate_bricks", 0.36)
	var mat_frieze := PsxTexturePalette.make_psx_material(Color(1.30, 1.28, 1.20), "psx_gothic_frieze", 0.44)

	var pitch := -atan2(end_height_offset, span_length)
	var deck_len := sqrt(span_length * span_length + end_height_offset * end_height_offset)
	var deck_mid := Vector3(0.0, end_height_offset * 0.5, span_length * 0.5)

	var body := StaticBody3D.new()
	body.name = "StoneBridgeBody"
	holder.add_child(body)

	# Roadway Deck (thicker cantilevered cornice deck when monumental!)
	var deck_h := 1.45 if grand_monumental else 0.90
	_add_box_child(body, deck_mid + Vector3(0.0, -deck_h * 0.5, 0.0), Vector3(bridge_width, deck_h, deck_len + 2.8), Vector3(pitch, 0.0, 0.0), mat_deck, true)
	if grand_monumental:
		# Molded stone string-course cornice under deck edge
		_add_box_child(body, deck_mid + Vector3(0.0, -deck_h - 0.32, 0.0), Vector3(bridge_width + 0.90, 0.65, deck_len + 2.0), Vector3(pitch, 0.0, 0.0), mat_frieze, false)

	# Solid Stone Parapets (taller stepped gothic battlements when monumental!)
	if include_parapets:
		var pw := 0.92 if grand_monumental else 0.76
		var ph := 1.72 if grand_monumental else 1.44
		for sx: float in [-bridge_width * 0.5 + pw * 0.5, bridge_width * 0.5 - pw * 0.5]:
			_add_box_child(body, deck_mid + Vector3(sx, ph * 0.5, 0.0), Vector3(pw, ph, deck_len + 1.4), Vector3(pitch, 0.0, 0.0), mat_light, true)
			if grand_monumental:
				_add_box_child(body, deck_mid + Vector3(sx, ph + 0.14, 0.0), Vector3(pw + 0.24, 0.28, deck_len + 1.6), Vector3(pitch, 0.0, 0.0), mat_dark, false)

	# Monumental Twin Gothic Bridgehead Gatehouse Towers flanking the launch threshold (z = 3.2m)!
	if grand_monumental:
		var half_w := bridge_width * 0.5
		for sx: float in [-half_w - 0.95, half_w + 0.95]:
			_add_box_child(body, Vector3(sx, 6.2, 3.2), Vector3(3.4, 15.6, 3.6), Vector3.ZERO, mat_light, true)
			_add_box_child(body, Vector3(sx, 14.2, 3.2), Vector3(3.9, 0.95, 4.1), Vector3.ZERO, mat_frieze, false)
			_add_box_child(body, Vector3(sx, 16.0, 3.2), Vector3(2.8, 2.7, 2.8), Vector3.ZERO, mat_dark, false)
			# Crenellated corner merlons atop each gatehouse tower
			for mx: float in [-1.1, 1.1]:
				for mz: float in [-1.1, 1.1]:
					_add_box_child(body, Vector3(sx + mx, 17.85, 3.2 + mz), Vector3(0.72, 1.05, 0.72), Vector3.ZERO, mat_light, false)
		# Overhead monumental Gothic bridge arch lintel spanning between twin towers (clear drive height 8.2m!)
		_add_box_child(body, Vector3(0.0, 9.6, 3.2), Vector3(bridge_width + 2.4, 2.6, 2.9), Vector3.ZERO, mat_frieze, false)
		_add_box_child(body, Vector3(0.0, 11.4, 3.2), Vector3(bridge_width + 2.8, 1.1, 3.2), Vector3.ZERO, mat_dark, false)

	# Deep Cutwater Stone Piers, Under-Deck Arches & Towering Pier Obelisk Pylons
	var seg_len := span_length / float(arch_count)
	for i in range(arch_count + 1):
		var t := float(i) / float(arch_count)
		var pz := t * span_length
		var py := t * end_height_offset
		var pier_w := bridge_width + (2.6 if grand_monumental else 1.0)
		var pier_th := 3.8 if grand_monumental else 2.6
		_add_box_child(body, Vector3(0.0, py - pier_depth * 0.5 - deck_h * 0.5, pz), Vector3(pier_w, pier_depth, pier_th), Vector3.ZERO, mat_dark, true)
		if grand_monumental:
			# Stepped wider lower water-cutwater footing plunging into the ocean
			_add_box_child(body, Vector3(0.0, py - pier_depth * 0.70, pz), Vector3(pier_w + 2.2, pier_depth * 0.55, pier_th + 1.4), Vector3.ZERO, mat_light, false)
			# Haunched Gothic under-deck arch spandrel ribs between consecutive piers
			if i < arch_count:
				var next_z := float(i + 1) / float(arch_count) * span_length
				var next_y := float(i + 1) / float(arch_count) * end_height_offset
				var mid_z := (pz + next_z) * 0.5
				var mid_y := (py + next_y) * 0.5
				_add_box_child(body, Vector3(0.0, mid_y - 3.6, pz + seg_len * 0.22), Vector3(bridge_width - 0.4, 5.2, seg_len * 0.34), Vector3(0.42, 0.0, 0.0), mat_dark, false)
				_add_box_child(body, Vector3(0.0, mid_y - 3.6, next_z - seg_len * 0.22), Vector3(bridge_width - 0.4, 5.2, seg_len * 0.34), Vector3(-0.42, 0.0, 0.0), mat_dark, false)
				_add_box_child(body, Vector3(0.0, mid_y - 2.2, mid_z), Vector3(bridge_width - 0.2, 2.0, seg_len * 0.40), Vector3.ZERO, mat_frieze, false)
		if include_parapets:
			for sx: float in [-bridge_width * 0.5 + 0.42, bridge_width * 0.5 - 0.42]:
				if grand_monumental and i > 0:
					# Towering monumental Gothic stone pylons / obelisks rising 5.6m above deck along both sides!
					_add_box_child(body, Vector3(sx, py + 2.85, pz), Vector3(1.55, 5.7, 1.85), Vector3.ZERO, mat_light, true)
					_add_box_child(body, Vector3(sx, py + 5.95, pz), Vector3(1.85, 0.55, 2.15), Vector3.ZERO, mat_frieze, false)
					_add_box_child(body, Vector3(sx, py + 7.10, pz), Vector3(1.05, 1.85, 1.15), Vector3.ZERO, mat_dark, false)
				else:
					_add_box_child(body, Vector3(sx, py + 1.65, pz), Vector3(1.0, 0.54, 1.25), Vector3.ZERO, mat_light, false)


static func _add_box_child(body: StaticBody3D, pos: Vector3, sz: Vector3, rot: Vector3, mat: Material, with_col: bool) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	if with_col:
		var col := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz
		col.shape = bs
		col.position = pos
		col.rotation = rot
		body.add_child(col)
