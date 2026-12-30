extends Node
class_name QuestSystem

# Lightweight Event-Driven Quest & Objective Journal wired into FactionSystem & PlayerHUD.

signal quests_changed
signal quest_completed(quest_id: String, title: String, reward_summary: String)

var quests: Array[Dictionary] = []
var tracked_quest_id: String = ""
var _read_note_ids: Dictionary = {}
var discovered_lore: Array[Dictionary] = []

var _player: Node = null
var _factions: FactionSystem = null


func _ready() -> void:
	_init_default_quests()


func bind_context(player: Node, factions: FactionSystem) -> void:
	_player = player
	_factions = factions
	quests_changed.emit()


func _init_default_quests() -> void:
	quests = [
		{
			"id": "proving_grounds",
			"title": "Trial of the Proving Grounds",
			"quest_type": "main",
			"faction_id": "hearthshore",
			"favor_reward": 25,
			"shards_reward": 90,
			"coins_reward": 60,
			"completed": false,
			"desc": "Clear hostile threats prowling the Eastern Combat Yard so Hearthshore traders can hold the yard safely.",
			"objectives": [
				{"id": "kill_foes", "label": "Defeat hostile foes", "current": 0, "target": 3},
			],
		},
		{
			"id": "communion_of_ash",
			"title": "Communion of Ash",
			"quest_type": "side",
			"faction_id": "wyrmreach",
			"favor_reward": 25,
			"shards_reward": 80,
			"coins_reward": 40,
			"completed": false,
			"desc": "Anchor yourself to the current Loop: speak with Claude near the shrine and kindle a Soul Shrine.",
			"objectives": [
				{"id": "talk_claude", "label": "Speak with Claude", "current": 0, "target": 1},
				{"id": "rest_shrine", "label": "Rest at a Soul Shrine", "current": 0, "target": 1},
			],
		},
		{
			"id": "shattered_colossus",
			"title": "The Shattered Colossus",
			"quest_type": "main",
			"faction_id": "greymore",
			"favor_reward": 35,
			"shards_reward": 250,
			"coins_reward": 120,
			"completed": false,
			"desc": "Venture into the North-East Boss Arena and topple the Shard Golem fused from Crater stone and Withershards.",
			"objectives": [
				{"id": "slay_golem", "label": "Slay the Shard Golem", "current": 0, "target": 1},
			],
		},
	]
	tracked_quest_id = "proving_grounds"


func load_wakeshore_chapter1_quests() -> void:
	# Replaces Sandbox Gym placeholder quests with diegetic Chapter 1 Wakeshore progression
	# while preserving out-of-order / sequence-break resilience (WorldStateBank-compatible).
	_read_note_ids.clear()
	discovered_lore.clear()
	quests = [
		{
			"id": "wakeshore_main",
			"title": "Beyond the Withered Isle",
			"quest_type": "main",
			"faction_id": "hearthshore",
			"favor_reward": 35,
			"shards_reward": 180,
			"coins_reward": 80,
			"completed": false,
			"desc": "Escape the Spawn Cave, follow Grim through the Lakeside woods to Central Wakeshore Village, imbue the Soul Shrine, speak with Old Man Halvard, and claim the Shard Golem Heart to break the seal to the main island.",
			"objectives": [
				{"id": "escape_cave", "label": "Clear Spawn Cave and climb to Lakeside", "current": 0, "target": 1},
				{"id": "follow_dog", "label": "Follow Grim through the Lakeside forest", "current": 0, "target": 1},
				{"id": "kindle_village_shrine", "label": "Imbue the Soul Shrine in Central Wakeshore Village", "current": 0, "target": 1},
				{"id": "meet_keeper", "label": "Speak with Old Man Halvard", "current": 0, "target": 1},
				{"id": "practice_light", "label": "Learn and cast Conjure Light", "current": 0, "target": 1},
				{"id": "slay_shard_golem", "label": "Claim the Shard Golem Heart beneath Hilltop Abbey", "current": 0, "target": 1},
				{"id": "unseal_bridge", "label": "Unseal the North Great Bridge above Mine B", "current": 0, "target": 1},
				{"id": "brave_storm", "label": "Cross the Great Bridge into the Wither Storm", "current": 0, "target": 1},
			],
		},
		{
			"id": "wakeshore_chapel",
			"title": "The Sunken Chapel",
			"quest_type": "side",
			"faction_id": "greymore",
			"favor_reward": 20,
			"shards_reward": 95,
			"coins_reward": 45,
			"completed": false,
			"desc": "Venture off the main trail to the southern Gothic Chapel ruin and claim the ancient blade resting upon its altar.",
			"objectives": [
				{"id": "claim_ancient_sword", "label": "Recover the Ancient Steel Sword", "current": 0, "target": 1},
			],
		},
		{
			"id": "wakeshore_chronicles",
			"title": "Echoes of Wakeshore",
			"quest_type": "side",
			"faction_id": "wyrmreach",
			"favor_reward": 25,
			"shards_reward": 110,
			"coins_reward": 50,
			"completed": false,
			"desc": "Piece together how Wakeshore's villagers fell to prophetic Withershard visions by reading abandoned notices and ledgers across the island.",
			"objectives": [
				{"id": "read_notes", "label": "Read abandoned island ledgers", "current": 0, "target": 4},
			],
		},
	]
	tracked_quest_id = "wakeshore_main"
	quests_changed.emit()


