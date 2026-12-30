extends RefCounted
class_name DeltaSaveManager

# Seed + Delta-Only Persistence Engine (inspired by Coding Quests "It has to save").
# Because deterministic scenes regenerate terrain, forests, rocks, and POIs identically from
# `world_seed` + authored data, persistence ONLY records compact player & world modifications:
#   - world_seed + scene path + active graphics preset
#   - player position, facing, respawn checkpoint, HP/stamina/arcane
#   - InventorySystem core stats, currency, equipped gear, upgrades, items & learned spells
#   - WorldStateBank delta flags (discovered districts, opened doors/gates, dropped ladders,
#     collected persistent pickups, boss kills, unlocked NPC dialogue topics)
#   - FactionSystem favor & QuestSystem objective progress

const DEFAULT_SAVE_PATH := "user://eternafall_delta_save.json"
const SAVE_FORMAT_VERSION: int = 1

const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")


static func build_delta_snapshot(scene_root: Node, player: Node3D) -> Dictionary:
	var snap := {
		"version": SAVE_FORMAT_VERSION,
		"scene_path": scene_root.scene_file_path if scene_root != null else "",
		"world_seed": int(scene_root.get("world_seed")) if (scene_root != null and "world_seed" in scene_root) else 2026,
		"world_state": WorldStateBankRef.export_snapshot(),
		"graphics_preset": _get_active_graphics_preset_id(scene_root),
	}

	if player != null and is_instance_valid(player):
		var pos := player.global_position
		var resp: Vector3 = player.get("_respawn_pos") if "_respawn_pos" in player else pos
		var vis := player.get_node_or_null("Visual") as Node3D
		var p_data := {
			"pos": [pos.x, pos.y, pos.z],
			"yaw": vis.rotation.y if vis != null else 0.0,
			"respawn_pos": [resp.x, resp.y, resp.z],
			"respawn_yaw": float(player.get("_respawn_yaw")) if "_respawn_yaw" in player else 0.0,
			"hp": float(player.get("hp")) if "hp" in player else 100.0,
			"stamina": float(player.get("stamina")) if "stamina" in player else 120.0,
			"arcane": float(player.get("arcane")) if "arcane" in player else 80.0,
		}
		if "inventory" in player and player.get("inventory") != null:
			var inv: InventorySystem = player.get("inventory") as InventorySystem
			if inv != null:
				p_data["inventory"] = _export_inventory(inv)
		if "factions" in player and player.get("factions") != null:
			var fac: Node = player.get("factions") as Node
			if fac != null and "favor" in fac:
				p_data["factions"] = (fac.get("favor") as Dictionary).duplicate(true)
		if "quests" in player and player.get("quests") != null:
			var qs: Node = player.get("quests") as Node
			if qs != null and "quests" in qs:
				p_data["quests"] = (qs.get("quests") as Array).duplicate(true)
				p_data["tracked_quest_id"] = str(qs.get("tracked_quest_id")) if "tracked_quest_id" in qs else ""
				if "discovered_lore" in qs:
					p_data["discovered_lore"] = (qs.get("discovered_lore") as Array).duplicate(true)
		snap["player"] = p_data

	return snap


