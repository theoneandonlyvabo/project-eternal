@tool
extends Node3D
class_name ShortcutDropLadder

# Reusable @tool Kick-Down Shortcut Ladder (inspired by God's Tears StateObjectDropLadder).
# Origin (0, 0, 0) sits at the TOP LEDGE edge; local +Z faces OUTWARD into open air (where ladder hangs),
# and local -Z sits ON the upper platform ledge.
#   - Resizable live in editor via segment_count & segment_height (auto-rebuilds PSX wood+iron rungs & bounds).
#   - Starts coiled/folded at the top until kicked down from the upper ledge; unrolls smoothly at 30 TPS.
#   - Persists dropped state permanently inside WorldStateBank (when state_key is non-empty).
#   - Pragmatic scope climbing: once dropped, interacting from top or bottom smoothly glides the player
#     up/down the ladder rail onto the opposite ledge (zero fragile IK dependency, 100% 30 TPS deterministic).

signal ladder_dropped(actor: Node3D)
signal climb_started(actor: Node3D, going_up: bool)
signal climb_finished(actor: Node3D, going_up: bool)

const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")
const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")

@export var state_key: String = "" # Persistent key in WorldStateBank (e.g. "wakeshore_abbey_ladder_01")
@export var ladder_label: String = "Shortcut Ladder"
@export_range(2, 20, 1) var segment_count: int = 5:
	set(v):
		segment_count = clampi(v, 2, 20)
		_rebuild()
@export_range(0.5, 2.0, 0.05) var segment_height: float = 1.0:
	set(v):
		segment_height = clampf(v, 0.5, 2.0)
		_rebuild()
@export_range(0.45, 1.4, 0.05) var ladder_width: float = 0.76:
	set(v):
		ladder_width = clampf(v, 0.45, 1.4)
		_rebuild()
@export var start_dropped: bool = false:
	set(v):
		start_dropped = v
		if Engine.is_editor_hint():
			_rebuild()
@export var drop_duration_ticks: int = 42 # 1.4s @ 30 TPS
@export var climb_speed_mps: float = 3.4
@export var interact_range: float = 2.6
@export var wood_tint: Color = Color(0.56, 0.44, 0.30):
	set(v):
		wood_tint = v
		_rebuild()

var is_dropped: bool = false
var _is_dropping: bool = false
var _drop_tick: int = 0
var _segments: Array[Node3D] = []
var _coil_bundle: Node3D = null
var _anchor_pos_top: Vector3 = Vector3(0.0, 0.0, -0.75)
var _anchor_pos_bottom: Vector3 = Vector3(0.0, -5.0, 0.72)

# Active simple 30 TPS climb transfer state
var _climbing_actor: Node3D = null
var _climb_going_up: bool = true
var _climb_start_world: Vector3 = Vector3.ZERO
var _climb_mid_world: Vector3 = Vector3.ZERO
var _climb_end_world: Vector3 = Vector3.ZERO
var _climb_tick: int = 0
var _climb_total_ticks: int = 30
var _last_queried_actor: Node3D = null


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		process_physics_priority = 50 # Run after CharacterBody3D gravity/move_and_slide for smooth zero-jitter climb
	is_dropped = start_dropped
	if not Engine.is_editor_hint() and not state_key.is_empty() and WorldStateBankRef.is_object_activated(state_key):
		is_dropped = true
	_rebuild()
	if is_dropped:
		_apply_drop_progress(1.0)
	else:
		_apply_drop_progress(0.0)


