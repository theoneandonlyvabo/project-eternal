extends Node3D
class_name LootDrop

# Physical 3D PSX Corpse Loot Container (1 per slain mob / enemy / boss / NPC).
# Anchors cleanly onto the fallen body, displays a single unobtrusive PSX glint & label,
# registers 1 gold diamond on MinimapWidget, and opens LootPopupUI when interacted via [E / Y].
# Also retains backward-compatible single-item pickup mode when is_corpse_container == false.

signal picked_up(item_id: String, amount: int, actor: Node3D)
signal loot_changed
signal corpse_emptied

const MAX_ACTIVE_DROPS: int = 48

@export var is_corpse_container: bool = false
@export var corpse_name: String = "Corpse"
@export var pool_id: String = ""
@export var item_id: String = ""
@export var item_name: String = "Loot"
@export var amount: int = 1
@export var grant_withershards: int = 0
@export var grant_coins: int = 0
@export var drop_visual_kind: String = "material" # corpse, meat, leather, essence, bone, iron, cloth, coin, consumable, gear, scroll
@export var glow_color: Color = Color(0.92, 0.80, 0.42)
@export var interact_range: float = 3.15
@export var auto_equip_gear: bool = false

# Corpse container contents: Array of Dictionaries:
#   { "item_id": String, "name": String, "amount": int, "coins": int, "shards": int, "color": Color, "auto_equip": bool }
var loot_entries: Array[Dictionary] = []

var _collected: bool = false
var _tick: int = 0
var _visual: Node3D = null
var _ring: MeshInstance3D = null
var _label: Label3D = null
var _player_ref: Node3D = null
var _follow_body: Node3D = null
var _visual_built: bool = false

# Legacy spawn pop arc (30 TPS)
var _arc_active: bool = false
var _arc_tick: int = 0
var _arc_total_ticks: int = 12
var _arc_start: Vector3 = Vector3.ZERO
var _arc_end: Vector3 = Vector3.ZERO
var _arc_peak_h: float = 0.72


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("minimap_loot")
	add_to_group("world_loot_drops")
	_enforce_global_drop_cap()
	if not _visual_built:
		_build_visual()


func _enforce_global_drop_cap() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var drops := tree.get_nodes_in_group("world_loot_drops")
	if drops.size() <= MAX_ACTIVE_DROPS:
		return
	var excess := drops.size() - MAX_ACTIVE_DROPS
	for i in range(excess):
		var old := drops[i]
		if old != self and is_instance_valid(old):
			old.queue_free()


func setup_corpse_loot(source_name: String, entries: Array[Dictionary], follow_body: Node3D = null, p_pool_id: String = "", p_interact_range: float = 3.15) -> void:
	is_corpse_container = true
	corpse_name = source_name.strip_edges() if not source_name.strip_edges().is_empty() else "Slain Foe"
	pool_id = p_pool_id
	interact_range = p_interact_range
	_follow_body = follow_body
	drop_visual_kind = "corpse"
	loot_entries.clear()
	for e in entries:
		loot_entries.append(e.duplicate(true))
	glow_color = _compute_corpse_highlight_color()
	if _visual_built:
		_rebuild_visual()
	else:
		_build_visual()
	_refresh_label_text()


func _compute_corpse_highlight_color() -> Color:
	var best_col := Color(0.92, 0.80, 0.44)
	var best_prio := 0
	for e in loot_entries:
		var iid := str(e.get("item_id", ""))
		var prio := 1
		var col: Color = e.get("color", Color(0.92, 0.80, 0.44))
		if not iid.is_empty():
			var def: Dictionary = InventorySystem.ITEM_DB.get(iid, {})
			var eff: Dictionary = def.get("effect", {})
			if eff.has("learn_spell"):
				prio = 5
				col = Color(0.54, 1.0, 0.78)
			elif str(def.get("category", "")) == "gear":
				prio = 4
				col = Color(0.98, 0.84, 0.36)
			elif iid.contains("essence") or iid.contains("remnant") or iid.contains("shard"):
				prio = 3
				col = Color(0.46, 0.96, 0.72)
			elif int(e.get("coins", 0)) > 0:
				prio = 2
				col = Color(0.98, 0.84, 0.34)
		elif int(e.get("coins", 0)) > 0:
			prio = 2
			col = Color(0.98, 0.84, 0.34)
		if prio > best_prio:
			best_prio = prio
			best_col = col
	return best_col


func setup_arc(start_pos: Vector3, land_pos: Vector3, peak_height: float = 0.72, arc_ticks: int = 12) -> void:
	_arc_start = start_pos
	_arc_end = land_pos
	_arc_peak_h = peak_height
	_arc_total_ticks = maxi(1, arc_ticks)
	_arc_tick = 0
	_arc_active = true
	global_position = start_pos


func get_loot_entries() -> Array[Dictionary]:
	return loot_entries


