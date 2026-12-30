extends CharacterBody3D

const GAME_TPS: int = 30
const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")
const WeaponMeshBuilder := preload("res://scripts/weapons/weapon_mesh_builder.gd")
const SpellSystem := preload("res://scripts/weapons/spell_system.gd")
const PlayerAnimCtrlScript := preload("res://scripts/player/player_anim_controller.gd")
const TwoHandGripScript := preload("res://scripts/player/two_hand_grip_modifier.gd")
const PsxBloodBurstScript := preload("res://scripts/vfx/psx_blood_burst.gd")
const PsxTraversalDustScript := preload("res://scripts/vfx/psx_traversal_dust.gd")
const WeaponSlashTrailScript := preload("res://scripts/vfx/weapon_slash_trail.gd")
const SoulShrineUIScript := preload("res://scripts/ui/soul_shrine_ui.gd")
const BlacksmithUIScript := preload("res://scripts/ui/blacksmith_ui.gd")
const ShopUIScript := preload("res://scripts/ui/shop_ui.gd")
const PauseMenuUIScript := preload("res://scripts/ui/pause_menu_ui.gd")
const LootPopupUIScript := preload("res://scripts/ui/loot_popup_ui.gd")
const UniversalItemPickupScript := preload("res://scripts/world/universal_item_pickup.gd")
const PlayerArmorVisualsRef := preload("res://scripts/player/player_armor_visuals.gd")

signal roll_started
signal roll_iframes_ended
signal roll_finished
signal acuity_unleashed
signal acuity_ended
signal player_died
signal player_respawned
signal combat_state_changed(in_combat: bool)
signal health_changed(current_hp: float, max_hp_val: float, delta_amount: float)
signal stamina_changed(current_stamina: float, max_stamina_val: float, spent: bool)
signal arcane_changed(current_arcane: float, max_arcane_val: float, spent: bool)
signal acuity_changed(current_acuity: float, max_acuity_val: float, active: bool)
signal lock_target_changed(target: Node3D, cam: Camera3D)
signal banner_requested(text: String, tint: Color, duration_ticks: int)
signal boss_encounter_started(boss_name: String, subtitle: String, cur_hp: float, max_hp_val: float)
signal boss_health_updated(cur_hp: float, max_hp_val: float, delta_amount: float)
signal boss_encounter_ended
signal weapon_sheathe_changed(sheathed: bool, mount_type: String)
signal dialogue_action_requested(action_id: String, npc: Node3D)
signal dialogue_ended(npc: Node3D)
signal shrine_imbue_finished(shrine: Node3D)
signal spell_cast(spell_id: String)
signal spell_learned(spell_id: String)

@export_group("Vitals & Stamina")
@export var max_hp: float = 100.0
@export var max_stamina: float = 120.0
@export var max_arcane: float = 80.0
@export var max_guard_posture: float = 120.0
@export var max_acuity: float = 100.0
@export var arcane_passive_regen: float = 1.6
@export var stamina_regen_rate: float = 44.0
@export var stamina_guard_regen_mult: float = 0.40
@export var stamina_regen_delay_ticks: int = 14 # 0.47s snappy recovery delay
@export var stamina_exhausted_delay_ticks: int = 24 # 0.80s gentle recovery after empty
@export var stamina_sprint_cost_per_sec: float = 10.0 # Only drains In Combat (free exploration!)
@export var stamina_roll_cost: float = 12.0
@export var stamina_parry_cost: float = 6.0
@export var stamina_guard_block_cost: float = 18.0
@export var stamina_unarmed_light_cost: float = 7.0
@export var stamina_unarmed_heavy_cost: float = 11.0
@export var stamina_1h_light_cost: float = 9.0
@export var stamina_1h_heavy_cost: float = 14.0
@export var stamina_2h_light_cost: float = 12.0
@export var stamina_2h_heavy_cost: float = 18.0
@export var stamina_colossal_light_cost: float = 18.0
@export var stamina_colossal_heavy_cost: float = 24.0
@export var stamina_dual_paired_cost: float = 14.0
@export var stamina_dual_offhand_cost: float = 10.0
@export var stamina_jump_attack_cost: float = 14.0
@export var player_base_weight: float = 65.0

@export_group("Acuity (Combat Adaptation)")
@export var acuity_duration_sec: float = 10.0
@export var acuity_decay_delay_ticks: int = 75 # 2.5s grace before gradual decay
@export var acuity_combat_decay_rate: float = 3.8
@export var acuity_idle_decay_rate: float = 6.0
@export var combat_timeout_ticks: int = 210 # 7.0s without combat activity -> Out of Combat

@export_group("Movement")
@export var slow_walk_speed: float = 1.8
@export var crouch_speed: float = 1.75
@export var walk_speed: float = 3.2
@export var sprint_speed: float = 6.0
@export var roll_speed: float = 7.4
@export var roll_iframes_ticks: int = 13
@export var roll_recovery_ticks: int = 8
@export var jump_velocity: float = 8.4
@export var jump_gravity: float = 22.0
@export var fall_gravity: float = 27.0
@export var ground_accel: float = 10.5
@export var ground_decel: float = 12.5
@export var air_accel: float = 4.5
@export var turn_speed: float = 10.0
@export var dodge_hold_threshold_ticks: int = 8 # 0.267s @ 30 TPS while moving: Tap B = Roll, Hold B + Move = Sprint (Elden Ring)
@export var coyote_time_ticks: int = 4 # 0.133s @ 30 TPS ledge-off jump grace
@export var slope_downhill_boost: float = 0.11 # Subtle downhill traversal glide feel
@export var slope_uphill_drag: float = 0.08 # Subtle uphill climb weight feel
@export var sprint_bank_max_rad: float = 0.095 # ~5.4 deg subtle lean when carving turns at sprint speed
# Vault / climb strictly allowed only near 3/4 player height (1.78m * 0.75 = 1.335m)
@export var vault_min_height: float = 1.05
@export var vault_max_height: float = 1.45

@export_group("Third-Person Camera")
@export var mouse_sensitivity: float = 0.0028
@export var camera_sensitivity_mult: float = 1.0
@export var invert_camera_y: bool = false
@export var stick_look_yaw_speed: float = 2.8
@export var stick_look_pitch_speed: float = 2.1
@export var stick_deadzone: float = 0.12
@export var camera_height: float = 1.34
@export var crouch_camera_height: float = 0.94
@export var shoulder_offset: float = 0.0
@export var camera_follow_speed: float = 5.2
@export var camera_vertical_follow_speed: float = 10.0
@export var max_camera_lateral_sway: float = 0.45 # Organic left/right model sway in screen space
@export var max_camera_depth_sway: float = 0.52   # Organic forward/back model drift when moving/sprinting
@export var min_pitch_deg: float = -58.0
@export var max_pitch_deg: float = 42.0
@export var default_pitch_deg: float = -7.0
@export var default_zoom: float = 3.35
@export var min_zoom: float = 2.2
@export var max_zoom: float = 5.5
@export var zoom_step: float = 0.35
@export var base_fov: float = 52.0
@export var lock_on_range: float = 18.0
@export var lock_on_angle_snap_speed: float = 22.0
@export var lock_switch_stick_threshold: float = 0.65
@export var lock_switch_stick_reset: float = 0.30
@export var lock_switch_mouse_threshold: float = 140.0
@export var lock_switch_cooldown_ticks: int = 14

@onready var inventory: InventorySystem = $Inventory
@onready var screen_stack: UIScreenStack = get_node_or_null("UIScreenStack") as UIScreenStack
@onready var visual: Node3D = $Visual
@onready var model_root: Node3D = $Visual/Model
@onready var anim_player: AnimationPlayer = $Visual/Model/AnimationPlayer
@onready var hand_pivot: Marker3D = get_node_or_null("Visual/Model/HumanoidRoot/GeneralSkeleton/RightHandSocket/HandPivot") as Marker3D
@onready var left_hand_pivot: Marker3D = get_node_or_null("Visual/Model/HumanoidRoot/GeneralSkeleton/LeftHandSocket/LeftHandPivot") as Marker3D
@onready var back_sheath_pivot: Marker3D = get_node_or_null("Visual/Model/HumanoidRoot/GeneralSkeleton/BackSheathSocket/BackSheathPivot") as Marker3D
@onready var hip_sheath_pivot: Marker3D = get_node_or_null("Visual/Model/HumanoidRoot/GeneralSkeleton/HipSheathSocket/HipSheathPivot") as Marker3D
@onready var off_hip_sheath_pivot: Marker3D = get_node_or_null("Visual/Model/HumanoidRoot/GeneralSkeleton/HipSheathSocket/OffHipSheathPivot") as Marker3D
@onready var skeleton: Skeleton3D = get_node_or_null("Visual/Model/HumanoidRoot/GeneralSkeleton") as Skeleton3D
@onready var acuity_light: OmniLight3D = get_node_or_null("Visual/AcuityLight") as OmniLight3D
@onready var body_collider: CollisionShape3D = $CollisionShape3D
@onready var camera_yaw: Node3D = $CameraYaw
@onready var camera_pitch: Node3D = $CameraYaw/CameraPitch
@onready var spring_arm: SpringArm3D = $CameraYaw/CameraPitch/SpringArm3D
@onready var camera: Camera3D = $CameraYaw/CameraPitch/SpringArm3D/Camera3D
@onready var dialogue_camera: Camera3D = get_node_or_null("DialogueCamera") as Camera3D
@onready var interact_prompt_ui: CanvasLayer = get_node_or_null("InteractPromptUI")
@onready var dialogue_ui: CanvasLayer = get_node_or_null("DialogueUI")
@onready var player_hud: CanvasLayer = get_node_or_null("PlayerHUD")
@onready var inventory_ui: CanvasLayer = get_node_or_null("InventoryUI")
@onready var death_overlay_ui: CanvasLayer = get_node_or_null("DeathOverlayUI")

# Runtime vitals & derived combat stats
var hp: float = 100.0
var stamina: float = 120.0
var arcane: float = 80.0
var guard_posture: float = 120.0
var acuity: float = 0.0
var _stamina_regen_delay: int = 0
var _wakeup_cancelable_ticks: int = 0
var _acuity_active: bool = false
var _acuity_decay_delay: int = 0
var _acuity_pulse_tick: int = 0
var _effective_stats: Dictionary = {}

# Checkpoint & Death/Respawn state
var _is_dead: bool = false
var _respawn_pos: Vector3 = Vector3.ZERO
var _respawn_yaw: float = PI
var _active_shrine: Node3D = null

var _target_zoom: float = 3.35
var _current_anim: StringName = &""
var _current_cam_height: float = 1.34
var _using_gamepad: bool = false
var _current_interactable: Node3D = null
var _nearby_interactable_count: int = 0
var _is_sheltered_indoors: bool = false
var _shelter_probe_ticks: int = 0
var _in_dialogue: bool = false
var _in_inventory: bool = false
var _in_pause_menu: bool = false
var _in_shrine_menu: bool = false
var _in_service_menu: bool = false
var _in_loot_menu: bool = false
var factions: FactionSystem = null
var quests: QuestSystem = null
var _pause_ui: CanvasLayer = null
var _is_sitting_at_shrine: bool = false
var _shrine_phase: String = "" # "" | "sitting_down" | "seated_menu" | "seated_inventory" | "standing_up"
var _shrine_phase_ticks: int = 0
var _shrine_was_kindled: bool = false
var _shrine_world_env: WorldEnvironment = null
var _shrine_saved_fog_enabled: bool = false
var _shrine_saved_fog_mode: int = Environment.FOG_MODE_DEPTH
var _shrine_saved_fog_color: Color = Color(0.5, 0.6, 0.7)
var _shrine_saved_fog_density: float = 0.01
const SHRINE_FOG_IN_TICKS: int = 16
const SHRINE_FOG_HOLD_TICKS: int = 28
const SHRINE_FOG_CLEAR_TICKS: int = 42
const SHRINE_STAND_TICKS: int = 28
var _shrine_ui: CanvasLayer = null
var _blacksmith_ui: CanvasLayer = null
var _shop_ui: CanvasLayer = null
var _loot_ui: CanvasLayer = null
var _arcane_buff_ticks: int = 0
var _dpad_up_hold_ticks: int = 0
var _dpad_up_cycled: bool = false
var _dialogue_exit_cooldown_ticks: int = 0
var _dialogue_npc: Node3D = null
var _dialogue_cam_target_pos: Vector3 = Vector3.ZERO
var _dialogue_cam_look_at: Vector3 = Vector3.ZERO
var _dialogue_cam_target_fov: float = 42.0
var _dialogue_cam_target_quat: Quaternion = Quaternion.IDENTITY

# States (all timed in exact 30 TPS integer ticks)
var _in_combat: bool = false
var _combat_timer_ticks: int = 0
var _is_crouching: bool = false
var _is_guarding: bool = false
var _dodge_held: bool = false
var _dodge_hold_ticks: int = 0
var _dodge_became_sprint: bool = false
var _buffered_roll_ticks: int = 0
var _buffered_jump_ticks: int = 0
var _buffered_parry_ticks: int = 0
var _buffered_sheathe_ticks: int = 0
var _input_captured_sprint_press_this_tick: bool = false
var _input_captured_sprint_release_this_tick: bool = false
var _is_rolling: bool = false
var _roll_tick: int = -1
var _iframes_active: bool = false
var _roll_dir: Vector3 = Vector3.ZERO
var _just_exited_roll: bool = false

var _action_lock_ticks: int = 0
var _upper_action_ticks: int = 0
var _upper_is_punch: bool = false
var _upper_is_combo_finisher: bool = false
var _upper_loop_cooldown_ticks: int = 4
var _upper_move_mult: float = 0.68
var _hit_stop_ticks: int = 0
var _parry_active_ticks: int = 0
var _pending_hit_ticks: int = 0
var _pending_hit_damage: float = 0.0
var _pending_hit_acuity: float = 4.5
var _pending_hit_is_heavy: bool = false
var _pending_spell_ticks: int = 0
var _attack_hitbox_vis_ticks: int = 0
var _hurt_flash_ticks: int = 0
var _combo_step: int = 0
var _combo_loop_cooldown_ticks: int = 0
var _was_on_floor: bool = true
var _coyote_ticks: int = 0
var _air_peak_vy: float = 0.0
var _sprint_dust_ticks: int = 0
var _roll_from_sprint_mult: float = 1.0
var _visual_bank_rad: float = 0.0
var _traversal_dust: PsxTraversalDust = null
var _anim_ctrl: PlayerAnimController = null
var _two_hand_ik: TwoHandGripModifier = null

# Equipped Weapons (Main + Off-Hand Dual Wield), Sheathe State, Slash Trails & Blade Pill Hitboxes (30 TPS)
var equipped_weapon: String = ""
var equipped_offhand_weapon: String = ""
var _equipped_weapon_node: Node3D = null
var _offhand_weapon_node: Node3D = null
var _main_slash_trail: WeaponSlashTrail = null
var _off_slash_trail: WeaponSlashTrail = null
var _trail_stepped_frame: int = -1
var _is_weapon_sheathed: bool = false
var _sheathe_anim_ticks: int = 0
var _sheathe_swap_ticks: int = 0
var _sheathe_target_state: bool = false
var _blade_pill_start_local: Vector3 = Vector3(0.0, 0.36, 0.0)
var _blade_pill_end_local: Vector3 = Vector3(0.0, 1.78, 0.0)
var _blade_pill_radius: float = 0.28
var _off_blade_pill_start_local: Vector3 = Vector3(0.0, 0.14, 0.0)
var _off_blade_pill_end_local: Vector3 = Vector3(0.0, 0.44, 0.0)
var _off_blade_pill_radius: float = 0.14
var _attack_tick: int = -1
var _attack_total_ticks: int = 0
var _attack_active_start: int = 0
var _attack_active_end: int = 0
var _attack_cancel_tick: int = 999
var _attack_move_cancel_tick: int = 999
var _attack_anim_speed: float = 1.0
var _attack_damage: float = 0.0
var _attack_acuity_gain: float = 5.5
var _attack_lunge_speed: float = 0.0
var _attack_is_heavy: bool = false
var _attack_is_combo_finisher: bool = false
var _attack_loop_cooldown_ticks: int = 5
var _attack_hand_mode: String = "main" # "main" | "off" | "both"
var _attack_trail_started: bool = false
var _attack_hit_targets: Array[int] = []
var _attack_prev_pills: Dictionary = {}
var _attack_sweep_tail_ticks: int = 0
var _combo_window_ticks: int = 0
var _offhand_combo_step: int = 0
var _buffered_attack_type: String = "" # "" | "normal" | "power" | "offhand"
var _buffered_attack_ticks: int = 0
var _in_jump_attack: bool = false
var _jump_attack_is_paired: bool = false
var _active_boss: Node3D = null

# Synchronized 2-Stage Elden Ring Riposte Critical Strike state (30 TPS — zero frame-0 instant damage!)
var _is_riposting: bool = false
var _riposte_tick: int = -1
var _riposte_target: Node3D = null
var _riposte_total_damage: float = 0.0
var _riposte_stage1_damage: float = 0.0
var _riposte_stage2_damage: float = 0.0
var _riposte_weapon_id: String = ""
var _riposte_align_pos: Vector3 = Vector3.ZERO
var _riposte_align_yaw: float = 0.0
const RIPOSTE_IMPACT1_TICK: int = 16
const RIPOSTE_STAGE2_ANIM_TICK: int = 24
const RIPOSTE_IMPACT2_TICK: int = 44
const RIPOSTE_CANCEL_TICK: int = 56
const RIPOSTE_TOTAL_TICKS: int = 64

const COMBO_CHAIN_WINDOW_TICKS: int = 28 # ~0.93s @ 30 TPS generous window after attack ends to trigger combo!

# Vault & Ledge Mantle Traversal State (30 TPS)
var _is_climbing: bool = false
var _climb_is_vault: bool = false
var _climb_tick: int = 0
var _climb_total_ticks: int = 15
var _climb_start_pos: Vector3 = Vector3.ZERO
var _climb_target_pos: Vector3 = Vector3.ZERO
var _climb_apex_y: float = 0.0
var _climb_yaw: float = 0.0
var _climb_cooldown_ticks: int = 0

# Hitbox / Hurtbox visual debug nodes (shown only in ` Debug Mode)
var _hurtbox_vis: MeshInstance3D = null
var _attack_hitbox_vis: MeshInstance3D = null
var _sword_hitbox_vis: MeshInstance3D = null
var _offhand_hitbox_vis: MeshInstance3D = null

# Camera lock-on / recenter (R3) + thresholded target switching + camera-angle centering
var _lock_target: Node3D = null
var _lock_switch_cooldown: int = 0
var _lock_stick_latched: bool = false
var _lock_mouse_accum_x: float = 0.0
var _lock_angle_blend_yaw: float = 0.0
var _lock_angle_blend_pitch: float = 0.0
var _unlock_offset_yaw: float = 0.0
var _unlock_offset_pitch: float = 0.0
var _recentering_camera: bool = false
var _recenter_target_yaw: float = 0.0


func _ready() -> void:
	_respawn_pos = global_position
	_respawn_yaw = visual.rotation.y
	_target_zoom = default_zoom
	_current_cam_height = camera_height
	camera_pitch.position.x = shoulder_offset
	spring_arm.spring_length = default_zoom
	spring_arm.add_excluded_object(get_rid())

	camera_yaw.top_level = true
	camera_yaw.global_position = _get_camera_anchor()

	if anim_player:
		anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		anim_player.playback_default_blend_time = 0.20
		_anim_ctrl = PlayerAnimCtrlScript.new()
		_anim_ctrl.name = "AnimController"
		add_child(_anim_ctrl)
		_anim_ctrl.setup(model_root, anim_player, skeleton)

	_main_slash_trail = WeaponSlashTrailScript.new()
	_main_slash_trail.name = "MainSlashTrail"
	add_child(_main_slash_trail)

	_off_slash_trail = WeaponSlashTrailScript.new()
	_off_slash_trail.name = "OffSlashTrail"
	add_child(_off_slash_trail)

	if skeleton:
		_two_hand_ik = TwoHandGripScript.new()
		_two_hand_ik.name = "TwoHandGripIK"
		if hand_pivot:
			_two_hand_ik.hand_pivot_local_xform = hand_pivot.transform
		skeleton.add_child(_two_hand_ik)

	# Mount FactionSystem & QuestSystem as child nodes on Player
	factions = FactionSystem.new()
	factions.name = "Factions"
	add_child(factions)
	factions.favor_changed.connect(_on_faction_favor_changed)

	quests = QuestSystem.new()
	quests.name = "Quests"
	add_child(quests)
	quests.bind_context(self, factions)
	quests.quest_completed.connect(_on_quest_completed)

	# Wire InventorySystem signals & event-driven PlayerHUD subscription (game-ui-ux Pattern 5)
	if inventory:
		inventory.equipment_changed.connect(_on_equipment_changed)
		inventory.stats_changed.connect(_recalculate_stats)
		inventory.path_changed.connect(_on_path_changed)
		if inventory.has_signal("quick_slots_changed"):
			inventory.quick_slots_changed.connect(_refresh_belt_relic_visual)
	if player_hud and player_hud.has_method("bind_player"):
		player_hud.bind_player(self, inventory, quests)

	# Instantiate Soul Shrine, Blacksmith, Shop & Pause modal overlays dynamically so player.tscn stays lean
	_shrine_ui = SoulShrineUIScript.new()
	_shrine_ui.name = "SoulShrineUI"
	add_child(_shrine_ui)
	_shrine_ui.shrine_menu_closed.connect(_on_shrine_menu_closed)
	_shrine_ui.shrine_inventory_requested.connect(_on_shrine_inventory_requested)

	_blacksmith_ui = BlacksmithUIScript.new()
	_blacksmith_ui.name = "BlacksmithUI"
	add_child(_blacksmith_ui)
	_blacksmith_ui.blacksmith_closed.connect(_on_service_menu_closed)

	_shop_ui = ShopUIScript.new()
	_shop_ui.name = "ShopUI"
	add_child(_shop_ui)
	_shop_ui.shop_closed.connect(_on_service_menu_closed)

	_pause_ui = PauseMenuUIScript.new()
	_pause_ui.name = "PauseMenuUI"
	add_child(_pause_ui)
	_pause_ui.pause_resumed.connect(_on_pause_menu_closed)
	_pause_ui.open_inventory_requested.connect(_on_pause_open_inventory_requested)
	_pause_ui.respawn_at_shrine_requested.connect(_on_pause_respawn_requested)

	_loot_ui = LootPopupUIScript.new()
	_loot_ui.name = "LootPopupUI"
	add_child(_loot_ui)
	_loot_ui.loot_closed.connect(_on_loot_popup_closed)

	# Spawn starter equipped weapon & armor visuals since Inventory._ready ran before signal hookup
	if inventory:
		if not str(inventory.equipped.get("main_hand", "")).is_empty():
			_apply_equipped_weapon_visual(str(inventory.equipped["main_hand"]))
		if InventorySystem.is_weapon_one_handed(str(inventory.equipped.get("off_hand", ""))):
			_apply_equipped_offhand_visual(str(inventory.equipped["off_hand"]))
	_refresh_player_armor_visual()
	_setup_belt_relic_socket()
	_refresh_belt_relic_visual()

	# Derive initial stats from Core Stats + starter gear
	_recalculate_stats(true)
	hp = max_hp
	stamina = max_stamina
	arcane = max_arcane
	guard_posture = max_stamina
	acuity = 0.0
	_sync_all_hud()

	if dialogue_ui:
		if dialogue_ui.has_signal("dialogue_closed"):
			dialogue_ui.dialogue_closed.connect(_on_dialogue_closed)
		if dialogue_ui.has_signal("dialogue_action_triggered"):
			dialogue_ui.dialogue_action_triggered.connect(_on_dialogue_action_triggered)
	if inventory_ui:
		if inventory_ui.has_signal("inventory_closed"):
			inventory_ui.inventory_closed.connect(_on_inventory_closed)
		if inventory_ui.has_signal("consumable_used"):
			inventory_ui.consumable_used.connect(_on_inventory_consumable_used)
	if death_overlay_ui:
		if death_overlay_ui.has_signal("respawn_requested"):
			death_overlay_ui.respawn_requested.connect(_perform_soul_shrine_respawn)
		if death_overlay_ui.has_signal("sequence_finished"):
			death_overlay_ui.sequence_finished.connect(_on_death_sequence_finished)

	_detect_zone_label()
	_setup_hitbox_visuals()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	PsxBlobShadow.attach_to(self, 0.56)
	_traversal_dust = PsxTraversalDustScript.new()
	_traversal_dust.name = "PsxTraversalDust"
	add_child(_traversal_dust)
	var psx_pipe := get_node_or_null("/root/PsxRenderPipeline")
	if psx_pipe and psx_pipe.has_signal("preset_changed") and not psx_pipe.preset_changed.is_connected(_on_psx_preset_changed):
		psx_pipe.preset_changed.connect(_on_psx_preset_changed)


func _on_psx_preset_changed(_preset_id: String, preset_label: String) -> void:
	banner_requested.emit("PSX RENDER  ·  " + preset_label, Color(0.92, 0.86, 0.56), 54)


func _detect_zone_label() -> void:
	if player_hud == null or not player_hud.has_method("set_zone_name"):
		return
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	var n := scene_root.name.to_lower()
	if "wakeshore" in n:
		player_hud.set_zone_name("WAKESHORE")
	elif "hearthshore" in n:
		player_hud.set_zone_name("HEARTHSHORE")
	elif "sandbox" in n or "gym" in n or "test" in n:
		player_hud.set_zone_name("SANDBOX GYM")
	else:
		player_hud.set_zone_name(scene_root.name.to_upper())


func _recalculate_stats(snap_vitals_to_max: bool = false) -> void:
	if inventory:
		_effective_stats = inventory.get_effective_stats(_acuity_active, _arcane_buff_ticks > 0)
	else:
		_effective_stats = {
			"max_hp": 100.0,
			"max_stamina": 120.0,
			"stamina_regen_mult": 1.0,
			"max_arcane": 80.0,
			"max_guard_posture": 120.0,
			"defense": 8.0,
			"poise": 15.0,
			"phys_dmg_mult": 1.0,
			"arcane_dmg_mult": 1.0,
			"guard_cost_mult": 1.0,
			"damage_taken_mult": 1.0,
			"move_speed_mult": 1.0,
			"acuity_gain_mult": 1.0,
		}
	if factions != null:
		var fbon := factions.get_stat_bonuses()
		_effective_stats["max_hp"] = float(_effective_stats.get("max_hp", 100.0)) + float(fbon.get("max_hp_bonus", 0.0))
		_effective_stats["defense"] = float(_effective_stats.get("defense", 8.0)) + float(fbon.get("defense_bonus", 0.0))
		_effective_stats["poise"] = float(_effective_stats.get("poise", 15.0)) + float(fbon.get("poise_bonus", 0.0))
		_effective_stats["arcane_dmg_mult"] = float(_effective_stats.get("arcane_dmg_mult", 1.0)) + float(fbon.get("arcane_dmg_mult_bonus", 0.0))
		_effective_stats["acuity_gain_mult"] = float(_effective_stats.get("acuity_gain_mult", 1.0)) + float(fbon.get("acuity_gain_mult_bonus", 0.0))
		var base_mit := maxf(0.35, 1.0 - float(_effective_stats["defense"]) * 0.012)
		_effective_stats["damage_taken_mult"] = base_mit * (0.75 if _arcane_buff_ticks > 0 else 1.0)
	max_hp = float(_effective_stats.get("max_hp", 100.0))
	max_stamina = float(_effective_stats.get("max_stamina", 120.0))
	max_arcane = float(_effective_stats.get("max_arcane", 80.0))
	max_guard_posture = max_stamina
	if snap_vitals_to_max:
		hp = max_hp
		stamina = max_stamina
		arcane = max_arcane
		guard_posture = max_stamina
	else:
		hp = clampf(hp, 0.0, max_hp)
		stamina = clampf(stamina, 0.0, max_stamina)
		arcane = clampf(arcane, 0.0, max_arcane)
		guard_posture = stamina
	_sync_all_hud()


func _sync_all_hud() -> void:
	health_changed.emit(hp, max_hp, 0.0)
	stamina_changed.emit(stamina, max_stamina, false)
	arcane_changed.emit(arcane, max_arcane, false)
	acuity_changed.emit(acuity, max_acuity, _acuity_active)
	combat_state_changed.emit(_in_combat)
	lock_target_changed.emit(_lock_target, camera)
	weapon_sheathe_changed.emit(_is_weapon_sheathed, get_sheath_mount_type())


func _on_equipment_changed(slot: String, item_id: String) -> void:
	if slot == "main_hand":
		_apply_equipped_weapon_visual(item_id)
	elif slot == "off_hand":
		_apply_equipped_offhand_visual(item_id if InventorySystem.is_weapon_one_handed(item_id) else "")
	elif slot == "talisman":
		# Talismans are inventory-only (no 3D physical visual on Eterna)
		pass
	elif slot == "head" or slot == "chest" or slot == "legs" or slot == "feet":
		_refresh_player_armor_visual()


var _belt_relic_pivot: Node3D = null
var _belt_relic_node: Node3D = null
var _belt_relic_id: String = ""


func _setup_belt_relic_socket() -> void:
	if _belt_relic_pivot != null and is_instance_valid(_belt_relic_pivot):
		return
	var hip_socket := get_node_or_null("Visual/Model/HumanoidRoot/GeneralSkeleton/HipSheathSocket") as Node3D
	var host: Node3D = hip_socket if hip_socket != null else visual
	if host == null:
		return
	_belt_relic_pivot = Node3D.new()
	_belt_relic_pivot.name = "BeltRelicPivot"
	_belt_relic_pivot.position = Vector3(-0.22, -0.06, 0.14) if hip_socket != null else Vector3(-0.24, 0.94, 0.14)
	host.add_child(_belt_relic_pivot)


