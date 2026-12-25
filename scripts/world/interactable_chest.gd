extends StaticBody3D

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
	add_to_group("interactable")
	add_to_group("minimap_loot")
	_lid_pivot = get_node_or_null("LidPivot") as Node3D
	_glow_light = get_node_or_null("LootGlow") as OmniLight3D
	if _glow_light:
		_glow_light.visible = false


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
	if _lid_pivot:
		_lid_pivot.rotation.x = lerp_angle(_lid_pivot.rotation.x, _target_pitch, clampf(7.5 * delta, 0.0, 1.0))
