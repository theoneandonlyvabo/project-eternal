class_name DungeonBossFogGate
extends StaticBody3D

# Elden Ring / Dark Souls-style Interactive EMERALD-GREEN Boss Fog Wall!
# Mounted directly across the Boss Sanctum Doorway:
#   - Inactive while the Sanctum Door is still locked.
#   - Once unlocked, stepping through the doorway into the boss arena materializes the shimmering
#     emerald fog wall across the threshold, physically sealing exit until the boss falls OR player dies.
#   - On subsequent retry runs (after respawning at Pre-Boss Soul Shrine #3), the emerald fog stands
#     shimmering across the doorway: interact [E / Y] "Traverse Emerald Fog" to step into the arena!

signal fog_traversed(actor: Node3D)

@export var fog_width: float = 5.4
@export var fog_height: float = 5.2
@export var arena_enter_dir: Vector3 = Vector3(0.0, 0.0, -1.0) # World direction pointing INTO the boss arena
@export var interact_range: float = 3.4

var is_door_unlocked: bool = false
var is_fog_active: bool = false
var is_player_trapped_inside: bool = false
var is_boss_defeated: bool = false

var _fog_mesh_a: MeshInstance3D = null
var _fog_mesh_b: MeshInstance3D = null
var _fog_mat_a: StandardMaterial3D = null
var _fog_mat_b: StandardMaterial3D = null
var _fog_light: OmniLight3D = null
var _blocker_col: CollisionShape3D = null
var _trigger_area: Area3D = null
var _phase: float = 0.0
var _player_ref: Node3D = null


func build_visuals() -> void:
	_fog_mat_a = StandardMaterial3D.new()
	_fog_mat_a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fog_mat_a.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fog_mat_a.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fog_mat_a.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_fog_mat_a.albedo_color = Color(0.24, 0.96, 0.60, 0.62)

	_fog_mat_b = StandardMaterial3D.new()
	_fog_mat_b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fog_mat_b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fog_mat_b.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fog_mat_b.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_fog_mat_b.albedo_color = Color(0.48, 1.0, 0.74, 0.36)

	var qa := QuadMesh.new()
	qa.size = Vector2(fog_width, fog_height)
	_fog_mesh_a = MeshInstance3D.new()
	_fog_mesh_a.name = "EmeraldFogSheetA"
	_fog_mesh_a.mesh = qa
	_fog_mesh_a.material_override = _fog_mat_a
	_fog_mesh_a.position = Vector3(0.0, fog_height * 0.5, 0.0)
	_fog_mesh_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fog_mesh_a.visible = false
	add_child(_fog_mesh_a)

	var qb := QuadMesh.new()
	qb.size = Vector2(fog_width * 0.94, fog_height * 0.96)
	_fog_mesh_b = MeshInstance3D.new()
	_fog_mesh_b.name = "EmeraldFogSheetB"
	_fog_mesh_b.mesh = qb
	_fog_mesh_b.material_override = _fog_mat_b
	_fog_mesh_b.position = Vector3(0.0, fog_height * 0.5, 0.22)
	_fog_mesh_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fog_mesh_b.visible = false
	add_child(_fog_mesh_b)

	_fog_light = OmniLight3D.new()
	_fog_light.position = Vector3(0.0, fog_height * 0.45, 0.0)
	_fog_light.light_color = Color(0.32, 0.98, 0.66)
	_fog_light.light_energy = 2.4
	_fog_light.omni_range = 10.5
	_fog_light.shadow_enabled = false
	_fog_light.visible = false
	add_child(_fog_light)

	_blocker_col = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(fog_width + 0.4, fog_height, 0.55)
	_blocker_col.shape = bs
	_blocker_col.position = Vector3(0.0, fog_height * 0.5, 0.0)
	_blocker_col.disabled = true
	add_child(_blocker_col)

	# Auto-seal trigger just past the doorway (inside the arena side) for first-time walk-in!
	_trigger_area = Area3D.new()
	_trigger_area.name = "FirstEntrySealTrigger"
	add_child(_trigger_area)
	var tc := CollisionShape3D.new()
	var tbox := BoxShape3D.new()
	tbox.size = Vector3(fog_width + 0.8, fog_height, 2.2)
	tc.shape = tbox
	tc.position = Vector3(0.0, fog_height * 0.5, 0.0)
	_trigger_area.add_child(tc)