func _refresh_belt_relic_visual() -> void:
	if _belt_relic_pivot == null or not is_instance_valid(_belt_relic_pivot):
		_setup_belt_relic_socket()
	if _belt_relic_pivot == null or inventory == null:
		return
	# Diegetic belt lantern strictly for the Wither Lantern spell once learned; Talismans are inventory-only (never rendered in 3D).
	var desired_id := ""
	if inventory.learned_spells.has("wither_lantern"):
		desired_id = "wither_lantern"
	if desired_id == _belt_relic_id:
		return
	if _belt_relic_node != null and is_instance_valid(_belt_relic_node):
		_belt_relic_node.queue_free()
		_belt_relic_node = null
	_belt_relic_id = desired_id
	if desired_id.is_empty():
		return
	var prop := UniversalItemPickupScript.build_prop_mesh_for_id(desired_id)
	prop.name = "BeltDiegeticProp_" + desired_id
	prop.scale = Vector3.ONE * 0.72
	_belt_relic_pivot.add_child(prop)
	_belt_relic_node = prop


func get_belt_relic_visual_id() -> String:
	return _belt_relic_id


const PLAYER_BODY_ALBEDO: Texture2D = preload("res://assets/models/characters/player_eterna_albedo.png")


func _refresh_player_armor_visual() -> void:
	if model_root == null:
		return
	# Preserve Eterna's custom UV-mapped 128x128 PS1 post-war weathered bare body albedo
	# (pure Gouraud per-vertex shading, Nearest filter, zero PBR specular, zero triplanar overwrite).
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_texture = PLAYER_BODY_ALBEDO
	body_mat.albedo_color = Color.WHITE
	body_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	body_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	body_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	body_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	body_mat.metallic = 0.0
	body_mat.roughness = 1.0
	for child in model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		if mi.skin == null:
			continue
		if mi.name.contains("Hitbox") or mi.name.contains("Hurtbox"):
			continue
		for s_idx in range(mi.mesh.get_surface_count()):
			mi.set_surface_override_material(s_idx, body_mat)

	# Mount live 3D PSX armor pieces directly onto Eterna's GeneralSkeleton (head, chest, legs, feet)
	if skeleton != null and inventory != null:
		PlayerArmorVisualsRef.apply_equipped_armor(skeleton, inventory.equipped)


func get_active_armor_mesh_count(slot: String = "") -> int:
	return PlayerArmorVisualsRef.get_active_armor_mesh_count(skeleton, slot)


func _on_faction_favor_changed(_faction_id: String, _new_favor: int, _delta: int, _tier_name: String) -> void:
	_recalculate_stats(false)


func _on_quest_completed(_quest_id: String, title: String, reward_summary: String) -> void:
	banner_requested.emit("QUEST COMPLETE  ·  %s  (%s)" % [title.to_upper(), reward_summary], Color(0.98, 0.88, 0.46), 96)


func on_enemy_defeated(enemy: Node) -> void:
	if quests != null:
		quests.on_enemy_defeated(enemy)


func _on_path_changed(path_id: String) -> void:
	var pdef := PathSystem.get_path_def(path_id)
	banner_requested.emit("PATH SWORN  ·  " + str(pdef.get("name", path_id)).to_upper(), pdef.get("color", Color(0.92, 0.86, 0.64)), 64)


func _play_anim(full_name: StringName, blend: float = 0.20, speed_scale: float = 1.0, force_restart: bool = false) -> void:
	if _anim_ctrl:
		_anim_ctrl.play_full_action(full_name, speed_scale, clampf(blend, 0.05, 0.22), 0.18)
		return
	if anim_player == null or not anim_player.has_animation(full_name):
		return
	if force_restart or _current_anim != full_name:
		_current_anim = full_name
		anim_player.play(full_name, blend)
	anim_player.speed_scale = speed_scale


func _get_attack_aim_yaw() -> float:
	# 1. When Locked On -> track locked target
	if _lock_target != null and is_instance_valid(_lock_target):
		if not (_lock_target.has_method("is_dead") and bool(_lock_target.is_dead())):
			var to_t := _lock_target.global_position - global_position
			to_t.y = 0.0
			if to_t.length_squared() > 0.001:
				return atan2(to_t.x, to_t.z)
	# 2. Unlocked -> follow live L3 / WASD movement input direction (NOT camera forward!)
	var raw_move := Input.get_vector("move_left", "move_right", "move_forward", "move_backward", stick_deadzone)
	if raw_move.length_squared() > 0.02:
		var cam_basis := Basis(Vector3.UP, _get_camera_move_yaw())
		var move_dir := (cam_basis * Vector3(raw_move.x, 0.0, raw_move.y)).normalized()
		return atan2(move_dir.x, move_dir.z)
	# 3. Neutral stick -> preserve current character facing (never snap to camera)
	return visual.rotation.y


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_set_using_gamepad(true)
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > 0.25:
			_set_using_gamepad(true)
	elif event is InputEventKey or event is InputEventMouseButton:
		_set_using_gamepad(false)
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length_squared() > 4.0:
			_set_using_gamepad(false)


func _set_using_gamepad(flag: bool) -> void:
	if _using_gamepad == flag:
		return
	_using_gamepad = flag
	if interact_prompt_ui and interact_prompt_ui.has_method("set_input_mode"):
		interact_prompt_ui.set_input_mode(_using_gamepad)
	if dialogue_ui and dialogue_ui.has_method("set_input_mode"):
		dialogue_ui.set_input_mode(_using_gamepad)
	if player_hud and player_hud.has_method("set_input_mode"):
		player_hud.set_input_mode(_using_gamepad)
	if inventory_ui and inventory_ui.has_method("set_input_mode"):
		inventory_ui.set_input_mode(_using_gamepad)
	if _shrine_ui and _shrine_ui.has_method("set_input_mode"):
		_shrine_ui.set_input_mode(_using_gamepad)
	if _blacksmith_ui and _blacksmith_ui.has_method("set_input_mode"):
		_blacksmith_ui.set_input_mode(_using_gamepad)
	if _shop_ui and _shop_ui.has_method("set_input_mode"):
		_shop_ui.set_input_mode(_using_gamepad)
	if _pause_ui and _pause_ui.has_method("set_input_mode"):
		_pause_ui.set_input_mode(_using_gamepad)
	if _loot_ui and _loot_ui.has_method("set_input_mode"):
		_loot_ui.set_input_mode(_using_gamepad)


func start_dedicated_dialogue(npc: Node3D, npc_name: String, dialogue_tree: Dictionary) -> void:
	if _in_dialogue or _in_inventory or _in_pause_menu or _in_loot_menu or _is_dead or dialogue_ui == null:
		return
	if quests != null:
		quests.on_npc_talked(npc_name)
	_in_dialogue = true
	_dialogue_npc = npc
	_clear_combat_states()
	velocity = Vector3.ZERO

	visual.visible = false
	if _hurtbox_vis:
		_hurtbox_vis.visible = false
	if _attack_hitbox_vis:
		_attack_hitbox_vis.visible = false
	if _sword_hitbox_vis:
		_sword_hitbox_vis.visible = false
	if _offhand_hitbox_vis:
		_offhand_hitbox_vis.visible = false
	if interact_prompt_ui and interact_prompt_ui.has_method("hide_prompt"):
		interact_prompt_ui.hide_prompt()
	if player_hud and player_hud.has_method("set_hud_visible"):
		player_hud.set_hud_visible(false)

	if npc and npc.has_method("set_in_dialogue"):
		npc.set_in_dialogue(true)

	var instant_cut := false
	if npc and npc.has_method("get_dialogue_camera_pose"):
		var pose: Dictionary = npc.get_dialogue_camera_pose()
		_dialogue_cam_target_pos = pose.get("pos", npc.global_position + Vector3(0.0, 1.50, 1.65))
		_dialogue_cam_look_at = pose.get("look_at", npc.global_position + Vector3(0.0, 1.34, 0.0))
		_dialogue_cam_target_fov = float(pose.get("fov", 42.0))
		instant_cut = bool(pose.get("instant_cut", false))
	elif npc:
		var dir_to_p := global_position - npc.global_position
		dir_to_p.y = 0.0
		dir_to_p = dir_to_p.normalized() if dir_to_p.length_squared() > 0.01 else Vector3.BACK
		_dialogue_cam_target_pos = npc.global_position + dir_to_p * 1.65 + Vector3(0.0, 1.50, 0.0)
		_dialogue_cam_look_at = npc.global_position + Vector3(0.0, 1.34, 0.0)
		_dialogue_cam_target_fov = 42.0

	if _dialogue_cam_target_pos.distance_squared_to(_dialogue_cam_look_at) > 0.01:
		var final_xform := Transform3D(Basis.IDENTITY, _dialogue_cam_target_pos).looking_at(_dialogue_cam_look_at, Vector3.UP)
		_dialogue_cam_target_quat = final_xform.basis.orthonormalized().get_rotation_quaternion()
	elif camera:
		_dialogue_cam_target_quat = camera.global_basis.orthonormalized().get_rotation_quaternion()

	if dialogue_camera:
		if instant_cut:
			dialogue_camera.global_position = _dialogue_cam_target_pos
			dialogue_camera.global_basis = Basis(_dialogue_cam_target_quat)
			dialogue_camera.fov = _dialogue_cam_target_fov
		else:
			dialogue_camera.global_transform = camera.global_transform
			dialogue_camera.fov = camera.fov
		dialogue_camera.current = true

	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	dialogue_ui.open_dialogue(npc_name, dialogue_tree, _using_gamepad)
	if screen_stack and dialogue_ui.root_control:
		screen_stack.push_screen("dialogue", dialogue_ui.root_control, dialogue_ui.get_default_focus_control())


func _on_dialogue_action_triggered(action_id: String) -> void:
	dialogue_action_requested.emit(action_id, _dialogue_npc)


func _on_dialogue_closed() -> void:
	var closed_npc := _dialogue_npc
	if screen_stack:
		screen_stack.pop_screen("dialogue")
	_in_dialogue = false
	_dialogue_exit_cooldown_ticks = 5
	if _dialogue_npc and is_instance_valid(_dialogue_npc) and _dialogue_npc.has_method("set_in_dialogue"):
		_dialogue_npc.set_in_dialogue(false)
	_dialogue_npc = null

	visual.visible = true
	if camera:
		camera.current = true
	if player_hud and player_hud.has_method("set_hud_visible"):
		player_hud.set_hud_visible(true)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_update_hitbox_visuals()
	dialogue_ended.emit(closed_npc)


func _open_inventory_menu(initial_tab: String = "") -> void:
	if _in_inventory or _in_pause_menu or _in_dialogue or _in_shrine_menu or _in_service_menu or _in_loot_menu or _is_dead or inventory_ui == null or inventory == null:
		return
	_in_inventory = true
	_clear_combat_states()
	velocity.x = 0.0
	velocity.z = 0.0
	if interact_prompt_ui and interact_prompt_ui.has_method("hide_prompt"):
		interact_prompt_ui.hide_prompt()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if inventory_ui.has_method("set_player_context"):
		inventory_ui.set_player_context(self)
	inventory_ui.open_menu(inventory, _acuity_active, _using_gamepad, quests, factions, initial_tab)
	if screen_stack and inventory_ui.root_control:
		screen_stack.push_screen("inventory", inventory_ui.root_control, inventory_ui.get_default_focus_control())


func _open_pause_menu() -> void:
	if _in_pause_menu or _in_inventory or _in_dialogue or _in_shrine_menu or _in_service_menu or _in_loot_menu or _is_dead or _pause_ui == null:
		return
	_in_pause_menu = true
	_clear_combat_states()
	velocity.x = 0.0
	velocity.z = 0.0
	if interact_prompt_ui and interact_prompt_ui.has_method("hide_prompt"):
		interact_prompt_ui.hide_prompt()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_pause_ui.open_menu(self, _using_gamepad, "main")
	if screen_stack and _pause_ui.root_control:
		screen_stack.push_screen("pause_menu", _pause_ui.root_control, _pause_ui.get_default_focus_control())


func _on_pause_menu_closed() -> void:
	if screen_stack:
		screen_stack.pop_screen("pause_menu")
	_in_pause_menu = false
	_dialogue_exit_cooldown_ticks = 4
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_pause_open_inventory_requested(initial_tab: String) -> void:
	if screen_stack:
		screen_stack.pop_screen("pause_menu")
	_in_pause_menu = false
	_open_inventory_menu(initial_tab)


func _on_pause_respawn_requested() -> void:
	if screen_stack:
		screen_stack.pop_screen("pause_menu")
	_in_pause_menu = false
	_perform_soul_shrine_respawn()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	banner_requested.emit("RETURNED TO SOUL SHRINE", Color(0.46, 0.94, 0.72), 54)


func _on_inventory_closed() -> void:
	if screen_stack:
		screen_stack.pop_screen("inventory")
	_in_inventory = false
	_dialogue_exit_cooldown_ticks = 4
	if _shrine_phase == "seated_inventory" and _shrine_ui != null:
		_shrine_phase = "seated_menu"
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_shrine_ui.return_from_inventory()
		if screen_stack and _shrine_ui.root_control:
			screen_stack.push_screen("soul_shrine", _shrine_ui.root_control, _shrine_ui.get_default_focus_control())
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func open_blacksmith_menu(_npc: Node3D = null) -> void:
	if _in_service_menu or _in_shrine_menu or _in_inventory or _in_dialogue or _in_loot_menu or _is_dead or _blacksmith_ui == null or inventory == null:
		return
	_in_service_menu = true
	_clear_combat_states()
	velocity.x = 0.0
	velocity.z = 0.0
	if interact_prompt_ui and interact_prompt_ui.has_method("hide_prompt"):
		interact_prompt_ui.hide_prompt()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_blacksmith_ui.open_menu(inventory, _using_gamepad)
	if screen_stack and _blacksmith_ui.root_control:
		screen_stack.push_screen("blacksmith", _blacksmith_ui.root_control, _blacksmith_ui.get_default_focus_control())


func open_shop_menu(_npc: Node3D = null) -> void:
	if _in_service_menu or _in_shrine_menu or _in_inventory or _in_dialogue or _in_loot_menu or _is_dead or _shop_ui == null or inventory == null:
		return
	_in_service_menu = true
	_clear_combat_states()
	velocity.x = 0.0
	velocity.z = 0.0
	if interact_prompt_ui and interact_prompt_ui.has_method("hide_prompt"):
		interact_prompt_ui.hide_prompt()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_shop_ui.open_menu(inventory, _using_gamepad, factions)
	if screen_stack and _shop_ui.root_control:
		screen_stack.push_screen("shop", _shop_ui.root_control, _shop_ui.get_default_focus_control())


func _on_service_menu_closed() -> void:
	if screen_stack:
		screen_stack.pop_screen("blacksmith")
		screen_stack.pop_screen("shop")
	_in_service_menu = false
	_dialogue_exit_cooldown_ticks = 5
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func open_loot_popup(corpse: Node3D) -> void:
	if _in_loot_menu or _in_service_menu or _in_shrine_menu or _in_inventory or _in_pause_menu or _in_dialogue or _is_dead or _loot_ui == null or inventory == null:
		return
	if corpse == null or not is_instance_valid(corpse):
		return
	if corpse.has_method("is_empty") and bool(corpse.is_empty()):
		return
	_in_loot_menu = true
	_clear_combat_states()
	velocity.x = 0.0
	velocity.z = 0.0
	if interact_prompt_ui and interact_prompt_ui.has_method("hide_prompt"):
		interact_prompt_ui.hide_prompt()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_loot_ui.open_loot(corpse, self, inventory, _using_gamepad)
	if screen_stack and _loot_ui.root_control:
		screen_stack.push_screen("loot_popup", _loot_ui.root_control, _loot_ui.get_default_focus_control())


func _on_loot_popup_closed() -> void:
	if screen_stack:
		screen_stack.pop_screen("loot_popup")
	_in_loot_menu = false
	_dialogue_exit_cooldown_ticks = 5
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func is_in_loot_menu() -> bool:
	return _in_loot_menu


func get_loot_ui() -> CanvasLayer:
	return _loot_ui


func _on_shrine_inventory_requested() -> void:
	if _shrine_phase != "seated_menu" or inventory_ui == null or inventory == null:
		return
	if screen_stack:
		screen_stack.pop_screen("soul_shrine")
	if _shrine_ui:
		_shrine_ui.hide_for_inventory()
	_shrine_phase = "seated_inventory"
	_in_inventory = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if inventory_ui.has_method("set_player_context"):
		inventory_ui.set_player_context(self)
	inventory_ui.open_menu(inventory, _acuity_active, _using_gamepad, quests, factions)
	if screen_stack and inventory_ui.root_control:
		screen_stack.push_screen("inventory", inventory_ui.root_control, inventory_ui.get_default_focus_control())