func on_world_event(event_id: String) -> void:
	match event_id:
		"wakeshore_spawn_cave_cleared":
			_increment_objective("wakeshore_main", "escape_cave", 1)
		"wakeshore_dog_arrived_village":
			_increment_objective("wakeshore_main", "escape_cave", 1)
			_increment_objective("wakeshore_main", "follow_dog", 1)
		"wakeshore_village_shrine_kindled":
			_increment_objective("wakeshore_main", "escape_cave", 1)
			_increment_objective("wakeshore_main", "follow_dog", 1)
			_increment_objective("wakeshore_main", "kindle_village_shrine", 1)
		"wakeshore_keeper_met":
			_increment_objective("wakeshore_main", "escape_cave", 1)
			_increment_objective("wakeshore_main", "follow_dog", 1)
			_increment_objective("wakeshore_main", "kindle_village_shrine", 1)
			_increment_objective("wakeshore_main", "meet_keeper", 1)
		"wakeshore_conjure_practiced":
			_increment_objective("wakeshore_main", "escape_cave", 1)
			_increment_objective("wakeshore_main", "follow_dog", 1)
			_increment_objective("wakeshore_main", "kindle_village_shrine", 1)
			_increment_objective("wakeshore_main", "meet_keeper", 1)
			_increment_objective("wakeshore_main", "practice_light", 1)
		"wakeshore_shard_golem_defeated":
			# Sequence-break resilience: defeating Shard Golem without visiting Old Man still advances cleanly!
			_increment_objective("wakeshore_main", "escape_cave", 1)
			_increment_objective("wakeshore_main", "follow_dog", 1)
			_increment_objective("wakeshore_main", "kindle_village_shrine", 1)
			_increment_objective("wakeshore_main", "meet_keeper", 1)
			_increment_objective("wakeshore_main", "practice_light", 1)
			_increment_objective("wakeshore_main", "slay_shard_golem", 1)
		"wakeshore_bridge_unsealed":
			_increment_objective("wakeshore_main", "escape_cave", 1)
			_increment_objective("wakeshore_main", "follow_dog", 1)
			_increment_objective("wakeshore_main", "kindle_village_shrine", 1)
			_increment_objective("wakeshore_main", "meet_keeper", 1)
			_increment_objective("wakeshore_main", "practice_light", 1)
			_increment_objective("wakeshore_main", "slay_shard_golem", 1)
			_increment_objective("wakeshore_main", "unseal_bridge", 1)
		"wakeshore_chapter1_complete":
			_increment_objective("wakeshore_main", "escape_cave", 1)
			_increment_objective("wakeshore_main", "follow_dog", 1)
			_increment_objective("wakeshore_main", "kindle_village_shrine", 1)
			_increment_objective("wakeshore_main", "meet_keeper", 1)
			_increment_objective("wakeshore_main", "practice_light", 1)
			_increment_objective("wakeshore_main", "slay_shard_golem", 1)
			_increment_objective("wakeshore_main", "unseal_bridge", 1)
			_increment_objective("wakeshore_main", "brave_storm", 1)
		"wakeshore_ancient_sword_claimed":
			_increment_objective("wakeshore_chapel", "claim_ancient_sword", 1)


func on_lore_note_read(note_id: String) -> void:
	if note_id.is_empty() or _read_note_ids.has(note_id):
		return
	_read_note_ids[note_id] = true
	_increment_objective("wakeshore_chronicles", "read_notes", 1)


func record_lore_entry(note_id: String, title_text: String, subtitle_text: String, body_text: String, style_tag: String = "book") -> void:
	if note_id.is_empty():
		return
	on_lore_note_read(note_id)
	for entry in discovered_lore:
		if str(entry.get("id", "")) == note_id:
			return
	discovered_lore.append({
		"id": note_id,
		"title": title_text,
		"subtitle": subtitle_text,
		"body": body_text,
		"style": style_tag,
	})
	quests_changed.emit()