func get_total_height() -> float:
	return float(segment_count) * segment_height


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var old := get_node_or_null("_LadderAssembly")
	if old:
		remove_child(old)
		old.queue_free()
	_segments.clear()

	var root := Node3D.new()
	root.name = "_LadderAssembly"
	add_child(root)

	var total_h := get_total_height()
	_anchor_pos_top = Vector3(0.0, 0.05, -0.82)
	_anchor_pos_bottom = Vector3(0.0, -total_h + 0.05, 0.78)

	var wood_mat := PsxTexturePalette.make_psx_material(wood_tint, "wood_planks", 0.55)
	var iron_mat := PsxTexturePalette.make_psx_material(Color(0.26, 0.28, 0.30), "psx_riveted_iron", 0.58)

	# Top iron anchor bracket bolted into the stone ledge
	var bracket := StaticBody3D.new()
	bracket.name = "TopBracket"
	root.add_child(bracket)
	var b_mesh := MeshInstance3D.new()
	var b_box := BoxMesh.new()
	b_box.size = Vector3(ladder_width + 0.24, 0.14, 0.36)
	b_mesh.mesh = b_box
	b_mesh.material_override = iron_mat
	b_mesh.position = Vector3(0.0, 0.07, -0.02)
	b_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bracket.add_child(b_mesh)
	var b_col := CollisionShape3D.new()
	var b_sh := BoxShape3D.new()
	b_sh.size = b_box.size
	b_col.shape = b_sh
	b_col.position = b_mesh.position
	bracket.add_child(b_col)

	# Visual coiled ladder bundle sitting at top ledge before being kicked down
	_coil_bundle = Node3D.new()
	_coil_bundle.name = "CoiledBundle"
	_coil_bundle.position = Vector3(0.0, 0.22, -0.14)
	root.add_child(_coil_bundle)
	var c_mi := MeshInstance3D.new()
	var c_bm := BoxMesh.new()
	c_bm.size = Vector3(ladder_width + 0.08, 0.30, 0.34)
	c_mi.mesh = c_bm
	c_mi.material_override = wood_mat
	c_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_coil_bundle.add_child(c_mi)
	var strap_mi := MeshInstance3D.new()
	var s_bm := BoxMesh.new()
	s_bm.size = Vector3(0.14, 0.33, 0.37)
	strap_mi.mesh = s_bm
	strap_mi.material_override = iron_mat
	strap_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_coil_bundle.add_child(strap_mi)

	# Modular ladder segments (2 vertical side rails + 3 horizontal rungs per segment)
	var half_w := ladder_width * 0.5
	for i in range(segment_count):
		var seg := Node3D.new()
		seg.name = "Segment_%02d" % i
		root.add_child(seg)

		for sx in [-half_w, half_w]:
			var rail := MeshInstance3D.new()
			var r_bm := BoxMesh.new()
			r_bm.size = Vector3(0.12, segment_height, 0.13)
			rail.mesh = r_bm
			rail.material_override = wood_mat
			rail.position = Vector3(sx, -segment_height * 0.5, 0.12)
			rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			seg.add_child(rail)

		var rungs := 3
		for r in range(rungs):
			var frac := (float(r) + 0.5) / float(rungs)
			var rung := MeshInstance3D.new()
			var rg_bm := BoxMesh.new()
			rg_bm.size = Vector3(ladder_width - 0.06, 0.095, 0.095)
			rung.mesh = rg_bm
			rung.material_override = iron_mat if (r == 0 and i == 0) else wood_mat
			rung.position = Vector3(0.0, -frac * segment_height, 0.12)
			rung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			seg.add_child(rung)

		_segments.append(seg)

	var preview_progress := 1.0 if (is_dropped or (Engine.is_editor_hint() and start_dropped)) else (0.15 if Engine.is_editor_hint() else 0.0)
	_apply_drop_progress(preview_progress)


func _apply_drop_progress(p: float) -> void:
	var clamped := clampf(p, 0.0, 1.0)
	if _coil_bundle:
		_coil_bundle.visible = clamped < 0.92
		_coil_bundle.scale = Vector3(1.0, maxf(0.15, 1.0 - clamped * 0.85), maxf(0.15, 1.0 - clamped * 0.85))
	var seg_cnt := maxi(1, _segments.size())
	for i in range(_segments.size()):
		var seg := _segments[i]
		var target_y := -float(i) * segment_height
		var seg_start := float(i) / float(seg_cnt) * 0.70
		var seg_end := seg_start + 0.30
		var local_t := clampf((clamped - seg_start) / maxf(0.001, seg_end - seg_start), 0.0, 1.0)
		var ease_t := local_t * local_t * (3.0 - 2.0 * local_t)
		seg.visible = clamped > 0.01
		seg.position = Vector3(0.0, lerpf(0.0, target_y, ease_t), 0.0)
		seg.scale = Vector3(1.0, maxf(0.05, ease_t), 1.0)


func _is_actor_near_top(actor: Node3D) -> bool:
	if actor == null:
		return true
	var local_p := to_local(actor.global_position)
	return local_p.y >= -get_total_height() * 0.45