func _on_shrine_menu_closed() -> void:
	if screen_stack:
		screen_stack.pop_screen("soul_shrine")
	_dialogue_exit_cooldown_ticks = 6
	_recalculate_stats(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if _is_sitting_at_shrine:
		# Play full stand-up animation (UAL/Sitting_Exit) before returning movement control!
		_shrine_phase = "standing_up"
		_shrine_phase_ticks = 0
		if _anim_ctrl:
			_anim_ctrl.exit_sit_rest(equipped_weapon, _is_weapon_sheathed, is_dual_wielding_drawn())
	else:
		_shrine_phase = ""
		_in_shrine_menu = false
		if player_hud and player_hud.has_method("set_hud_visible"):
			player_hud.set_hud_visible(true)


func _on_inventory_consumable_used(item_id: String) -> void:
	_apply_consumable_by_id(item_id, false)


func _clear_combat_states() -> void:
	_is_rolling = false
	_iframes_active = false
	_dodge_held = false
	_dodge_hold_ticks = 0
	_dodge_became_sprint = false
	_buffered_roll_ticks = 0
	_buffered_jump_ticks = 0
	_buffered_parry_ticks = 0
	_buffered_sheathe_ticks = 0
	_input_captured_sprint_press_this_tick = false
	_input_captured_sprint_release_this_tick = false
	_sheathe_anim_ticks = 0
	_sheathe_swap_ticks = 0
	_is_guarding = false
	_action_lock_ticks = 0
	_upper_action_ticks = 0
	_upper_is_punch = false
	_upper_is_combo_finisher = false
	_hit_stop_ticks = 0
	_attack_tick = -1
	_attack_is_combo_finisher = false
	_pending_hit_ticks = 0
	_pending_spell_ticks = 0
	_combo_step = 0
	_offhand_combo_step = 0
	_combo_window_ticks = 0
	_combo_loop_cooldown_ticks = 0
	_buffered_attack_type = ""
	_buffered_attack_ticks = 0
	_in_jump_attack = false
	_jump_attack_is_paired = false
	_is_riposting = false
	_riposte_tick = -1
	_riposte_target = null
	if _main_slash_trail:
		_main_slash_trail.clear_immediately()
	if _off_slash_trail:
		_off_slash_trail.clear_immediately()
	if _anim_ctrl:
		_anim_ctrl.set_hit_stop(false)
		_anim_ctrl.abort_upper_action()
		_anim_ctrl.abort_full_action()
	if _two_hand_ik:
		_two_hand_ik.target_weight = 0.0
		_two_hand_ik.loco_assist_weight = 0.0
	_set_lock_target(null)


func _latch_dodge_press() -> void:
	_dodge_held = true
	_dodge_hold_ticks = 0
	_dodge_became_sprint = false


func _latch_dodge_release() -> void:
	if _dodge_held and not _dodge_became_sprint and _dialogue_exit_cooldown_ticks <= 0:
		_buffered_roll_ticks = 14
	_dodge_held = false
	_dodge_hold_ticks = 0
	_dodge_became_sprint = false


func _buffer_attack(atk_type: String) -> void:
	if _dialogue_exit_cooldown_ticks > 0:
		return
	# Strict commitment guard: ignore accidental double-tap during the first 15% of an active sword swing,
	# while ALWAYS latching deliberate presses during the remaining 85%, hit-stop, rolls, blocks, or locks!
	if _attack_tick >= 0:
		var buffer_start := int(float(_attack_total_ticks) * 0.15)
		if _attack_tick < buffer_start:
			return
	elif _upper_action_ticks > 0 and _upper_is_punch and _upper_action_ticks > 12:
		return
	_buffered_attack_type = atk_type
	_buffered_attack_ticks = 14


func _unhandled_input(event: InputEvent) -> void:
	if _is_dead or _in_dialogue or _in_inventory or _in_pause_menu or _in_shrine_menu or _in_service_menu or _in_loot_menu or HitboxDebug.is_typing_command():
		return

	if event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START:
		_open_pause_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("ui_cancel"):
		_open_pause_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_inventory"):
		_open_inventory_menu("inventory")
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var m_kc := (event as InputEventKey).keycode
		if m_kc == KEY_J:
			_open_inventory_menu("journal")
			get_viewport().set_input_as_handled()
			return
		elif m_kc == KEY_M:
			_open_inventory_menu("map")
			get_viewport().set_input_as_handled()
			return

	# Event-driven combat input latching (native OS poll rate -> NEVER drops fast taps at 30 TPS or during hit-stop!)
	if event.is_action_pressed("sprint", false):
		_latch_dodge_press()
		_input_captured_sprint_press_this_tick = true
	elif event.is_action_released("sprint"):
		_latch_dodge_release()
		_input_captured_sprint_release_this_tick = true

	if event.is_action_pressed("main_hand_normal", false):
		var is_uncaptured_lmb := (event is InputEventMouseButton) and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE
		if not is_uncaptured_lmb:
			_buffer_attack("normal")
	elif not (event is InputEventJoypadMotion) and event.is_action_pressed("main_hand_power", false):
		_buffer_attack("power")
	elif event.is_action_pressed("offhand_normal", false) and is_dual_wielding_drawn():
		_buffer_attack("offhand")

	if _dialogue_exit_cooldown_ticks <= 0 and event.is_action_pressed("jump", false):
		_buffered_jump_ticks = 8
	if not (event is InputEventJoypadMotion) and event.is_action_pressed("offhand_secondary", false):
		_buffered_parry_ticks = 8
	if event.is_action_pressed("sheathe_weapon", false):
		_buffered_sheathe_ticks = 10

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_recentering_camera = false
		if _lock_target == null:
			var sens := mouse_sensitivity * camera_sensitivity_mult
			var y_sign := -1.0 if invert_camera_y else 1.0
			camera_yaw.rotate_y(-event.relative.x * sens)
			camera_pitch.rotation.x = clamp(
				camera_pitch.rotation.x - event.relative.y * sens * y_sign,
				deg_to_rad(min_pitch_deg),
				deg_to_rad(max_pitch_deg)
			)
		elif _lock_switch_cooldown <= 0:
			# Thresholded horizontal mouse flick to switch lock-on target (not instant twitch)
			_lock_mouse_accum_x += event.relative.x
			if absf(_lock_mouse_accum_x) >= lock_switch_mouse_threshold:
				var dir_sign := 1.0 if _lock_mouse_accum_x > 0.0 else -1.0
				_lock_mouse_accum_x = 0.0
				_switch_lock_on_target(dir_sign)

	if event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE and event.button_index == MOUSE_BUTTON_LEFT:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_target_zoom = clamp(_target_zoom - zoom_step, min_zoom, max_zoom)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_target_zoom = clamp(_target_zoom + zoom_step, min_zoom, max_zoom)

	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_F4 and HitboxDebug.is_debug_mode():
			# Dev test helper (only active in ` Debug Mode): deal 40 damage to test HP drain & Death/Respawn sequence
			take_hit(40.0, null)
	elif event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_BACK:
		HitboxDebug.toggle_debug_mode()


func _physics_process(delta: float) -> void:
	# 1. Dead state: stay fallen on the ground while DeathOverlayUI runs its 30 TPS timeline
	if _is_dead:
		velocity.x = lerpf(velocity.x, 0.0, clampf(8.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(8.0 * delta, 0.0, 1.0))
		if not is_on_floor():
			velocity.y -= fall_gravity * delta
		move_and_slide()
		_update_camera(delta, false)
		return

	# 2. Dedicated Dialogue / Inventory paused states
	if _in_dialogue:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= fall_gravity * delta
			move_and_slide()
		if dialogue_camera:
			var cam_t := 1.0 - exp(-7.5 * delta)
			dialogue_camera.global_position = dialogue_camera.global_position.lerp(_dialogue_cam_target_pos, cam_t)
			# Shortest-arc quaternion slerp toward precomputed final target orientation (never flips 180 deg mid-flight!)
			var cur_q := dialogue_camera.global_basis.orthonormalized().get_rotation_quaternion()
			var tgt_q := _dialogue_cam_target_quat
			if cur_q.dot(tgt_q) < 0.0:
				tgt_q = -tgt_q
			var next_q := cur_q.slerp(tgt_q, cam_t).normalized()
			dialogue_camera.global_basis = Basis(next_q)
			dialogue_camera.fov = lerpf(dialogue_camera.fov, _dialogue_cam_target_fov, 1.0 - exp(-6.5 * delta))
		return

	if _in_shrine_menu:
		_step_soul_shrine_rest(delta)
		return

	if _in_inventory or _in_pause_menu or _in_service_menu or _in_loot_menu or HitboxDebug.is_typing_command():
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= fall_gravity * delta
			move_and_slide()
		if _two_hand_ik:
			_two_hand_ik.target_weight = 0.0
		_update_camera(delta, false)
		_update_hitbox_visuals()
		return

	if _dialogue_exit_cooldown_ticks > 0:
		_dialogue_exit_cooldown_ticks -= 1
	if _climb_cooldown_ticks > 0:
		_climb_cooldown_ticks -= 1
	if _lock_switch_cooldown > 0:
		_lock_switch_cooldown -= 1
	if absf(_lock_mouse_accum_x) > 0.1:
		_lock_mouse_accum_x = move_toward(_lock_mouse_accum_x, 0.0, 680.0 * delta)

	# Always tick Combat state, Arcane passive regen, Acuity decay/active timer, and Minimap at 30 TPS
	_update_combat_state()
	_tick_arcane_and_acuity(delta)
	_update_minimap_feed()

	# Capture programmatic Input.action_press() / action_release() edges BEFORE hit-stop / roll / attack / lock returns
	# so NO tap is ever dropped during hit-stop, recovery, or headless tests!
	if Input.is_action_just_pressed("sprint") and not _input_captured_sprint_press_this_tick:
		_latch_dodge_press()
	if Input.is_action_just_released("sprint") and not _input_captured_sprint_release_this_tick:
		_latch_dodge_release()
	if Input.is_action_just_pressed("main_hand_normal") and (Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		if _buffered_attack_ticks < 14 or _buffered_attack_type != "normal":
			_buffer_attack("normal")
	elif Input.is_action_just_pressed("main_hand_power"):
		if _buffered_attack_ticks < 14 or _buffered_attack_type != "power":
			_buffer_attack("power")
	elif Input.is_action_just_pressed("offhand_normal") and is_dual_wielding_drawn():
		if _buffered_attack_ticks < 14 or _buffered_attack_type != "offhand":
			_buffer_attack("offhand")
	if _dialogue_exit_cooldown_ticks <= 0 and Input.is_action_just_pressed("jump"):
		_buffered_jump_ticks = maxi(_buffered_jump_ticks, 8)
	if Input.is_action_just_pressed("offhand_secondary"):
		_buffered_parry_ticks = maxi(_buffered_parry_ticks, 8)
	if Input.is_action_just_pressed("sheathe_weapon"):
		_buffered_sheathe_ticks = maxi(_buffered_sheathe_ticks, 10)
	_input_captured_sprint_press_this_tick = false
	_input_captured_sprint_release_this_tick = false

	# Impact Hit-Stop freeze (1..5 frames @ 30 TPS) for weighty melee impact!
	# Buffers stay alive (never decay) during hit-stop so rolls & combos fire immediately when hit-stop ends!
	if _hit_stop_ticks > 0:
		if _main_slash_trail:
			_main_slash_trail.set_hit_stop_paused(true)
		if _off_slash_trail:
			_off_slash_trail.set_hit_stop_paused(true)
		_hit_stop_ticks -= 1
		if _hit_stop_ticks == 0:
			if _anim_ctrl:
				_anim_ctrl.set_hit_stop(false)
			if _main_slash_trail:
				_main_slash_trail.set_hit_stop_paused(false)
			if _off_slash_trail:
				_off_slash_trail.set_hit_stop_paused(false)
		_update_camera(delta, false)
		return

	if _main_slash_trail:
		_main_slash_trail.set_hit_stop_paused(false)
	if _off_slash_trail:
		_off_slash_trail.set_hit_stop_paused(false)

	# Tick down non-frozen input buffers (WeaponSlashTrail self-samples at process_physics_priority=200 post-anim!)
	if _buffered_roll_ticks > 0:
		_buffered_roll_ticks -= 1
	if _buffered_jump_ticks > 0:
		_buffered_jump_ticks -= 1
	if _buffered_parry_ticks > 0:
		_buffered_parry_ticks -= 1
	if _buffered_sheathe_ticks > 0:
		_buffered_sheathe_ticks -= 1
	if _buffered_attack_ticks > 0:
		_buffered_attack_ticks -= 1
		if _buffered_attack_ticks == 0:
			_buffered_attack_type = ""

	# Tick Sheathe / Unsheathe upper-body transition (swaps weapon mesh cleanly at exact hand-contact frame!)
	if _sheathe_anim_ticks > 0:
		_sheathe_anim_ticks -= 1
	if _sheathe_swap_ticks > 0:
		_sheathe_swap_ticks -= 1
		if _sheathe_swap_ticks == 0:
			_apply_sheathe_state(_sheathe_target_state)

	# Active Vault / Ledge Mantle deterministic 30 TPS traversal
	if _is_climbing:
		_step_vault_or_mantle(delta)
		return

	# Active 2-Stage Elden Ring Riposte Critical Strike choreography (0: align + drive-in -> 11: impale 30% -> 16: wrench/slam -> 27: finisher 70%!)
	if _is_riposting:
		_step_riposte_sequence(delta)
		return

	_process_stick_camera(delta)
	PsxTexturePalette.set_grass_interactor_pos(global_position)
	_update_nearest_interactable()
	_shelter_probe_ticks += 1
	if _shelter_probe_ticks >= 7:
		_shelter_probe_ticks = 0
		_update_shelter_probe()
	if _attack_hitbox_vis_ticks > 0:
		_attack_hitbox_vis_ticks -= 1
	if _hurt_flash_ticks > 0:
		_hurt_flash_ticks -= 1
	_update_hitbox_visuals()

	var on_floor := is_on_floor()

	if not on_floor:
		if _coyote_ticks > 0:
			_coyote_ticks -= 1
		var g := jump_gravity if velocity.y > 0.0 else fall_gravity
		velocity.y -= g * delta
		_air_peak_vy = minf(_air_peak_vy, velocity.y)
	else:
		_coyote_ticks = coyote_time_ticks
		if not _was_on_floor:
			if _air_peak_vy < -3.2 and _traversal_dust != null:
				var land_int := clampf((-_air_peak_vy - 3.2) / 11.0, 0.25, 1.4)
				_traversal_dust.emit_land_burst(global_position, land_int, _get_ground_dust_tint())
			if _in_jump_attack:
				var was_paired_jump := _jump_attack_is_paired
				_in_jump_attack = false
				_jump_attack_is_paired = false
				if _has_drawn_sword():
					var j_dmg_mult := float(_effective_stats.get("phys_dmg_mult", 1.0))
					if was_paired_jump and is_powerstancing_drawn():
						var w_wt := CombatImpactCalculator.get_weapon_weight(inventory, equipped_weapon)
						var w_spd := CombatImpactCalculator.get_weapon_swing_speed_mult(w_wt)
						var mdef := inventory.get_item_def(equipped_weapon) if inventory else {}
						var odef := inventory.get_item_def(equipped_offhand_weapon) if inventory else {}
						var m_base := float(mdef.get("stats", {}).get("damage", 20.0))
						var o_base := float(odef.get("stats", {}).get("damage", 20.0))
						var paired_dmg := (m_base + o_base * (inventory.get_weapon_damage_mult(equipped_offhand_weapon) / maxf(0.1, inventory.get_weapon_damage_mult(equipped_weapon)))) * 0.88 * j_dmg_mult
						var pj_clip: StringName = &"DualLib/PairedJumpLight" if (anim_player and anim_player.has_animation(&"DualLib/PairedJumpLight")) else &"MeleeLib/LightJumpAttack"
						_start_weapon_attack(pj_clip, 18, 2, 10, 13, 16, paired_dmg, 3.2, 3.2, 1.04 * w_spd, true, "both")
					else:
						var w_wt := CombatImpactCalculator.get_weapon_weight(inventory, equipped_weapon)
						var w_spd := CombatImpactCalculator.get_weapon_swing_speed_mult(w_wt)
						var wdef := inventory.get_item_def(equipped_weapon) if inventory else {}
						var base_dmg := float(wdef.get("stats", {}).get("damage", 24.0)) if not wdef.is_empty() else 24.0
						var is_2h := InventorySystem.is_weapon_two_handed(equipped_weapon)
						var is_heavy_2h := (equipped_weapon == "dragonslayer" or equipped_weapon == "greataxe" or equipped_weapon == "iron_mace")
						var j_clip: StringName = &"MeleeLib/HeavyJumpAttack" if is_2h else &"MeleeLib/LightJumpAttack"
						if is_heavy_2h:
							_start_weapon_attack(j_clip, 22, 2, 12, 16, 19, base_dmg * 1.45 * j_dmg_mult, 4.0, 2.6, 0.88 * w_spd, true, "main")
						elif is_2h:
							_start_weapon_attack(j_clip, 19, 2, 10, 14, 17, base_dmg * 1.38 * j_dmg_mult, 3.0, 2.8, 0.96 * w_spd, true, "main")
						else:
							_start_weapon_attack(j_clip, 17, 2, 9, 12, 15, base_dmg * 1.32 * j_dmg_mult, 2.6, 3.0, 1.05 * w_spd, true, "main")
			elif _air_peak_vy < -14.5 and not _is_rolling:
				_action_lock_ticks = 14
				if _anim_ctrl:
					var land_clip: StringName = &"UAL2/NinjaJump_Land" if (anim_player and anim_player.has_animation(&"UAL2/NinjaJump_Land")) else &"MeleeLib/LandHard"
					_anim_ctrl.play_full_action(land_clip, 1.45, 0.07, 0.20)
			_air_peak_vy = 0.0

	_was_on_floor = on_floor

	# Quick-slot controls (D-Pad Right / 2 / H = Sheathe/Unsheathe; Down/3 = Consumable; Left/4 = Relic)
	_handle_quick_slot_cycles()

	# R3: Lock-on nearest enemy OR snap camera behind character facing
	if Input.is_action_just_pressed("lock_on"):
		_handle_lock_on_or_recenter()

	# Proportional analog Left Stick (and WASD) vector
	var raw_move := Input.get_vector("move_left", "move_right", "move_forward", "move_backward", stick_deadzone)
	var move_strength := clampf(raw_move.length(), 0.0, 1.0)
	var cam_basis := Basis(Vector3.UP, _get_camera_move_yaw())
	var direction := Vector3.ZERO
	if move_strength > 0.0:
		var dir_2d := raw_move / move_strength
		direction = (cam_basis * Vector3(dir_2d.x, 0.0, dir_2d.y)).normalized()

	# Pure Elden Ring Dodge/Sprint (B / Shift):
	#   Hold B (>= 0.267s) WHILE moving -> Sprint!
	#   Tap B (or release B when not sprinting) -> Roll (14-tick buffer -> NEVER dropped!)
	if _dodge_held and Input.is_action_pressed("sprint"):
		_dodge_hold_ticks += 1
		if _dodge_hold_ticks >= dodge_hold_threshold_ticks and move_strength > 0.25:
			_dodge_became_sprint = true
	elif _dodge_held and not Input.is_action_pressed("sprint"):
		_latch_dodge_release()

	# L3 (and C / Ctrl): Pure Elden Ring Crouch toggle!
	if _dialogue_exit_cooldown_ticks <= 0 and Input.is_action_just_pressed("crouch") and on_floor and not _is_rolling and _action_lock_ticks <= 0 and _attack_tick < 0:
		_set_crouch(not _is_crouching)

	# Cancel Soul Shrine LayToIdle wakeup cleanly as soon as the player moves or inputs any action
	if _wakeup_cancelable_ticks > 0:
		_wakeup_cancelable_ticks -= 1
		if move_strength > 0.15 or _buffered_roll_ticks > 0 or _buffered_jump_ticks > 0 or not _buffered_attack_type.is_empty():
			_wakeup_cancelable_ticks = 0
			if _anim_ctrl:
				_anim_ctrl.abort_full_action(0.14)

	# Execute Roll on buffered B-tap (cancels attack recovery cleanly at IASA cancel window; generous partial-stamina forgiveness!)
	var pacing_roll_ok := _anim_ctrl != null and _anim_ctrl.is_attack_pacing_active() and _anim_ctrl.is_attack_past_cancel()
	var can_roll_cancel := _attack_tick < 0 or pacing_roll_ok or _attack_tick >= _attack_cancel_tick
	if _buffered_roll_ticks > 0 and on_floor and not _is_rolling and _action_lock_ticks <= 0 and can_roll_cancel and has_stamina_for_action():
		_buffered_roll_ticks = 0
		_attack_tick = -1
		_attack_is_combo_finisher = false
		_end_slash_trails()
		_upper_action_ticks = 0
		_upper_is_punch = false
		_upper_is_combo_finisher = false
		_combo_step = 0
		_offhand_combo_step = 0
		_combo_window_ticks = 0
		_pending_hit_ticks = 0
		if _anim_ctrl:
			_anim_ctrl.abort_upper_action()
		spend_stamina(stamina_roll_cost)
		_start_roll(direction)

	# Active EldenRoll motion (13 i-frames + 8 recovery @ 30 TPS)
	if _is_rolling:
		_is_guarding = false
		_visual_bank_rad = lerpf(_visual_bank_rad, 0.0, clampf(16.0 * delta, 0.0, 1.0))
		visual.rotation.z = _visual_bank_rad
		_roll_tick += 1
		var total_roll_ticks := roll_iframes_ticks + roll_recovery_ticks
		if _roll_tick >= total_roll_ticks:
			_is_rolling = false
			_roll_tick = -1
			if _iframes_active:
				_iframes_active = false
				roll_iframes_ended.emit()
			_just_exited_roll = true
			# Seamless Roll-to-Sprint flow: keep sprinting cleanly if Shift / B is still held while moving!
			if Input.is_action_pressed("sprint") and move_strength > 0.35:
				_dodge_held = true
				_dodge_hold_ticks = dodge_hold_threshold_ticks
				_dodge_became_sprint = true
			roll_finished.emit()
		else:
			if _iframes_active and _roll_tick >= roll_iframes_ticks:
				_iframes_active = false
				roll_iframes_ended.emit()
			var speed_factor := 1.0
			if _roll_tick < 3:
				speed_factor = 0.90 * _roll_from_sprint_mult
			elif _roll_tick < roll_iframes_ticks:
				speed_factor = 1.0 * _roll_from_sprint_mult
			else:
				var rec_ticks := maxi(1, roll_recovery_ticks)
				var rec_t := clampf(float(_roll_tick - roll_iframes_ticks + 1) / float(rec_ticks), 0.0, 1.0)
				speed_factor = lerpf(1.0, 0.16, rec_t)
			velocity.x = _roll_dir.x * roll_speed * speed_factor
			velocity.z = _roll_dir.z * roll_speed * speed_factor
			move_and_slide()
			_update_locomotion_blend(delta, Vector3(velocity.x, 0.0, velocity.z), false, false, false)
			_update_camera(delta, false)
			_update_hitbox_visuals()
			return

	# Active timers
	if _parry_active_ticks > 0:
		_parry_active_ticks -= 1
	if _combo_window_ticks > 0:
		_combo_window_ticks -= 1
	if _combo_loop_cooldown_ticks > 0:
		_combo_loop_cooldown_ticks -= 1
	if _upper_action_ticks > 0:
		_upper_action_ticks -= 1
		if _upper_action_ticks == 0:
			var was_punch := _upper_is_punch
			var was_finisher := _upper_is_combo_finisher
			_upper_is_punch = false
			_upper_is_combo_finisher = false
			if was_punch and was_finisher:
				_combo_step = 0
				_combo_window_ticks = 0
				_combo_loop_cooldown_ticks = maxi(_combo_loop_cooldown_ticks, _upper_loop_cooldown_ticks)
				_buffered_attack_type = ""
				_buffered_attack_ticks = 0
			elif was_punch:
				_combo_window_ticks = COMBO_CHAIN_WINDOW_TICKS
			if on_floor and not was_finisher and _combo_loop_cooldown_ticks <= 0 and not _buffered_attack_type.is_empty():
				var next_atk := _buffered_attack_type
				_buffered_attack_type = ""
				_buffered_attack_ticks = 0
				if next_atk == "normal":
					_trigger_main_hand_normal()
				elif next_atk == "power":
					_trigger_main_hand_power()
	if _pending_hit_ticks > 0:
		_pending_hit_ticks -= 1
		if _pending_hit_ticks == 0:
			_apply_melee_hit(_pending_hit_damage, _pending_hit_acuity)
	if _pending_spell_ticks > 0:
		_pending_spell_ticks -= 1
		if _pending_spell_ticks == 0:
			_spawn_arcane_bolt()

	# Active full-body weapon attack (Sakurai 4-Phase Pacing: Frame-1 Snap -> Coil -> Explosive Strike -> Follow-Through Hold -> IASA Cancels)
	if _attack_tick >= 0:
		_is_guarding = false
		_attack_tick += 1

		var use_sakurai := _anim_ctrl != null and _anim_ctrl.is_attack_pacing_active()
		var phase := _anim_ctrl.get_attack_phase() if use_sakurai else ""
		var in_windup := (phase == "snap" or phase == "windup") if use_sakurai else (_attack_tick < _attack_active_start)
		var in_active := _anim_ctrl.is_attack_in_active_window() if use_sakurai else (_attack_tick >= _attack_active_start and _attack_tick <= _attack_active_end)
		var past_cancel := _anim_ctrl.is_attack_past_cancel() if use_sakurai else (_attack_tick >= _attack_cancel_tick)
		var past_move_cancel := _anim_ctrl.is_attack_past_move_cancel() if use_sakurai else (_attack_tick >= _attack_move_cancel_tick)
		var past_unlock := _anim_ctrl.is_attack_past_unlock() if use_sakurai else (_attack_tick >= _attack_total_ticks)

		# Continuous windup steering toward live L3 input (or Lock-On target); locked crisp during follow-through hold!
		var aim_yaw := _get_attack_aim_yaw()
		if in_windup:
			visual.rotation.y = lerp_angle(visual.rotation.y, aim_yaw, clampf(22.0 * delta, 0.0, 1.0))
		elif in_active:
			visual.rotation.y = lerp_angle(visual.rotation.y, aim_yaw, clampf(5.0 * delta, 0.0, 1.0))

		# Lock Weapon Slash Trail ribbon strictly to the real active strike window (zero early/late ghost trails!)
		# Prime previous-tick blade pose during windup & allow a 1-tick trailing sweep after active ends to cancel
		# the 1-tick AnimationTree bone-pose latency at 30 TPS so fast swings NEVER tunnel past enemies!
		if in_windup:
			_capture_prev_blade_pills()
		if in_active:
			if not _attack_trail_started:
				_attack_trail_started = true
				_begin_slash_trails_for_current_attack()
			_attack_sweep_tail_ticks = 1
			_check_blade_sweep_hits(_attack_damage, _attack_acuity_gain)
		else:
			if _attack_sweep_tail_ticks > 0:
				_attack_sweep_tail_ticks -= 1
				_check_blade_sweep_hits(_attack_damage, _attack_acuity_gain)
			if _attack_trail_started:
				_end_slash_trails()

		# Sakurai Kinetic Lunge Curve: compact coil step-in -> explosive active surge -> decisive boot-plant on follow-through!
		var fwd := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized()
		if in_windup:
			velocity.x = lerpf(velocity.x, fwd.x * maxf(1.3, _attack_lunge_speed * 0.42), clampf(7.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, fwd.z * maxf(1.3, _attack_lunge_speed * 0.42), clampf(7.0 * delta, 0.0, 1.0))
		elif in_active:
			velocity.x = lerpf(velocity.x, fwd.x * (_attack_lunge_speed * 1.12), clampf(15.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, fwd.z * (_attack_lunge_speed * 1.12), clampf(15.0 * delta, 0.0, 1.0))
		else:
			velocity.x = lerpf(velocity.x, 0.0, clampf(11.5 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(11.5 * delta, 0.0, 1.0))

		# 1. IASA Combo-Chain Cancel: right after follow-through impact pose registers, crossfade cleanly into next swing!
		#    Note: On a combo FINISHER (final hit of the weapon's unique chain), block immediate loop-restart so the player
		#    cannot spam back into Hit 1 without the brief post-combo recovery cooldown!
		if on_floor and past_cancel and not _attack_is_combo_finisher and not _buffered_attack_type.is_empty():
			var next_atk := _buffered_attack_type
			_buffered_attack_type = ""
			_buffered_attack_ticks = 0
			_attack_tick = -1
			_end_slash_trails()
			_combo_window_ticks = COMBO_CHAIN_WINDOW_TICKS
			var fired := false
			if next_atk == "normal":
				fired = _trigger_main_hand_normal()
			elif next_atk == "power":
				fired = _trigger_main_hand_power()
			elif next_atk == "offhand":
				fired = _trigger_offhand_attack()
			if fired:
				move_and_slide()
				_update_locomotion_blend(delta, Vector3(velocity.x, 0.0, velocity.z), false, false, false)
				_update_camera(delta, false)
				_update_hitbox_visuals()
				return

		# 2. IASA Move-Cancel Tail: pushing movement during trailing recovery smoothly walks out of stance!
		if on_floor and past_move_cancel and move_strength > 0.28:
			var was_fin := _attack_is_combo_finisher
			var fin_cd := _attack_loop_cooldown_ticks
			_attack_tick = -1
			_attack_is_combo_finisher = false
			_end_slash_trails()
			if was_fin:
				_combo_step = 0
				_offhand_combo_step = 0
				_combo_window_ticks = 0
				_combo_loop_cooldown_ticks = maxi(_combo_loop_cooldown_ticks, fin_cd)
				_buffered_attack_type = ""
				_buffered_attack_ticks = 0
			else:
				_combo_window_ticks = COMBO_CHAIN_WINDOW_TICKS
			if _anim_ctrl:
				_anim_ctrl.abort_full_action(0.14)
		elif past_unlock:
			# Unlock controls while letting the remaining graceful follow-through return-to-idle tail finish naturally!
			var was_fin_u := _attack_is_combo_finisher
			var fin_cd_u := _attack_loop_cooldown_ticks
			_attack_tick = -1
			_attack_is_combo_finisher = false
			_end_slash_trails()
			if was_fin_u:
				_combo_step = 0
				_offhand_combo_step = 0
				_combo_window_ticks = 0
				_combo_loop_cooldown_ticks = maxi(_combo_loop_cooldown_ticks, fin_cd_u)
				_buffered_attack_type = ""
				_buffered_attack_ticks = 0
			else:
				_combo_window_ticks = COMBO_CHAIN_WINDOW_TICKS
		else:
			move_and_slide()
			_update_locomotion_blend(delta, Vector3(velocity.x, 0.0, velocity.z), false, false, false)
			if use_sakurai and _attack_trail_started and not _anim_ctrl.is_attack_in_active_window():
				_end_slash_trails()
			_update_camera(delta, false)
			_update_hitbox_visuals()
			return

	if _action_lock_ticks > 0:
		_is_guarding = false
		_action_lock_ticks -= 1
		velocity.x = lerpf(velocity.x, 0.0, clampf(12.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(12.0 * delta, 0.0, 1.0))
		move_and_slide()
		_update_locomotion_blend(delta, Vector3(velocity.x, 0.0, velocity.z), false, false, false)
		_update_camera(delta, false)
		_update_hitbox_visuals()
		return

	# Mid-air Ledge Grab / Mantle / Vault: spamming B (sprint/roll) or A/Space (jump) while airborne grabs any climbable ledge ahead!
	if not on_floor and not _in_jump_attack and _climb_cooldown_ticks <= 0 and not _is_rolling and _action_lock_ticks <= 0:
		if Input.is_action_just_pressed("sprint") or _buffered_jump_ticks > 0:
			var air_dir := direction if move_strength > 0.20 else Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized()
			if _try_vault_or_mantle(air_dir, true):
				_dodge_held = false
				_buffered_roll_ticks = 0
				_buffered_jump_ticks = 0
				_update_camera(delta, false)
				_update_hitbox_visuals()
				return

	# Mid-air Jump Attack with drawn weapon (A + R1 / R2, OR A + L1 for Paired Dual Wield Plunge!)
	if not on_floor and _has_drawn_sword() and not _in_jump_attack:
		if not _buffered_attack_type.is_empty() and has_stamina_for_action():
			var is_paired_j := (_buffered_attack_type == "offhand" and is_powerstancing_drawn())
			var j_wt := CombatImpactCalculator.get_weapon_weight(inventory, equipped_weapon)
			_buffered_attack_type = ""
			_buffered_attack_ticks = 0
			spend_stamina(stamina_jump_attack_cost)
			_in_jump_attack = true
			_jump_attack_is_paired = is_paired_j
			visual.rotation.y = _get_attack_aim_yaw()
			var j_clip: StringName
			if is_paired_j and anim_player and anim_player.has_animation(&"DualLib/PairedJumpLight"):
				j_clip = &"DualLib/PairedJumpLight"
			else:
				j_clip = &"MeleeLib/HeavyJumpAttack" if InventorySystem.is_weapon_two_handed(equipped_weapon) else &"MeleeLib/LightJumpAttack"
			if _anim_ctrl:
				_anim_ctrl.play_full_action(j_clip, 0.50 * CombatImpactCalculator.get_weapon_swing_speed_mult(j_wt) + 0.14, 0.08, 0.16)

	# Face buttons & triggers (upper-body actions do NOT early-return so legs keep moving fluidly!)
	if _dialogue_exit_cooldown_ticks <= 0 and on_floor and _handle_action_buttons():
		# Only early-return if a full-body weapon swing or hard lock started
		if _attack_tick >= 0 or _action_lock_ticks > 0:
			move_and_slide()
			_update_locomotion_blend(delta, Vector3(velocity.x, 0.0, velocity.z), false, false, false)
			_update_camera(delta, false)
			_update_hitbox_visuals()
			return

	# A / Space: Vault / Ledge Mantle (3/4 height) or normal Jump (8-tick jump buffer + 4-tick coyote grace!)
	var jumped_this_frame := false
	if _buffered_jump_ticks > 0 and (on_floor or _coyote_ticks > 0):
		_buffered_jump_ticks = 0
		_coyote_ticks = 0
		if on_floor and _climb_cooldown_ticks <= 0 and move_strength > 0.35 and _try_vault_or_mantle(direction):
			_update_camera(delta, false)
			_update_hitbox_visuals()
			return
		else:
			if _is_crouching:
				_set_crouch(false)
			velocity.y = jump_velocity
			jumped_this_frame = true
			if _traversal_dust != null:
				_traversal_dust.emit_jump_burst(global_position, _get_ground_dust_tint())

	# L1 / RMB holds Guard when NOT dual-wielding; when dual-wielding two 1H weapons, L1 executes Dual/Off-Hand attacks!
	_is_guarding = (not is_dual_wielding_drawn()) and Input.is_action_pressed("offhand_normal") and on_floor
	var is_alt_walk := Input.is_key_pressed(KEY_ALT)
	var wants_sprint := _dodge_became_sprint and Input.is_action_pressed("sprint") and move_strength > 0.35 and not is_alt_walk and not _is_guarding
	# Comfortable Elden Ring rule: sprinting Out of Combat is FREE; In Combat drains light stamina only while moving!
	var can_sprint := (not _in_combat) or (stamina >= 1.0)
	var is_sprinting := wants_sprint and can_sprint
	if is_sprinting and _is_crouching:
		_set_crouch(false)
	if is_sprinting and _in_combat and on_floor:
		spend_stamina(stamina_sprint_cost_per_sec * delta, true)
		_stamina_regen_delay = maxi(_stamina_regen_delay, 10)
	else:
		_tick_stamina_regen(delta)

	var spd_mult := float(_effective_stats.get("move_speed_mult", 1.0))
	var is_locked_strafe := (_lock_target != null and is_instance_valid(_lock_target) and not is_sprinting)
	var max_move_speed := walk_speed * spd_mult
	if _is_crouching:
		max_move_speed = crouch_speed * spd_mult
	elif _upper_action_ticks > 0:
		# Fluid walk-through momentum while punching, drinking potion, or casting spell!
		max_move_speed = walk_speed * spd_mult * _upper_move_mult
	elif _is_guarding or is_alt_walk:
		max_move_speed = slow_walk_speed
	elif is_sprinting:
		max_move_speed = sprint_speed * spd_mult
	elif is_locked_strafe and move_strength > 0.0:
		# Elden Ring directional lock-on strafe speeds (forward 1.0x, side 0.88x, backpedal 0.78x)
		var char_fwd := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized()
		var along := direction.dot(char_fwd)
		if along < -0.5:
			max_move_speed *= 0.78
		elif along < 0.5:
			max_move_speed *= 0.88

	# Organic slope-aware traversal physics: subtle downhill glide & uphill climb weight
	if on_floor and move_strength > 0.1 and not _is_guarding and not _is_crouching:
		var fn := get_floor_normal()
		var slope_along := direction.dot(Vector3(fn.x, 0.0, fn.z))
		if slope_along > 0.08:
			max_move_speed *= 1.0 + clampf((slope_along - 0.08) / 0.42, 0.0, 1.0) * slope_downhill_boost
		elif slope_along < -0.10:
			max_move_speed *= 1.0 - clampf((-slope_along - 0.10) / 0.42, 0.0, 1.0) * slope_uphill_drag

	var curved_strength := pow(move_strength, 1.15)
	var desired_speed := max_move_speed * curved_strength

	var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	if move_strength > 0.0:
		var accel := ground_accel if on_floor else air_accel
		horiz_vel = horiz_vel.lerp(direction * desired_speed, clampf(accel * delta, 0.0, 1.0))
	else:
		var decel := ground_decel if on_floor else air_accel * 0.4
		horiz_vel = horiz_vel.lerp(Vector3.ZERO, clampf(decel * delta, 0.0, 1.0))

	# Character facing orientation + subtle sprint turn-banking lean:
	# 1. During upper-body punch/cast -> track live L3 input (or Lock-On target)
	# 2. While locked on & not sprinting -> face target smoothly for 8-direction footwork!
	# 3. Free movement (or sprinting) -> face movement direction!
	var target_bank := 0.0
	if _upper_action_ticks > 0 and _upper_is_punch:
		visual.rotation.y = lerp_angle(visual.rotation.y, _get_attack_aim_yaw(), clampf(22.0 * delta, 0.0, 1.0))
	elif is_locked_strafe:
		var to_target := _lock_target.global_position - global_position
		var lock_yaw := atan2(to_target.x, to_target.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, lock_yaw, clampf(14.0 * delta, 0.0, 1.0))
	elif move_strength > 0.0:
		var target_yaw := atan2(direction.x, direction.z)
		if is_sprinting and on_floor and horiz_vel.length() > walk_speed * 1.15:
			var yaw_err := wrapf(target_yaw - visual.rotation.y, -PI, PI)
			target_bank = clampf(-yaw_err * 0.16, -sprint_bank_max_rad, sprint_bank_max_rad)
		visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))
	_visual_bank_rad = lerpf(_visual_bank_rad, target_bank, clampf(10.0 * delta, 0.0, 1.0))
	visual.rotation.z = _visual_bank_rad

	# Tactile PSX sprint stride dust puffs (1 draw call pooled, zero lights!)
	if is_sprinting and on_floor and horiz_vel.length() > walk_speed * 1.25:
		_sprint_dust_ticks += 1
		if _sprint_dust_ticks >= 9:
			_sprint_dust_ticks = 0
			if _traversal_dust != null:
				_traversal_dust.emit_step_puff(global_position, horiz_vel, _get_ground_dust_tint())
	else:
		_sprint_dust_ticks = 4

	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.z

	move_and_slide()
	_update_camera(delta, is_sprinting and horiz_vel.length() > walk_speed * 1.15)
	_update_locomotion_blend(delta, horiz_vel, is_sprinting, _is_guarding, jumped_this_frame)
	_update_hitbox_visuals()


# ---------------------------------------------------------------------------
# STAMINA, ARCANE POOL & ACUITY ADAPTATION (30 TPS)
# ---------------------------------------------------------------------------

func has_stamina_for_action() -> bool:
	return stamina >= 1.0


func spend_stamina(amount: float, is_continuous: bool = false) -> bool:
	if amount <= 0.0:
		return true
	if stamina < 1.0:
		return false
	stamina = maxf(0.0, stamina - amount)
	guard_posture = stamina
	if stamina <= 0.0:
		_stamina_regen_delay = maxi(_stamina_regen_delay, stamina_exhausted_delay_ticks)
	else:
		_stamina_regen_delay = maxi(_stamina_regen_delay, stamina_regen_delay_ticks)
	stamina_changed.emit(stamina, max_stamina, not is_continuous)
	return true


func restore_stamina(amount: float) -> void:
	if amount <= 0.0:
		return
	stamina = minf(max_stamina, stamina + amount)
	guard_posture = stamina
	stamina_changed.emit(stamina, max_stamina, false)


func _tick_stamina_regen(delta: float) -> void:
	if _stamina_regen_delay > 0:
		_stamina_regen_delay -= 1
		return
	if stamina < max_stamina:
		var guard_mult := stamina_guard_regen_mult if _is_guarding else 1.0
		var buff_mult := float(_effective_stats.get("stamina_regen_mult", 1.0))
		stamina = minf(max_stamina, stamina + stamina_regen_rate * guard_mult * buff_mult * delta)
		guard_posture = stamina
		stamina_changed.emit(stamina, max_stamina, false)


func _tick_arcane_and_acuity(delta: float) -> void:
	# Gentle passive Arcane regen
	if arcane < max_arcane:
		arcane = minf(max_arcane, arcane + arcane_passive_regen * delta)
		arcane_changed.emit(arcane, max_arcane, false)

	# Tick Aegis of Ash self-buff timer (30 TPS)
	if _arcane_buff_ticks > 0:
		_arcane_buff_ticks -= 1
		if _arcane_buff_ticks == 0:
			_recalculate_stats(false)
			banner_requested.emit("AEGIS OF ASH FADED", Color(0.76, 0.80, 0.82), 42)
			if acuity_light and not _acuity_active:
				acuity_light.visible = false
		elif acuity_light and not _acuity_active:
			acuity_light.visible = true
			acuity_light.light_color = Color(0.46, 0.94, 0.86)
			acuity_light.light_energy = 1.45

	# Acuity: continuous gradual decay (even in combat!) after brief grace period; active UNBROKEN drains steadily
	if _acuity_active:
		_acuity_pulse_tick += 1
		var drain_rate := max_acuity / maxf(1.0, acuity_duration_sec)
		acuity = maxf(0.0, acuity - drain_rate * delta)
		if acuity_light:
			acuity_light.visible = true
			acuity_light.light_color = Color(0.98, 0.90, 0.56)
			acuity_light.light_energy = 1.9 + 0.65 * sin(float(_acuity_pulse_tick) * 0.35)
		acuity_changed.emit(acuity, max_acuity, true)
		if acuity <= 0.0:
			_deactivate_acuity()
	else:
		if _acuity_decay_delay > 0:
			_acuity_decay_delay -= 1
		elif acuity > 0.0:
			var rate := acuity_combat_decay_rate if _in_combat else acuity_idle_decay_rate
			acuity = maxf(0.0, acuity - rate * delta)
			acuity_changed.emit(acuity, max_acuity, false)


func activate_arcane_buff(duration_ticks: int = 450) -> void:
	_arcane_buff_ticks = maxi(_arcane_buff_ticks, duration_ticks)
	_recalculate_stats(false)
	banner_requested.emit("AEGIS OF ASH  ·  +25% DMG / -25% TAKEN", Color(0.98, 0.86, 0.46), 60)


func is_arcane_buff_active() -> bool:
	return _arcane_buff_ticks > 0


func enter_combat(duration_ticks: int = -1) -> void:
	var dur := combat_timeout_ticks if duration_ticks < 0 else duration_ticks
	_combat_timer_ticks = maxi(_combat_timer_ticks, dur)
	if not _in_combat:
		_set_combat_state(true)


func is_in_combat() -> bool:
	return _in_combat


func _set_combat_state(active: bool) -> void:
	if _in_combat == active:
		return
	_in_combat = active
	if _in_combat and _is_crouching:
		_set_crouch(false)
	combat_state_changed.emit(_in_combat)


func _update_combat_state() -> void:
	# Combat state is triggered strictly when at least one alive enemy or hostile NPC is engaged with the player
	# (2.0s inside enemy vision cone or provoked) and exits once player escapes for 5.0s!
	var any_enemy_alerted := false
	for node in get_tree().get_nodes_in_group("damageable"):
		if is_instance_valid(node) and node.has_method("is_engaged_with_player") and bool(node.is_engaged_with_player()):
			any_enemy_alerted = true
			break

	if any_enemy_alerted:
		if not _in_combat:
			_set_combat_state(true)
	elif _in_combat:
		_set_combat_state(false)


func add_acuity(base_amount: float) -> void:
	if _is_dead or base_amount <= 0.0:
		return
	var gain_mult := float(_effective_stats.get("acuity_gain_mult", 1.0))
	if _acuity_active:
		# Clean hits/parries/dodges modestly sustain Peak Acuity without making it infinite
		acuity = minf(max_acuity, acuity + base_amount * 0.25)
		acuity_changed.emit(acuity, max_acuity, true)
		return

	acuity = minf(max_acuity, acuity + base_amount * gain_mult)
	_acuity_decay_delay = acuity_decay_delay_ticks
	if acuity >= max_acuity:
		_activate_acuity()
	else:
		acuity_changed.emit(acuity, max_acuity, false)


func is_acuity_active() -> bool:
	return _acuity_active


func _activate_acuity() -> void:
	_acuity_active = true
	acuity = max_acuity
	_acuity_pulse_tick = 0
	_recalculate_stats(false)
	if acuity_light:
		acuity_light.visible = true
	banner_requested.emit("PEAK ACUITY  ·  UNBROKEN", Color(0.98, 0.90, 0.56), 72)
	acuity_unleashed.emit()


func _deactivate_acuity() -> void:
	var was_active := _acuity_active
	_acuity_active = false
	acuity = 0.0
	_acuity_decay_delay = 0
	if acuity_light:
		acuity_light.visible = false
	_recalculate_stats(false)
	acuity_changed.emit(acuity, max_acuity, false)
	if was_active:
		acuity_ended.emit()


func _break_acuity_on_hit() -> void:
	# Taking a direct hit wipes all accumulated Acuity (and breaks Peak Acuity)!
	if acuity <= 0.0 and not _acuity_active:
		return
	_deactivate_acuity()


func restore_arcane(amount: float) -> void:
	if amount <= 0.0 or arcane >= max_arcane:
		return
	arcane = minf(max_arcane, arcane + amount)
	arcane_changed.emit(arcane, max_arcane, false)


func _update_minimap_feed() -> void:
	if player_hud and camera and player_hud.has_method("update_minimap"):
		player_hud.update_minimap(self, visual.rotation.y, -camera.global_basis.z)


# ---------------------------------------------------------------------------
# ACTIONS, QUICK-SLOTS, ARCANE SPELL & CONSUMABLES
# ---------------------------------------------------------------------------

func _handle_quick_slot_cycles() -> void:
	if inventory == null or _dialogue_exit_cooldown_ticks > 0:
		return
	# D-Pad Right (and 2 / H): ONLY Sheathe / Unsheathe current weapon (back if > medium, hip if <= medium)!
	if _buffered_sheathe_ticks > 0 and _attack_tick < 0 and _action_lock_ticks <= 0 and not _is_rolling and _sheathe_anim_ticks <= 0:
		_buffered_sheathe_ticks = 0
		toggle_sheathe_weapon()
	# 5 / T: Cycle Arcane Spell (Projectile -> Area -> Hitscan Cast -> Conjure -> Buff)
	if Input.is_action_just_pressed("cycle_spell"):
		var sp := inventory.cycle_spell()
		if not sp.is_empty():
			banner_requested.emit("SPELL [%s]: %s" % [str(sp.get("type_tag", "ARC")), str(sp.get("name", "")).to_upper()], sp.get("color", Color(0.32, 0.88, 0.96)), 42)
	# Hold D-Pad Up (>= 0.35s) on controller also cycles Arcane Spell cleanly!
	if _using_gamepad and Input.is_action_pressed("cast_arcane"):
		_dpad_up_hold_ticks += 1
		if _dpad_up_hold_ticks == 11:
			_dpad_up_cycled = true
			var sp := inventory.cycle_spell()
			if not sp.is_empty():
				banner_requested.emit("SPELL [%s]: %s" % [str(sp.get("type_tag", "ARC")), str(sp.get("name", "")).to_upper()], sp.get("color", Color(0.32, 0.88, 0.96)), 42)
	elif not Input.is_action_pressed("cast_arcane"):
		_dpad_up_hold_ticks = 0
		_dpad_up_cycled = false
	if Input.is_action_just_pressed("cycle_consumable"):
		inventory.cycle_consumable()
	if Input.is_action_just_pressed("cycle_relic"):
		var rid := inventory.cycle_relic()
		var rname := "None" if rid.is_empty() else str(inventory.get_item_def(rid).get("name", rid))
		banner_requested.emit("RELIC: " + rname.to_upper(), Color(0.56, 0.90, 0.78), 40)


func _handle_action_buttons() -> bool:
	# Y / E: Interact / Pick Up
	if Input.is_action_just_pressed("interact"):
		_trigger_interact()
		return false

	# 1 / D-Pad Up: Cast slotted Arcane Spell (Projectile / Area / Hitscan / Conjure / Buff)
	if Input.is_action_just_pressed("cast_arcane") and not _dpad_up_cycled:
		return _trigger_cast_arcane()

	# X / R: Use active Quick-Belt Consumable
	if Input.is_action_just_pressed("use_item"):
		if inventory and not inventory.active_consumable_id.is_empty():
			return _apply_consumable_by_id(inventory.active_consumable_id, true)
		return false

	# R1 / LMB, R2 / Q & Dual-Wield L1 / RMB: Execute buffered attack on the FIRST legal frame (never drops taps!)
	if not _buffered_attack_type.is_empty():
		if _upper_action_ticks <= 0 and _sheathe_anim_ticks <= 0:
			var next_atk := _buffered_attack_type
			var ok := false
			if next_atk == "normal":
				ok = _trigger_main_hand_normal()
			elif next_atk == "power":
				ok = _trigger_main_hand_power()
			elif next_atk == "offhand":
				ok = _trigger_offhand_attack()
			if ok:
				_buffered_attack_type = ""
				_buffered_attack_ticks = 0
				return true

	# L2 / F: Neutral Real-Time Parry OR Path of the Shattered Edge Crimson Burst
	if _buffered_parry_ticks > 0 and _upper_action_ticks <= 2 and _sheathe_anim_ticks <= 0 and has_stamina_for_action():
		var use_burst := bool(_effective_stats.get("parry_burst_replace", false))
		if use_burst:
			_buffered_parry_ticks = 0
			spend_stamina(stamina_1h_heavy_cost)
			_set_crouch(false)
			visual.rotation.y = _get_attack_aim_yaw()
			_action_lock_ticks = 15
			var phys_m := float(_effective_stats.get("phys_dmg_mult", 1.0))
			var poise_m := float(_effective_stats.get("poise_dmg_mult", 1.0))
			SpellSystem.execute_shatter_burst(self, phys_m, poise_m)
			banner_requested.emit("SHATTER BURST!", Color(0.98, 0.42, 0.28), 34)
			if _anim_ctrl:
				var burst_clip: StringName = &"UAL2/Shield_Dash" if (anim_player and anim_player.has_animation(&"UAL2/Shield_Dash")) else &"MeleeLib/GuardParry"
				_anim_ctrl.play_full_action(burst_clip, 1.35, 0.06, 0.16)
			return true
		elif bool(_effective_stats.get("parry_enabled", true)):
			_buffered_parry_ticks = 0
			spend_stamina(stamina_parry_cost)
			_set_crouch(false)
			visual.rotation.y = _get_attack_aim_yaw()
			var bonus_win := int(_effective_stats.get("parry_window_bonus", 0))
			_action_lock_ticks = 11
			_parry_active_ticks = 8 + bonus_win
			if _anim_ctrl:
				var parry_clip: StringName = &"UAL2/Shield_OneShot" if (anim_player and anim_player.has_animation(&"UAL2/Shield_OneShot")) else &"MeleeLib/GuardParry"
				_anim_ctrl.play_upper_action(parry_clip, 1.35, 0.05, 0.14)
			return true

	return false


func _trigger_cast_arcane() -> bool:
	if inventory == null or _upper_action_ticks > 2:
		return false
	var spell := inventory.get_active_spell()
	if spell.is_empty():
		banner_requested.emit("NO SPELL LEARNED YET", Color(0.68, 0.76, 0.82), 42)
		return false
	var cost_mult := float(_effective_stats.get("arcane_cost_mult", 1.0))
	var cost := float(spell.get("arcane_cost", 20.0)) * cost_mult
	if arcane < cost:
		banner_requested.emit("INSUFFICIENT ARCANE", Color(0.56, 0.78, 0.96), 36)
		return false
	arcane = maxf(0.0, arcane - cost)
	arcane_changed.emit(arcane, max_arcane, true)

	_set_crouch(false)
	_upper_action_ticks = 15
	_upper_is_punch = true
	_upper_move_mult = 0.60
	_pending_spell_ticks = 5
	visual.rotation.y = lerp_angle(visual.rotation.y, _get_attack_aim_yaw(), 0.70)
	if _anim_ctrl:
		var stype := str(spell.get("spell_type", "projectile"))
		var use_throw := (stype == "projectile" or stype == "area") and anim_player and anim_player.has_animation(&"UAL2/OverhandThrow")
		var spell_clip: StringName = &"UAL2/OverhandThrow" if use_throw else &"UAL/Spell_Simple_Shoot"
		_anim_ctrl.play_upper_action(spell_clip, 1.48 if use_throw else 1.35, 0.08, 0.16)
	return true


func _spawn_arcane_bolt() -> void:
	if inventory == null:
		return
	var spell := inventory.get_active_spell()
	if spell.is_empty():
		return
	var arc_mult := float(_effective_stats.get("arcane_dmg_mult", 1.0))
	var poise_mult := float(_effective_stats.get("poise_dmg_mult", 1.0))
	var acuity_bonus := float(_effective_stats.get("spell_acuity_bonus", 0.0))
	SpellSystem.execute_spell(self, spell, arc_mult, poise_mult, acuity_bonus)
	spell_cast.emit(str(spell.get("id", "")))


func _apply_consumable_by_id(item_id: String, play_action_anim: bool) -> bool:
	if inventory == null:
		return false
	var effect := inventory.consume_item(item_id)
	if effect.is_empty():
		banner_requested.emit("NO CHARGES REMAINING", Color(0.84, 0.44, 0.36), 36)
		return false
	if effect.has("heal_hp"):
		heal(float(effect["heal_hp"]))
	if effect.has("restore_arcane"):
		restore_arcane(float(effect["restore_arcane"]))
	if effect.has("add_acuity"):
		add_acuity(float(effect["add_acuity"]))
	if effect.has("add_withershards"):
		var s_gain := int(effect["add_withershards"])
		grant_currency(s_gain, 0, "IMBUED +%d WITHERSHARDS" % s_gain)
	if effect.has("add_coins"):
		var c_gain := int(effect["add_coins"])
		grant_currency(0, c_gain, "+%d COINS" % c_gain)
	if effect.has("learn_spell"):
		var sid := str(effect["learn_spell"])
		if inventory.learn_spell(sid, true):
			banner_requested.emit("SPELL LEARNED: " + sid.replace("_", " ").to_upper(), Color(0.86, 0.98, 0.72), 110)
			spell_learned.emit(sid)
	if play_action_anim:
		_set_crouch(false)
		# Elden Ring-style slow-walk while drinking flask!
		_upper_action_ticks = 18
		_upper_is_punch = false
		_upper_move_mult = 0.54
		if _anim_ctrl:
			var cons_clip: StringName = &"UAL2/Consume" if (anim_player and anim_player.has_animation(&"UAL2/Consume")) else &"MeleeLib/UsePotion"
			_anim_ctrl.play_upper_action(cons_clip, 1.38, 0.10, 0.18)
	return true


# ---------------------------------------------------------------------------
# WORLD INTERACTION, LOOT GRANTS & SOUL SHRINE CHECKPOINT / RESPAWN LOOP
# ---------------------------------------------------------------------------

func grant_weapon(weapon_id: String, display_name: String = "") -> void:
	if inventory:
		inventory.add_gear(weapon_id, false)
		inventory.equip_gear(weapon_id)
	else:
		equip_weapon(weapon_id)
	var label := display_name if not display_name.is_empty() else weapon_id.capitalize()
	banner_requested.emit("ACQUIRED: " + label.to_upper(), Color(0.86, 0.90, 0.96), 72)


func grant_item(item_id: String, amount: int = 1, auto_equip: bool = true) -> void:
	if inventory == null:
		return
	var def := inventory.get_item_def(item_id)
	if def.is_empty():
		return
	var eff: Dictionary = def.get("effect", {})
	if eff.has("learn_spell"):
		var sid := str(eff["learn_spell"])
		if inventory.learn_spell(sid, true):
			banner_requested.emit("SPELL LEARNED: " + sid.replace("_", " ").to_upper(), Color(0.86, 0.98, 0.72), 110)
			spell_learned.emit(sid)
			return
	var added := false
	if str(def.get("category", "")) == "gear":
		added = inventory.add_gear(item_id, auto_equip)
	else:
		added = inventory.add_world_item(item_id, amount)
	if added:
		var suffix := " x%d" % amount if amount > 1 else ""
		banner_requested.emit("ACQUIRED: " + str(def.get("name", item_id)).to_upper() + suffix, def.get("color", Color(0.92, 0.86, 0.64)), 68)


func grant_currency(shards: int, coins_amount: int, banner_text: String = "") -> void:
	if inventory:
		if shards != 0:
			inventory.add_withershards(shards)
		if coins_amount != 0:
			inventory.add_coins(coins_amount)
	if not banner_text.is_empty():
		banner_requested.emit(banner_text, Color(0.46, 0.94, 0.78), 64)


func grant_loot_entry(entry: Dictionary, emit_banner: bool = true) -> String:
	if inventory == null:
		return ""
	var iid := str(entry.get("item_id", ""))
	var amt := maxi(1, int(entry.get("amount", 1)))
	var coins_amt := int(entry.get("coins", 0))
	var shards_amt := int(entry.get("shards", 0))
	var auto_eq := bool(entry.get("auto_equip", false))

	if not iid.is_empty():
		var def := inventory.get_item_def(iid)
		if def.is_empty():
			return ""
		var eff: Dictionary = def.get("effect", {})
		if eff.has("learn_spell"):
			var sid := str(eff["learn_spell"])
			inventory.learn_spell(sid, true)
			var sp_label := "SPELL: " + sid.replace("_", " ").to_upper()
			if emit_banner:
				banner_requested.emit("SPELL LEARNED: " + sid.replace("_", " ").to_upper(), Color(0.86, 0.98, 0.72), 96)
			return sp_label
		var added := false
		if str(def.get("category", "")) == "gear":
			added = inventory.add_gear(iid, auto_eq)
		else:
			added = inventory.add_world_item(iid, amt)
		if added:
			var label := str(def.get("name", iid)).to_upper() + (" ×%d" % amt if amt > 1 else "")
			if emit_banner:
				banner_requested.emit("LOOTED: " + label, def.get("color", Color(0.92, 0.86, 0.64)), 56)
			return label
		return ""

	var parts: Array[String] = []
	if shards_amt > 0:
		inventory.add_withershards(shards_amt)
		parts.append("+%d SHARDS" % shards_amt)
	if coins_amt > 0:
		inventory.add_coins(coins_amt)
		parts.append("+%d COINS" % coins_amt)
	var cur_label := " · ".join(parts)
	if emit_banner and not cur_label.is_empty():
		banner_requested.emit("LOOTED: " + cur_label, Color(0.98, 0.84, 0.36), 56)
	return cur_label


func grant_loot_batch(entries: Array[Dictionary]) -> void:
	var labels: Array[String] = []
	var learned_spell_msg := ""
	for entry in entries:
		var lbl := grant_loot_entry(entry, false)
		if lbl.begins_with("SPELL: "):
			learned_spell_msg = lbl
		elif not lbl.is_empty():
			labels.append(lbl)
	if not learned_spell_msg.is_empty():
		banner_requested.emit("SPELL LEARNED: " + learned_spell_msg.trim_prefix("SPELL: "), Color(0.86, 0.98, 0.72), 96)
		return
	if labels.is_empty():
		return
	var summary := ""
	if labels.size() <= 3:
		summary = " · ".join(labels)
	else:
		summary = "%s · %s +%d MORE" % [labels[0], labels[1], labels.size() - 2]
	banner_requested.emit("LOOTED: " + summary, Color(0.94, 0.86, 0.56), 68)


func kindle_soul_shrine(shrine: Node3D) -> void:
	if _is_dead:
		return
	_active_shrine = shrine
	if shrine and shrine.has_method("get_respawn_pose"):
		var pose: Dictionary = shrine.get_respawn_pose(global_position)
		_respawn_pos = pose.get("pos", global_position)
		_respawn_yaw = float(pose.get("yaw", visual.rotation.y))
		visual.rotation.y = _respawn_yaw
	else:
		_respawn_pos = global_position
		_respawn_yaw = visual.rotation.y

	_clear_combat_states()
	_set_crouch(false)
	velocity = Vector3.ZERO
	_combat_timer_ticks = 0
	_set_combat_state(false)

	# Play Mixamo shrine-imbue interact animation + emerald glow burst + "SHRINE IMBUED" banner!
	_in_shrine_menu = true
	_shrine_phase = "imbuing"
	_shrine_phase_ticks = 0
	if interact_prompt_ui and interact_prompt_ui.has_method("hide_prompt"):
		interact_prompt_ui.hide_prompt()
	_capture_world_fog_state()
	if _anim_ctrl:
		var imbue_clip: StringName = &"UAL/Interact" if (anim_player and anim_player.has_animation(&"UAL/Interact")) else &"UAL/Spell_Simple_Enter"
		_anim_ctrl.play_full_action(imbue_clip, 0.85, 0.08, 0.18)

	banner_requested.emit("SHRINE IMBUED", Color(0.42, 1.0, 0.64), 96)
	var tree := get_tree()
	if tree != null and tree.root != null:
		var ov := tree.root.find_child("AreaTitleOverlay", true, false) as AreaTitleOverlay
		if ov != null:
			ov.show_area_arrival("SHRINE IMBUED", false, "SOUL ANCHOR AWAKENED", "")


func rest_at_soul_shrine(shrine: Node3D, was_already_kindled: bool) -> void:
	if _in_shrine_menu or _is_dead:
		return
	_active_shrine = shrine
	_shrine_was_kindled = was_already_kindled
	if shrine and shrine.has_method("get_respawn_pose"):
		var pose: Dictionary = shrine.get_respawn_pose(global_position)
		_respawn_pos = pose.get("pos", global_position)
		_respawn_yaw = float(pose.get("yaw", visual.rotation.y))
		visual.rotation.y = _respawn_yaw
	else:
		_respawn_pos = global_position
		_respawn_yaw = visual.rotation.y

	_clear_combat_states()
	_set_crouch(false)
	velocity = Vector3.ZERO
	_combat_timer_ticks = 0
	_set_combat_state(false)

	# Dark Souls-style emerald-green fog sit-down ritual:
	#   1. Play Sitting_Enter immediately while thick swirling green fog engulfs screen (menu stays CLOSED!)
	#   2. Behind peak green fog (tick 22): heal vitals, refill vials & reset world enemies!
	#   3. Once seated into Sitting_Idle (tick 42): green fog parts cleanly -> open Shrine Hub (Level Up / Path / Inventory / Resume)!
	_is_sitting_at_shrine = true
	_in_shrine_menu = true
	_shrine_phase = "sitting_down"
	_shrine_phase_ticks = 0
	if interact_prompt_ui and interact_prompt_ui.has_method("hide_prompt"):
		interact_prompt_ui.hide_prompt()
	if player_hud and player_hud.has_method("set_hud_visible"):
		player_hud.set_hud_visible(false)
	_capture_world_fog_state()
	if _anim_ctrl:
		_anim_ctrl.enter_sit_rest()


func _capture_world_fog_state() -> void:
	_shrine_world_env = null
	var root_scn := get_tree().current_scene if get_tree() else null
	if root_scn:
		_shrine_world_env = root_scn.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if _shrine_world_env and _shrine_world_env.environment:
		var env := _shrine_world_env.environment
		_shrine_saved_fog_enabled = env.fog_enabled
		_shrine_saved_fog_mode = env.fog_mode
		_shrine_saved_fog_color = env.fog_light_color
		_shrine_saved_fog_density = env.fog_density


func _apply_shrine_green_fog(intensity: float, delta: float) -> void:
	if _shrine_ui and _shrine_ui.has_method("set_fog_intensity"):
		_shrine_ui.set_fog_intensity(intensity, delta)
	if _shrine_world_env and is_instance_valid(_shrine_world_env) and _shrine_world_env.environment:
		var env := _shrine_world_env.environment
		if intensity > 0.01:
			env.fog_enabled = true
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = _shrine_saved_fog_color.lerp(Color(0.14, 0.56, 0.36), intensity)
			env.fog_density = lerpf(_shrine_saved_fog_density if (_shrine_saved_fog_enabled and _shrine_saved_fog_mode == Environment.FOG_MODE_EXPONENTIAL) else 0.0, 0.38, intensity * intensity)
		else:
			env.fog_enabled = _shrine_saved_fog_enabled
			env.fog_mode = _shrine_saved_fog_mode
			env.fog_light_color = _shrine_saved_fog_color
			env.fog_density = _shrine_saved_fog_density


func _step_soul_shrine_rest(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if not is_on_floor():
		velocity.y -= fall_gravity * delta
		move_and_slide()
	if _two_hand_ik:
		_two_hand_ik.target_weight = 0.0
		_two_hand_ik.loco_assist_weight = 0.0

	if _shrine_phase == "imbuing":
		_shrine_phase_ticks += 1
		if _anim_ctrl:
			_anim_ctrl.tick_full_action_only(delta)
		# Soft emerald energy pulse while channeling into the Soul Shrine (36 ticks = 1.2s @ 30 TPS)
		var u := clampf(float(_shrine_phase_ticks) / 36.0, 0.0, 1.0)
		var pulse := sin(u * PI) * 0.28
		_apply_shrine_green_fog(pulse, delta)
		if _shrine_phase_ticks >= 36:
			_apply_shrine_green_fog(0.0, delta)
			var done_shrine := _active_shrine
			_shrine_phase = ""
			_in_shrine_menu = false
			_dialogue_exit_cooldown_ticks = 4
			shrine_imbue_finished.emit(done_shrine)
		_update_camera(delta, false)
		return

	if _shrine_phase == "sitting_down":
		_shrine_phase_ticks += 1
		var fog_a := 0.0
		if _shrine_phase_ticks <= SHRINE_FOG_IN_TICKS:
			var u := clampf(float(_shrine_phase_ticks) / float(SHRINE_FOG_IN_TICKS), 0.0, 1.0)
			fog_a = u * u * (3.0 - 2.0 * u)
		elif _shrine_phase_ticks <= SHRINE_FOG_HOLD_TICKS:
			fog_a = 1.0
		else:
			var u := clampf(float(_shrine_phase_ticks - SHRINE_FOG_HOLD_TICKS) / float(SHRINE_FOG_CLEAR_TICKS - SHRINE_FOG_HOLD_TICKS), 0.0, 1.0)
			fog_a = 1.0 - (u * u * (3.0 - 2.0 * u))
		_apply_shrine_green_fog(fog_a, delta)

		# Perform silent world reset, full heal & vial refill right inside peak green fog (tick 22)!
		if _shrine_phase_ticks == 22:
			_stamina_regen_delay = 0
			var healed := max_hp - hp
			hp = max_hp
			stamina = max_stamina
			guard_posture = max_stamina
			arcane = max_arcane
			if inventory:
				inventory.refill_shrine_consumables()
			health_changed.emit(hp, max_hp, healed if healed > 0.5 else 0.0)
			stamina_changed.emit(stamina, max_stamina, false)
			arcane_changed.emit(arcane, max_arcane, false)
			_reset_world_enemies()
			if quests != null:
				quests.on_shrine_rested()

		if _shrine_phase_ticks >= SHRINE_FOG_CLEAR_TICKS:
			_apply_shrine_green_fog(0.0, delta)
			_shrine_phase = "seated_menu"
			var msg := "RESTED AT SOUL SHRINE" if _shrine_was_kindled else "SOUL SHRINE KINDLED  ·  CHECKPOINT SET"
			if player_hud and player_hud.has_method("set_hud_visible"):
				player_hud.set_hud_visible(true)
			banner_requested.emit(msg, Color(0.42, 0.96, 0.70), 82)
			if _shrine_ui != null and inventory != null:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
				_shrine_ui.open_menu(inventory, _using_gamepad, "hub")
				if screen_stack and _shrine_ui.root_control:
					screen_stack.push_screen("soul_shrine", _shrine_ui.root_control, _shrine_ui.get_default_focus_control())

	elif _shrine_phase == "standing_up":
		_shrine_phase_ticks += 1
		if _anim_ctrl:
			_anim_ctrl.tick_full_action_only(delta)
		if _shrine_phase_ticks >= SHRINE_STAND_TICKS:
			_shrine_phase = ""
			_is_sitting_at_shrine = false
			_in_shrine_menu = false
			_dialogue_exit_cooldown_ticks = 4
			if player_hud and player_hud.has_method("set_hud_visible"):
				player_hud.set_hud_visible(true)

	_update_camera(delta, false)


func _reset_world_enemies() -> void:
	PsxBloodDecalPool.clear_all(get_tree())
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and node.has_method("reset_for_shrine_respawn"):
			node.reset_for_shrine_respawn()


func is_using_gamepad() -> bool:
	return _using_gamepad


func trigger_instant_death() -> void:
	if _is_dead:
		return
	hp = 0.0
	health_changed.emit(0.0, max_hp, -max_hp)
	_begin_death_sequence()


func _begin_death_sequence() -> void:
	if _is_dead:
		return
	_is_dead = true
	if _in_dialogue and dialogue_ui:
		dialogue_ui.close_dialogue()
	if _in_inventory and inventory_ui:
		inventory_ui.close_menu()
	if _in_pause_menu and _pause_ui:
		_pause_ui.close_menu(false)
		if screen_stack:
			screen_stack.pop_screen("pause_menu")
		_in_pause_menu = false
	if _in_shrine_menu and _shrine_ui:
		_apply_shrine_green_fog(0.0, 0.0333)
		_shrine_phase = ""
		_shrine_ui.close_menu()
		_in_shrine_menu = false
	if _in_service_menu:
		if _blacksmith_ui and _blacksmith_ui.is_open:
			_blacksmith_ui.close_menu()
		if _shop_ui and _shop_ui.is_open:
			_shop_ui.close_menu()
	if _in_loot_menu and _loot_ui and _loot_ui.is_open:
		_loot_ui.close_menu()
	_is_sitting_at_shrine = false
	_arcane_buff_ticks = 0
	_clear_combat_states()
	if _acuity_active or acuity > 0.0:
		_deactivate_acuity()
	velocity = Vector3.ZERO

	if interact_prompt_ui and interact_prompt_ui.has_method("hide_prompt"):
		interact_prompt_ui.hide_prompt()
	if player_hud and player_hud.has_method("set_hud_visible"):
		player_hud.set_hud_visible(false)

	# Player visibly collapses onto the ground (MeleeLib/Die1, loop=0)
	if _anim_ctrl:
		_anim_ctrl.play_death()
	else:
		_play_anim(&"MeleeLib/Die1", 0.08, 1.0, true)
	player_died.emit()

	if death_overlay_ui and death_overlay_ui.has_method("start_death_sequence"):
		death_overlay_ui.start_death_sequence()
	else:
		_perform_soul_shrine_respawn()
		_on_death_sequence_finished()


func _perform_soul_shrine_respawn() -> void:
	# Happens behind solid black screen right after Older Eterna's caption fades out
	global_position = _respawn_pos
	velocity = Vector3.ZERO
	visual.rotation.y = _respawn_yaw
	camera_yaw.global_position = _get_camera_anchor()
	camera_yaw.rotation.y = _respawn_yaw + PI
	camera_pitch.rotation.x = deg_to_rad(default_pitch_deg)
	_recentering_camera = false
	_lock_target = null
	reset_camera_angles()

	_stamina_regen_delay = 0
	_combat_timer_ticks = 0
	_set_combat_state(false)
	_is_sitting_at_shrine = false
	_arcane_buff_ticks = 0
	acuity = 0.0
	_acuity_active = false
	_acuity_decay_delay = 0
	if acuity_light:
		acuity_light.visible = false
	if inventory:
		inventory.refill_shrine_consumables()
	_recalculate_stats(true)
	_reset_world_enemies()

	if _anim_ctrl:
		_anim_ctrl.reset_alive(equipped_weapon, _is_weapon_sheathed, is_dual_wielding_drawn())
	elif not _is_weapon_sheathed and InventorySystem.is_weapon_two_handed(equipped_weapon):
		_play_anim(&"MeleeLib/HeavyIdle", 0.0, 1.0, true)
	elif not _is_weapon_sheathed and not equipped_weapon.is_empty():
		_play_anim(&"MeleeLib/LightIdle", 0.0, 1.0, true)
	else:
		_play_anim(&"UAL/Idle", 0.0, 1.0, true)
	player_respawned.emit()


func _on_death_sequence_finished() -> void:
	_is_dead = false
	if player_hud and player_hud.has_method("set_hud_visible"):
		player_hud.set_hud_visible(true)
	_sync_all_hud()
	if _anim_ctrl and anim_player and anim_player.has_animation(&"UAL2/LayToIdle"):
		_anim_ctrl.play_full_action(&"UAL2/LayToIdle", 1.18, 0.06, 0.22)
		_wakeup_cancelable_ticks = 36
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func is_sheltered_indoors() -> bool:
	return _is_sheltered_indoors


func _update_shelter_probe() -> void:
	# Coding Quests "How does a bed know it's indoors?" — lightweight 5-ray enclosure check:
	# 1 upward roof ray (only 1 ray outdoors!) + 4 horizontal cardinal wall rays when a roof hits.
	if global_position.y < -60.0:
		_is_sheltered_indoors = true
		return
	var w3d := get_world_3d()
	if w3d == null or w3d.direct_space_state == null:
		_is_sheltered_indoors = false
		return
	var space := w3d.direct_space_state
	var ex: Array[RID] = [get_rid()]
	var head_p := global_position + Vector3(0.0, 1.35, 0.0)
	var roof_q := PhysicsRayQueryParameters3D.create(head_p, head_p + Vector3(0.0, 7.5, 0.0))
	roof_q.exclude = ex
	roof_q.collide_with_areas = false
	var roof_hit := space.intersect_ray(roof_q)
	if roof_hit.is_empty():
		_is_sheltered_indoors = false
		return
	var wall_hits := 0
	var chest_p := global_position + Vector3(0.0, 1.15, 0.0)
	for dir: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var wq := PhysicsRayQueryParameters3D.create(chest_p, chest_p + dir * 7.0)
		wq.exclude = ex
		wq.collide_with_areas = false
		if not space.intersect_ray(wq).is_empty():
			wall_hits += 1
			if wall_hits >= 2:
				_is_sheltered_indoors = true
				return
	_is_sheltered_indoors = false


func _has_clear_los_to_node(from_pos: Vector3, to_pos: Vector3, target_node: Node3D) -> bool:
	var w3d := get_world_3d()
	if w3d == null or w3d.direct_space_state == null:
		return true
	if from_pos.distance_squared_to(to_pos) < 0.09:
		return true
	var q := PhysicsRayQueryParameters3D.create(from_pos, to_pos)
	var ex: Array[RID] = [get_rid()]
	if target_node is CollisionObject3D:
		ex.append((target_node as CollisionObject3D).get_rid())
	q.exclude = ex
	q.collide_with_areas = false
	var hit := w3d.direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return true
	var col: Object = hit.get("collider", null)
	if col == target_node:
		return true
	if col is Node:
		var cn := col as Node
		if target_node.is_ancestor_of(cn) or cn.is_ancestor_of(target_node):
			return true
		if target_node.get_parent() != null and target_node.get_parent() == cn.get_parent():
			return true
	# Allow close grazes right next to the target point (e.g. grounded pickup resting on table/floor)
	var hit_pos: Vector3 = hit.get("position", to_pos)
	if hit_pos.distance_squared_to(to_pos) <= 0.36:
		return true
	return false


func _update_nearest_interactable() -> void:
	# Coding Quests "Which one did you mean?" — Facing-Wedge + Camera-Aim + Wall-LOS targeting
	# so overlapping pickups, chests, doors, ladders, and NPCs pick what the player is actually facing!
	var best_node: Node3D = null
	var best_score := INF
	var origin := global_position + Vector3(0.0, 0.9, 0.0)
	var eye_origin := global_position + Vector3(0.0, 1.35, 0.0)
	var vis_fwd := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized()
	var cam_fwd := Vector3(-camera.global_basis.z.x, 0.0, -camera.global_basis.z.z) if camera != null else vis_fwd
	cam_fwd = cam_fwd.normalized() if cam_fwd.length_squared() > 0.001 else vis_fwd
	var in_range_count := 0

	for node in get_tree().get_nodes_in_group("interactable"):
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		if not (node as Node3D).is_visible_in_tree():
			continue
		if not node.has_method("interact"):
			continue
		if node.has_method("can_interact") and not bool(node.can_interact(self)):
			continue

		var max_range: float = float(node.get_interact_range()) if node.has_method("get_interact_range") else 2.9
		var target_pos: Vector3 = node.get_interact_position() if node.has_method("get_interact_position") else (node as Node3D).global_position
		var d := origin.distance_to(target_pos)
		if d > max_range:
			continue
		if d > 0.95 and not _has_clear_los_to_node(eye_origin, target_pos + Vector3(0.0, 0.12, 0.0), node as Node3D):
			continue

		in_range_count += 1
		var to_h := Vector3(target_pos.x - global_position.x, 0.0, target_pos.z - global_position.z)
		var aim_dot := 1.0
		if to_h.length_squared() > 0.12:
			var dir_h := to_h.normalized()
			aim_dot = maxf(vis_fwd.dot(dir_h), cam_fwd.dot(dir_h) * 0.92)

		var norm_d := d / maxf(0.5, max_range)
		var behind_penalty := 1.65 if aim_dot < 0.25 else 0.0
		# Deprioritize already-open doors ("Close") so chests, books, pickups & NPCs ALWAYS take precedence!
		var open_door_penalty := 0.90 if ("is_open" in node and bool(node.get("is_open")) and node.has_method("get_interact_prompt") and str(node.get_interact_prompt()) == "Close") else 0.0
		var score := norm_d * 0.72 + (1.0 - aim_dot) * 0.95 + behind_penalty + open_door_penalty
		if score < best_score:
			best_score = score
			best_node = node as Node3D

	_nearby_interactable_count = in_range_count
	_current_interactable = best_node
	if interact_prompt_ui == null:
		return

	if _current_interactable != null:
		var action_text: String = str(_current_interactable.get_interact_prompt()) if _current_interactable.has_method("get_interact_prompt") else "Interact"
		if in_range_count > 1:
			action_text += "  (+%d)" % (in_range_count - 1)
		interact_prompt_ui.show_prompt(action_text, _using_gamepad)
	else:
		interact_prompt_ui.hide_prompt()


func _trigger_interact() -> void:
	if _current_interactable == null or not is_instance_valid(_current_interactable):
		_update_nearest_interactable()
	if _current_interactable != null and _current_interactable.has_method("interact"):
		_current_interactable.interact(self)
		_update_nearest_interactable()


# ---------------------------------------------------------------------------
# VAULT & LEDGE MANTLE TRAVERSAL (30 TPS, 3/4 PLAYER HEIGHT RULE)
# ---------------------------------------------------------------------------

func _try_vault_or_mantle(dir: Vector3, is_midair: bool = false) -> bool:
	var h_dir := Vector3(dir.x, 0.0, dir.z)
	if h_dir.length_squared() < 0.01:
		return false
	h_dir = h_dir.normalized()

	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var exclude: Array[RID] = [get_rid()]

	var min_h := 0.35 if is_midair else vault_min_height
	var max_h := 1.65 if is_midair else vault_max_height
	var probe_dist := 1.08 if is_midair else 0.92
	var min_dot := 0.45 if is_midair else 0.65
	var probe_heights := [0.55, 1.05, 1.50, 1.88] if is_midair else [0.62, 1.22, 1.65]

	var wall_hit: Dictionary = {}
	for probe_y in probe_heights:
		var from_p := global_position + Vector3(0.0, float(probe_y), 0.0)
		var to_p := from_p + h_dir * probe_dist
		var q := PhysicsRayQueryParameters3D.create(from_p, to_p, 1, exclude)
		var res := space.intersect_ray(q)
		if not res.is_empty():
			var collider: Object = res.get("collider")
			if collider is CharacterBody3D or (collider is Node and ((collider as Node).is_in_group("enemies") or (collider as Node).is_in_group("interactable"))):
				continue
			var n: Vector3 = res["normal"]
			if absf(n.y) < 0.38:
				wall_hit = res
				break

	if wall_hit.is_empty():
		return false

	var hit_pos: Vector3 = wall_hit["position"]
	var wall_n: Vector3 = wall_hit["normal"]
	var wall_in := Vector3(-wall_n.x, 0.0, -wall_n.z).normalized()
	if wall_in.dot(h_dir) < min_dot:
		return false

	var top_probe_xz := Vector3(hit_pos.x, 0.0, hit_pos.z) + wall_in * 0.18
	var top_from := Vector3(top_probe_xz.x, global_position.y + max_h + 0.85, top_probe_xz.z)
	var top_to := Vector3(top_probe_xz.x, global_position.y + 0.15, top_probe_xz.z)
	var top_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top_from, top_to, 1, exclude))
	if top_hit.is_empty():
		return false

	var top_normal: Vector3 = top_hit["normal"]
	if top_normal.y < 0.78:
		return false

	var ledge_pos: Vector3 = top_hit["position"]
	var climb_h := ledge_pos.y - global_position.y
	if climb_h < min_h or climb_h > max_h:
		return false

	var up_check_from := global_position + Vector3(0.0, 0.9, 0.0)
	var up_check_to := Vector3(global_position.x, ledge_pos.y + 0.55, global_position.z)
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(up_check_from, up_check_to, 1, exclude)).is_empty():
		return false

	for far_dist in [1.18, 1.52]:
		var far_xz := Vector3(hit_pos.x, 0.0, hit_pos.z) + wall_in * float(far_dist)
		var clear_from := Vector3(hit_pos.x, ledge_pos.y + 0.48, hit_pos.z) - wall_in * 0.15
		var clear_to := Vector3(far_xz.x, ledge_pos.y + 0.48, far_xz.z)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(clear_from, clear_to, 1, exclude)).is_empty():
			var far_from := Vector3(far_xz.x, ledge_pos.y + 0.65, far_xz.z)
			var far_to := Vector3(far_xz.x, global_position.y - 1.60, far_xz.z)
			var far_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(far_from, far_to, 1, exclude))
			if not far_hit.is_empty():
				var far_pos: Vector3 = far_hit["position"]
				if far_pos.y < ledge_pos.y - 0.35 and (far_hit["normal"] as Vector3).y >= 0.75:
					var far_head := space.intersect_ray(PhysicsRayQueryParameters3D.create(far_pos + Vector3(0.0, 0.15, 0.0), far_pos + Vector3(0.0, 1.85, 0.0), 1, exclude))
					if far_head.is_empty():
						_begin_vault_or_mantle(true, far_pos, ledge_pos.y + 0.14, wall_in)
						return true

	var land_pos := Vector3(ledge_pos.x, ledge_pos.y, ledge_pos.z) + wall_in * 0.34
	var head_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(land_pos + Vector3(0.0, 0.15, 0.0), land_pos + Vector3(0.0, 1.82, 0.0), 1, exclude))
	if not head_hit.is_empty():
		return false

	_begin_vault_or_mantle(false, land_pos, ledge_pos.y, wall_in)
	return true