func get_discovered_lore() -> Array[Dictionary]:
	return discovered_lore


func get_lore_entry(note_id: String) -> Dictionary:
	for entry in discovered_lore:
		if str(entry.get("id", "")) == note_id:
			return entry
	return {}


func get_quest(quest_id: String) -> Dictionary:
	for q in quests:
		if str(q.get("id", "")) == quest_id:
			return q
	return {}


func get_tracked_quest() -> Dictionary:
	if not tracked_quest_id.is_empty():
		var q := get_quest(tracked_quest_id)
		if not q.is_empty() and not bool(q.get("completed", false)):
			return q
	for q in quests:
		if not bool(q.get("completed", false)):
			tracked_quest_id = str(q["id"])
			return q
	return {}


func set_tracked_quest(quest_id: String) -> bool:
	var q := get_quest(quest_id)
	if q.is_empty():
		return false
	tracked_quest_id = quest_id
	quests_changed.emit()
	return true


func get_objective_summary(q: Dictionary) -> String:
	if q.is_empty():
		return ""
	if bool(q.get("completed", false)):
		return "Completed"
	var objs: Array = q.get("objectives", [])
	for obj_v in objs:
		var obj: Dictionary = obj_v
		var cur := int(obj.get("current", 0))
		var tgt := int(obj.get("target", 1))
		if cur < tgt:
			return "%s: %d/%d" % [str(obj.get("label", "")), cur, tgt]
	return "Completed"


func get_hud_tracker_data() -> Dictionary:
	var q := get_tracked_quest()
	if q.is_empty():
		return {"visible": false, "title": "", "objective": ""}
	return {
		"visible": true,
		"quest_id": str(q["id"]),
		"title": str(q["title"]),
		"objective": get_objective_summary(q),
	}


func on_enemy_defeated(enemy: Node) -> void:
	if enemy == null:
		return
	var is_dummy := ("is_sparring_ai" in enemy and not bool(enemy.get("is_sparring_ai")))
	if is_dummy:
		return
	_increment_objective("proving_grounds", "kill_foes", 1)


func on_boss_defeated(_boss: Node) -> void:
	_increment_objective("shattered_colossus", "slay_golem", 1)
	_increment_objective("proving_grounds", "kill_foes", 1)
	on_world_event("wakeshore_shard_golem_defeated")


func on_npc_talked(npc_name: String) -> void:
	var low := npc_name.to_lower()
	if "claude" in low:
		_increment_objective("communion_of_ash", "talk_claude", 1)
	if "old man" in low or "halvard" in low or "keeper" in low or "shepherd" in low:
		_increment_objective("wakeshore_main", "meet_keeper", 1)


func on_shrine_rested() -> void:
	_increment_objective("communion_of_ash", "rest_shrine", 1)


func _increment_objective(quest_id: String, obj_id: String, amount: int) -> void:
	var q := get_quest(quest_id)
	if q.is_empty() or bool(q.get("completed", false)):
		return
	var changed := false
	var all_done := true
	var objs: Array = q.get("objectives", [])
	for obj_v in objs:
		var obj: Dictionary = obj_v
		var cur := int(obj.get("current", 0))
		var tgt := int(obj.get("target", 1))
		if str(obj.get("id", "")) == obj_id and cur < tgt:
			cur = mini(tgt, cur + amount)
			obj["current"] = cur
			changed = true
		if cur < tgt:
			all_done = false

	if not changed:
		return

	if all_done:
		q["completed"] = true
		var fid := str(q.get("faction_id", ""))
		var fav_amt := int(q.get("favor_reward", 0))
		var shards := int(q.get("shards_reward", 0))
		var coins_amt := int(q.get("coins_reward", 0))
		var fac_label := ""
		if _factions != null and not fid.is_empty() and fav_amt > 0:
			_factions.add_favor(fid, fav_amt)
			var fdef := _factions.get_faction_def(fid)
			fac_label = "+%d %s" % [fav_amt, str(fdef.get("name", fid))]
		if _player != null and is_instance_valid(_player) and _player.has_method("grant_currency"):
			_player.grant_currency(shards, coins_amt)
		var reward_summary := "◆+%d  ●+%d%s" % [shards, coins_amt, ("  ·  " + fac_label if not fac_label.is_empty() else "")]
		if tracked_quest_id == quest_id:
			tracked_quest_id = ""
			get_tracked_quest() # Auto-advance HUD tracker to next active quest!
		quest_completed.emit(quest_id, str(q.get("title", quest_id)), reward_summary)

	quests_changed.emit()