static func apply_delta_snapshot(scene_root: Node, player: Node3D, snap: Dictionary) -> bool:
	if snap.is_empty():
		return false

	# 1. Restore WorldStateBank modifications first
	var ws: Variant = snap.get("world_state", {})
	if ws is Dictionary:
		WorldStateBankRef.import_snapshot(ws as Dictionary)

	# 2. Restore graphics preset if stored
	var gpreset := str(snap.get("graphics_preset", ""))
	if not gpreset.is_empty() and scene_root != null and scene_root.get_tree() != null:
		var pipe := scene_root.get_tree().root.get_node_or_null("PsxRenderPipeline")
		if pipe != null and pipe.has_method("set_graphics_preset"):
			pipe.call("set_graphics_preset", gpreset, true)

	# 3. Restore Player state, inventory, factions & quests
	var p_data: Variant = snap.get("player", {})
	if player != null and is_instance_valid(player) and p_data is Dictionary:
		var pd := p_data as Dictionary
		var pos_a: Variant = pd.get("pos", [])
		if pos_a is Array and (pos_a as Array).size() == 3:
			var pa := pos_a as Array
			player.global_position = Vector3(float(pa[0]), float(pa[1]), float(pa[2]))
		var vis := player.get_node_or_null("Visual") as Node3D
		if vis != null and pd.has("yaw"):
			vis.rotation.y = float(pd["yaw"])
		var resp_a: Variant = pd.get("respawn_pos", [])
		if resp_a is Array and (resp_a as Array).size() == 3 and "_respawn_pos" in player:
			var ra := resp_a as Array
			player.set("_respawn_pos", Vector3(float(ra[0]), float(ra[1]), float(ra[2])))
		if pd.has("respawn_yaw") and "_respawn_yaw" in player:
			player.set("_respawn_yaw", float(pd["respawn_yaw"]))

		var inv_d: Variant = pd.get("inventory", {})
		if inv_d is Dictionary and "inventory" in player and player.get("inventory") is InventorySystem:
			_import_inventory(player.get("inventory") as InventorySystem, inv_d as Dictionary)
		if pd.has("factions") and pd["factions"] is Dictionary and "factions" in player and player.get("factions") != null:
			var fac: Node = player.get("factions") as Node
			if fac != null and "favor" in fac:
				fac.set("favor", (pd["factions"] as Dictionary).duplicate(true))
		if pd.has("quests") and pd["quests"] is Array and "quests" in player and player.get("quests") != null:
			var qs: Node = player.get("quests") as Node
			if qs != null and "quests" in qs:
				qs.set("quests", (pd["quests"] as Array).duplicate(true))
				if pd.has("tracked_quest_id") and "tracked_quest_id" in qs:
					qs.set("tracked_quest_id", str(pd["tracked_quest_id"]))
				if pd.has("discovered_lore") and pd["discovered_lore"] is Array and "discovered_lore" in qs:
					var dl_arr: Array[Dictionary] = []
					for lv in (pd["discovered_lore"] as Array):
						if lv is Dictionary:
							dl_arr.append((lv as Dictionary).duplicate(true))
					qs.set("discovered_lore", dl_arr)
				if qs.has_signal("quests_changed"):
					qs.emit_signal("quests_changed")

		if player.has_method("_recalculate_stats"):
			player.call("_recalculate_stats", false)
		if pd.has("hp") and "hp" in player:
			player.set("hp", clampf(float(pd["hp"]), 1.0, float(player.get("max_hp"))))
		if pd.has("stamina") and "stamina" in player:
			player.set("stamina", clampf(float(pd["stamina"]), 0.0, float(player.get("max_stamina"))))
		if pd.has("arcane") and "arcane" in player:
			player.set("arcane", clampf(float(pd["arcane"]), 0.0, float(player.get("max_arcane"))))
		if player.has_method("_sync_all_hud"):
			player.call("_sync_all_hud")

	# 4. Sync world stream optimizer & district tracker around restored player position
	if scene_root != null and is_instance_valid(scene_root):
		var opt := scene_root.find_child("WorldStreamOptimizer", true, false)
		if opt != null and opt.has_method("refresh_now"):
			opt.call("refresh_now")
		if player != null and scene_root.has_method("_update_mental_map_district"):
			scene_root.call("_update_mental_map_district", player)

	return true


static func save_to_file(scene_root: Node, player: Node3D, path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	var snap := build_delta_snapshot(scene_root, player)
	var json_txt := JSON.stringify(snap, "\t")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "Cannot open %s for writing" % path, "bytes": 0}
	f.store_string(json_txt)
	f.close()
	return {"ok": true, "path": path, "bytes": json_txt.length()}


static func load_from_file(scene_root: Node, player: Node3D, path: String = DEFAULT_SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "Save file not found: %s" % path}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "Cannot open %s for reading" % path}
	var raw := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return {"ok": false, "error": "Invalid JSON in %s" % path}
	var ok := apply_delta_snapshot(scene_root, player, parsed as Dictionary)
	return {"ok": ok, "path": path, "bytes": raw.length()}