func _begin_vault_or_mantle(is_vault: bool, target_pos: Vector3, apex_y: float, wall_in: Vector3) -> void:
	_set_crouch(false)
	_clear_combat_states()
	_is_climbing = true
	_climb_is_vault = is_vault
	_climb_tick = 0
	_climb_total_ticks = 15 if is_vault else 19
	_climb_start_pos = global_position
	_climb_target_pos = target_pos
	_climb_apex_y = apex_y
	_climb_yaw = atan2(wall_in.x, wall_in.z)
	velocity = Vector3.ZERO
	if body_collider:
		body_collider.disabled = true

	var mantle_clip: StringName = &"UAL2/ClimbUp_1m" if (anim_player and anim_player.has_animation(&"UAL2/ClimbUp_1m")) else &"MeleeLib/LedgeMantle"
	if _anim_ctrl:
		_anim_ctrl.play_full_action(&"MeleeLib/VaultOver" if is_vault else mantle_clip, 1.0 if is_vault else 1.05, 0.08, 0.16)
	elif is_vault:
		_play_anim(&"MeleeLib/VaultOver", 0.08, 1.0, true)
	else:
		_play_anim(mantle_clip, 0.08, 1.05, true)


func _step_vault_or_mantle(delta: float) -> void:
	_climb_tick += 1
	var u := clampf(float(_climb_tick) / float(maxi(1, _climb_total_ticks)), 0.0, 1.0)
	visual.rotation.y = lerp_angle(visual.rotation.y, _climb_yaw, clampf(16.0 * delta, 0.0, 1.0))

	if _climb_is_vault:
		var horiz_u := u * u * (3.0 - 2.0 * u)
		var pos := _climb_start_pos.lerp(_climb_target_pos, horiz_u)
		var base_y := lerpf(_climb_start_pos.y, _climb_target_pos.y, horiz_u)
		var lift := maxf(0.0, _climb_apex_y - base_y)
		pos.y = base_y + sin(u * PI) * (lift + 0.12)
		global_position = pos
	else:
		var vert_u := smoothstep(0.0, 0.62, u)
		var horiz_u := lerpf(0.0, 0.22, smoothstep(0.0, 0.52, u)) + lerpf(0.0, 0.78, smoothstep(0.48, 1.0, u))
		var x := lerpf(_climb_start_pos.x, _climb_target_pos.x, horiz_u)
		var z := lerpf(_climb_start_pos.z, _climb_target_pos.z, horiz_u)
		var y := lerpf(_climb_start_pos.y, _climb_target_pos.y, vert_u)
		global_position = Vector3(x, y, z)

	if _climb_tick >= _climb_total_ticks:
		global_position = _climb_target_pos
		if body_collider:
			body_collider.disabled = false
		_is_climbing = false
		_climb_cooldown_ticks = 8
		_air_peak_vy = 0.0
		_was_on_floor = true
		velocity = Vector3.ZERO

	_update_camera(delta, false)
	_update_hitbox_visuals()


