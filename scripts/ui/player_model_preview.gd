extends SubViewportContainer
class_name PlayerModelPreview

# Live 3D Player Model Preview for InventoryUI (Wireframe 1 center paperdoll viewport).
# Renders Eterna inside an isolated World3D with real-time 3D PSX armor pieces
# (Headgear, Chestpiece, Legging, Footwear) and currently equipped Armament weapon.
# Talismans are inventory-only and NEVER rendered physically.
# Supports mouse drag horizontal rotation to inspect armor from any angle.

const ETERNA_GLB: PackedScene = preload("res://assets/models/characters/player_eterna.glb")
const UAL_LIB: AnimationLibrary = preload("res://assets/animations/ual_standard.res")
const MELEE_LIB: AnimationLibrary = preload("res://assets/animations/melee_lib.res")
const BODY_ALBEDO: Texture2D = preload("res://assets/models/characters/player_eterna_albedo.png")
const ArmorVisuals := preload("res://scripts/player/player_armor_visuals.gd")
const WeaponBuilder := preload("res://scripts/weapons/weapon_mesh_builder.gd")

var _viewport: SubViewport = null
var _stage_root: Node3D = null
var _turntable: Node3D = null
var _model_inst: Node3D = null
var _skeleton: Skeleton3D = null
var _hand_pivot: Marker3D = null
var _weapon_node: Node3D = null
var _anim_player: AnimationPlayer = null

var _equipped_sig: String = ""
var _dragging: bool = false
var _yaw: float = 0.14
var _initialized: bool = false


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_HSIZE
	_ensure_rig()


func _ensure_rig() -> void:
	if _initialized:
		return
	_initialized = true

	_viewport = SubViewport.new()
	_viewport.name = "PreviewViewport"
	_viewport.own_world_3d = true
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_viewport.msaa_3d = Viewport.MSAA_DISABLED
	add_child(_viewport)

	_stage_root = Node3D.new()
	_stage_root.name = "PreviewStage"
	_viewport.add_child(_stage_root)

	# Dark-fantasy charcoal studio lighting (warm antique key + cool slate rim)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.068, 0.064, 0.059, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.72, 0.66, 1.0)
	env.ambient_light_energy = 1.05
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_stage_root.add_child(we)

	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color(1.0, 0.93, 0.80, 1.0)
	key_light.light_energy = 2.15
	key_light.rotation_degrees = Vector3(-26.0, 30.0, 0.0)
	key_light.shadow_enabled = false
	_stage_root.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.light_color = Color(0.64, 0.78, 0.82, 1.0)
	rim_light.light_energy = 0.95
	rim_light.rotation_degrees = Vector3(-16.0, -148.0, 0.0)
	rim_light.shadow_enabled = false
	_stage_root.add_child(rim_light)

	# Subtle stone pedestal plinth beneath Eterna's boots
	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.52
	pm.bottom_radius = 0.58
	pm.height = 0.08
	pm.radial_segments = 12
	plinth.mesh = pm
	plinth.position = Vector3(0.0, -0.04, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.14, 0.13, 0.118, 1.0)
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	pmat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	plinth.material_override = pmat
	_stage_root.add_child(plinth)

	# Camera framed full-body head-to-boots seated comfortably above the bottom Path badge
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0.0, 0.92, 3.65)
	_stage_root.add_child(cam)
	cam.look_at(Vector3(0.0, 0.78, 0.0), Vector3.UP)
	cam.current = true

	_turntable = Node3D.new()
	_turntable.name = "Turntable"
	_turntable.rotation.y = _yaw
	_stage_root.add_child(_turntable)

	if ETERNA_GLB != null:
		_model_inst = ETERNA_GLB.instantiate() as Node3D
		_model_inst.name = "PreviewEternaModel"
		_turntable.add_child(_model_inst)
		_apply_base_body_material(_model_inst)
		_skeleton = _model_inst.find_child("GeneralSkeleton", true, false) as Skeleton3D
		if _skeleton != null:
			var rh := BoneAttachment3D.new()
			rh.name = "RightHandSocket"
			rh.bone_name = "RightHand"
			rh.bone_idx = _skeleton.find_bone("RightHand")
			_skeleton.add_child(rh)
			_hand_pivot = Marker3D.new()
			_hand_pivot.name = "HandPivot"
			_hand_pivot.transform = Transform3D(
				Vector3(-4.37114e-08, 0.0, -1.0),
				Vector3(1.0, -4.37114e-08, -4.37114e-08),
				Vector3(-4.37114e-08, -1.0, 1.91069e-15),
				Vector3(0.0, 0.085, 0.025)
			)
			rh.add_child(_hand_pivot)
		_anim_player = AnimationPlayer.new()
		_anim_player.name = "PreviewAnimPlayer"
		_model_inst.add_child(_anim_player)
		if UAL_LIB != null:
			_anim_player.add_animation_library(&"UAL", UAL_LIB)
		if MELEE_LIB != null:
			_anim_player.add_animation_library(&"MeleeLib", MELEE_LIB)
		if _anim_player.has_animation(&"UAL/Idle"):
			_anim_player.play(&"UAL/Idle")
			_anim_player.speed_scale = 0.72


