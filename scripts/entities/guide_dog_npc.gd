class_name GuideDogNPC
extends CharacterBody3D

# The Island Keeper's Projected Anatolian Kangal Guide Dog (Chapter 1 Wakeshore Escort).
# Flow:
#   1. Sleeps outside Awakening Cave at Lakeside Overlook.
#   2. Wakes up when Eterna approaches or interacts -> confused head-tilt -> silent dialogue ("!!!" / "...").
#   3. Runs east along the road toward Village D, waiting if Eterna falls behind.
#   4. Stops & cowers nervously in fear at Mini-Horde #1 and Mini-Horde #2 until all horde enemies are cleared!
#   5. Arrives beside Soul Shrine #2 in Village D & sits faithfully, prompting Eterna to kindle the shrine!

signal escort_started
signal horde_encounter_reached(horde_index: int)
signal arrived_at_village

const KangalMeshRef := preload("res://scripts/entities/kangal_dog_mesh.gd")
const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")

var world_ref: Node = null
var waypoints: Array[Vector2] = []
var horde_stops: Array[Dictionary] = [] # [{wp_idx: int, mobs: Array[Node], announced: bool}]

var state: String = "sleeping" # sleeping | waking | running | cowering | waiting
var _wp_index: int = 0
var _rig: Dictionary = {}
var _visual: Node3D = null
var _phase: float = 0.0
var _player_ref: Node3D = null
var _auto_greet_triggered: bool = false
var _alert_mark: Label3D = null
var _sleep_frozen: bool = false


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("npcs")

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 0.95
	col.shape = cap
	col.position = Vector3(0.0, 0.48, 0.0)
	add_child(col)

	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_rig = KangalMeshRef.build_rig(_visual, false)
	PsxBlobShadow.attach_to(self, 0.62)

	_alert_mark = Label3D.new()
	_alert_mark.text = ""
	_alert_mark.font_size = 44
	_alert_mark.pixel_size = 0.0085
	_alert_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert_mark.no_depth_test = true
	_alert_mark.position = Vector3(0.0, 1.48, 0.0)
	_alert_mark.modulate = Color(1.0, 0.90, 0.48, 1.0)
	add_child(_alert_mark)

	# Restore progress cleanly across reloads
	if WorldStateBankRef.has_world_event("wakeshore_dog_arrived_village"):
		state = "waiting"
		_auto_greet_triggered = true
		if not waypoints.is_empty():
			var last_wp := waypoints[waypoints.size() - 1]
			_snap_to_xz(last_wp)
	elif WorldStateBankRef.has_world_event("wakeshore_dog_met"):
		state = "running"
		_auto_greet_triggered = true


func set_sleep_frozen(frozen: bool) -> void:
	# Never sleep-freeze the active guide dog while escorting Eterna along the road!
	if state == "running" or state == "cowering":
		frozen = false
	_sleep_frozen = frozen
	visible = not frozen and not get_meta("permanently_vanished", false)
	process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT


func is_sleep_frozen() -> bool:
	return _sleep_frozen


func get_interact_prompt() -> String:
	if state == "sleeping":
		return "Approach Stray Kangal"
	if state == "cowering":
		return "Reassure Frightened Kangal"
	return "Pet Kangal"


func get_interact_range() -> float:
	return 3.0


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.72, 0.0)


func get_dialogue_camera_pose() -> Dictionary:
	var fy := _visual.rotation.y if _visual else 0.0
	var fwd := Vector3(sin(fy), 0.0, cos(fy)).normalized()
	return {
		"pos": global_position + fwd * 1.55 + Vector3(0.0, 0.95, 0.0),
		"look_at": global_position + Vector3(0.0, 0.74, 0.0),
	}


func interact(actor: Node3D) -> void:
	if actor == null:
		return
	var to_a := actor.global_position - global_position
	to_a.y = 0.0
	if to_a.length_squared() > 0.01 and _visual:
		_visual.rotation.y = atan2(to_a.x, to_a.z)

	if state == "sleeping" or state == "waking":
		_trigger_dog_encounter_dialogue(actor)
		return
	if state == "cowering":
		if actor.has_signal("banner_requested"):
			actor.banner_requested.emit("THE KANGAL WHIMPERS AT THE FOES AHEAD  ·  CLEAR THE ROAD!", Color(0.96, 0.76, 0.44), 80)
		return
	if actor.has_signal("banner_requested"):
		actor.banner_requested.emit("THE KANGAL WAGS ITS CURLED TAIL QUIETLY.", Color(0.86, 0.94, 0.76), 65)


func _trigger_dog_encounter_dialogue(actor: Node3D) -> void:
	_auto_greet_triggered = true
	state = "waking"
	if _alert_mark:
		_alert_mark.text = "!!!"
	if actor != null and actor.has_method("start_dedicated_dialogue"):
		var tree := {
			"start": {
				"text": "!!!",
				"choices": [
					{"label": "...", "next": "", "action": "dog_begin_escort"},
				],
			},
		}
		actor.start_dedicated_dialogue(self, "Stray Kangal", tree)
	else:
		begin_escort()


func begin_escort() -> void:
	if state == "running" or state == "waiting":
		return
	state = "running"
	_wp_index = 1 if waypoints.size() > 1 else 0
	if _alert_mark:
		_alert_mark.text = ""
	WorldStateBankRef.set_world_event("wakeshore_dog_met", 1)
	escort_started.emit()