func _set_crouch(enable: bool) -> void:
	_is_crouching = enable
	if body_collider and body_collider.shape is CapsuleShape3D:
		var cap := body_collider.shape as CapsuleShape3D
		cap.height = 1.24 if _is_crouching else 1.78
		body_collider.position.y = cap.height * 0.5
	model_root.position.y = 0.0


# ---------------------------------------------------------------------------
# COMBAT DAMAGE, GUARDING, PARRYING & WEAPON SWINGS
# ---------------------------------------------------------------------------

func is_invincible() -> bool:
	return _iframes_active or _is_riposting or _is_dead


func is_riposting() -> bool:
	return _is_riposting


func is_parrying() -> bool:
	return _parry_active_ticks > 0


func heal(amount: float) -> void:
	if _is_dead or amount <= 0.0 or hp >= max_hp:
		return
	var gained := minf(amount, max_hp - hp)
	hp += gained
	health_changed.emit(hp, max_hp, gained)


func on_boss_encounter_started(boss: Node3D) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	_active_boss = boss
	if boss.has_signal("boss_health_changed") and not boss.boss_health_changed.is_connected(_on_active_boss_health_changed):
		boss.boss_health_changed.connect(_on_active_boss_health_changed)
	var bname: String = str(boss.get("boss_name")) if "boss_name" in boss else "BOSS"
	var bsub: String = str(boss.get("boss_subtitle")) if "boss_subtitle" in boss else ""
	var bhp: float = float(boss.get("hp")) if "hp" in boss else 1000.0
	var bmax: float = float(boss.get("max_hp")) if "max_hp" in boss else 1000.0
	_set_combat_state(true)
	boss_encounter_started.emit(bname, bsub, bhp, bmax)
	banner_requested.emit("BOSS ENCOUNTER  ·  " + bname.to_upper(), Color(0.96, 0.78, 0.42), 75)


func _on_active_boss_health_changed(cur_hp: float, max_hp_val: float, delta_amount: float) -> void:
	boss_health_updated.emit(cur_hp, max_hp_val, delta_amount)


func on_boss_defeated(boss: Node3D) -> void:
	if _active_boss == boss:
		on_boss_encounter_ended(boss)
	if quests != null:
		quests.on_boss_defeated(boss)


func on_boss_encounter_ended(boss: Node3D) -> void:
	if boss != null and is_instance_valid(boss) and boss.has_signal("boss_health_changed") and boss.boss_health_changed.is_connected(_on_active_boss_health_changed):
		boss.boss_health_changed.disconnect(_on_active_boss_health_changed)
	if _active_boss == boss or _active_boss == null:
		_active_boss = null
		boss_encounter_ended.emit()


func is_in_boss_fight() -> bool:
	return _active_boss != null and is_instance_valid(_active_boss) and _active_boss.has_method("is_encounter_active") and bool(_active_boss.is_encounter_active())


func is_attacking() -> bool:
	return _attack_tick >= 0 or (_upper_action_ticks > 0 and _upper_is_punch)


func get_total_weight() -> float:
	return CombatImpactCalculator.get_player_total_weight(inventory, player_base_weight)


func take_hit(damage: float, attacker: Node3D) -> String:
	if _is_dead:
		return "dead"
	if is_invincible():
		add_acuity(4.0) # Clean i-frame dodge steadily builds Acuity!
		HitboxDebug.log("COMBAT", "Player DODGED (i-frame %d/%d)" % [_roll_tick + 1, roll_iframes_ticks])
		return "dodged"
	if is_parrying():
		restore_stamina(18.0) # Clean parry rewards stamina & opens Riposte!
		add_acuity(7.5)
		HitboxDebug.log("COMBAT", "Player PARRIED attack (+18 Stamina, +7.5 Acuity)")
		if attacker != null and is_instance_valid(attacker) and attacker.has_method("on_parried_by_player"):
			attacker.on_parried_by_player(self)
		return "parried"

	var dmg_mult := float(_effective_stats.get("damage_taken_mult", 1.0))

	# Active Guard Block (L1): absorbs damage for Stamina (heavy hits deplete stamina -> Guard Break!)
	if _is_guarding and attacker != null:
		var to_a := attacker.global_position - global_position
		visual.rotation.y = atan2(to_a.x, to_a.z)
		var g_mult := float(_effective_stats.get("guard_cost_mult", 1.0))
		var weight_scale := clampf(damage / 18.0, 0.78, 2.25)
		var block_cost := stamina_guard_block_cost * weight_scale * g_mult
		stamina = maxf(0.0, stamina - block_cost)
		guard_posture = stamina
		_stamina_regen_delay = stamina_regen_delay_ticks + 4
		stamina_changed.emit(stamina, max_stamina, true)
		if stamina > 0.0:
			var absorb := 0.85 if InventorySystem.is_weapon_back_sheathed(equipped_weapon) else (0.78 if not equipped_weapon.is_empty() else 0.72)
			var chip := damage * (1.0 - absorb) * dmg_mult
			if chip >= 1.0:
				hp = maxf(1.0, hp - chip)
				health_changed.emit(hp, max_hp, -chip)
			_upper_action_ticks = 9
			_upper_is_punch = false
			_upper_move_mult = 0.45
			if _anim_ctrl:
				var blk_clip: StringName = &"UAL2/Sword_Block" if (anim_player and anim_player.has_animation(&"UAL2/Sword_Block")) else &"MeleeLib/GuardBlocked"
				_anim_ctrl.play_upper_action(blk_clip, 1.35, 0.05, 0.14)
			HitboxDebug.log("COMBAT", "Player BLOCKED (chip -%.0f, STA %.0f/%.0f)" % [chip, stamina, max_stamina])
			return "blocked"
		else:
			# Guard Stamina Depleted -> Guard Break! Wipes Acuity!
			_is_guarding = false
			stamina = max_stamina * 0.35
			guard_posture = stamina
			_stamina_regen_delay = stamina_exhausted_delay_ticks + 8
			stamina_changed.emit(stamina, max_stamina, true)
			_break_acuity_on_hit()
			var gb_dmg := damage * 0.65 * dmg_mult
			hp = maxf(0.0, hp - gb_dmg)
			health_changed.emit(hp, max_hp, -gb_dmg)
			var vfx_p := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
			PsxBloodBurstScript.spawn_at(vfx_p, global_position + Vector3(0.0, 1.08, 0.0), (global_position - attacker.global_position).normalized(), 0.95)
			if hp <= 0.0:
				_begin_death_sequence()
				return "dead"
			_action_lock_ticks = 26
			_hurt_flash_ticks = 8
			banner_requested.emit("GUARD BROKEN!", Color(1.0, 0.48, 0.24), 42)
			if _anim_ctrl:
				var gb_clip: StringName = &"UAL2/Idle_Shield_Break" if (anim_player and anim_player.has_animation(&"UAL2/Idle_Shield_Break")) else &"MeleeLib/Hurt2"
				_anim_ctrl.play_full_action(gb_clip, 1.05, 0.05, 0.18)
			return "guard_break"

	# Unblocked direct hit:
	#   1. ALWAYS wipes Acuity to 0 ("kalo kehit ilang")
	#   2. If Peak Acuity (UNBROKEN) was active while attacking -> HYPER-ARMOR: attack CANNOT be canceled!
	var final_damage := maxf(1.0, damage * dmg_mult)
	var hyper_armored := _acuity_active and is_attacking()
	_break_acuity_on_hit()

	_hurt_flash_ticks = 6
	hp = maxf(0.0, hp - final_damage)
	health_changed.emit(hp, max_hp, -final_damage)
	HitboxDebug.log("COMBAT", "Player hit -%.0f (HP %.0f/%.0f%s)" % [
		final_damage, hp, max_hp, " · HYPER-ARMOR" if hyper_armored else ""
	])

	var blood_dir := Vector3(sin(visual.rotation.y + PI), 0.25, cos(visual.rotation.y + PI))
	if attacker:
		var to_a := attacker.global_position - global_position
		if not hyper_armored:
			visual.rotation.y = atan2(to_a.x, to_a.z)
		blood_dir = (global_position - attacker.global_position).normalized()
	var vfx_parent := get_tree().current_scene if get_tree() and get_tree().current_scene else get_parent()
	PsxBloodBurstScript.spawn_at(vfx_parent, global_position + Vector3(0.0, 1.08, 0.0), blood_dir, clampf(final_damage / 20.0, 0.75, 1.45))

	if hp <= 0.0:
		_begin_death_sequence()
		return "dead"

	if hyper_armored:
		# Peak Acuity hyper-armor shields this active attack from being canceled!
		return "hyper_armored"

	# Normal hit interrupts active player attack & clears buffer
	_is_rolling = false
	_attack_tick = -1
	_upper_action_ticks = 0
	_upper_is_punch = false
	_combo_step = 0
	_offhand_combo_step = 0
	_combo_window_ticks = 0
	_buffered_attack_type = ""
	_buffered_attack_ticks = 0
	_in_jump_attack = false
	_jump_attack_is_paired = false
	_is_riposting = false
	_riposte_tick = -1
	_riposte_target = null
	if _main_slash_trail:
		_main_slash_trail.clear_immediately()
	if _off_slash_trail:
		_off_slash_trail.clear_immediately()
	_pending_hit_ticks = 0
	_pending_spell_ticks = 0
	_action_lock_ticks = 12
	if _anim_ctrl:
		_anim_ctrl.abort_upper_action()
		# Upright standing hit-flinch (never knock flat to the ground on normal hits!)
		var hurt_clip: StringName = &"MeleeLib/Hurt1" if (anim_player and anim_player.has_animation(&"MeleeLib/Hurt1")) else &"UAL/Hit_Chest"
		_anim_ctrl.play_full_action(hurt_clip, 1.25, 0.05, 0.14)
	return "hit"


func equip_weapon(weapon_id: String) -> void:
	if inventory:
		if weapon_id.is_empty():
			inventory.unequip_slot("main_hand")
		else:
			inventory.add_gear(weapon_id, false)
			inventory.equip_gear(weapon_id)
	else:
		_apply_equipped_weapon_visual(weapon_id)


func equip_offhand_weapon(weapon_id: String) -> void:
	if inventory:
		if weapon_id.is_empty():
			inventory.unequip_slot("off_hand")
		else:
			inventory.add_gear(weapon_id, false)
			if str(inventory.equipped.get("off_hand", "")) != weapon_id:
				inventory.equip_offhand_weapon(weapon_id)
	else:
		_apply_equipped_offhand_visual(weapon_id)


func _has_drawn_sword() -> bool:
	return not equipped_weapon.is_empty() and not _is_weapon_sheathed


func is_dual_wielding_drawn() -> bool:
	return _has_drawn_sword() and InventorySystem.is_weapon_one_handed(equipped_weapon) and not equipped_offhand_weapon.is_empty()


func is_powerstancing_drawn() -> bool:
	return is_dual_wielding_drawn() and InventorySystem.is_dual_wield_paired(equipped_weapon, equipped_offhand_weapon)


func is_weapon_sheathed() -> bool:
	return _is_weapon_sheathed


func get_sheath_mount_type() -> String:
	if equipped_weapon.is_empty():
		return "none"
	return "back" if InventorySystem.is_weapon_back_sheathed(equipped_weapon) else "hip"


func is_holding_two_handed() -> bool:
	return _has_drawn_sword() and InventorySystem.is_weapon_two_handed(equipped_weapon)


func toggle_sheathe_weapon() -> bool:
	if equipped_weapon.is_empty() or _equipped_weapon_node == null:
		return false
	var want_sheathe := not _is_weapon_sheathed
	_sheathe_target_state = want_sheathe
	var back_mount := InventorySystem.is_weapon_back_sheathed(equipped_weapon)
	var clip: StringName = &"MeleeLib/WeaponChange_back" if back_mount else &"MeleeLib/WeaponChange_hip"
	_sheathe_anim_ticks = 22 if back_mount else 19
	_sheathe_swap_ticks = 11 if back_mount else 9
	_combo_step = 0
	_combo_window_ticks = 0
	if _anim_ctrl:
		_anim_ctrl.play_upper_action(clip, 1.28, 0.08, 0.16)
	else:
		_apply_sheathe_state(want_sheathe)
	return true


func _apply_sheathe_state(sheathed: bool) -> void:
	if equipped_weapon.is_empty():
		_is_weapon_sheathed = false
		weapon_sheathe_changed.emit(false, "none")
		return
	_is_weapon_sheathed = sheathed
	_mount_weapon_node()
	var mount_type := get_sheath_mount_type()
	weapon_sheathe_changed.emit(_is_weapon_sheathed, mount_type)
	if _is_weapon_sheathed:
		var where_txt := "BACK" if mount_type == "back" else "HIP"
		banner_requested.emit("SHEATHED  ·  " + where_txt, Color(0.76, 0.78, 0.80), 34)
	else:
		var wname := str(inventory.get_item_def(equipped_weapon).get("short_name", equipped_weapon.to_upper())) if inventory else equipped_weapon.to_upper()
		banner_requested.emit("DRAWN  ·  " + wname, Color(0.92, 0.86, 0.68), 34)


func _get_drawn_weapon_local_xform(weapon_id: String) -> Transform3D:
	var geo := WeaponMeshBuilder.get_weapon_geometry(weapon_id)
	var rot_deg: Vector3 = geo.get("drawn_rot_deg", Vector3.ZERO)
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(rot_deg.y), deg_to_rad(rot_deg.z))), Vector3.ZERO)


func _mount_weapon_node() -> void:
	if _equipped_weapon_node != null and is_instance_valid(_equipped_weapon_node):
		var target_parent: Node3D = hand_pivot
		var local_xform := _get_drawn_weapon_local_xform(equipped_weapon)
		if _is_weapon_sheathed:
			var use_back := InventorySystem.is_weapon_back_sheathed(equipped_weapon)
			if use_back and back_sheath_pivot:
				target_parent = back_sheath_pivot
				local_xform = Transform3D.IDENTITY
			elif not use_back and hip_sheath_pivot:
				target_parent = hip_sheath_pivot
				local_xform = Transform3D.IDENTITY
		if target_parent != null:
			if _equipped_weapon_node.get_parent() != target_parent:
				if _equipped_weapon_node.get_parent() != null:
					_equipped_weapon_node.get_parent().remove_child(_equipped_weapon_node)
				target_parent.add_child(_equipped_weapon_node)
			_equipped_weapon_node.transform = local_xform
		if _two_hand_ik:
			var geo := WeaponMeshBuilder.get_weapon_geometry(equipped_weapon)
			_two_hand_ik.weapon_local_xform = _get_drawn_weapon_local_xform(equipped_weapon)
			_two_hand_ik.lower_hilt_y = float(geo.get("lower_hilt_y", -0.14))

	# Mount Off-Hand 1H Weapon: in LeftHandPivot when drawn with 1H main-hand, else tucked onto Right Hip (OffHipSheathPivot)!
	if _offhand_weapon_node != null and is_instance_valid(_offhand_weapon_node):
		var off_drawn := (not _is_weapon_sheathed) and (equipped_weapon.is_empty() or InventorySystem.is_weapon_one_handed(equipped_weapon))
		var off_parent: Node3D = left_hand_pivot if (off_drawn and left_hand_pivot != null) else off_hip_sheath_pivot
		if off_parent != null:
			if _offhand_weapon_node.get_parent() != off_parent:
				if _offhand_weapon_node.get_parent() != null:
					_offhand_weapon_node.get_parent().remove_child(_offhand_weapon_node)
				off_parent.add_child(_offhand_weapon_node)
			_offhand_weapon_node.transform = Transform3D.IDENTITY


