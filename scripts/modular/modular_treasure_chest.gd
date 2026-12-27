@tool
extends StaticBody3D
class_name ModularTreasureChest

# Standalone drag-and-drop wooden/iron treasure chest with animated lid & loot grant.

signal chest_opened(loot_name: String, actor: Node3D)

@export var loot_name: String = "Ancient Shrine Sigil"
@export var loot_item_id: String = "shrine_sigil"
@export var bonus_coins: int = 120
@export var bonus_withershards: int = 40
@export var interact_range: float = 2.6
@export var open_angle_deg: float = -105.0

var is_open: bool = false
var _target_pitch: float = 0.0
var _lid_pivot: Node3D = null
var _glow_light: OmniLight3D = null


func _ready() -> void:
	_build_visual()
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		add_to_group("minimap_loot")


func _build_visual() -> void:
	var old := get_node_or_null("_ChestVisual")
	if old:
		remove_child(old)
		old.queue_free()

	var root := Node3D.new()
	root.name = "_ChestVisual"
	add_child(root)

	var chest_body_mat := PsxTexturePalette.make_psx_prop_material(Color.WHITE, "chest_medieval")
	var lid_wood := PsxTexturePalette.make_psx_material(Color(0.58, 0.48, 0.40), "wood_planks", 0.72)
	var iron := _mat(Color(0.18, 0.20, 0.23), 1.0, 0.0)
	var brass := _mat(Color(0.72, 0.58, 0.26), 1.0, 0.0)

	_mesh_box(root, Vector3(0.0, 0.32, 0.0), Vector3(1.18, 0.64, 0.72), chest_body_mat)
	_mesh_box(root, Vector3(-0.42, 0.32, 0.0), Vector3(0.08, 0.66, 0.75), iron)
	_mesh_box(root, Vector3(0.42, 0.32, 0.0), Vector3(0.08, 0.66, 0.75), iron)
	_mesh_box(root, Vector3(0.0, 0.48, 0.38), Vector3(0.16, 0.18, 0.06), brass)

	if get_node_or_null("ChestCollision") == null:
		var col := CollisionShape3D.new()
		col.name = "ChestCollision"
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.20, 0.85, 0.75)
		col.shape = bs
		col.position.y = 0.42
		add_child(col)

	_lid_pivot = Node3D.new()
	_lid_pivot.name = "LidPivot"
	_lid_pivot.position = Vector3(0.0, 0.64, -0.36)
	root.add_child(_lid_pivot)
	_mesh_box(_lid_pivot, Vector3(0.0, 0.12, 0.36), Vector3(1.22, 0.24, 0.74), lid_wood)
	_mesh_box(_lid_pivot, Vector3(-0.42, 0.12, 0.36), Vector3(0.09, 0.26, 0.77), iron)
	_mesh_box(_lid_pivot, Vector3(0.42, 0.12, 0.36), Vector3(0.09, 0.26, 0.77), iron)

	_glow_light = OmniLight3D.new()
	_glow_light.name = "LootGlow"
	_glow_light.position = Vector3(0.0, 0.75, 0.0)
	_glow_light.light_color = Color(1.0, 0.82, 0.34)
	_glow_light.light_energy = 2.2
	_glow_light.omni_range = 4.5
	_glow_light.visible = false
	root.add_child(_glow_light)


func can_interact(_actor: Node3D) -> bool:
	return not is_open


func get_interact_prompt() -> String:
	return "Open Chest"


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.55, 0.0)


func interact(actor: Node3D) -> void:
	if is_open:
		return
	is_open = true
	_target_pitch = deg_to_rad(open_angle_deg)
	if _glow_light:
		_glow_light.visible = true
	if actor:
		if not loot_item_id.is_empty() and actor.has_method("grant_item"):
			actor.grant_item(loot_item_id, 1, true)
		if (bonus_withershards > 0 or bonus_coins > 0) and actor.has_method("grant_currency"):
			actor.grant_currency(bonus_withershards, bonus_coins)
	chest_opened.emit(loot_name, actor)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _lid_pivot:
		_lid_pivot.rotation.x = lerp_angle(_lid_pivot.rotation.x, _target_pitch, clampf(7.5 * delta, 0.0, 1.0))


func _mat(col: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _mesh_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