func get_remaining_count() -> int:
	if is_corpse_container:
		return loot_entries.size()
	return 0 if _collected else 1


func is_empty() -> bool:
	if _collected:
		return true
	if is_corpse_container:
		return loot_entries.is_empty()
	return false


func get_display_label() -> String:
	if is_corpse_container:
		var cnt := loot_entries.size()
		return "Loot · %s (%d)" % [corpse_name, cnt] if cnt > 0 else corpse_name
	if not item_id.is_empty():
		return "%s ×%d" % [item_name, amount] if amount > 1 else item_name
	if grant_withershards > 0 and grant_coins > 0:
		return "%d Shards · %d Coins" % [grant_withershards, grant_coins]
	if grant_withershards > 0:
		return "%d Withershards" % grant_withershards
	if grant_coins > 0:
		return "%d Coins" % grant_coins
	return item_name


func can_interact(_actor: Node3D) -> bool:
	return not is_empty()


func get_interact_prompt() -> String:
	if is_corpse_container:
		return "Loot " + corpse_name
	return "Pick Up " + get_display_label()


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.48, 0.0)


func interact(actor: Node3D) -> void:
	if is_empty():
		return
	if is_corpse_container:
		if actor != null and actor.has_method("open_loot_popup"):
			actor.open_loot_popup(self)
		else:
			take_all(actor)
		return

	# Legacy single-item pickup
	_collected = true
	remove_from_group("interactable")
	remove_from_group("minimap_loot")
	remove_from_group("world_loot_drops")
	if _visual:
		_visual.visible = false
	if _ring:
		_ring.visible = false
	if _label:
		_label.visible = false

	_grant_entry_to_actor({
		"item_id": item_id,
		"name": item_name,
		"amount": amount,
		"coins": grant_coins,
		"shards": grant_withershards,
		"auto_equip": auto_equip_gear,
	}, actor, true)

	picked_up.emit(item_id, amount, actor)
	corpse_emptied.emit()
	queue_free()


func take_entry(index: int, actor: Node3D) -> Dictionary:
	if _collected or not is_corpse_container:
		return {}
	if index < 0 or index >= loot_entries.size():
		return {}
	var entry: Dictionary = loot_entries[index]
	loot_entries.remove_at(index)
	_grant_entry_to_actor(entry, actor, true)
	picked_up.emit(str(entry.get("item_id", "")), int(entry.get("amount", 1)), actor)
	loot_changed.emit()

	if loot_entries.is_empty():
		_mark_emptied_and_free()
	else:
		_refresh_label_text()
	return entry


func take_all(actor: Node3D) -> Array[Dictionary]:
	if _collected or not is_corpse_container or loot_entries.is_empty():
		return []
	var taken: Array[Dictionary] = []
	for e in loot_entries:
		taken.append(e)
	loot_entries.clear()

	if actor != null and actor.has_method("grant_loot_batch"):
		actor.grant_loot_batch(taken)
	else:
		for e in taken:
			_grant_entry_to_actor(e, actor, false)

	for e in taken:
		picked_up.emit(str(e.get("item_id", "")), int(e.get("amount", 1)), actor)
	loot_changed.emit()
	_mark_emptied_and_free()
	return taken


func _grant_entry_to_actor(entry: Dictionary, actor: Node3D, emit_banner: bool) -> void:
	if actor == null:
		return
	if actor.has_method("grant_loot_entry"):
		actor.grant_loot_entry(entry, emit_banner)
		return
	var iid := str(entry.get("item_id", ""))
	var amt := int(entry.get("amount", 1))
	var coins_amt := int(entry.get("coins", 0))
	var shards_amt := int(entry.get("shards", 0))
	var auto_eq := bool(entry.get("auto_equip", false))
	if not iid.is_empty() and actor.has_method("grant_item"):
		actor.grant_item(iid, amt, auto_eq)
	if (shards_amt > 0 or coins_amt > 0) and actor.has_method("grant_currency"):
		var msg := ""
		if emit_banner:
			if shards_amt > 0 and coins_amt > 0:
				msg = "+%d WITHERSHARDS  ·  +%d COINS" % [shards_amt, coins_amt]
			elif shards_amt > 0:
				msg = "+%d WITHERSHARDS" % shards_amt
			else:
				msg = "+%d COINS" % coins_amt
		actor.grant_currency(shards_amt, coins_amt, msg)


func _mark_emptied_and_free() -> void:
	_collected = true
	remove_from_group("interactable")
	remove_from_group("minimap_loot")
	remove_from_group("world_loot_drops")
	if _visual:
		_visual.visible = false
	if _ring:
		_ring.visible = false
	if _label:
		_label.visible = false
	corpse_emptied.emit()
	queue_free()


func _refresh_label_text() -> void:
	if _label:
		_label.text = get_display_label()