static func _export_inventory(inv: InventorySystem) -> Dictionary:
	return {
		"vitality": inv.vitality,
		"endurance": inv.endurance,
		"strength": inv.strength,
		"magicka": inv.magicka,
		"active_path_id": inv.active_path_id,
		"withershards": inv.withershards,
		"coins": inv.coins,
		"weapon_upgrades": inv.weapon_upgrades.duplicate(true),
		"equipped": inv.equipped.duplicate(true),
		"gear_items": inv.gear_items.duplicate(),
		"world_items": inv.world_items.duplicate(true),
		"active_consumable_id": inv.active_consumable_id,
		"active_spell_idx": inv.active_spell_idx,
		"learned_spells": inv.learned_spells.duplicate(),
		"restrict_to_learned_spells": inv.restrict_to_learned_spells,
	}


static func _import_inventory(inv: InventorySystem, data: Dictionary) -> void:
	inv.vitality = int(data.get("vitality", inv.vitality))
	inv.endurance = int(data.get("endurance", inv.endurance))
	inv.strength = int(data.get("strength", inv.strength))
	inv.magicka = int(data.get("magicka", inv.magicka))
	inv.active_path_id = str(data.get("active_path_id", inv.active_path_id))
	inv.withershards = int(data.get("withershards", inv.withershards))
	inv.coins = int(data.get("coins", inv.coins))
	var wu: Variant = data.get("weapon_upgrades", {})
	if wu is Dictionary:
		inv.weapon_upgrades = (wu as Dictionary).duplicate(true)
	var eq: Variant = data.get("equipped", {})
	if eq is Dictionary:
		var eq_d := eq as Dictionary
		for slot in InventorySystem.SLOT_ORDER:
			inv.equipped[slot] = str(eq_d.get(slot, ""))
		# Graceful migration from legacy off_hand / accessory slots into unified talisman slot
		if str(inv.equipped.get("talisman", "")).is_empty():
			var leg_off := str(eq_d.get("off_hand", ""))
			var leg_acc := str(eq_d.get("accessory", ""))
			if not leg_off.is_empty() and not InventorySystem.is_weapon_one_handed(leg_off):
				inv.equipped["talisman"] = leg_off
			elif not leg_acc.is_empty():
				inv.equipped["talisman"] = leg_acc
	var gi: Variant = data.get("gear_items", [])
	if gi is Array:
		inv.gear_items.clear()
		for item_v in (gi as Array):
			inv.gear_items.append(str(item_v))
	var wi: Variant = data.get("world_items", {})
	if wi is Dictionary:
		inv.world_items.clear()
		for k in (wi as Dictionary).keys():
			inv.world_items[str(k)] = int((wi as Dictionary)[k])
	inv.active_consumable_id = str(data.get("active_consumable_id", inv.active_consumable_id))
	inv.active_spell_idx = int(data.get("active_spell_idx", inv.active_spell_idx))
	var ls: Variant = data.get("learned_spells", [])
	if ls is Array:
		inv.learned_spells.clear()
		for sp_v in (ls as Array):
			inv.learned_spells.append(str(sp_v))
	inv.restrict_to_learned_spells = bool(data.get("restrict_to_learned_spells", inv.restrict_to_learned_spells))
	for slot in InventorySystem.SLOT_ORDER:
		inv.equipment_changed.emit(slot, str(inv.equipped.get(slot, "")))
	inv.currency_changed.emit(inv.withershards, inv.coins, 0, 0)
	inv.stats_changed.emit()
	inv.inventory_changed.emit()
	inv.quick_slots_changed.emit()


static func _get_active_graphics_preset_id(scene_root: Node) -> String:
	if scene_root != null and scene_root.get_tree() != null:
		var pipe := scene_root.get_tree().root.get_node_or_null("PsxRenderPipeline")
		if pipe != null and pipe.has_method("get_graphics_preset_id"):
			return str(pipe.call("get_graphics_preset_id"))
	return "potato"