func can_interact(actor: Node3D) -> bool:
	_last_queried_actor = actor
	if _is_dropping or _climbing_actor != null:
		return false
	if not is_dropped:
		# Before dropping, can only be kicked down from the TOP ledge (never pulled from far below!)
		return _is_actor_near_top(actor)
	return true


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	if not is_dropped:
		return to_global(Vector3(0.0, 0.65, -0.10))
	if _last_queried_actor != null and is_instance_valid(_last_queried_actor):
		if _is_actor_near_top(_last_queried_actor):
			return to_global(Vector3(0.0, 0.55, -0.10))
		return to_global(Vector3(0.0, -get_total_height() + 0.95, 0.35))
	return to_global(Vector3(0.0, 0.55, -0.10))


func get_interact_prompt() -> String:
	if not is_dropped:
		return "Kick Down " + ladder_label
	if _last_queried_actor != null and is_instance_valid(_last_queried_actor):
		return "Climb Down " + ladder_label if _is_actor_near_top(_last_queried_actor) else "Climb Up " + ladder_label
	return "Climb " + ladder_label


func interact(actor: Node3D) -> void:
	if _is_dropping or _climbing_actor != null:
		return
	if not is_dropped:
		if not _is_actor_near_top(actor):
			if actor and actor.has_method("show_banner"):
				actor.show_banner("LADDER COILED ABOVE", Color(0.86, 0.72, 0.50), 48)
			return
		drop_ladder(actor)
		return
	if actor != null:
		start_climb(actor)


func drop_ladder(actor: Node3D = null, instant: bool = false) -> void:
	if is_dropped:
		return
	is_dropped = true
	if not state_key.is_empty():
		WorldStateBankRef.set_object_state(state_key, true)
	if instant or drop_duration_ticks <= 0:
		_is_dropping = false
		_apply_drop_progress(1.0)
	else:
		_is_dropping = true
		_drop_tick = 0
	if actor and actor.has_method("show_banner"):
		actor.show_banner("SHORTCUT UNLOCKED", Color(0.46, 0.96, 0.72), 60)
	HitboxDebug.log("WORLD", "ShortcutDropLadder dropped: %s (key=%s)" % [ladder_label, state_key])
	ladder_dropped.emit(actor)


func start_climb(actor: Node3D) -> void:
	if not is_dropped or _is_dropping or actor == null:
		return
	var from_top := _is_actor_near_top(actor)
	_climb_going_up = not from_top
	_climbing_actor = actor
	_climb_start_world = actor.global_position
	var rail_top := to_global(Vector3(0.0, -0.10, 0.58))
	var rail_bottom := to_global(Vector3(0.0, -get_total_height() + 0.08, 0.58))
	if _climb_going_up:
		_climb_mid_world = rail_top
		_climb_end_world = to_global(_anchor_pos_top)
	else:
		_climb_mid_world = rail_bottom
		_climb_end_world = to_global(_anchor_pos_bottom)

	var total_dist := _climb_start_world.distance_to(_climb_mid_world) + _climb_mid_world.distance_to(_climb_end_world)
	_climb_total_ticks = maxi(15, int(ceilf((total_dist / maxf(1.0, climb_speed_mps)) * 30.0)))
	_climb_tick = 0
	if actor is CharacterBody3D:
		(actor as CharacterBody3D).velocity = Vector3.ZERO
	climb_started.emit(actor, _climb_going_up)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _is_dropping:
		_drop_tick += 1
		var p := clampf(float(_drop_tick) / float(maxi(1, drop_duration_ticks)), 0.0, 1.0)
		_apply_drop_progress(p)
		if _drop_tick >= drop_duration_ticks:
			_is_dropping = false
			_apply_drop_progress(1.0)

	if _climbing_actor != null:
		if not is_instance_valid(_climbing_actor):
			_climbing_actor = null
			return
		_climb_tick += 1
		var t := clampf(float(_climb_tick) / float(maxi(1, _climb_total_ticks)), 0.0, 1.0)
		var pos: Vector3
		# First 82% climbs vertically along ladder rail; final 18% steps cleanly onto destination ledge
		if t < 0.82:
			var sub := t / 0.82
			pos = _climb_start_world.lerp(_climb_mid_world, sub)
		else:
			var sub := (t - 0.82) / 0.18
			pos = _climb_mid_world.lerp(_climb_end_world, sub)
		_climbing_actor.global_position = pos
		if _climbing_actor is CharacterBody3D:
			(_climbing_actor as CharacterBody3D).velocity = Vector3.ZERO
		if _climb_tick >= _climb_total_ticks:
			var done_actor := _climbing_actor
			var was_up := _climb_going_up
			_climbing_actor = null
			climb_finished.emit(done_actor, was_up)
