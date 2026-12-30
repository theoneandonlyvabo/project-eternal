class_name GuideDogNPC
extends CharacterBody3D

# Old Man Halvard's Conjured Anatolian Kangal Guide Dog — GRIM (Area 2 Lakeside -> Area 3 Village Escort).
# Flow:
#   1. Waits outside Spawn Cave at Lakeside; exiting the cave immediately cuts to symbol dialogue ("?" -> "!!!") with Grim!
#   2. Eterna responds with "Huh?" / "..." -> Mission updates to Follow Grim through the Lakeside forest.
#   3. Trots naturally along wooded forest trails toward Central Wakeshore Village, waiting if Eterna falls behind.
#   4. Halts nervously when natural single-category mob packs prowl the woods ahead (2 natural encounters) until safe!
#   5. Arrives directly beside the player's FIRST Soul Shrine in Central Wakeshore Village!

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
var _pending_instant_cam_cut: bool = false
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
	_alert_mark.position = Vector3(0.0, 1.32, 0.0)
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
		return "Approach Grim"
	if state == "cowering":
		return "Reassure Grim"
	return "Pet Grim"


func get_interact_range() -> float:
	return 3.0


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.72, 0.0)


func get_dialogue_camera_pose() -> Dictionary:
	# Clean medium-wide 3/4 portrait shot on Eterna's side (never too zoomed in, never clipping into hills/rocks,
	# and framing Grim + his "?"/"!!!" cue comfortably ABOVE the bottom DialogueUI box!).
	var instant_cut := _pending_instant_cam_cut
	_pending_instant_cam_cut = false

	var approach := Vector3.ZERO
	if _player_ref != null and is_instance_valid(_player_ref):
		approach = _player_ref.global_position - global_position
		approach.y = 0.0
	if approach.length_squared() < 0.04:
		var fy := _visual.rotation.y if _visual else 0.0
		approach = Vector3(sin(fy), 0.0, cos(fy))
	approach = approach.normalized()

	var look_at := global_position + Vector3(0.0, 0.48, 0.0)
	var desired_dist := 2.75
	var desired_height := 1.16
	var space := get_world_3d().direct_space_state if get_world_3d() else null
	var exclude: Array[RID] = [get_rid()]
	if _player_ref is CollisionObject3D:
		exclude.append((_player_ref as CollisionObject3D).get_rid())

	var best_pos := global_position + approach * desired_dist + Vector3(0.0, desired_height, 0.0)
	var best_clearance := -1.0
	for yaw_deg: float in [22.0, -22.0, 0.0]:
		var dir := approach.rotated(Vector3.UP, deg_to_rad(yaw_deg)).normalized()
		var cand := global_position + dir * desired_dist + Vector3(0.0, desired_height, 0.0)
		if world_ref != null and world_ref.has_method("get_faceted_terrain_height"):
			var terr_y := float(world_ref.call("get_faceted_terrain_height", cand.x, cand.z))
			cand.y = maxf(cand.y, terr_y + 0.78)
		var clearance := desired_dist
		if space != null:
			var q := PhysicsRayQueryParameters3D.create(look_at, cand, 1, exclude)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				var hp: Vector3 = hit["position"] as Vector3
				clearance = maxf(0.0, look_at.distance_to(hp) - 0.34)
				cand = look_at + (cand - look_at).normalized() * maxf(1.85, clearance)
				if world_ref != null and world_ref.has_method("get_faceted_terrain_height"):
					var terr_y2 := float(world_ref.call("get_faceted_terrain_height", cand.x, cand.z))
					cand.y = maxf(cand.y, terr_y2 + 0.72)
		if clearance > best_clearance:
			best_clearance = clearance
			best_pos = cand
		if clearance >= desired_dist - 0.05:
			break

	return {
		"pos": best_pos,
		"look_at": look_at,
		"fov": 48.0,
		"instant_cut": instant_cut,
	}