func _apply_equipped_offhand_visual(weapon_id: String) -> void:
	if _offhand_weapon_node and is_instance_valid(_offhand_weapon_node):
		_offhand_weapon_node.queue_free()
		_offhand_weapon_node = null
	if _offhand_hitbox_vis and is_instance_valid(_offhand_hitbox_vis):
		_offhand_hitbox_vis.queue_free()
		_offhand_hitbox_vis = null
	if _off_slash_trail:
		_off_slash_trail.clear_immediately()

	equipped_offhand_weapon = weapon_id if InventorySystem.is_weapon_one_handed(weapon_id) else ""
	_offhand_combo_step = 0

	if not equipped_offhand_weapon.is_empty() and left_hand_pivot:
		_offhand_weapon_node = WeaponMeshBuilder.build_weapon_node(equipped_offhand_weapon)
		var geo := WeaponMeshBuilder.get_weapon_geometry(equipped_offhand_weapon)
		_off_blade_pill_start_local = geo.get("start", Vector3(0.0, 0.14, 0.0))
		_off_blade_pill_end_local = geo.get("end", Vector3(0.0, 0.44, 0.0))
		_off_blade_pill_radius = float(geo.get("radius", 0.14))

	if _offhand_weapon_node != null:
		_mount_weapon_node()
		var pill_h := _off_blade_pill_start_local.distance_to(_off_blade_pill_end_local) + _off_blade_pill_radius * 2.0
		_offhand_hitbox_vis = HitboxDebug.create_capsule_mesh(_off_blade_pill_radius, pill_h, HitboxDebug.COL_HITBOX_ACTIVE)
		_offhand_hitbox_vis.name = "OffhandHitboxVis"
		_offhand_hitbox_vis.position = (_off_blade_pill_start_local + _off_blade_pill_end_local) * 0.5
		_offhand_hitbox_vis.visible = false
		_offhand_weapon_node.add_child(_offhand_hitbox_vis)
	if _off_slash_trail:
		_off_slash_trail.set_tracked_blade(_offhand_weapon_node, _off_blade_pill_start_local, _off_blade_pill_end_local, skeleton)


func _get_slash_trail_colors(weapon_id: String) -> Array[Color]:
	if _acuity_active:
		return [Color(1.0, 0.92, 0.54, 0.92), Color(0.84, 0.58, 0.18, 0.0)]
	if InventorySystem.is_weapon_magic_catalyst(weapon_id) or _arcane_buff_ticks > 0:
		return [Color(0.40, 0.96, 0.88, 0.88), Color(0.14, 0.54, 0.68, 0.0)]
	if _attack_is_heavy:
		return [Color(1.0, 0.86, 0.58, 0.88), Color(0.76, 0.36, 0.18, 0.0)]
	return [Color(0.95, 0.96, 1.0, 0.82), Color(0.54, 0.62, 0.74, 0.0)]


func _begin_slash_trails_for_current_attack() -> void:
	var life := 8 if _attack_is_heavy else 6
	if (_attack_hand_mode == "main" or _attack_hand_mode == "both") and _main_slash_trail and _has_drawn_sword():
		var cols := _get_slash_trail_colors(equipped_weapon)
		_main_slash_trail.begin_swing(cols[0], cols[1], life)
	if (_attack_hand_mode == "off" or _attack_hand_mode == "both") and _off_slash_trail and is_dual_wielding_drawn():
		var cols_o := _get_slash_trail_colors(equipped_offhand_weapon)
		_off_slash_trail.begin_swing(cols_o[0], cols_o[1], life)


func _end_slash_trails() -> void:
	_attack_trail_started = false
	if _main_slash_trail:
		_main_slash_trail.end_swing()
	if _off_slash_trail:
		_off_slash_trail.end_swing()


func _step_weapon_slash_trails() -> void:
	var pf := Engine.get_physics_frames()
	if _trail_stepped_frame == pf:
		return
	_trail_stepped_frame = pf
	if _main_slash_trail != null and _equipped_weapon_node != null and is_instance_valid(_equipped_weapon_node):
		var p := get_blade_pill_world_segment()
		_main_slash_trail.step_trail(p["a"], p["b"])
	elif _main_slash_trail != null:
		_main_slash_trail.clear_immediately()

	if _off_slash_trail != null and _offhand_weapon_node != null and is_instance_valid(_offhand_weapon_node):
		var po := get_offhand_blade_pill_world_segment()
		_off_slash_trail.step_trail(po["a"], po["b"])
	elif _off_slash_trail != null:
		_off_slash_trail.clear_immediately()


func _apply_equipped_weapon_visual(weapon_id: String) -> void:
	if _equipped_weapon_node and is_instance_valid(_equipped_weapon_node):
		_equipped_weapon_node.queue_free()
		_equipped_weapon_node = null
	if _sword_hitbox_vis and is_instance_valid(_sword_hitbox_vis):
		_sword_hitbox_vis.queue_free()
		_sword_hitbox_vis = null
	if _main_slash_trail:
		_main_slash_trail.clear_immediately()

	equipped_weapon = weapon_id
	_is_weapon_sheathed = false
	_sheathe_anim_ticks = 0
	_sheathe_swap_ticks = 0
	_combo_step = 0

	if not weapon_id.is_empty() and hand_pivot:
		_equipped_weapon_node = WeaponMeshBuilder.build_weapon_node(weapon_id)
		var geo := WeaponMeshBuilder.get_weapon_geometry(weapon_id)
		_blade_pill_start_local = geo.get("start", Vector3(0.0, 0.24, 0.0))
		_blade_pill_end_local = geo.get("end", Vector3(0.0, 0.82, 0.0))
		_blade_pill_radius = float(geo.get("radius", 0.17))

	if _equipped_weapon_node != null:
		_mount_weapon_node()
		var pill_total_height := _blade_pill_start_local.distance_to(_blade_pill_end_local) + _blade_pill_radius * 2.0
		_sword_hitbox_vis = HitboxDebug.create_capsule_mesh(_blade_pill_radius, pill_total_height, HitboxDebug.COL_HITBOX_ACTIVE)
		_sword_hitbox_vis.name = "SwordHitboxVis"
		_sword_hitbox_vis.position = (_blade_pill_start_local + _blade_pill_end_local) * 0.5
		_sword_hitbox_vis.visible = false
		_equipped_weapon_node.add_child(_sword_hitbox_vis)
	if _main_slash_trail:
		_main_slash_trail.set_tracked_blade(_equipped_weapon_node, _blade_pill_start_local, _blade_pill_end_local, skeleton)

	weapon_sheathe_changed.emit(_is_weapon_sheathed, get_sheath_mount_type())


func _find_riposte_target() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("damageable"):
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		if not node.has_method("is_riposte_vulnerable") or not bool(node.is_riposte_vulnerable()):
			continue
		var en := node as Node3D
		var max_r: float = float(en.get_riposte_range()) if en.has_method("get_riposte_range") else 2.65
		var d := global_position.distance_to(en.global_position)
		if d <= max_r and d < best_d:
			best_d = d
			best = en
	return best


func _try_execute_riposte() -> bool:
	var target := _find_riposte_target()
	if target == null:
		return false
	var to_t := target.global_position - global_position
	to_t.y = 0.0
	var dir_to_t := to_t.normalized() if to_t.length_squared() > 0.001 else Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y))
	var align_yaw := atan2(dir_to_t.x, dir_to_t.z)
	var stand_dist: float = float(target.get_riposte_stand_distance()) if target.has_method("get_riposte_stand_distance") else 1.18
	var desired_pos := Vector3(target.global_position.x - dir_to_t.x * stand_dist, global_position.y, target.global_position.z - dir_to_t.z * stand_dist)

	var active_wid := equipped_weapon if _has_drawn_sword() else ""
	var wdef := inventory.get_item_def(active_wid) if (inventory and not active_wid.is_empty()) else {}
	var base_dmg := float(wdef.get("stats", {}).get("damage", 18.0)) if not wdef.is_empty() else 18.0
	var dmg_mult := float(_effective_stats.get("phys_dmg_mult", 1.0))
	var path_riposte := float(_effective_stats.get("riposte_mult", 2.60))
	var wep_riposte := float(wdef.get("riposte_mult", 1.0)) if not wdef.is_empty() else 1.0
	var crit_dmg := base_dmg * dmg_mult * path_riposte * wep_riposte

	# Lock victim in place BEFORE frame 1 so damage lands ONLY on synchronized Impale (tick 11) & Rip-Out Finisher (tick 27)!
	if target.has_method("begin_riposte_victim"):
		target.begin_riposte_victim(self)

	_set_crouch(false)
	_is_guarding = false
	_combo_step = 0
	_offhand_combo_step = 0
	_buffered_attack_type = ""
	_buffered_attack_ticks = 0
	_is_riposting = true
	_riposte_tick = 0
	_riposte_target = target
	_riposte_total_damage = crit_dmg
	_riposte_stage1_damage = crit_dmg * 0.30
	_riposte_stage2_damage = crit_dmg - _riposte_stage1_damage
	_riposte_weapon_id = active_wid
	_riposte_align_pos = desired_pos
	_riposte_align_yaw = align_yaw
	visual.rotation.y = align_yaw
	velocity = Vector3.ZERO

	# Stage 1 Animation: Slow, weighty Drive-In Impale / Gut-Cleave (0.62x speed so critical impact feels heavy!)
	var stage1_clip: StringName
	if active_wid.is_empty():
		stage1_clip = &"UAL2/Melee_Hook_Full" if (anim_player and anim_player.has_animation(&"UAL2/Melee_Hook_Full")) else &"UAL/Punch_Jab"
	elif InventorySystem.is_weapon_two_handed(active_wid):
		stage1_clip = &"UAL2/Sword_Heavy_A" if (anim_player and anim_player.has_animation(&"UAL2/Sword_Heavy_A")) else &"MeleeLib/Heavy1"
	else:
		stage1_clip = &"UAL2/Sword_Dash" if (anim_player and anim_player.has_animation(&"UAL2/Sword_Dash")) else &"MeleeLib/Stab1"
	if _anim_ctrl:
		_anim_ctrl.abort_upper_action()
		_anim_ctrl.play_full_action(stage1_clip, 0.62, 0.07, 0.16)
	return true


func _step_riposte_sequence(delta: float) -> void:
	_is_guarding = false
	_riposte_tick += 1

	# Smoothly glide player into exact facing alignment in front of victim during Stage 1 drive-in
	if _riposte_tick <= 12:
		global_position = global_position.lerp(_riposte_align_pos, clampf(12.0 * delta, 0.0, 1.0))
	visual.rotation.y = lerp_angle(visual.rotation.y, _riposte_align_yaw, clampf(16.0 * delta, 0.0, 1.0))
	velocity = Vector3.ZERO

	# Golden-amber critical slash trails during slow Stage 1 Drive-In (ticks 8..19) and Stage 2 Finisher (ticks 35..49)
	if _riposte_tick == 8 or _riposte_tick == 35:
		if _has_drawn_sword() and _main_slash_trail:
			_main_slash_trail.begin_swing(Color(1.0, 0.90, 0.42, 0.96), Color(0.86, 0.44, 0.14, 0.0), 10)
	elif _riposte_tick == 19 or _riposte_tick == 49:
		_end_slash_trails()

	var target_valid := _riposte_target != null and is_instance_valid(_riposte_target) and not (_riposte_target.has_method("is_dead") and bool(_riposte_target.is_dead()))

	# IMPACT 1 (tick 16): Heavy Impale Hit — 30% of total Riposte Crit Damage + 4f hit-stop + white flash + blood burst!
	if _riposte_tick == RIPOSTE_IMPACT1_TICK and target_valid:
		var strike_dir := Vector3(sin(_riposte_align_yaw), 0.0, cos(_riposte_align_yaw)).normalized()
		var def_w: float = float(_riposte_target.get_total_weight()) if _riposte_target.has_method("get_total_weight") else 78.0
		var imp1 := CombatImpactCalculator.compute_hit_impact(get_total_weight(), def_w, strike_dir, _riposte_weapon_id, false, _acuity_active, false, 0.0, false)
		imp1["hit_stop_frames"] = 4
		if _riposte_target.has_method("receive_riposte_stage1"):
			_riposte_target.receive_riposte_stage1(_riposte_stage1_damage, self, imp1)
		_hit_stop_ticks = 4
		if _anim_ctrl:
			_anim_ctrl.set_hit_stop(true)

	# STAGE 2 TRANSITION (tick 24): Deliberate slow-motion Wrench & Crushing Execution Finisher via Ping-Pong ActionXFade!
	elif _riposte_tick == RIPOSTE_STAGE2_ANIM_TICK:
		var stage2_clip: StringName
		var stage2_spd: float = 0.72
		if _riposte_weapon_id.is_empty():
			stage2_clip = &"UAL/Punch_Cross"
			stage2_spd = 0.58
		elif InventorySystem.is_weapon_two_handed(_riposte_weapon_id):
			stage2_clip = &"UAL2/Sword_Heavy_Slam" if (anim_player and anim_player.has_animation(&"UAL2/Sword_Heavy_Slam")) else &"MeleeLib/HeavyRelease"
			stage2_spd = 0.68
		else:
			stage2_clip = &"UAL2/Sword_Regular_C" if (anim_player and anim_player.has_animation(&"UAL2/Sword_Regular_C")) else &"MeleeLib/Slash3"
			stage2_spd = 0.72
		if _anim_ctrl:
			_anim_ctrl.play_full_action(stage2_clip, stage2_spd, 0.10, 0.22)

	# IMPACT 2 (tick 44): Rip-Out / Slam Detonation — remaining 70% Critical Damage + 5f hit-stop + massive blood + banner!
	elif _riposte_tick == RIPOSTE_IMPACT2_TICK and target_valid:
		var strike_dir := Vector3(sin(_riposte_align_yaw), 0.0, cos(_riposte_align_yaw)).normalized()
		var def_w: float = float(_riposte_target.get_total_weight()) if _riposte_target.has_method("get_total_weight") else 78.0
		var imp2 := CombatImpactCalculator.compute_hit_impact(get_total_weight(), def_w, strike_dir, _riposte_weapon_id, true, _acuity_active, false, 0.0, true)
		if _riposte_target.has_method("receive_riposte"):
			_riposte_target.receive_riposte(_riposte_stage2_damage, self, imp2, _riposte_total_damage)
		add_acuity(8.0)
		restore_stamina(15.0)
		_hit_stop_ticks = 5
		if _anim_ctrl:
			_anim_ctrl.set_hit_stop(true)
		banner_requested.emit("RIPOSTE CRITICAL  ·  -%d" % int(roundf(_riposte_total_damage)), Color(1.0, 0.90, 0.36), 62)

	# Early roll/move cancel at recovery tail (tick 56) for crisp arcade-y RPG flow!
	var raw_m := Input.get_vector("move_left", "move_right", "move_forward", "move_backward", stick_deadzone)
	var early_exit := _riposte_tick >= RIPOSTE_CANCEL_TICK and (raw_m.length() > 0.25 or _buffered_roll_ticks > 0 or not _buffered_attack_type.is_empty())
	if early_exit or _riposte_tick >= RIPOSTE_TOTAL_TICKS:
		_is_riposting = false
		_riposte_tick = -1
		_riposte_target = null
		_end_slash_trails()
		if early_exit and _anim_ctrl:
			_anim_ctrl.abort_full_action(0.14)

	_update_locomotion_blend(delta, Vector3.ZERO, false, false, false)
	_update_camera(delta, false)
	_update_hitbox_visuals()


static func get_weapon_combo_length(weapon_id: String) -> int:
	# Unique combo chain length per weapon class:
	#   Stick: 2 | Hammer/Greataxe/Heavy Sword/Staff/Wand: 3 | Medium Swords/Falchion/Saber/Unarmed: 4 | Dagger/Rapier: 5 | Katana: 6
	match weapon_id:
		"starter_stick":
			return 2
		"crater_wand", "elder_staff", "iron_mace", "greataxe", "dragonslayer":
			return 3
		"rusted_broadsword", "broadsword", "ancient_steel_sword", "knight_longsword", "curved_falchion", "duelist_saber", "":
			return 4
		"iron_dagger", "needle_rapier":
			return 5
		"ashen_katana":
			return 6
		_:
			return 4


func get_combo_loop_cooldown_ticks() -> int:
	return _combo_loop_cooldown_ticks


func _trigger_main_hand_normal() -> bool:
	var drawn_sword := _has_drawn_sword()
	# Strict Soulslike attack commitment: cannot spam-cancel active swing mid-windup!
	if drawn_sword:
		if _attack_tick >= 0:
			return false
	elif _upper_action_ticks > 0 and _upper_is_punch:
		return false

	# Check for Parry-Opened Riposte Critical Counter first (FREE — 0 stamina, ignores combo-loop cooldown)!
	if _try_execute_riposte():
		return true

	# Brief post-combo cooldown after completing 1 full chain before starting Move 1 again!
	if _combo_loop_cooldown_ticks > 0:
		return false

	# Comfortable stamina check (partial-stamina forgiveness: executes if stamina >= 1.0!)
	if not has_stamina_for_action():
		return false

	# Weight-driven Soulslike swing cadence + light stamina cost by grip class
	var active_wid := equipped_weapon if drawn_sword else ""
	var weapon_wt := CombatImpactCalculator.get_weapon_weight(inventory, active_wid)

	_set_crouch(false)
	var dmg_mult := float(_effective_stats.get("phys_dmg_mult", 1.0))
	var wt_speed := CombatImpactCalculator.get_weapon_swing_speed_mult(weapon_wt)
	var wdef := inventory.get_item_def(active_wid) if (inventory and not active_wid.is_empty()) else {}
	var base_dmg := float(wdef.get("stats", {}).get("damage", 24.0)) if not wdef.is_empty() else 14.0
	var grip := InventorySystem.get_weapon_grip_type(active_wid)

	# Steer toward live L3 input direction: crisp 0.78 snap from Idle, silky 0.26 turn when chaining combos (no yaw pop!)
	var aim_yaw := _get_attack_aim_yaw()
	var is_chain_entry := _combo_window_ticks > 0
	visual.rotation.y = lerp_angle(visual.rotation.y, aim_yaw, 0.26 if is_chain_entry else 0.78)

	# A. 1H Melee & Magic 1H (Unique chain lengths per weapon class!)
	if drawn_sword and (grip == "1h" or grip == "1h_magic"):
		spend_stamina(stamina_1h_light_cost)
		var chaining_1h := _combo_window_ticks > 0
		# A1. Stick / Club (starter_stick): Crude 2-Hit Chain (Downward Whack -> Wild Backhand) + 5t loop cooldown!
		if active_wid == "starter_stick":
			_combo_step = ((_combo_step % 2) + 1) if chaining_1h else 1
			var spd_st := 1.00 * wt_speed
			if _combo_step == 1:
				_start_weapon_attack(&"UAL2/Sword_Regular_A_Full", 20, 5, 11, 12, 16, base_dmg * dmg_mult, 2.0, 2.8, spd_st, false, "main", false, 5)
			else:
				_start_weapon_attack(&"UAL2/Sword_Regular_B_Full", 21, 6, 12, 14, 17, base_dmg * 1.18 * dmg_mult, 2.4, 3.3, spd_st, true, "main", true, 5)
			return true
		# A2. Dagger (iron_dagger): Rapid 5-Hit Assassin Chain + 4t loop cooldown!
		if active_wid == "iron_dagger":
			_combo_step = ((_combo_step % 5) + 1) if chaining_1h else 1
			var spd := 1.18 * wt_speed
			if _combo_step == 1:
				_start_weapon_attack(&"UAL2/Sword_Regular_A_Full", 18, 4, 10, 11, 14, base_dmg * dmg_mult, 2.0, 3.0, spd, false, "main", false, 4)
			elif _combo_step == 2:
				_start_weapon_attack(&"UAL2/Sword_Regular_B_Full", 19, 5, 10, 12, 15, base_dmg * 1.06 * dmg_mult, 2.1, 3.2, spd, false, "main", false, 4)
			elif _combo_step == 3:
				var c3: StringName = &"ComboLib/MixamoUppercut" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoUppercut")) else &"UAL2/Sword_Regular_C"
				_start_weapon_attack(c3, 21, 6, 12, 14, 17, base_dmg * 1.14 * dmg_mult, 2.3, 3.5, spd * 1.02, false, "main", false, 4)
			elif _combo_step == 4:
				_start_weapon_attack(&"UAL2/Sword_Dash", 22, 5, 11, 14, 18, base_dmg * 1.22 * dmg_mult, 2.5, 4.5, spd * 1.04, false, "main", false, 4)
			else:
				var c5: StringName = &"ComboLib/MixamoStab" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoStab")) else &"UAL2/Sword_Regular_C"
				_start_weapon_attack(c5, 19, 4, 10, 12, 15, base_dmg * 1.40 * dmg_mult, 2.9, 5.0, spd * 1.06, true, "main", true, 4)
			return true
		# A3. Rapier (needle_rapier): 5-Hit Fencer Thrust Chain + 4t loop cooldown!
		if active_wid == "needle_rapier":
			_combo_step = ((_combo_step % 5) + 1) if chaining_1h else 1
			var spd := 1.10 * wt_speed
			if _combo_step == 1:
				var r1: StringName = &"ComboLib/MixamoStab" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoStab")) else &"UAL2/Sword_Dash"
				_start_weapon_attack(r1, 19, 4, 10, 12, 15, base_dmg * dmg_mult, 2.2, 4.4, spd * 1.04, false, "main", false, 4)
			elif _combo_step == 2:
				_start_weapon_attack(&"UAL2/Sword_Regular_B_Full", 20, 5, 11, 13, 16, base_dmg * 1.06 * dmg_mult, 2.2, 3.5, spd, false, "main", false, 4)
			elif _combo_step == 3:
				_start_weapon_attack(&"UAL2/Sword_Regular_A_Full", 19, 5, 10, 12, 15, base_dmg * 1.12 * dmg_mult, 2.4, 3.8, spd, false, "main", false, 4)
			elif _combo_step == 4:
				var r4: StringName = &"ComboLib/MixamoCrossSlash" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoCrossSlash")) else &"UAL2/Sword_Regular_B_Full"
				_start_weapon_attack(r4, 20, 5, 11, 13, 16, base_dmg * 1.20 * dmg_mult, 2.6, 4.0, spd * 1.02, false, "main", false, 4)
			else:
				_start_weapon_attack(&"UAL2/Sword_Dash", 22, 5, 12, 15, 18, base_dmg * 1.38 * dmg_mult, 3.0, 5.2, spd * 1.04, true, "main", true, 4)
			return true
		# A4. Magic 1H Wand (crater_wand): 3-Hit Arcane Baton Chain + 5t loop cooldown!
		if active_wid == "crater_wand":
			_combo_step = ((_combo_step % 3) + 1) if chaining_1h else 1
			var spd := 1.12 * wt_speed
			if _combo_step == 1:
				_start_weapon_attack(&"UAL2/Sword_Regular_A_Full", 19, 5, 11, 12, 15, base_dmg * dmg_mult, 2.0, 2.6, spd, false, "main", false, 5)
			elif _combo_step == 2:
				_start_weapon_attack(&"UAL2/Sword_Regular_B_Full", 20, 5, 11, 13, 16, base_dmg * 1.08 * dmg_mult, 2.1, 2.8, spd, false, "main", false, 5)
			else:
				var w3: StringName = &"ComboLib/MixamoStab" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoStab")) else &"UAL2/Sword_Dash"
				_start_weapon_attack(w3, 19, 4, 10, 12, 15, base_dmg * 1.18 * dmg_mult, 2.4, 3.4, spd, true, "main", true, 5)
			return true
		# A5. Curved Falchion / Cavalry Saber: 4-Hit Swashbuckler Flow + 5t loop cooldown!
		_combo_step = ((_combo_step % 4) + 1) if chaining_1h else 1
		var spd_sw := 1.04 * wt_speed
		if _combo_step == 1:
			_start_weapon_attack(&"UAL2/Sword_Regular_A_Full", 21, 5, 11, 13, 16, base_dmg * dmg_mult, 2.2, 3.4, spd_sw, false, "main", false, 5)
		elif _combo_step == 2:
			_start_weapon_attack(&"UAL2/Sword_Regular_B_Full", 22, 6, 12, 14, 17, base_dmg * 1.08 * dmg_mult, 2.2, 3.6, spd_sw, false, "main", false, 5)
		elif _combo_step == 3:
			var s3: StringName = &"ComboLib/MixamoCrossSlash" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoCrossSlash")) else &"UAL2/Sword_Regular_B_Full"
			_start_weapon_attack(s3, 21, 5, 11, 13, 17, base_dmg * 1.18 * dmg_mult, 2.5, 4.0, spd_sw * 1.02, false, "main", false, 5)
		else:
			_start_weapon_attack(&"UAL2/Sword_Regular_C", 27, 10, 18, 21, 24, base_dmg * 1.36 * dmg_mult, 3.0, 4.6, spd_sw * 1.04, true, "main", true, 5)
		return true

	# B. Heavy 2H Weapons — Unique 3-Hit Chains per Archetype (Hammer / Greataxe / Heavy Sword) + 7-8t loop cooldown!
	# B1. Hammer / Flanged War Mace (iron_mace): 3-Hit Crushing Chain (Side Bash -> Upward Skull-Crusher -> Ground Slam!)
	if drawn_sword and active_wid == "iron_mace":
		spend_stamina(stamina_colossal_light_cost)
		var chaining_m := _combo_window_ticks > 0
		_combo_step = ((_combo_step % 3) + 1) if chaining_m else 1
		var spd_m := 1.14 * wt_speed
		if _combo_step == 1:
			_start_weapon_attack(&"UAL2/Sword_Heavy_A", 34, 11, 19, 23, 28, base_dmg * dmg_mult, 3.2, 3.6, spd_m, false, "main", false, 7)
		elif _combo_step == 2:
			var m2: StringName = &"ComboLib/MixamoHeavyUppercut" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoHeavyUppercut")) else &"UAL2/Sword_Heavy_B"
			_start_weapon_attack(m2, 33, 9, 18, 22, 27, base_dmg * 1.18 * dmg_mult, 3.6, 4.0, spd_m * 1.00, false, "main", false, 7)
		else:
			_start_weapon_attack(&"UAL2/Sword_Heavy_Slam", 40, 14, 21, 28, 34, base_dmg * 1.48 * dmg_mult, 4.4, 4.5, spd_m * 1.04, true, "main", true, 7)
		return true

	# B2. Bearded Greataxe (greataxe): 3-Hit Cleaving Chain (Felling Chop -> 360° Whirlwind Spin -> Executioner Cleave!)
	if drawn_sword and active_wid == "greataxe":
		spend_stamina(stamina_colossal_light_cost)
		var chaining_a := _combo_window_ticks > 0
		_combo_step = ((_combo_step % 3) + 1) if chaining_a else 1
		var spd_a := 1.12 * wt_speed
		if _combo_step == 1:
			_start_weapon_attack(&"UAL2/Sword_Heavy_A", 36, 11, 19, 24, 29, base_dmg * dmg_mult, 3.2, 3.8, spd_a, false, "main", false, 7)
		elif _combo_step == 2:
			var a2: StringName = &"ComboLib/MixamoHeavySpin" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoHeavySpin")) else &"UAL2/Sword_Heavy_C"
			_start_weapon_attack(a2, 36, 10, 19, 24, 30, base_dmg * 1.20 * dmg_mult, 3.7, 4.2, spd_a, false, "main", false, 7)
		else:
			var a3: StringName = &"ComboLib/MixamoHeavyRelease" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoHeavyRelease")) else &"UAL2/Sword_Heavy_Slam"
			_start_weapon_attack(a3, 36, 10, 18, 24, 30, base_dmg * 1.50 * dmg_mult, 4.4, 4.6, spd_a * 1.04, true, "main", true, 7)
		return true

	# B3. Heavy / Colossal Sword (dragonslayer): 3-Hit Colossal Chain (R->L Sweep -> Heavy Reverse Heave -> Overhead Slab Slam!)
	if drawn_sword and active_wid == "dragonslayer":
		spend_stamina(stamina_colossal_light_cost)
		var chaining_gs := _combo_window_ticks > 0
		_combo_step = ((_combo_step % 3) + 1) if chaining_gs else 1
		var speed_scale := clampf(wt_speed / 0.68, 0.95, 1.22)
		var t1 := int(roundf(38.0 / speed_scale))
		var t2 := int(roundf(35.0 / speed_scale))
		if _combo_step == 1:
			var spd := 1.16 * wt_speed
			_start_weapon_attack(&"UAL2/Sword_Heavy_A", t1, int(t1 * 0.30), int(t1 * 0.52), int(t1 * 0.64), int(t1 * 0.78), base_dmg * dmg_mult, 3.2, 3.8, spd, false, "main", false, 8)
		elif _combo_step == 2:
			var spd := 1.14 * wt_speed
			_start_weapon_attack(&"UAL2/Sword_Heavy_B", t2, int(t2 * 0.28), int(t2 * 0.54), int(t2 * 0.66), int(t2 * 0.80), base_dmg * 1.18 * dmg_mult, 3.6, 4.0, spd, false, "main", false, 8)
		else:
			var spd := 1.18 * wt_speed
			_start_weapon_attack(&"UAL2/Sword_Heavy_Slam", 42, 14, 21, 29, 36, base_dmg * 1.54 * dmg_mult, 4.4, 4.6, spd, true, "main", true, 8)
		return true

	# C. Katana (ashen_katana): Distinct 6-Hit Lightning Iaido Chain + 6t loop cooldown!
	#    Heavy_A -> Heavy_B -> Heavy_C -> MixamoSlashRelease (Flash Cut) -> MixamoHeavySpin -> MixamoHeavyUppercut!
	if drawn_sword and active_wid == "ashen_katana":
		spend_stamina(stamina_2h_light_cost)
		var chaining_k := _combo_window_ticks > 0
		_combo_step = ((_combo_step % 6) + 1) if chaining_k else 1
		var spd_k := 1.22 * wt_speed
		if _combo_step == 1:
			_start_weapon_attack(&"UAL2/Sword_Heavy_A", 24, 8, 15, 17, 21, base_dmg * dmg_mult, 2.3, 3.5, spd_k, false, "main", false, 6)
		elif _combo_step == 2:
			_start_weapon_attack(&"UAL2/Sword_Heavy_B", 24, 7, 14, 16, 20, base_dmg * 1.06 * dmg_mult, 2.4, 3.7, spd_k * 1.02, false, "main", false, 6)
		elif _combo_step == 3:
			_start_weapon_attack(&"UAL2/Sword_Heavy_C", 24, 6, 13, 16, 20, base_dmg * 1.12 * dmg_mult, 2.6, 3.9, spd_k * 1.02, false, "main", false, 6)
		elif _combo_step == 4:
			var k4: StringName = &"ComboLib/MixamoSlashRelease" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoSlashRelease")) else &"UAL2/Sword_Dash"
			_start_weapon_attack(k4, 22, 5, 13, 16, 19, base_dmg * 1.18 * dmg_mult, 2.8, 4.4, spd_k * 1.06, false, "main", false, 6)
		elif _combo_step == 5:
			var k5: StringName = &"ComboLib/MixamoHeavySpin" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoHeavySpin")) else &"UAL2/Sword_Heavy_B"
			_start_weapon_attack(k5, 27, 8, 16, 19, 23, base_dmg * 1.26 * dmg_mult, 3.0, 4.5, spd_k * 1.04, false, "main", false, 6)
		else:
			var k6: StringName = &"ComboLib/MixamoHeavyUppercut" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoHeavyUppercut")) else &"UAL2/Sword_Heavy_Slam"
			_start_weapon_attack(k6, 27, 7, 15, 19, 23, base_dmg * 1.44 * dmg_mult, 3.5, 4.7, spd_k * 1.04, true, "main", true, 6)
		return true

	# D. Magic 2H Staff (elder_staff): Distinct 3-Hit Sweeping Staff Chain + 5t loop cooldown!
	if drawn_sword and grip == "2h_magic":
		spend_stamina(stamina_2h_light_cost)
		var chaining_st := _combo_window_ticks > 0
		_combo_step = ((_combo_step % 3) + 1) if chaining_st else 1
		var spd_stf := 1.08 * wt_speed
		if _combo_step == 1:
			_start_weapon_attack(&"UAL2/Sword_Heavy_A", 27, 8, 16, 18, 22, base_dmg * dmg_mult, 2.3, 3.2, spd_stf, false, "main", false, 5)
		elif _combo_step == 2:
			_start_weapon_attack(&"UAL2/Sword_Heavy_B", 26, 7, 15, 18, 22, base_dmg * 1.10 * dmg_mult, 2.5, 3.5, spd_stf, false, "main", false, 5)
		else:
			_start_weapon_attack(&"UAL2/Sword_Heavy_C", 27, 7, 15, 19, 23, base_dmg * 1.24 * dmg_mult, 2.9, 3.8, spd_stf, true, "main", true, 5)
		return true

	# E. Medium 2H Swords (broadsword, rusted_broadsword, ancient_steel_sword, knight_longsword):
	#    Distinct 4-Hit Knightly Flow (Heavy_A -> Heavy_B -> Heavy_C -> MixamoHeavyUppercut Finisher) + 5t loop cooldown!
	if drawn_sword and grip == "2h":
		spend_stamina(stamina_2h_light_cost)
		var chaining_2h := _combo_window_ticks > 0
		_combo_step = ((_combo_step % 4) + 1) if chaining_2h else 1
		var spd_base := 1.09 * wt_speed
		if _combo_step == 1:
			_start_weapon_attack(&"UAL2/Sword_Heavy_A", 27, 8, 16, 18, 22, base_dmg * dmg_mult, 2.4, 3.4, spd_base, false, "main", false, 5)
		elif _combo_step == 2:
			_start_weapon_attack(&"UAL2/Sword_Heavy_B", 26, 7, 15, 18, 22, base_dmg * 1.08 * dmg_mult, 2.6, 3.7, spd_base * 1.02, false, "main", false, 5)
		elif _combo_step == 3:
			_start_weapon_attack(&"UAL2/Sword_Heavy_C", 27, 7, 15, 18, 22, base_dmg * 1.18 * dmg_mult, 2.8, 4.0, spd_base * 1.02, false, "main", false, 5)
		else:
			var h4: StringName = &"ComboLib/MixamoHeavyUppercut" if (anim_player and anim_player.has_animation(&"ComboLib/MixamoHeavyUppercut")) else &"UAL2/Sword_Heavy_Slam"
			_start_weapon_attack(h4, 28, 7, 15, 20, 24, base_dmg * 1.40 * dmg_mult, 3.4, 4.4, spd_base * 1.04, true, "main", true, 5)
		return true

	# F. Fluid Upper-Body Unarmed 4-Hit Brawler (Jab -> Cross -> Mirrored LeftHook -> Right Haymaker Finisher) + 4t loop cooldown!
	spend_stamina(stamina_unarmed_light_cost)
	var chaining_punch := _combo_window_ticks > 0
	_combo_step = ((_combo_step % 4) + 1) if chaining_punch else 1
	_upper_is_punch = true
	_upper_is_combo_finisher = (_combo_step == 4)
	_upper_loop_cooldown_ticks = 4
	_upper_move_mult = 0.76
	var aim_fwd := Vector3(sin(aim_yaw), 0.0, cos(aim_yaw)).normalized()
	if Vector2(velocity.x, velocity.z).length() < 1.8:
		velocity.x = lerpf(velocity.x, aim_fwd.x * 2.2, 0.55)
		velocity.z = lerpf(velocity.z, aim_fwd.z * 2.2, 0.55)

	if _combo_step == 1:
		_upper_action_ticks = 8
		_pending_hit_ticks = 3
		_pending_hit_damage = 14.0 * dmg_mult
		_pending_hit_acuity = 2.0
		_pending_hit_is_heavy = false
		if _anim_ctrl:
			var est := _anim_ctrl.play_upper_attack_action(&"UAL/Punch_Jab", 1.24, 0.14)
			if not est.is_empty():
				_pending_hit_ticks = maxi(2, int(est["active_start"]))
				_upper_action_ticks = maxi(_pending_hit_ticks + 2, int(est["cancel_tick"]))
	elif _combo_step == 2:
		_upper_action_ticks = 10
		_pending_hit_ticks = 4
		_pending_hit_damage = 17.0 * dmg_mult
		_pending_hit_acuity = 2.2
		_pending_hit_is_heavy = false
		if _anim_ctrl:
			var est := _anim_ctrl.play_upper_attack_action(&"UAL/Punch_Cross", 1.22, 0.14)
			if not est.is_empty():
				_pending_hit_ticks = maxi(3, int(est["active_start"]))
				_upper_action_ticks = maxi(_pending_hit_ticks + 3, int(est["cancel_tick"]))
	elif _combo_step == 3:
		_upper_action_ticks = 11
		_pending_hit_ticks = 5
		_pending_hit_damage = 20.0 * dmg_mult
		_pending_hit_acuity = 2.5
		_pending_hit_is_heavy = false
		if _anim_ctrl:
			var lhook: StringName = &"DualLib/LeftHook" if (anim_player and anim_player.has_animation(&"DualLib/LeftHook")) else &"UAL2/Melee_Hook_Full"
			var est := _anim_ctrl.play_upper_attack_action(lhook, 1.22, 0.14)
			if not est.is_empty():
				_pending_hit_ticks = maxi(3, int(est["active_start"]))
				_upper_action_ticks = maxi(_pending_hit_ticks + 3, int(est["cancel_tick"]))
	else:
		_upper_action_ticks = 12
		_pending_hit_ticks = 5
		_pending_hit_damage = 25.0 * dmg_mult
		_pending_hit_acuity = 2.8
		_pending_hit_is_heavy = true
		if _anim_ctrl:
			var hook_clip: StringName = &"UAL2/Melee_Hook_Full" if (anim_player and anim_player.has_animation(&"UAL2/Melee_Hook_Full")) else &"UAL/Punch_Cross"
			var est := _anim_ctrl.play_upper_attack_action(hook_clip, 1.12, 0.16)
			if not est.is_empty():
				_pending_hit_ticks = maxi(3, int(est["active_start"]))
				_upper_action_ticks = maxi(_pending_hit_ticks + 3, int(est["cancel_tick"]))
	return true