func _snap_to_xz(xz: Vector2) -> void:
	var terrain_y := global_position.y
	if world_ref != null and world_ref.has_method("get_faceted_terrain_height"):
		terrain_y = float(world_ref.call("get_faceted_terrain_height", xz.x, xz.y))
	var y := terrain_y + 0.08
	# Cast down onto stone/rope bridge decks so the Kangal runs smoothly over bridges above rivers!
	var space := get_world_3d().direct_space_state if get_world_3d() else null
	if space != null:
		var top_y := maxf(terrain_y, global_position.y) + 8.0
		var q := PhysicsRayQueryParameters3D.create(Vector3(xz.x, top_y, xz.y), Vector3(xz.x, terrain_y - 2.0, xz.y), 1, [get_rid()])
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			y = maxf(y, float((hit["position"] as Vector3).y) + 0.06)
	global_position = Vector3(xz.x, y, xz.y)


func _has_living_mobs(mobs: Array) -> bool:
	for m in mobs:
		if m != null and is_instance_valid(m):
			if not (m.has_method("is_dead") and bool(m.call("is_dead"))):
				return true
	return false


func _physics_process(delta: float) -> void:
	if _sleep_frozen or get_meta("permanently_vanished", false):
		return
	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().root.find_child("Player", true, false) as Node3D

	_phase += delta * (9.5 if state == "running" else 2.6)

	# 1. Sleeping outside Awakening Cave -> auto-wake & start silent "!!!" dialogue when Eterna steps near!
	if state == "sleeping":
		KangalMeshRef.animate_rig(_rig, "sleeping", _phase, delta)
		if _player_ref != null and not _auto_greet_triggered and _player_ref.global_position.y > -20.0:
			var dist := Vector2(_player_ref.global_position.x - global_position.x, _player_ref.global_position.z - global_position.z).length()
			if dist <= 6.2:
				var to_p := _player_ref.global_position - global_position
				if _visual:
					_visual.rotation.y = atan2(to_p.x, to_p.z)
				_trigger_dog_encounter_dialogue(_player_ref)
		return

	if state == "waking":
		KangalMeshRef.animate_rig(_rig, "confused", _phase, delta)
		return

	# 2. Cowering in fear while an active road mini-horde is alive!
	if state == "cowering":
		var still_blocked := false
		for hs: Dictionary in horde_stops:
			if int(hs.get("wp_idx", -1)) == _wp_index:
				still_blocked = _has_living_mobs(hs.get("mobs", []))
				break
		if not still_blocked:
			state = "running"
			_wp_index += 1
			if _alert_mark:
				_alert_mark.text = ""
			if _player_ref != null and _player_ref.has_signal("banner_requested"):
				_player_ref.banner_requested.emit("THE ROAD IS CLEAR  ·  FOLLOW THE KANGAL EAST!", Color(0.76, 0.96, 0.72), 90)
		else:
			if _alert_mark:
				_alert_mark.text = "!"
			KangalMeshRef.animate_rig(_rig, "cowering", _phase, delta)
			return

	# 3. Running along road waypoints toward Village D (pauses patiently if player falls >16m behind!)
	if state == "running":
		if _wp_index >= waypoints.size():
			state = "waiting"
			if _alert_mark:
				_alert_mark.text = ""
			WorldStateBankRef.set_world_event("wakeshore_dog_arrived_village", 1)
			arrived_at_village.emit()
			return

		# Check if current waypoint is a Mini-Horde ambush stop with living enemies!
		var cur_wp := waypoints[_wp_index]
		var to_wp := cur_wp - Vector2(global_position.x, global_position.z)
		var dist_wp := to_wp.length()

		if dist_wp <= 2.4:
			for hi in range(horde_stops.size()):
				var hs: Dictionary = horde_stops[hi]
				if int(hs.get("wp_idx", -1)) == _wp_index and _has_living_mobs(hs.get("mobs", [])):
					state = "cowering"
					if not bool(hs.get("announced", false)):
						hs["announced"] = true
						horde_encounter_reached.emit(hi + 1)
						if _player_ref != null and _player_ref.has_signal("banner_requested"):
							_player_ref.banner_requested.emit("AMBUSH ON THE TRAIL  ·  CLEAR THE FOES SO THE KANGAL CAN PASS!", Color(0.98, 0.62, 0.36), 110)
					return
			_wp_index += 1
			if _wp_index >= waypoints.size():
				state = "waiting"
				WorldStateBankRef.set_world_event("wakeshore_dog_arrived_village", 1)
				arrived_at_village.emit()
			return

		# Wait & look back if Eterna fell behind (>16m) so the player never loses track of the dog!
		var dist_p := 0.0
		if _player_ref != null:
			dist_p = Vector2(_player_ref.global_position.x - global_position.x, _player_ref.global_position.z - global_position.z).length()
		if dist_p > 17.5:
			if _visual and _player_ref != null:
				var back_d := _player_ref.global_position - global_position
				_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(back_d.x, back_d.z), clampf(6.0 * delta, 0.0, 1.0))
			if _alert_mark:
				_alert_mark.text = "?"
			KangalMeshRef.animate_rig(_rig, "waiting", _phase, delta)
			return

		if _alert_mark:
			_alert_mark.text = ""
		var dir2 := to_wp / maxf(0.001, dist_wp)
		var spd := 5.6 if dist_p < 9.0 else 4.2
		var next_xz := Vector2(global_position.x, global_position.z) + dir2 * spd * delta
		_snap_to_xz(next_xz)
		if _visual:
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(dir2.x, dir2.y), clampf(10.0 * delta, 0.0, 1.0))
		KangalMeshRef.animate_rig(_rig, "running", _phase, delta)
		return

	# 4. Waiting faithfully beside Soul Shrine #2 in Village D
	if _visual and _player_ref != null:
		var look_p := _player_ref.global_position - global_position
		if look_p.length_squared() < 144.0 and look_p.length_squared() > 0.2:
			_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(look_p.x, look_p.z), clampf(4.0 * delta, 0.0, 1.0))
	KangalMeshRef.animate_rig(_rig, "waiting", _phase, delta)