func interact(actor: Node3D) -> void:
	if actor == null:
		return
	_player_ref = actor
	var to_a := actor.global_position - global_position
	to_a.y = 0.0
	if to_a.length_squared() > 0.01 and _visual:
		_visual.rotation.y = atan2(to_a.x, to_a.z)

	if state == "sleeping" or state == "waking":
		_trigger_dog_encounter_dialogue(actor)
		return
	if state == "cowering":
		if actor.has_signal("banner_requested"):
			actor.banner_requested.emit("GRIM WHIMPERS AT THE CREATURES IN THE WOODS  ·  CLEAR THE PATH!", Color(0.96, 0.76, 0.44), 80)
		return
	if actor.has_signal("banner_requested"):
		actor.banner_requested.emit("GRIM WAGS HIS CURLED TAIL QUIETLY.", Color(0.86, 0.94, 0.76), 65)


func trigger_surface_cut_dialogue(actor: Node3D) -> void:
	# Clean instant cut to Grim's silent symbol dialogue under the Spawn Cave fade-in (zero underground camera fly-in!)
	if actor == null or WorldStateBankRef.has_world_event("wakeshore_dog_met"):
		return
	_player_ref = actor
	if _sleep_frozen:
		set_sleep_frozen(false)
	var to_p := actor.global_position - global_position
	to_p.y = 0.0
	if to_p.length_squared() > 0.01 and _visual:
		_visual.rotation.y = atan2(to_p.x, to_p.z)
	# Snap Grim cleanly into alert curious head-tilt pose so he never pops up mid-fade!
	KangalMeshRef.animate_rig(_rig, "confused", 0.0, 1.0)
	_pending_instant_cam_cut = true
	_trigger_dog_encounter_dialogue(actor)


func _trigger_dog_encounter_dialogue(actor: Node3D) -> void:
	_auto_greet_triggered = true
	state = "waking"
	if _alert_mark:
		_alert_mark.text = "?"
	if actor != null and actor.has_method("start_dedicated_dialogue"):
		var tree := {
			"start": {
				"text": "?",
				"choices": [
					{"label": "Huh?", "next": "alert"},
					{"label": "...", "next": "alert"},
				],
			},
			"alert": {
				"text": "!!!",
				"choices": [
					{"label": "Follow the dog.", "next": "", "action": "dog_begin_escort"},
					{"label": "...", "next": "", "action": "dog_begin_escort"},
				],
			},
		}
		actor.start_dedicated_dialogue(self, "Grim", tree)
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

	# 1. Sleeping outside Awakening Cave -> auto-wake cleanly when Eterna approaches within 4.0m!
	if state == "sleeping":
		KangalMeshRef.animate_rig(_rig, "sleeping", _phase, delta)
		if _player_ref != null and not _auto_greet_triggered and _player_ref.global_position.y > -20.0:
			var dist := Vector2(_player_ref.global_position.x - global_position.x, _player_ref.global_position.z - global_position.z).length()
			var dy := absf(_player_ref.global_position.y - global_position.y)
			if dist <= 4.0 and dy <= 2.2:
				var to_p := _player_ref.global_position - global_position
				if _visual and to_p.length_squared() > 0.01:
					_visual.rotation.y = atan2(to_p.x, to_p.z)
				_trigger_dog_encounter_dialogue(_player_ref)
		return

	if state == "waking":
		if _visual and _player_ref != null and is_instance_valid(_player_ref):
			var to_p := _player_ref.global_position - global_position
			to_p.y = 0.0
			if to_p.length_squared() > 0.01:
				_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(to_p.x, to_p.z), clampf(6.0 * delta, 0.0, 1.0))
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
				_player_ref.banner_requested.emit("THE WOODED PATH IS CLEAR  ·  FOLLOW GRIM TOWARD THE VILLAGE!", Color(0.76, 0.96, 0.72), 90)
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
							_player_ref.banner_requested.emit("GRIM HALTS  ·  CREATURES PROWL THE WOODS AHEAD", Color(0.96, 0.76, 0.46), 110)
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