func _rebuild_visual() -> void:
	if _visual and is_instance_valid(_visual):
		remove_child(_visual)
		_visual.queue_free()
		_visual = null
	if _ring and is_instance_valid(_ring):
		remove_child(_ring)
		_ring.queue_free()
		_ring = null
	if _label and is_instance_valid(_label):
		remove_child(_label)
		_label.queue_free()
		_label = null
	_visual_built = false
	_build_visual()


func _build_visual() -> void:
	if _visual_built:
		return
	_visual_built = true

	_visual = Node3D.new()
	_visual.name = "Visual"
	_visual.position = Vector3(0.0, 0.56 if is_corpse_container else 0.34, 0.0)
	add_child(_visual)

	var main_mat := StandardMaterial3D.new()
	main_mat.albedo_color = glow_color
	main_mat.roughness = 0.55
	main_mat.emission_enabled = true
	main_mat.emission = glow_color * 0.85
	main_mat.emission_energy_multiplier = 1.65 if is_corpse_container else 0.90

	if is_corpse_container:
		# Single clean PSX Corpse Loot Beacon:
		#   - Slender translucent vertical mote + floating faceted diamond crystal above the fallen body
		#   - Subtle ground ring so the slain body is unmistakably lootable without cluttering the floor
		var diamond := MeshInstance3D.new()
		var dm := PrismMesh.new()
		dm.size = Vector3(0.22, 0.34, 0.22)
		diamond.mesh = dm
		main_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		diamond.material_override = main_mat
		diamond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(diamond)

		var beam := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.025
		bm.bottom_radius = 0.14
		bm.height = 1.15
		bm.radial_segments = 6
		beam.mesh = bm
		beam.position = Vector3(0.0, 0.25, 0.0)
		var beam_mat := StandardMaterial3D.new()
		beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam_mat.albedo_color = Color(glow_color.r, glow_color.g, glow_color.b, 0.24)
		beam.material_override = beam_mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(beam)

		var light := OmniLight3D.new()
		light.light_color = glow_color
		light.light_energy = 0.95
		light.omni_range = 2.8
		light.shadow_enabled = false
		_visual.add_child(light)
	else:
		var prism := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.26, 0.36, 0.26)
		prism.mesh = pm
		prism.material_override = main_mat
		_visual.add_child(prism)

	# Ground glint ring around the corpse
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	var is_boss_corpse := (pool_id == "boss_shard_golem")
	tm.inner_radius = 1.05 if is_boss_corpse else (0.52 if is_corpse_container else 0.20)
	tm.outer_radius = 1.14 if is_boss_corpse else (0.58 if is_corpse_container else 0.25)
	tm.rings = 12
	tm.ring_segments = 4
	_ring.mesh = tm
	_ring.position = Vector3(0.0, 0.05, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(glow_color.r, glow_color.g, glow_color.b, 0.46 if is_corpse_container else 0.58)
	_ring.material_override = rmat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)

	# Crisp HD world-space tag visible when player approaches the slain body
	_label = Label3D.new()
	_label.position = Vector3(0.0, 1.18 if is_corpse_container else 0.84, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font = MedievalUIStyle.get_body_font()
	_label.font_size = 32
	_label.pixel_size = 0.0024
	_label.outline_size = 6
	_label.outline_modulate = Color(0.02, 0.018, 0.016, 0.78)
	_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_label.modulate = glow_color.lerp(MedievalUIStyle.COL_PARCHMENT, 0.55)
	_label.text = get_display_label()
	_label.visible = true
	add_child(_label)


func _physics_process(_delta: float) -> void:
	if _collected:
		return
	_tick += 1

	# Stay anchored right on top of the fallen body (even while lethal pushback slides the corpse)
	if is_corpse_container and _follow_body != null:
		if is_instance_valid(_follow_body) and _follow_body.is_inside_tree():
			global_position = _follow_body.global_position
		else:
			_follow_body = null
	elif _arc_active:
		_arc_tick += 1
		var u := clampf(float(_arc_tick) / float(_arc_total_ticks), 0.0, 1.0)
		var pos := _arc_start.lerp(_arc_end, u)
		pos.y = lerpf(_arc_start.y, _arc_end.y, u) + sin(u * PI) * _arc_peak_h
		global_position = pos
		if _arc_tick >= _arc_total_ticks:
			global_position = _arc_end
			_arc_active = false

	if _visual:
		var t := float(_tick) / 30.0
		var base_y := 0.56 if is_corpse_container else 0.34
		_visual.position.y = base_y + sin(t * 2.8) * 0.06
		_visual.rotation.y = fmod(t * 1.45, TAU)

	if _label:
		if _player_ref == null or not is_instance_valid(_player_ref):
			_player_ref = get_tree().root.find_child("Player", true, false) as Node3D
		if _player_ref != null:
			var d := global_position.distance_to(_player_ref.global_position)
			_label.visible = d <= 8.0