func _trigger_main_hand_power() -> bool:
	var drawn_sword := _has_drawn_sword()
	if drawn_sword:
		if _attack_tick >= 0:
			return false
	elif _upper_action_ticks > 0 and _upper_is_punch:
		return false

	# Magic 1H (Wand) & Magic 2H (Staff/Scepter): R2 channels the active slotted Arcane Spell!
	if drawn_sword and InventorySystem.is_weapon_magic_catalyst(equipped_weapon):
		return _trigger_cast_arcane()

	if _combo_loop_cooldown_ticks > 0 or not has_stamina_for_action():
		return false

	var active_wid := equipped_weapon if drawn_sword else ""
	var weapon_wt := CombatImpactCalculator.get_weapon_weight(inventory, active_wid)

	_set_crouch(false)
	var dmg_mult := float(_effective_stats.get("phys_dmg_mult", 1.0))
	var wt_speed := CombatImpactCalculator.get_weapon_swing_speed_mult(weapon_wt)
	var wdef := inventory.get_item_def(active_wid) if (inventory and not active_wid.is_empty()) else {}
	var base_dmg := float(wdef.get("stats", {}).get("damage", 24.0)) if not wdef.is_empty() else 28.0
	var grip := InventorySystem.get_weapon_grip_type(active_wid)

	var aim_yaw := _get_attack_aim_yaw()
	visual.rotation.y = lerp_angle(visual.rotation.y, aim_yaw, 0.78)

	if drawn_sword and grip == "1h":
		spend_stamina(stamina_1h_heavy_cost)
		_combo_step = 0
		var spd := 1.02 * wt_speed
		_start_weapon_attack(&"UAL2/Sword_Dash", 24, 5, 13, 16, 20, base_dmg * 1.50 * dmg_mult, 3.1, 5.4, spd, true, "main", true, 5)
		return true

	if drawn_sword and (active_wid == "dragonslayer" or active_wid == "greataxe" or active_wid == "iron_mace"):
		spend_stamina(stamina_colossal_heavy_cost)
		_combo_step = 0
		var spd := 1.20 * wt_speed
		_start_weapon_attack(&"UAL2/Sword_Heavy_Slam", 42, 14, 22, 29, 36, base_dmg * 1.70 * dmg_mult, 4.5, 4.4, spd, true, "main", true, 8)
		return true

	if drawn_sword and grip == "2h":
		spend_stamina(stamina_2h_heavy_cost)
		_combo_step = 0
		var spd := 1.12 * wt_speed
		_start_weapon_attack(&"UAL2/Sword_Heavy_Slam", 35, 12, 19, 24, 30, base_dmg * 1.58 * dmg_mult, 3.5, 4.5, spd, true, "main", true, 6)
		return true

	# Fluid Upper-Body Unarmed Heavy Hook (UAL2/Melee_Hook_Full — Sakurai 4-phase snap + haymaker follow-through)
	spend_stamina(stamina_unarmed_heavy_cost)
	_combo_step = 0
	_upper_is_punch = true
	_upper_is_combo_finisher = true
	_upper_loop_cooldown_ticks = 5
	_upper_move_mult = 0.65
	_upper_action_ticks = 14
	_pending_hit_ticks = 6
	_pending_hit_damage = 28.0 * dmg_mult
	_pending_hit_acuity = 2.8
	_pending_hit_is_heavy = true
	var aim_fwd := Vector3(sin(aim_yaw), 0.0, cos(aim_yaw)).normalized()
	velocity.x = lerpf(velocity.x, aim_fwd.x * 3.0, 0.55)
	velocity.z = lerpf(velocity.z, aim_fwd.z * 3.0, 0.55)
	if _anim_ctrl:
		var hook_clip: StringName = &"UAL2/Melee_Hook_Full" if (anim_player and anim_player.has_animation(&"UAL2/Melee_Hook_Full")) else &"UAL/Punch_Cross"
		var est := _anim_ctrl.play_upper_attack_action(hook_clip, 1.04, 0.16)
		if not est.is_empty():
			_pending_hit_ticks = maxi(3, int(est["active_start"]))
			_upper_action_ticks = maxi(_pending_hit_ticks + 4, int(est["cancel_tick"]))
	return true


func _trigger_offhand_attack() -> bool:
	# True Elden Ring 1H Dual Wield on L1 / RMB (powered by UAL2-mirrored DualLib clips, zero stamina cost!):
	#   - Matched 1H class (Dual Daggers / Sabers / Falchions / Rapiers): 3-hit Paired Powerstance Combo hitting with BOTH blades!
	#   - Mismatched 1H (e.g. Saber + Dagger, or Saber + Crater Wand): 2-hit Off-Hand Left Combo, OR casts active Spell if Wand!
	if not is_dual_wielding_drawn() or _attack_tick >= 0:
		return false

	# Off-hand Magic 1H Wand casts active spell on L1!
	if InventorySystem.is_weapon_magic_catalyst(equipped_offhand_weapon):
		return _trigger_cast_arcane()

	if _combo_loop_cooldown_ticks > 0 or not has_stamina_for_action():
		return false

	var main_wdef := inventory.get_item_def(equipped_weapon) if inventory else {}
	var off_wdef := inventory.get_item_def(equipped_offhand_weapon) if inventory else {}
	var main_wt := CombatImpactCalculator.get_weapon_weight(inventory, equipped_weapon)
	var off_wt := CombatImpactCalculator.get_weapon_weight(inventory, equipped_offhand_weapon)
	var dmg_mult := float(_effective_stats.get("phys_dmg_mult", 1.0))
	var main_upg := inventory.get_weapon_damage_mult(equipped_weapon) if inventory else 1.0
	var off_upg := inventory.get_weapon_damage_mult(equipped_offhand_weapon) if inventory else 1.0
	var off_dmg_mult := dmg_mult * (off_upg / maxf(0.1, main_upg))

	var aim_yaw := _get_attack_aim_yaw()
	var is_off_chain := _combo_window_ticks > 0
	visual.rotation.y = lerp_angle(visual.rotation.y, aim_yaw, 0.26 if is_off_chain else 0.78)

	# A. PAIRED POWERSTANCE 4-HIT COMBO (matched 1H weapon class in both hands!)
	if is_powerstancing_drawn():
		spend_stamina(stamina_dual_paired_cost)
		var pair_wt := main_wt + off_wt * 0.65
		_set_crouch(false)
		var chaining := _combo_window_ticks > 0
		_offhand_combo_step = ((_offhand_combo_step % 4) + 1) if chaining else 1
		var spd := 1.00 * CombatImpactCalculator.get_weapon_swing_speed_mult(pair_wt * 0.65)
		var m_base := float(main_wdef.get("stats", {}).get("damage", 20.0))
		var o_base := float(off_wdef.get("stats", {}).get("damage", 20.0))
		var pair_dmg := (m_base * dmg_mult + o_base * off_dmg_mult) * 0.72
		if _offhand_combo_step == 1:
			var c1: StringName = &"DualLib/PairedLight1" if (anim_player and anim_player.has_animation(&"DualLib/PairedLight1")) else &"UAL2/Sword_Regular_A_Full"
			_start_weapon_attack(c1, 21, 5, 12, 13, 17, pair_dmg, 2.7, 3.8, spd * 1.04, false, "both", false, 5)
		elif _offhand_combo_step == 2:
			var c2: StringName = &"DualLib/PairedLight2" if (anim_player and anim_player.has_animation(&"DualLib/PairedLight2")) else &"UAL2/Sword_Regular_B_Full"
			_start_weapon_attack(c2, 22, 6, 13, 14, 18, pair_dmg * 1.10, 2.9, 4.1, spd * 1.04, false, "both", false, 5)
		elif _offhand_combo_step == 3:
			var c3: StringName = &"DualLib/PairedLight3" if (anim_player and anim_player.has_animation(&"DualLib/PairedLight3")) else &"UAL2/Sword_Regular_C"
			_start_weapon_attack(c3, 27, 10, 18, 21, 24, pair_dmg * 1.22, 3.2, 4.4, spd * 1.06, false, "both", false, 5)
		else:
			var c4: StringName = &"DualLib/PairedLight4" if (anim_player and anim_player.has_animation(&"DualLib/PairedLight4")) else &"UAL2/Sword_Dash"
			_start_weapon_attack(c4, 24, 5, 13, 16, 20, pair_dmg * 1.38, 3.6, 5.0, spd * 1.06, true, "both", true, 5)
		return true

	# B. MISMATCHED OFF-HAND 1H LEFT 3-HIT COMBO (LeftSlash1 -> LeftSlash2 -> LeftSlash3)
	spend_stamina(stamina_dual_offhand_cost)
	_set_crouch(false)
	var chaining_l := _combo_window_ticks > 0
	_offhand_combo_step = ((_offhand_combo_step % 3) + 1) if chaining_l else 1
	var spd_l := 1.08 * CombatImpactCalculator.get_weapon_swing_speed_mult(off_wt)
	var off_base := float(off_wdef.get("stats", {}).get("damage", 16.0))
	if _offhand_combo_step == 1:
		var cl1: StringName = &"DualLib/LeftSlash1" if (anim_player and anim_player.has_animation(&"DualLib/LeftSlash1")) else &"UAL2/Sword_Regular_A_Full"
		_start_weapon_attack(cl1, 19, 5, 11, 12, 15, off_base * off_dmg_mult, 2.1, 3.3, spd_l, false, "off", false, 4)
	elif _offhand_combo_step == 2:
		var cl2: StringName = &"DualLib/LeftSlash2" if (anim_player and anim_player.has_animation(&"DualLib/LeftSlash2")) else &"UAL2/Sword_Regular_B_Full"
		_start_weapon_attack(cl2, 20, 6, 12, 13, 16, off_base * 1.10 * off_dmg_mult, 2.3, 3.6, spd_l, false, "off", false, 4)
	else:
		var cl3: StringName = &"DualLib/LeftSlash3" if (anim_player and anim_player.has_animation(&"DualLib/LeftSlash3")) else &"UAL2/Sword_Regular_C"
		_start_weapon_attack(cl3, 26, 10, 17, 19, 23, off_base * 1.28 * off_dmg_mult, 2.7, 4.0, spd_l * 1.04, true, "off", true, 4)
	return true


func _start_weapon_attack(anim_name: StringName, total_ticks: int, act_start: int, act_end: int, cancel_tick: int, move_cancel_tick: int, dmg: float, acuity_gain: float, lunge: float, anim_spd: float, is_heavy: bool = false, hand_mode: String = "main", is_combo_finisher: bool = false, loop_cooldown_ticks: int = 5) -> void:
	_attack_tick = 0
	_attack_total_ticks = total_ticks
	_attack_active_start = act_start
	_attack_active_end = act_end
	_attack_cancel_tick = cancel_tick
	_attack_move_cancel_tick = move_cancel_tick
	_attack_anim_speed = anim_spd
	_attack_damage = dmg
	_attack_acuity_gain = acuity_gain
	_attack_lunge_speed = lunge
	_attack_is_heavy = is_heavy
	_attack_is_combo_finisher = is_combo_finisher
	_attack_loop_cooldown_ticks = loop_cooldown_ticks
	_attack_hand_mode = hand_mode
	_attack_trail_started = false
	_attack_hit_targets.clear()
	_attack_prev_pills.clear()
	_attack_sweep_tail_ticks = 0
	if _anim_ctrl:
		_anim_ctrl.abort_upper_action()
		var est := _anim_ctrl.play_attack_action(anim_name, anim_spd, 0.22)
		if not est.is_empty():
			_attack_active_start = int(est["active_start"])
			_attack_active_end = int(est["active_end"])
			_attack_cancel_tick = int(est["cancel_tick"])
			_attack_move_cancel_tick = int(est["move_cancel_tick"])
			_attack_total_ticks = int(est["total_ticks"])


func get_blade_pill_world_segment() -> Dictionary:
	var seg_a := global_position + Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)) * 0.35 + Vector3(0.0, 1.05, 0.0)
	var reach_fallback := 2.05 if InventorySystem.is_weapon_back_sheathed(equipped_weapon) else 1.22
	var seg_b := global_position + Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)) * reach_fallback + Vector3(0.0, 1.05, 0.0)
	if _equipped_weapon_node != null and is_instance_valid(_equipped_weapon_node):
		# Extend start down toward grip (0.04m) so long weapons (greataxe/mace/staff) never have a point-blank shaft deadzone!
		var start_local := Vector3(_blade_pill_start_local.x, minf(_blade_pill_start_local.y, 0.04), _blade_pill_start_local.z)
		seg_a = _equipped_weapon_node.to_global(start_local)
		seg_b = _equipped_weapon_node.to_global(_blade_pill_end_local)
	return {"a": seg_a, "b": seg_b, "radius": _blade_pill_radius}


func get_offhand_blade_pill_world_segment() -> Dictionary:
	var seg_a := global_position + Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)) * 0.30 + Vector3(0.0, 1.05, 0.0)
	var seg_b := global_position + Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)) * 1.12 + Vector3(0.0, 1.05, 0.0)
	if _offhand_weapon_node != null and is_instance_valid(_offhand_weapon_node):
		var start_local := Vector3(_off_blade_pill_start_local.x, minf(_off_blade_pill_start_local.y, 0.04), _off_blade_pill_start_local.z)
		seg_a = _offhand_weapon_node.to_global(start_local)
		seg_b = _offhand_weapon_node.to_global(_off_blade_pill_end_local)
	return {"a": seg_a, "b": seg_b, "radius": _off_blade_pill_radius}


func _capture_prev_blade_pills() -> void:
	if _attack_hand_mode == "main" or _attack_hand_mode == "both":
		_attack_prev_pills["main"] = get_blade_pill_world_segment()
	if (_attack_hand_mode == "off" or _attack_hand_mode == "both") and is_dual_wielding_drawn():
		_attack_prev_pills["off"] = get_offhand_blade_pill_world_segment()


func _check_blade_sweep_hits(damage: float, acuity_gain: float) -> void:
	var active_keys: Array[String] = []
	var cur_pills: Dictionary = {}
	if _attack_hand_mode == "main" or _attack_hand_mode == "both":
		active_keys.append("main")
		cur_pills["main"] = get_blade_pill_world_segment()
	if (_attack_hand_mode == "off" or _attack_hand_mode == "both") and is_dual_wielding_drawn():
		active_keys.append("off")
		cur_pills["off"] = get_offhand_blade_pill_world_segment()
	if active_keys.is_empty():
		active_keys.append("main")
		cur_pills["main"] = get_blade_pill_world_segment()

	var impact_wid := equipped_offhand_weapon if _attack_hand_mode == "off" else equipped_weapon
	var max_hit_stop := 0
	var attacker_w := get_total_weight()
	var fwd := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized()
	var wgeo := WeaponMeshBuilder.get_weapon_geometry(impact_wid)
	var weapon_len := float((wgeo.get("end", Vector3(0, 0.85, 0)) as Vector3).y)
	# Reliable Souls-like forward melee reach floor derived from weapon length so fast/vertical combo swings
	# never whiff an enemy standing squarely inside the weapon's visual forward strike arc at 30 TPS!
	var forward_arc_reach := clampf(weapon_len + 0.56, 1.18, 2.38)
	var sweep_pad := 0.09

	for node in get_tree().get_nodes_in_group("damageable"):
		if not (node is Node3D) or not is_instance_valid(node) or not node.has_method("take_hit"):
			continue
		if node.has_method("is_dead") and bool(node.is_dead()):
			continue
		var iid := node.get_instance_id()
		if _attack_hit_targets.has(iid):
			continue
		var enemy_node := node as Node3D
		var enemy_rad: float = float(enemy_node.get_hurtbox_radius()) if enemy_node.has_method("get_hurtbox_radius") else 0.42
		var is_boss_target: bool = enemy_node.has_method("is_boss") and bool(enemy_node.is_boss())
		var enemy_height: float = 5.40 if is_boss_target else 1.78
		var e_a := enemy_node.global_position + Vector3(0.0, minf(enemy_rad, enemy_height * 0.45), 0.0)
		var e_b := enemy_node.global_position + Vector3(0.0, maxf(enemy_height - enemy_rad, enemy_height * 0.55), 0.0)

		# 1. Continuous 6-substep Swept 3D Pill-vs-Capsule intersection (prev tick -> curr tick: ZERO 30 TPS tunneling!)
		var did_hit := false
		var hit_point := enemy_node.global_position + Vector3(0.0, 1.15, 0.0)
		for key in active_keys:
			var cur_p: Dictionary = cur_pills[key]
			var prev_p: Dictionary = _attack_prev_pills.get(key, cur_p)
			var pa: Vector3 = prev_p["a"]
			var pb: Vector3 = prev_p["b"]
			var ca: Vector3 = cur_p["a"]
			var cb: Vector3 = cur_p["b"]
			var pill_radius: float = float(cur_p["radius"]) + sweep_pad
			for s_i in range(6):
				var frac := float(s_i) / 5.0
				var seg_a := pa.lerp(ca, frac)
				var seg_b := pb.lerp(cb, frac)
				var closest := Geometry3D.get_closest_points_between_segments(seg_a, seg_b, e_a, e_b)
				var pt_blade: Vector3 = closest[0]
				var pt_enemy: Vector3 = closest[1]
				if pt_blade.distance_to(pt_enemy) <= pill_radius + enemy_rad:
					did_hit = true
					hit_point = pt_blade.lerp(pt_enemy, 0.5)
					break
			if did_hit:
				break

		# 2. Active Forward Cleave-Cone Fallback: if the enemy is squarely in front within true weapon reach
		#    during the active swing window (prevents vertical/low/side-clipped animations from dealing 0 damage!)
		if not did_hit:
			var to_enemy := enemy_node.global_position - global_position
			var dy := to_enemy.y
			var horiz := Vector3(to_enemy.x, 0.0, to_enemy.z)
			var h_dist := horiz.length()
			var max_dy := 4.5 if is_boss_target else 1.45
			if absf(dy) <= max_dy and h_dist <= forward_arc_reach + enemy_rad:
				var dot_fwd := 1.0 if h_dist < 0.35 else fwd.dot(horiz / h_dist)
				var min_dot := 0.22 if _attack_is_heavy else 0.34
				if dot_fwd >= min_dot and _has_clear_los_to_node(global_position + Vector3(0.0, 1.15, 0.0), enemy_node.global_position + Vector3(0.0, 1.15, 0.0), enemy_node):
					did_hit = true
					var primary_p: Dictionary = cur_pills[active_keys[0]]
					var b_mid: Vector3 = (primary_p["a"] + primary_p["b"]) * 0.5
					hit_point = (enemy_node.global_position + Vector3(0.0, 1.05, 0.0)).lerp(b_mid, 0.35)

		if did_hit:
			_attack_hit_targets.append(iid)
			var strike_dir := enemy_node.global_position - global_position
			strike_dir.y = 0.0
			strike_dir = strike_dir.normalized() if strike_dir.length_squared() > 0.001 else fwd
			var defender_w: float = float(enemy_node.get_total_weight()) if enemy_node.has_method("get_total_weight") else 78.0
			var enemy_hp: float = float(enemy_node.get("hp")) if "hp" in enemy_node else 100.0
			var wdef := inventory.get_item_def(impact_wid) if (inventory and not impact_wid.is_empty()) else {}
			var paired_poise_bonus := 1.48 if _attack_hand_mode == "both" else 1.0
			var base_poise := float(wdef.get("poise_dmg", 22.0)) * (1.45 if _attack_is_heavy else 1.0) * paired_poise_bonus
			var poise_dmg := base_poise * float(_effective_stats.get("poise_dmg_mult", 1.0))
			var impact := CombatImpactCalculator.compute_hit_impact(
				attacker_w, defender_w, strike_dir, impact_wid, _attack_is_heavy, _acuity_active, enemy_hp <= damage, poise_dmg, false
			)
			enemy_node.take_hit(damage, self, impact, hit_point, strike_dir)
			add_acuity(acuity_gain)
			max_hit_stop = maxi(max_hit_stop, int(impact["hit_stop_frames"]))

	for key in active_keys:
		_attack_prev_pills[key] = cur_pills[key]

	if max_hit_stop > 0 and _hit_stop_ticks <= 0:
		_hit_stop_ticks = max_hit_stop
		if _anim_ctrl:
			_anim_ctrl.set_hit_stop(true)


func _apply_melee_hit(damage: float, acuity_gain: float) -> void:
	_attack_hitbox_vis_ticks = 4
	var fwd := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized()
	var hitbox_center := global_position + fwd * 1.10 + Vector3(0.0, 1.10, 0.0)
	var hitbox_radius := 1.00
	var max_hit_stop := 0
	var attacker_w := get_total_weight()

	for node in get_tree().get_nodes_in_group("damageable"):
		if not (node is Node3D) or not is_instance_valid(node) or not node.has_method("take_hit"):
			continue
		if node.has_method("is_dead") and bool(node.is_dead()):
			continue
		var enemy_node := node as Node3D
		var enemy_rad: float = float(enemy_node.get_hurtbox_radius()) if enemy_node.has_method("get_hurtbox_radius") else 0.38
		var enemy_torso := enemy_node.global_position + Vector3(0.0, 1.0, 0.0)
		var horiz_d := Vector2(hitbox_center.x - enemy_node.global_position.x, hitbox_center.z - enemy_node.global_position.z).length()
		var hit_cyl := enemy_rad > 0.8 and horiz_d <= hitbox_radius + enemy_rad and hitbox_center.y >= enemy_node.global_position.y - 0.5 and hitbox_center.y <= enemy_node.global_position.y + 5.6
		if hitbox_center.distance_to(enemy_torso) <= hitbox_radius + enemy_rad or hit_cyl:
			var strike_dir := enemy_node.global_position - global_position
			strike_dir.y = 0.0
			strike_dir = strike_dir.normalized() if strike_dir.length_squared() > 0.001 else fwd
			var defender_w: float = float(enemy_node.get_total_weight()) if enemy_node.has_method("get_total_weight") else 78.0
			var enemy_hp: float = float(enemy_node.get("hp")) if "hp" in enemy_node else 100.0
			var punch_poise := (20.0 if _pending_hit_is_heavy else 12.0) * float(_effective_stats.get("poise_dmg_mult", 1.0))
			var impact := CombatImpactCalculator.compute_hit_impact(
				attacker_w, defender_w, strike_dir, "", _pending_hit_is_heavy, _acuity_active, enemy_hp <= damage, punch_poise, false
			)
			var hit_point := hitbox_center if hit_cyl else enemy_torso.lerp(hitbox_center, 0.35)
			enemy_node.take_hit(damage, self, impact, hit_point, strike_dir)
			max_hit_stop = maxi(max_hit_stop, int(impact["hit_stop_frames"]))

	if max_hit_stop > 0:
		add_acuity(acuity_gain)
		if _hit_stop_ticks <= 0:
			_hit_stop_ticks = max_hit_stop
			if _anim_ctrl:
				_anim_ctrl.set_hit_stop(true)