func _ready() -> void:
	add_to_group("interactable")
	if _trigger_area != null and not Engine.is_editor_hint():
		_trigger_area.position = global_transform.basis.inverse() * (arena_enter_dir.normalized() * 2.2)
		if not _trigger_area.body_entered.is_connected(_on_arena_crossed):
			_trigger_area.body_entered.connect(_on_arena_crossed)


func unlock_doorway() -> void:
	is_door_unlocked = true
	# Keep fog subtly visible or ready; once player crosses in (or interacts on retry), it seals hard!
	if not is_boss_defeated:
		_set_fog_state(true, false)


func on_boss_defeated() -> void:
	is_boss_defeated = true
	is_player_trapped_inside = false
	_set_fog_state(false, false)


func on_player_respawned() -> void:
	if is_boss_defeated:
		return
	is_player_trapped_inside = false
	if is_door_unlocked:
		_set_fog_state(true, true)


func _set_fog_state(visible_fog: bool, solid_blocker: bool) -> void:
	is_fog_active = visible_fog
	if _fog_mesh_a:
		_fog_mesh_a.visible = visible_fog
	if _fog_mesh_b:
		_fog_mesh_b.visible = visible_fog
	if _fog_light:
		_fog_light.visible = visible_fog
	if _blocker_col:
		_blocker_col.set_deferred("disabled", not solid_blocker)


func _on_arena_crossed(body: Node3D) -> void:
	if is_boss_defeated or not is_door_unlocked:
		return
	if body == null or (body.name != "Player" and not body.is_in_group("player")):
		return
	if not is_player_trapped_inside:
		is_player_trapped_inside = true
		_set_fog_state(true, true)
		if body.has_signal("banner_requested"):
			body.banner_requested.emit("EMERALD FOG SEALS THE WAY BEHIND YOU", Color(0.36, 0.98, 0.66), 85)
		fog_traversed.emit(body)


func _is_actor_outside(actor: Node3D) -> bool:
	if actor == null:
		return false
	var to_actor := actor.global_position - global_position
	to_actor.y = 0.0
	return to_actor.dot(arena_enter_dir.normalized()) <= 0.35


func can_interact(actor: Node3D) -> bool:
	if is_boss_defeated or not is_door_unlocked or not is_fog_active:
		return false
	if is_player_trapped_inside:
		return false
	return _is_actor_outside(actor)


func get_interact_prompt() -> String:
	return "Traverse Emerald Fog"


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.65, 0.0)


func interact(actor: Node3D) -> void:
	if not can_interact(actor):
		return
	# Step smoothly through the emerald fog gate into the boss arena and seal behind player!
	var step_dir := arena_enter_dir.normalized()
	actor.global_position = global_position + step_dir * 2.8 + Vector3(0.0, 0.15, 0.0)
	if actor is CharacterBody3D:
		(actor as CharacterBody3D).velocity = Vector3.ZERO
	is_player_trapped_inside = true
	_set_fog_state(true, true)
	if actor.has_signal("banner_requested"):
		actor.banner_requested.emit("TRAVERSED THE EMERALD FOG", Color(0.36, 0.98, 0.66), 75)
	fog_traversed.emit(actor)


func _physics_process(delta: float) -> void:
	if not is_fog_active or is_boss_defeated:
		return
	_phase += delta
	if _fog_mat_a:
		_fog_mat_a.albedo_color.a = 0.54 + 0.14 * sin(_phase * 2.4)
	if _fog_mat_b:
		_fog_mat_b.albedo_color.a = 0.30 + 0.12 * cos(_phase * 3.1 + 0.7)
	if _fog_mesh_b:
		_fog_mesh_b.position.x = sin(_phase * 1.4) * 0.18
	if _fog_light:
		_fog_light.light_energy = 2.1 + 0.55 * sin(_phase * 2.8)
	# Also verify first walk-in check cleanly even if physics overlap was skipped in tests
	if is_door_unlocked and not is_player_trapped_inside and not Engine.is_editor_hint():
		if _player_ref == null or not is_instance_valid(_player_ref):
			_player_ref = get_tree().root.find_child("Player", true, false) as Node3D
		if _player_ref != null:
			var rel := _player_ref.global_position - global_position
			var along := Vector3(rel.x, 0.0, rel.z).dot(arena_enter_dir.normalized())
			var side := (Vector3(rel.x, 0.0, rel.z) - arena_enter_dir.normalized() * along).length()
			if along > 1.8 and along < 6.0 and side < fog_width * 0.6 and absf(rel.y) < 3.5:
				_on_arena_crossed(_player_ref)
