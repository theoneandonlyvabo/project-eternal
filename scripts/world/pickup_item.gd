extends Node3D

signal picked_up(item_name: String, actor: Node3D)

@export var item_name: String = "Wither Shard"
@export var item_id: String = "" # InventorySystem item id (e.g. "crimson_vial", "iron_relic", "iron_greaves")
@export var grant_amount: int = 1
@export var grant_withershards: int = 0
@export var grant_coins: int = 0
@export var interact_range: float = 2.4
@export var respawn_ticks: int = 0

var _collected: bool = false
var _respawn_counter: int = 0
var _tick: int = 0
var _visual: Node3D = null


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("minimap_loot")
	_visual = get_node_or_null("Visual") as Node3D


func can_interact(_actor: Node3D) -> bool:
	return not _collected


func get_interact_prompt() -> String:
	return "Pick Up " + item_name


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.55, 0.0)


func interact(actor: Node3D) -> void:
	if _collected:
		return
	_collected = true
	if _visual:
		_visual.visible = false
	if actor:
		if not item_id.is_empty() and actor.has_method("grant_item"):
			actor.grant_item(item_id, grant_amount, true)
		if (grant_withershards > 0 or grant_coins > 0) and actor.has_method("grant_currency"):
			var msg := ""
			if grant_withershards > 0 and grant_coins > 0:
				msg = "+%d WITHERSHARDS  ·  +%d COINS" % [grant_withershards, grant_coins]
			elif grant_withershards > 0:
				msg = "+%d WITHERSHARDS" % grant_withershards
			else:
				msg = "+%d COINS" % grant_coins
			actor.grant_currency(grant_withershards, grant_coins, msg)
	picked_up.emit(item_name, actor)
	if respawn_ticks > 0:
		_respawn_counter = respawn_ticks


func _physics_process(_delta: float) -> void:
	_tick += 1
	if _collected:
		if respawn_ticks > 0:
			_respawn_counter -= 1
			if _respawn_counter <= 0:
				_collected = false
				if _visual:
					_visual.visible = true
		return

	if _visual:
		var t := float(_tick) / 30.0
		_visual.position.y = 0.55 + sin(t * 2.8) * 0.08
		_visual.rotation.y = fmod(t * 1.4, TAU)
