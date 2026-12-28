extends RefCounted
class_name WorldStateBank

# Lightweight Persistent World-State Bank (inspired by Majora's Mask / God's Tears World Data
# & ETERNAFALL's QuestStateBank design in docs/Systems/Quest Journal.md).
# Stores ONLY serializable state data across region/scene reloads:
#   - World event flags/counters (e.g. "keeper_met": 1, "wakeshore_bridge_unsealed": true)
#   - Persisted interactive objects (WorldStateObject doors/gates/bridges, ShortcutDropLadder, UniversalItemPickup)
#   - Unlocked NPC dialogue topics ("island_keeper:catacombs_truth")
# Implemented statically so it works cleanly across all scenes without modifying project.godot autoloads.

static var _world_events: Dictionary = {}
static var _object_states: Dictionary = {}
static var _unlocked_topics: Dictionary = {}


static func clear_all() -> void:
	_world_events.clear()
	_object_states.clear()
	_unlocked_topics.clear()


# --- World Events ---

static func set_world_event(event_id: String, value: Variant = 1) -> void:
	if event_id.is_empty():
		return
	_world_events[event_id] = value


static func get_world_event(event_id: String, default_value: Variant = 0) -> Variant:
	if event_id.is_empty():
		return default_value
	return _world_events.get(event_id, default_value)


static func has_world_event(event_id: String) -> bool:
	if event_id.is_empty() or not _world_events.has(event_id):
		return false
	var v: Variant = _world_events[event_id]
	if v is bool:
		return v
	if v is int or v is float:
		return float(v) != 0.0
	if v is String:
		return not (v as String).is_empty()
	return v != null


# --- Persistent World Objects (Doors, Ladders, Bridges, Pickups, Levers) ---

static func set_object_state(state_key: String, state_data: Variant = true) -> void:
	if state_key.is_empty():
		return
	_object_states[state_key] = state_data


static func get_object_state(state_key: String, default_value: Variant = null) -> Variant:
	if state_key.is_empty():
		return default_value
	return _object_states.get(state_key, default_value)


static func is_object_activated(state_key: String) -> bool:
	if state_key.is_empty() or not _object_states.has(state_key):
		return false
	var v: Variant = _object_states[state_key]
	if v is Dictionary:
		return bool((v as Dictionary).get("activated", false))
	if v is bool:
		return v
	if v is int or v is float:
		return float(v) != 0.0
	return v != null


# --- Unlocked NPC Dialogue Topics ---

static func _topic_key(npc_key: String, topic_id: String) -> String:
	return "%s::%s" % [npc_key.strip_edges().to_lower(), topic_id.strip_edges().to_lower()]


static func unlock_npc_topic(npc_key: String, topic_id: String) -> void:
	if topic_id.is_empty():
		return
	_unlocked_topics[_topic_key(npc_key, topic_id)] = true


static func has_npc_topic(npc_key: String, topic_id: String) -> bool:
	if topic_id.is_empty():
		return true
	if _unlocked_topics.get(_topic_key(npc_key, topic_id), false):
		return true
	# Also allow bare topic key match when unlocked globally without an NPC prefix
	return bool(_unlocked_topics.get(_topic_key("", topic_id), false))


# --- Serialization Hooks (Save / Load Ready) ---

static func export_snapshot() -> Dictionary:
	return {
		"world_events": _world_events.duplicate(true),
		"object_states": _object_states.duplicate(true),
		"unlocked_topics": _unlocked_topics.duplicate(true),
	}


static func import_snapshot(data: Dictionary) -> void:
	clear_all()
	var ev: Variant = data.get("world_events", {})
	if ev is Dictionary:
		_world_events = (ev as Dictionary).duplicate(true)
	var objs: Variant = data.get("object_states", {})
	if objs is Dictionary:
		_object_states = (objs as Dictionary).duplicate(true)
	var topics: Variant = data.get("unlocked_topics", {})
	if topics is Dictionary:
		_unlocked_topics = (topics as Dictionary).duplicate(true)