func _apply_base_body_material(root_node: Node3D) -> void:
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_texture = BODY_ALBEDO
	body_mat.albedo_color = Color.WHITE
	body_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	body_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	body_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	body_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	body_mat.metallic = 0.0
	body_mat.roughness = 1.0
	for ch in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi != null and mi.mesh != null and mi.skin != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				mi.set_surface_override_material(s_idx, body_mat)


func sync_equipment(inv: InventorySystem) -> void:
	_ensure_rig()
	if inv == null or _skeleton == null:
		return
	var head_id := str(inv.equipped.get("head", ""))
	var chest_id := str(inv.equipped.get("chest", ""))
	var legs_id := str(inv.equipped.get("legs", ""))
	var feet_id := str(inv.equipped.get("feet", ""))
	var main_id := str(inv.equipped.get("main_hand", ""))
	var sig := "%s|%s|%s|%s|%s" % [head_id, chest_id, legs_id, feet_id, main_id]
	if sig == _equipped_sig:
		return
	_equipped_sig = sig

	# Apply live 3D PSX armor pieces (Headgear, Chestpiece, Legging, Footwear) — Talismans stay inventory-only!
	ArmorVisuals.apply_equipped_armor(_skeleton, inv.equipped)

	# Mount currently equipped Armament in Eterna's right hand
	if _weapon_node != null and is_instance_valid(_weapon_node):
		_weapon_node.queue_free()
		_weapon_node = null
	if not main_id.is_empty() and _hand_pivot != null:
		_weapon_node = WeaponBuilder.build_weapon_node(main_id)
		if _weapon_node != null:
			_weapon_node.name = "PreviewWeapon_" + main_id
			_hand_pivot.add_child(_weapon_node)

	# Match idle pose cleanly to equipped Armament grip so weapons are displayed heroically!
	if _anim_player != null:
		var idle_clip := &"UAL/Idle"
		if not main_id.is_empty():
			if InventorySystem.is_weapon_two_handed(main_id) and _anim_player.has_animation(&"MeleeLib/HeavyIdle"):
				idle_clip = &"MeleeLib/HeavyIdle"
			elif _anim_player.has_animation(&"MeleeLib/LightIdle"):
				idle_clip = &"MeleeLib/LightIdle"
		if _anim_player.has_animation(idle_clip) and _anim_player.current_animation != idle_clip:
			_anim_player.play(idle_clip)
			_anim_player.speed_scale = 0.72


func get_preview_armor_mesh_count(slot: String = "") -> int:
	return ArmorVisuals.get_active_armor_mesh_count(_skeleton, slot)


func has_preview_weapon() -> bool:
	return _weapon_node != null and is_instance_valid(_weapon_node)


func set_preview_active(active: bool) -> void:
	if _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	if _anim_player != null:
		if active and _anim_player.has_animation(&"UAL/Idle") and not _anim_player.is_playing():
			_anim_player.play(&"UAL/Idle")
		elif not active and _anim_player.is_playing():
			_anim_player.pause()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_yaw += mm.relative.x * 0.012
		if _turntable != null:
			_turntable.rotation.y = _yaw
		accept_event()
