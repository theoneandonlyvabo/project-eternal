@tool
extends StaticBody3D
class_name ModularTreasureChest

# Standalone drag-and-drop wooden/iron treasure chest with animated lid, WorldStateBank persistence,
# Pure PSX Gouraud materials, and zero-light unopened glint beacon for dim interiors.

signal chest_opened(loot_name: String, actor: Node3D)

const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")

@export var state_key: String = ""
@export var loot_name: String = "Ancient Shrine Sigil"
@export var loot_item_id: String = "shrine_sigil"
@export var bonus_item_id: String = ""
@export var bonus_item_amount: int = 1
@export var bonus_coins: int = 120
@export var bonus_withershards: int = 40
@export var interact_range: float = 2.6
@export var open_angle_deg: float = -105.0
@export var use_glow_light: bool = true
@export var show_glint_beacon: bool = true

var is_open: bool = false
var _target_pitch: float = 0.0
var _lid_pivot: Node3D = null
var _glow_light: OmniLight3D = null
var _glint_beacon: MeshInstance3D = null


func _ready() -> void:
	_build_visual()
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		add_to_group("minimap_loot")
		if not state_key.is_empty() and WorldStateBankRef.is_object_activated(state_key):
			is_open = true
			_target_pitch = deg_to_rad(open_angle_deg)
			if _lid_pivot != null:
				_lid_pivot.rotation.x = _target_pitch
			if _glint_beacon != null:
				_glint_beacon.visible = false
			if _glow_light != null:
				_glow_light.light_energy = 2.2
				_glow_light.visible = true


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
	var iron := PsxTexturePalette.make_psx_material(Color(0.24, 0.26, 0.29), "psx_riveted_iron", 0.65)
	var brass := PsxTexturePalette.make_psx_material(Color(0.78, 0.64, 0.28), "psx_riveted_iron", 0.65)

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

	_glint_beacon = null
	if show_glint_beacon:
		var b_mi := MeshInstance3D.new()
		b_mi.name = "ChestGlintBeacon"
		var pm := PrismMesh.new()
		pm.size = Vector3(0.13, 0.20, 0.13)
		b_mi.mesh = pm
		var g_mat := PsxTexturePalette.make_psx_material(Color(0.98, 0.84, 0.36), "clay", 0.5)
		g_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b_mi.material_override = g_mat
		b_mi.position = Vector3(0.0, 1.08, 0.0)
		b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b_mi.visible = not is_open
		root.add_child(b_mi)
		_glint_beacon = b_mi

	_glow_light = null
	if use_glow_light:
		_glow_light = OmniLight3D.new()
		_glow_light.name = "LootGlow"
		_glow_light.position = Vector3(0.0, 0.75, 0.0)
		_glow_light.light_color = Color(1.0, 0.82, 0.34)
		_glow_light.light_energy = 2.2 if is_open else 0.0
		_glow_light.omni_range = 4.5
		_glow_light.shadow_enabled = false
		_glow_light.visible = is_open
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
	if not state_key.is_empty():
		WorldStateBankRef.set_object_state(state_key, true)
	_target_pitch = deg_to_rad(open_angle_deg)
	if _glint_beacon != null:
		_glint_beacon.visible = false
	if _glow_light != null:
		_glow_light.light_energy = 2.2
		_glow_light.visible = true

	var banner_parts: PackedStringArray = PackedStringArray()
	if actor != null:
		if not loot_item_id.is_empty() and actor.has_method("grant_item"):
			actor.grant_item(loot_item_id, 1, true)
			banner_parts.append(loot_name.to_upper())
		if not bonus_item_id.is_empty() and actor.has_method("grant_item"):
			actor.grant_item(bonus_item_id, maxi(1, bonus_item_amount), false)
		if (bonus_withershards > 0 or bonus_coins > 0) and actor.has_method("grant_currency"):
			actor.grant_currency(bonus_withershards, bonus_coins)
			if bonus_withershards > 0:
				banner_parts.append("◆+%d" % bonus_withershards)
			if bonus_coins > 0:
				banner_parts.append("●+%d" % bonus_coins)
		if not banner_parts.is_empty() and actor.has_signal("banner_requested"):
			actor.banner_requested.emit("CHEST LOOTED  ·  " + "  ·  ".join(banner_parts), Color(0.96, 0.86, 0.44), 105)
	chest_opened.emit(loot_name, actor)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _lid_pivot:
		_lid_pivot.rotation.x = lerp_angle(_lid_pivot.rotation.x, _target_pitch, clampf(7.5 * delta, 0.0, 1.0))


func _mesh_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
