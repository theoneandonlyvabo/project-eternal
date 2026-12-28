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
		pier_depth = clampf(v, 6.0, 60.0)
		_rebuild()
@export var include_parapets: bool = true:
	set(v):
		include_parapets = v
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
	node_name: String = "ModularStoneBridge"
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

	var pitch := -atan2(end_height_offset, span_length)
	var deck_len := sqrt(span_length * span_length + end_height_offset * end_height_offset)
	var deck_mid := Vector3(0.0, end_height_offset * 0.5, span_length * 0.5)

	var body := StaticBody3D.new()
	body.name = "StoneBridgeBody"
	holder.add_child(body)

	# Roadway Deck
	_add_box_child(body, deck_mid + Vector3(0.0, -0.45, 0.0), Vector3(bridge_width, 0.90, deck_len + 2.4), Vector3(pitch, 0.0, 0.0), mat_deck, true)

	# Solid Stone Parapets
	if include_parapets:
		for sx: float in [-bridge_width * 0.5 + 0.38, bridge_width * 0.5 - 0.38]:
			_add_box_child(body, deck_mid + Vector3(sx, 0.72, 0.0), Vector3(0.76, 1.44, deck_len + 1.2), Vector3(pitch, 0.0, 0.0), mat_light, true)

	# Deep Cutwater Stone Piers + Battlement Buttresses
	for i in range(arch_count + 1):
		var t := float(i) / float(arch_count)
		var pz := t * span_length
		var py := t * end_height_offset
		_add_box_child(body, Vector3(0.0, py - pier_depth * 0.5 - 0.5, pz), Vector3(bridge_width + 1.0, pier_depth, 2.6), Vector3.ZERO, mat_dark, true)
		if include_parapets:
			for sx: float in [-bridge_width * 0.5 + 0.38, bridge_width * 0.5 - 0.38]:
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