# ---------------------------------------------------------------------------
# HITBOX DEBUG OVERLAY, ROLL, CAMERA & ANIMATION
# ---------------------------------------------------------------------------

func _setup_hitbox_visuals() -> void:
	_hurtbox_vis = HitboxDebug.create_capsule_mesh(0.36, 1.78, HitboxDebug.COL_HURTBOX_PLAYER)
	_hurtbox_vis.name = "HurtboxVis"
	_hurtbox_vis.position.y = 0.89
	_hurtbox_vis.visible = HitboxDebug.enabled
	add_child(_hurtbox_vis)

	_attack_hitbox_vis = HitboxDebug.create_sphere_mesh(1.00, HitboxDebug.COL_HITBOX_ACTIVE)
	_attack_hitbox_vis.name = "AttackHitboxVis"
	_attack_hitbox_vis.position = Vector3(0.0, 1.10, 1.10)
	_attack_hitbox_vis.visible = false
	visual.add_child(_attack_hitbox_vis)


func get_debug_combat_summary() -> Dictionary:
	var gs_active := _attack_tick >= _attack_active_start and _attack_tick <= _attack_active_end
	var state_txt := "VULNERABLE"
	if _is_dead:
		state_txt = "DEAD"
	elif is_invincible():
		state_txt = "I-FRAME %d/%d" % [_roll_tick + 1, roll_iframes_ticks]
	elif _is_rolling:
		state_txt = "ROLL REC %d/%d" % [_roll_tick - roll_iframes_ticks + 1, roll_recovery_ticks]
	elif is_parrying():
		state_txt = "PARRY ACTIVE"
	elif gs_active:
		state_txt = "%s ACTIVE" % equipped_weapon.to_upper()
	elif _attack_hitbox_vis_ticks > 0:
		state_txt = "HITBOX ACTIVE"
	return {
		"pos": global_position,
		"state": state_txt,
		"stamina": stamina,
		"max_stamina": max_stamina,
		"guard": stamina,
		"max_guard": max_stamina,
		"acuity": acuity,
		"acuity_active": _acuity_active,
		"weight": get_total_weight(),
		"hp": hp,
		"max_hp": max_hp,
		"weapon": equipped_weapon,
	}


func _update_hitbox_visuals() -> void:
	var show_dbg := HitboxDebug.enabled and not _in_dialogue and not _in_inventory and not _in_pause_menu and not _in_shrine_menu and not _in_service_menu and not _in_loot_menu and not _is_dead
	if _hurtbox_vis:
		_hurtbox_vis.visible = show_dbg
		if show_dbg:
			var h := 1.24 if _is_crouching else 1.78
			var cm := _hurtbox_vis.mesh as CapsuleMesh
			if cm and not is_equal_approx(cm.height, h + 0.02):
				cm.height = h + 0.02
			_hurtbox_vis.position.y = h * 0.5
			var mat := _hurtbox_vis.material_override as StandardMaterial3D
			if mat:
				if _hurt_flash_ticks > 0:
					mat.albedo_color = HitboxDebug.COL_HURTBOX_HIT_FLASH
				elif is_invincible():
					mat.albedo_color = HitboxDebug.COL_HURTBOX_IFRAME
				elif _is_rolling:
					mat.albedo_color = HitboxDebug.COL_HURTBOX_RECOVERY
				elif is_parrying():
					mat.albedo_color = HitboxDebug.COL_HURTBOX_PARRY
				else:
					mat.albedo_color = HitboxDebug.COL_HURTBOX_PLAYER

	if _attack_hitbox_vis:
		_attack_hitbox_vis.visible = show_dbg and _attack_hitbox_vis_ticks > 0
	var gs_active := _attack_tick >= _attack_active_start and _attack_tick <= _attack_active_end
	if _sword_hitbox_vis:
		_sword_hitbox_vis.visible = show_dbg and gs_active and not _is_weapon_sheathed and (_attack_hand_mode == "main" or _attack_hand_mode == "both")
	if _offhand_hitbox_vis:
		_offhand_hitbox_vis.visible = show_dbg and gs_active and is_dual_wielding_drawn() and (_attack_hand_mode == "off" or _attack_hand_mode == "both")


func get_roll_tick() -> int:
	return _roll_tick


func get_remaining_iframes() -> int:
	if not _iframes_active or _roll_tick < 0:
		return 0
	return maxi(0, roll_iframes_ticks - _roll_tick)


func _start_roll(input_direction: Vector3) -> void:
	_set_crouch(false)
	_is_rolling = true
	_roll_tick = -1
	_iframes_active = roll_iframes_ticks > 0
	_just_exited_roll = false
	var cur_hspd := Vector2(velocity.x, velocity.z).length()
	_roll_from_sprint_mult = 1.08 if cur_hspd > walk_speed * 1.25 else 1.0

	var roll_clip: StringName = &"MeleeLib/EldenRoll"
	if input_direction != Vector3.ZERO:
		_roll_dir = input_direction.normalized()
		if _lock_target != null and is_instance_valid(_lock_target):
			# Elden Ring directional lock-on roll clips (Roll45L/R, RollBarrelL/R, EldenRoll)!
			var to_t := _lock_target.global_position - global_position
			to_t.y = 0.0
			var tfwd := to_t.normalized() if to_t.length_squared() > 0.01 else Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y))
			var tright := tfwd.cross(Vector3.UP).normalized()
			var along := _roll_dir.dot(tfwd)
			var across := _roll_dir.dot(tright)
			if along > 0.35 and across < -0.35:
				roll_clip = &"MeleeLib/Roll45L"
				visual.rotation.y = atan2(tfwd.x, tfwd.z)
			elif along > 0.35 and across > 0.35:
				roll_clip = &"MeleeLib/Roll45R"
				visual.rotation.y = atan2(tfwd.x, tfwd.z)
			elif absf(along) <= 0.35 and across < 0.0:
				roll_clip = &"MeleeLib/RollBarrelL"
				visual.rotation.y = atan2(tfwd.x, tfwd.z)
			elif absf(along) <= 0.35 and across > 0.0:
				roll_clip = &"MeleeLib/RollBarrelR"
				visual.rotation.y = atan2(tfwd.x, tfwd.z)
			else:
				visual.rotation.y = atan2(_roll_dir.x, _roll_dir.z)
		else:
			visual.rotation.y = atan2(_roll_dir.x, _roll_dir.z)
	else:
		_roll_dir = Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized()

	var total_roll_ticks := maxi(1, roll_iframes_ticks + roll_recovery_ticks)
	var roll_anim_speed := 25.0 / float(total_roll_ticks)
	if _anim_ctrl:
		_anim_ctrl.play_full_action(roll_clip, roll_anim_speed, 0.10, 0.22)
	else:
		_play_anim(roll_clip, 0.14, roll_anim_speed, true)
	if _traversal_dust != null:
		_traversal_dust.emit_roll_burst(global_position, _roll_dir, _get_ground_dust_tint())
	roll_started.emit()


func _get_ground_dust_tint() -> Color:
	if global_position.y < -60.0:
		return Color(0.56, 0.60, 0.56) # Cool stone dust in Catacombs / Cellar
	var sc := get_tree().current_scene if get_tree() else null
	if sc != null and sc.has_method("get_road_weight"):
		var rw := float(sc.call("get_road_weight", global_position.x, global_position.z))
		if rw > 0.35:
			return Color(0.76, 0.64, 0.46) # Warm ochre trail dirt
		if sc.has_method("get_beach_weight") and float(sc.call("get_beach_weight", global_position.x, global_position.z)) > 0.35:
			return Color(0.82, 0.78, 0.64) # Pale coastal sand
	return Color(0.68, 0.69, 0.54) # Highland olive-moss grass dust


func _handle_lock_on_or_recenter() -> void:
	if _lock_target != null:
		_set_lock_target(null)
		return

	var candidate := _find_lock_on_target()
	if candidate != null:
		_set_lock_target(candidate)
		_recentering_camera = false
	else:
		_recentering_camera = true
		_recenter_target_yaw = visual.rotation.y + PI


func _process(_delta: float) -> void:
	# Re-aim camera angle AFTER SpringArm3D collision & enemy physics ticks settle so the locked
	# target projects to exact screen center with zero 1-frame lag or wall-compression drift.
	if _is_dead or _in_dialogue or _in_pause_menu or _in_inventory or _in_shrine_menu or _in_service_menu or _in_loot_menu:
		return
	if _lock_target != null and is_instance_valid(_lock_target):
		if not (_lock_target.has_method("is_dead") and bool(_lock_target.is_dead())):
			_apply_lock_on_camera_angle()


func reset_camera_angles() -> void:
	_lock_angle_blend_yaw = 0.0
	_lock_angle_blend_pitch = 0.0
	_unlock_offset_yaw = 0.0
	_unlock_offset_pitch = 0.0
	if camera != null:
		camera.rotation = Vector3.ZERO


func _get_lock_target_aim_point(target: Node3D) -> Vector3:
	if target == null or not is_instance_valid(target):
		return Vector3.ZERO
	if target.has_method("get_lock_on_position"):
		return target.get_lock_on_position()
	return target.global_position + Vector3(0.0, 1.32, 0.0)


func _get_camera_move_yaw() -> float:
	if camera != null and is_inside_tree():
		var bz := camera.global_basis.z
		if Vector2(bz.x, bz.z).length_squared() > 0.0004:
			return atan2(bz.x, bz.z)
	return camera_yaw.rotation.y


func _get_basis_yaw_pitch(b: Basis) -> Vector2:
	var fwd := -b.z
	var horiz := Vector2(fwd.x, fwd.z).length()
	var yaw := atan2(-fwd.x, -fwd.z) if horiz > 0.0001 else camera_yaw.rotation.y
	var pitch := atan2(fwd.y, maxf(horiz, 0.0001))
	return Vector2(yaw, pitch)


func _compute_aim_yaw_pitch(cam_pos: Vector3, aim_p: Vector3) -> Dictionary:
	var to_aim := aim_p - cam_pos
	if to_aim.length_squared() < 0.04:
		to_aim = aim_p - camera_yaw.global_position
		if to_aim.length_squared() < 0.01:
			return {"valid": false, "yaw": camera_yaw.rotation.y, "pitch": camera_pitch.rotation.x}
	var horiz := Vector2(to_aim.x, to_aim.z).length()
	var yaw := atan2(-to_aim.x, -to_aim.z) if horiz > 0.0001 else camera_yaw.rotation.y
	var pitch := clampf(atan2(to_aim.y, maxf(horiz, 0.0001)), deg_to_rad(-72.0), deg_to_rad(72.0))
	return {"valid": true, "yaw": yaw, "pitch": pitch}


func _apply_lock_on_camera_angle() -> void:
	if _lock_target == null or not is_instance_valid(_lock_target) or camera == null or not is_inside_tree():
		return
	var aim_p := _get_lock_target_aim_point(_lock_target)
	var aim_res := _compute_aim_yaw_pitch(camera.global_position, aim_p)
	if not bool(aim_res.get("valid", false)):
		return
	var look_yaw := wrapf(float(aim_res["yaw"]) + _lock_angle_blend_yaw, -PI, PI)
	var look_pitch := clampf(float(aim_res["pitch"]) + _lock_angle_blend_pitch, deg_to_rad(-72.0), deg_to_rad(72.0))
	# Zero-roll world orientation so the locked target always stays centered without horizon tilt.
	camera.global_basis = Basis.from_euler(Vector3(look_pitch, look_yaw, 0.0), EULER_ORDER_YXZ)


func _set_lock_target(target: Node3D) -> void:
	if _lock_target == target:
		return
	var had_prev := _lock_target != null
	var cur_yp := _get_basis_yaw_pitch(camera.global_basis) if camera != null and is_inside_tree() else Vector2(camera_yaw.rotation.y, camera_pitch.rotation.x)
	_lock_target = target
	_lock_mouse_accum_x = 0.0
	_lock_stick_latched = false
	if _lock_target != null and is_instance_valid(_lock_target) and camera != null and is_inside_tree():
		var aim_res := _compute_aim_yaw_pitch(camera.global_position, _get_lock_target_aim_point(_lock_target))
		if bool(aim_res.get("valid", false)):
			_lock_angle_blend_yaw = angle_difference(float(aim_res["yaw"]), cur_yp.x)
			_lock_angle_blend_pitch = clampf(cur_yp.y - float(aim_res["pitch"]), -PI * 0.5, PI * 0.5)
		else:
			_lock_angle_blend_yaw = 0.0
			_lock_angle_blend_pitch = 0.0
		_unlock_offset_yaw = 0.0
		_unlock_offset_pitch = 0.0
	elif had_prev and camera != null and is_inside_tree():
		_lock_angle_blend_yaw = 0.0
		_lock_angle_blend_pitch = 0.0
		_unlock_offset_yaw = angle_difference(camera_yaw.rotation.y, cur_yp.x)
		_unlock_offset_pitch = clampf(cur_yp.y - camera_pitch.rotation.x, -PI * 0.5, PI * 0.5)
	else:
		_lock_angle_blend_yaw = 0.0
		_lock_angle_blend_pitch = 0.0
		_unlock_offset_yaw = 0.0
		_unlock_offset_pitch = 0.0
	lock_target_changed.emit(_lock_target, camera)


func _switch_lock_on_target(dir_sign: float) -> bool:
	if _lock_target == null or not is_instance_valid(_lock_target) or camera == null:
		return false
	var cur_pos := _get_lock_target_aim_point(_lock_target)
	var cur_screen := camera.unproject_position(cur_pos)
	var best: Node3D = null
	var best_score := INF

	for node in get_tree().get_nodes_in_group("damageable"):
		if node == _lock_target or not (node is Node3D) or not is_instance_valid(node):
			continue
		if node.has_method("is_dead") and bool(node.is_dead()):
			continue
		var en := node as Node3D
		var world_p := _get_lock_target_aim_point(en)
		var max_r := 26.0 if (en.has_method("is_boss") and bool(en.is_boss())) else lock_on_range
		var dist := global_position.distance_to(world_p)
		if dist > max_r or camera.is_position_behind(world_p):
			continue
		var scr := camera.unproject_position(world_p)
		var dx := scr.x - cur_screen.x
		# Strictly pick targets on the flicked side (left < 0, right > 0)
		if dir_sign > 0.0 and dx <= 16.0:
			continue
		if dir_sign < 0.0 and dx >= -16.0:
			continue
		var dy := absf(scr.y - cur_screen.y)
		var peaceful_penalty := 45.0 if (en.is_in_group("npcs") and not (en.has_method("is_engaged_with_player") and bool(en.is_engaged_with_player()))) else 0.0
		var score := absf(dx) + dy * 0.45 + dist * 4.0 + peaceful_penalty
		if score < best_score:
			best_score = score
			best = node as Node3D

	if best != null:
		_set_lock_target(best)
		_lock_switch_cooldown = lock_switch_cooldown_ticks
		_lock_stick_latched = true
		return true
	return false


func _find_lock_on_target() -> Node3D:
	# Coding Quests "Which thief would you go after?" — Tactical Priority + Wall-LOS Lock-On:
	# prioritizes enemies actively attacking/engaged in clear line of sight over passive mobs!
	var best: Node3D = null
	var best_score := INF
	var cam_fwd := -camera.global_transform.basis.z
	var eye_origin := global_position + Vector3(0.0, 1.40, 0.0)
	for node in get_tree().get_nodes_in_group("damageable"):
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		if node.has_method("is_dead") and bool(node.is_dead()):
			continue
		var en := node as Node3D
		if not en.is_visible_in_tree():
			continue
		var lock_p := _get_lock_target_aim_point(en)
		var to_e: Vector3 = lock_p - global_position
		var dist := to_e.length()
		var max_r := 26.0 if (en.has_method("is_boss") and bool(en.is_boss())) else lock_on_range
		if dist > max_r or dist < 0.5:
			continue
		var dot := cam_fwd.normalized().dot(to_e.normalized())
		if dot < 0.25:
			continue
		if not _has_clear_los_to_node(eye_origin, lock_p, en):
			continue
		var engaged := en.has_method("is_engaged_with_player") and bool(en.is_engaged_with_player())
		var mid_attack := ("_state" in en and (str(en.get("_state")) == "windup" or str(en.get("_state")) == "strike"))
		var threat_bonus := -4.8 if mid_attack else (-2.6 if engaged else 0.0)
		var peaceful_penalty := 8.0 if (en.is_in_group("npcs") and not engaged) else 0.0
		var score := dist * (1.5 - dot) + threat_bonus + peaceful_penalty
		if score < best_score:
			best_score = score
			best = node as Node3D
	return best


func _process_stick_camera(delta: float) -> void:
	var look_vec := Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down", stick_deadzone)
	var look_mag := look_vec.length()

	if _lock_target != null:
		# Right-stick target switching with deadzone + threshold + release latch + cooldown
		if absf(look_vec.x) < lock_switch_stick_reset:
			_lock_stick_latched = false
		elif not _lock_stick_latched and _lock_switch_cooldown <= 0 and absf(look_vec.x) >= lock_switch_stick_threshold:
			_switch_lock_on_target(1.0 if look_vec.x > 0.0 else -1.0)
		return

	if look_mag <= 0.0:
		return

	_recentering_camera = false

	var curved := lerpf(look_mag, look_mag * look_mag, 0.65)
	var scaled := (look_vec / look_mag) * curved
	var y_sign := -1.0 if invert_camera_y else 1.0
	camera_yaw.rotate_y(-scaled.x * stick_look_yaw_speed * camera_sensitivity_mult * delta)
	camera_pitch.rotation.x = clamp(
		camera_pitch.rotation.x - scaled.y * stick_look_pitch_speed * camera_sensitivity_mult * y_sign * delta,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)


func _get_camera_anchor() -> Vector3:
	return global_position + Vector3(0.0, _current_cam_height, 0.0)


func get_boss_camera_modifiers() -> Dictionary:
	if not is_in_boss_fight():
		return {"zoom_bonus": 0.0, "fov_bonus": 0.0, "height_bonus": 0.0}
	var ratio: float = float(_active_boss.get_boss_scale_ratio()) if _active_boss.has_method("get_boss_scale_ratio") else 2.5
	var excess := maxf(0.0, ratio - 1.0)
	# Frame giant boss so its head sits right near the top edge of the screen (~4.45m zoom, 54 deg FOV for 5x boss)
	return {
		"zoom_bonus": clampf(excess * 0.28, 0.0, 2.2),
		"fov_bonus": clampf(excess * 0.50, 0.0, 5.0),
		"height_bonus": clampf(excess * 0.04, 0.0, 0.40),
	}


func _update_camera(delta: float, _sprinting: bool) -> void:
	var boss_cam := get_boss_camera_modifiers()
	var desired_height := (crouch_camera_height if _is_crouching else camera_height) + float(boss_cam["height_bonus"])
	_current_cam_height = lerpf(_current_cam_height, desired_height, clampf(6.5 * delta, 0.0, 1.0))

	var has_valid_lock := false
	if _lock_target != null:
		if not is_instance_valid(_lock_target):
			_set_lock_target(null)
		else:
			var target_dead := _lock_target.has_method("is_dead") and bool(_lock_target.is_dead())
			var max_r := 26.0 if (_lock_target.has_method("is_boss") and bool(_lock_target.is_boss())) else lock_on_range
			if target_dead or _lock_target.global_position.distance_to(global_position) > max_r * 1.25:
				_set_lock_target(null)
			else:
				has_valid_lock = true

	# Organic soft-damped camera anchor follow (slightly tighter leash while locked on for clean framing)
	var target_pos := _get_camera_anchor()
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var base_hz := maxf(camera_follow_speed * 1.45, 7.5) if has_valid_lock else camera_follow_speed
	var hz := base_hz if horiz_speed > 0.25 else (base_hz * 0.78)
	var follow_xz := clampf(hz * delta, 0.0, 1.0)
	var follow_y := clampf(camera_vertical_follow_speed * delta, 0.0, 1.0)

	var next_cam_pos := Vector3(
		lerpf(camera_yaw.global_position.x, target_pos.x, follow_xz),
		lerpf(camera_yaw.global_position.y, target_pos.y, follow_y),
		lerpf(camera_yaw.global_position.z, target_pos.z, follow_xz)
	)

	# Clamp horizontal player offset relative to camera orientation so sway stays subtle & bounded
	var cam_fwd := -Vector3(sin(camera_yaw.rotation.y), 0.0, cos(camera_yaw.rotation.y)).normalized()
	var cam_right := Vector3(cos(camera_yaw.rotation.y), 0.0, -sin(camera_yaw.rotation.y)).normalized()
	var offset_xz := Vector3(target_pos.x - next_cam_pos.x, 0.0, target_pos.z - next_cam_pos.z)
	var max_lat := minf(max_camera_lateral_sway, 0.26) if has_valid_lock else max_camera_lateral_sway
	var max_dep := minf(max_camera_depth_sway, 0.30) if has_valid_lock else max_camera_depth_sway
	var lat := clampf(offset_xz.dot(cam_right), -max_lat, max_lat)
	var dep := clampf(offset_xz.dot(cam_fwd), -max_dep, max_dep)
	var clamped_offset := cam_right * lat + cam_fwd * dep
	next_cam_pos.x = target_pos.x - clamped_offset.x
	next_cam_pos.z = target_pos.z - clamped_offset.z
	camera_yaw.global_position = next_cam_pos

	if has_valid_lock:
		var aim_p := _get_lock_target_aim_point(_lock_target)
		var to_target := aim_p - camera_yaw.global_position
		var horiz_dist := Vector2(to_target.x, to_target.z).length()

		# Smooth boom orbit behind the player-target line (damped at close melee range to prevent boom whip/clutter).
		if horiz_dist > 0.35:
			var desired_boom_yaw := atan2(-to_target.x, -to_target.z)
			var orbit_speed := lerpf(3.2, 8.5, clampf((horiz_dist - 0.8) / 2.2, 0.0, 1.0))
			camera_yaw.rotation.y = lerp_angle(camera_yaw.rotation.y, desired_boom_yaw, clampf(orbit_speed * delta, 0.0, 1.0))

		# Keep boom elevated cleanly above Eterna's head and safely above ground/grass while camera angle aims at target.
		var close_t := clampf((6.5 - horiz_dist) / 4.3, 0.0, 1.0)
		var base_boom_pitch := lerpf(deg_to_rad(-15.0), deg_to_rad(-20.0), close_t)
		var elev_angle := atan2(to_target.y, maxf(horiz_dist, 0.8))
		var elev_adjust := clampf(elev_angle * 0.35, deg_to_rad(-8.0), deg_to_rad(8.0))
		var desired_boom_pitch := clampf(base_boom_pitch + elev_adjust, deg_to_rad(-24.0), deg_to_rad(-9.0))
		camera_pitch.rotation.x = lerpf(camera_pitch.rotation.x, desired_boom_pitch, clampf(6.5 * delta, 0.0, 1.0))
	elif _recentering_camera:
		camera_yaw.rotation.y = lerp_angle(camera_yaw.rotation.y, _recenter_target_yaw, clampf(14.0 * delta, 0.0, 1.0))
		camera_pitch.rotation.x = lerpf(camera_pitch.rotation.x, deg_to_rad(default_pitch_deg), clampf(14.0 * delta, 0.0, 1.0))
		var recenter_t := clampf(14.0 * delta, 0.0, 1.0)
		_unlock_offset_yaw = lerpf(_unlock_offset_yaw, 0.0, recenter_t)
		_unlock_offset_pitch = lerpf(_unlock_offset_pitch, 0.0, recenter_t)
		if absf(_unlock_offset_yaw) < 0.0008:
			_unlock_offset_yaw = 0.0
		if absf(_unlock_offset_pitch) < 0.0008:
			_unlock_offset_pitch = 0.0
		if absf(angle_difference(camera_yaw.rotation.y, _recenter_target_yaw)) < 0.02 and _unlock_offset_yaw == 0.0 and _unlock_offset_pitch == 0.0:
			_recentering_camera = false
	elif absf(_unlock_offset_yaw) > 0.0005 or absf(_unlock_offset_pitch) > 0.0005:
		# Seamless unlock: smoothly transfer residual camera look angle back onto the boom without snapping the view.
		var t := clampf(10.0 * delta, 0.0, 1.0)
		var next_uy := lerpf(_unlock_offset_yaw, 0.0, t)
		var next_up := lerpf(_unlock_offset_pitch, 0.0, t)
		if absf(next_uy) < 0.0008:
			next_uy = 0.0
		if absf(next_up) < 0.0008:
			next_up = 0.0
		var d_uy := _unlock_offset_yaw - next_uy
		var d_up := _unlock_offset_pitch - next_up
		camera_yaw.rotation.y = wrapf(camera_yaw.rotation.y + d_uy, -PI, PI)
		camera_pitch.rotation.x = clampf(
			camera_pitch.rotation.x + d_up,
			deg_to_rad(min_pitch_deg),
			deg_to_rad(max_pitch_deg)
		)
		_unlock_offset_yaw = next_uy
		_unlock_offset_pitch = next_up

	camera_pitch.position.x = lerpf(camera_pitch.position.x, shoulder_offset, clampf(10.0 * delta, 0.0, 1.0))
	# Zero sprint zoom/FOV distortion: camera zoom & FOV stay steady during walk/sprint; tighten cinematically on Riposte Critical!
	var riposte_zoom_delta := -0.68 if _is_riposting else 0.0
	var riposte_fov_delta := -6.5 if _is_riposting else 0.0
	var desired_zoom := maxf(min_zoom, _target_zoom + float(boss_cam["zoom_bonus"]) + riposte_zoom_delta)
	spring_arm.spring_length = lerpf(spring_arm.spring_length, desired_zoom, clampf(6.5 * delta if _is_riposting else 4.5 * delta, 0.0, 1.0))

	var target_fov := base_fov + float(boss_cam["fov_bonus"]) + riposte_fov_delta
	camera.fov = lerpf(camera.fov, target_fov, clampf(6.5 * delta if _is_riposting else 4.5 * delta, 0.0, 1.0))

	# Drive the camera's look angle directly so the locked target always stays in the center of the screen!
	if has_valid_lock:
		var blend_decay := exp(-lock_on_angle_snap_speed * delta)
		_lock_angle_blend_yaw *= blend_decay
		_lock_angle_blend_pitch *= blend_decay
		if absf(_lock_angle_blend_yaw) < 0.0015:
			_lock_angle_blend_yaw = 0.0
		if absf(_lock_angle_blend_pitch) < 0.0015:
			_lock_angle_blend_pitch = 0.0
		_apply_lock_on_camera_angle()
	elif absf(_unlock_offset_yaw) > 0.0005 or absf(_unlock_offset_pitch) > 0.0005:
		var w_yaw := wrapf(camera_yaw.rotation.y + _unlock_offset_yaw, -PI, PI)
		var w_pitch := clampf(camera_pitch.rotation.x + _unlock_offset_pitch, deg_to_rad(-72.0), deg_to_rad(72.0))
		camera.global_basis = Basis.from_euler(Vector3(w_pitch, w_yaw, 0.0), EULER_ORDER_YXZ)
	else:
		camera.rotation = Vector3.ZERO


func _update_locomotion_blend(delta: float, horiz_vel: Vector3, is_sprinting: bool, is_guarding: bool, jumped: bool) -> void:
	if _anim_ctrl == null:
		return
	var speed := horiz_vel.length()
	var char_fwd := Vector3(sin(visual.rotation.y), 0.0, cos(visual.rotation.y)).normalized()
	var char_right := char_fwd.cross(Vector3.UP).normalized()

	# Project world horizontal velocity into character-local 2D blend coordinates:
	#   forward_y:  0 = Idle, +0.55 = Walk, +1.0 = Sprint, -0.55 = Backpedal/Retreat
	#   strafe_x:   -0.55..-1.0 = Strafe Left, +0.55..+1.0 = Strafe Right
	var local_fwd := 0.0
	var local_strafe := 0.0
	var loco_scale := 1.0
	if speed >= 0.15:
		var fwd_vel := horiz_vel.dot(char_fwd)
		var right_vel := horiz_vel.dot(char_right)
		if is_sprinting and fwd_vel > walk_speed * 1.05:
			local_fwd = clampf(0.55 + ((fwd_vel - walk_speed) / maxf(0.5, sprint_speed - walk_speed)) * 0.45, 0.55, 1.0)
			local_strafe = clampf((right_vel / maxf(0.5, sprint_speed)) * 0.55, -0.5, 0.5)
			loco_scale = clampf(speed / sprint_speed, 0.85, 1.15)
		else:
			local_fwd = clampf((fwd_vel / maxf(0.5, walk_speed)) * 0.55, -0.75, 0.75)
			local_strafe = clampf((right_vel / maxf(0.5, walk_speed)) * 0.60, -1.0, 1.0)
			loco_scale = clampf(speed / maxf(0.5, crouch_speed if _is_crouching else 2.5), 0.65, 1.32)

	_anim_ctrl.update_locomotion(
		delta,
		local_strafe,
		local_fwd,
		_is_crouching,
		is_on_floor(),
		jumped,
		is_guarding,
		equipped_weapon,
		loco_scale,
		_is_weapon_sheathed,
		is_dual_wielding_drawn()
	)

	# Drive 2-Handed Left-Arm Grip IK for every unsheathed 2H weapon (including Riposte & mid-air 2H jump attacks; 0.0 loco_assist during swings so swings sweep wide!)
	if _two_hand_ik:
		var use_2h := is_holding_two_handed() and not _is_dead and not _is_rolling and not _is_climbing and not _is_crouching and _sheathe_anim_ticks <= 0 and _upper_action_ticks <= 0 and _action_lock_ticks <= 0 and (is_on_floor() or _in_jump_attack)
		_two_hand_ik.target_weight = 1.0 if use_2h else 0.0
		var swinging_2h := _attack_tick >= 0 or (_anim_ctrl != null and _anim_ctrl.is_full_action_active()) or _in_jump_attack or _is_riposting
		_two_hand_ik.loco_assist_weight = (0.0 if swinging_2h else 1.0) if use_2h else 0.0
