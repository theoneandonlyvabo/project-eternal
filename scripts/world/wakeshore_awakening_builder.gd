class_name WakeshoreAwakeningBuilder
extends RefCounted

# Non-Euclidean Underground Awakening Sanctuary & Core Mechanics Mini-Tutorial
# Mounted underground inside the central hill belly at AWAKENING_OFFSET = Vector3(-160, -160, 0).
# Connected via fade portal (AreaTransitionPortal) out to the Lakeside Overlook Cave Mouth (-104, 14, -14).
#
# Spatial Flow (+Z -> -Z):
#   1. Chamber 1 — Awakening Altar Sanctum (Z = +26..+12):
#        Eterna spawns facing North toward Soul Shrine #1A ("di perut bukit") & grounded Starter Stick!
#   2. Chamber 2 — Collapsed Stone Pass (Z = +12..-2):
#        Low stone crouch beam (ModularCrouchTunnel) + low rubble ledge / step teaching Move, Sprint, Crouch, Jump & Roll!
#   3. Chamber 3 — Hollow Training Crypt (Z = -2..-18):
#        Spacious stone crypt with 1 weak tutorial fodder Wither Hound + 1 Skeleton Training Dummy for Attack & Roll practice!
#   4. Chamber 4 — Daylight Ascent Tunnel (Z = -18..-29):
#        Smooth sloped PS1 stone stairs (Sloped-Stair Rule!) climbing toward warm daylight PsxLightShaft
#        & AwakeningCaveExitPortal emerging on the hillside facing Wakeshore's inland lake & Soul Shrine #1B!

const SOUL_SHRINE_SCENE: PackedScene = preload("res://scenes/props/soul_shrine.tscn")
const CROUCH_TUNNEL_SCENE: PackedScene = preload("res://scenes/modular/architecture/modular_crouch_tunnel.tscn")
const LIGHT_SHAFT_SCENE: PackedScene = preload("res://scenes/modular/atmosphere/psx_light_shaft.tscn")
const UNIV_PICKUP_SCENE: PackedScene = preload("res://scenes/modular/interactables/universal_item_pickup.tscn")
const WITHER_HOUND_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wither_hound.tscn")
const DUMMY_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_training_dummy.tscn")
const PORTAL_SCENE: PackedScene = preload("res://scenes/modular/interactables/area_transition_portal.tscn")
const AreaTransitionPortalRef := preload("res://scripts/world/area_transition_portal.gd")


static func build_awakening_sanctuary(
	host: Node3D,
	mats: Dictionary,
	overworld_exit_pos: Vector3,
	overworld_exit_yaw: float,
	on_exit_cb: Callable,
	on_note_read_cb: Callable
) -> Dictionary:
	var root := Node3D.new()
	root.name = "WakeshoreAwakeningInterior"
	host.add_child(root)

	# Atmospheric underground cavern lighting (dim stone sanctum, warm skylight shafts — NOT pitch-black!)
	var atmo := DungeonAtmosphereZone.new()
	atmo.name = "WakeshoreAwakeningAtmosphere"
	atmo.indoor_zone_name = "AWAKENING SANCTUM"
	atmo.outdoor_zone_name = "WAKESHORE"
	atmo.indoor_ambient_color = Color(0.24, 0.30, 0.28, 1.0)
	atmo.indoor_ambient_energy = 0.42
	atmo.indoor_fog_color = Color(0.11, 0.16, 0.15, 1.0)
	atmo.indoor_fog_begin = 6.0
	atmo.indoor_fog_end = 52.0
	atmo.indoor_fog_curve = 0.80
	atmo.indoor_sun_energy = 0.16
	atmo.add_volume_box(Vector3(-18.0, -4.0, -34.0), Vector3(18.0, 14.0, 30.0))
	root.add_child(atmo)

	# =========================================================================
	# CHAMBER 1: AWAKENING ALTAR SANCTUM (Z = +26 .. +12, W = 12m, H = 6.8m)
	# =========================================================================
	_box(root, Vector3(0.0, -0.40, 19.0), Vector3(13.2, 0.80, 15.2), mats["flagstone"])
	_box(root, Vector3(0.0,  7.00, 19.0), Vector3(13.4, 0.80, 15.4), mats["stone_dark"])
	# South back wall + East/West walls
	_box(root, Vector3( 0.0, 3.3,  26.4), Vector3(13.2, 7.2, 0.9), mats["dungeon_wall"])
	_box(root, Vector3(-6.4, 3.3,  19.0), Vector3( 0.9, 7.2, 15.4), mats["dungeon_wall"])
	_box(root, Vector3( 6.4, 3.3,  19.0), Vector3( 0.9, 7.2, 15.4), mats["dungeon_wall"])
	# North wall framing doorway (3.6m clear gap x = -1.8..+1.8) into Chamber 2
	_box(root, Vector3(-4.1, 3.3,  11.6), Vector3( 4.6, 7.2, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 4.1, 3.3,  11.6), Vector3( 4.6, 7.2, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 0.0, 5.4,  11.6), Vector3( 4.0, 3.0, 0.9), mats["stone_dark"])

	# Chunky stone sanctum columns & Awakening Stone Altar behind spawn
	for sx: float in [-4.6, 4.6]:
		for sz: float in [23.2, 14.8]:
			_box(root, Vector3(sx, 3.3, sz), Vector3(1.05, 6.6, 1.05), mats["stone_light"])
	_box(root, Vector3(0.0, 0.45, 24.0), Vector3(2.8, 0.90, 1.4), mats["stone_light"])
	_box(root, Vector3(0.0, 1.00, 24.0), Vector3(0.55, 0.24, 0.55), mats["shard_emerald"], false)

	# Overhead Skylight God-Ray illuminating the Awakening Altar & Starter Stick
	_mount_shaft(root, Vector3(0.0, 6.5, 20.5), Vector3(14.0, 0.0, 0.0), Color(0.56, 0.92, 0.72, 1.0), 0.16, 7.4, 1.5, 4.2)

	# Soul Shrine #1A — Inside the Underground Mountain Belly!
	var shrine_in := SOUL_SHRINE_SCENE.instantiate() as Node3D
	shrine_in.name = "SoulShrine_1A_AwakeningCavern"
	shrine_in.position = Vector3(-3.6, 0.0, 17.5)
	shrine_in.rotation.y = 0.75
	root.add_child(shrine_in)

	# Grounded Starter Stick right inside the Awakening Sanctum directly ahead of spawn!
	var stick := UNIV_PICKUP_SCENE.instantiate() as Node3D
	stick.name = "WakeshoreStarterStick"
	stick.position = Vector3(0.0, 0.0, 16.0)
	stick.set("item_preset", "starter_stick")
	stick.set("state_key", "wakeshore_starter_stick")
	stick.set("grounded_rest", true)
	root.add_child(stick)

	# Readable Core Mechanics Tutorial Stone Tablet right beside Shrine #1A
	var note := LoreNotePickup.new()
	note.name = "LoreNote_AwakeningTablet"
	note.note_id = "wakeshore_note_awakening_tablet"
	note.note_title = "Carved Trial Tablet"
	note.note_body = "Take up the driftwood branch before you. Crouch beneath the fallen lintel ahead [C / L3], roll or leap the cracked plinth [Space / B], and test your strikes [LMB / RB] on the shade-hound beyond before stepping out toward Wakeshore's lake."
	note.position = Vector3(3.4, 0.04, 17.2)
	note.build_visuals()
	if on_note_read_cb.is_valid():
		note.note_read.connect(on_note_read_cb)
	root.add_child(note)

	# =========================================================================
	# CHAMBER 2: COLLAPSED STONE PASS (Z = +12 .. -2) — CROUCH & JUMP/ROLL TRIAL
	# =========================================================================
	_box(root, Vector3(0.0, -0.40,  4.8), Vector3(7.6, 0.80, 14.4), mats["dungeon_floor"])
	_box(root, Vector3(0.0,  5.60,  4.8), Vector3(7.8, 0.80, 14.4), mats["stone_dark"])
	_box(root, Vector3(-3.6, 2.6,   4.8), Vector3(0.9, 6.0, 14.4), mats["dungeon_wall"])
	_box(root, Vector3( 3.6, 2.6,   4.8), Vector3(0.9, 6.0, 14.4), mats["dungeon_wall"])

	# Low Crouch Tunnel Beam at Z = +7.6 (clearance 1.44m -> teaches Crouch organically!)
	var ct := CROUCH_TUNNEL_SCENE.instantiate() as Node3D
	ct.name = "TutorialCrouchTunnel"
	ct.position = Vector3(0.0, 0.0, 7.6)
	ct.set("clearance_height", 1.44)
	ct.set("opening_width", 3.4)
	ct.set("tunnel_length", 3.6)
	ct.set("total_height", 5.2)
	root.add_child(ct)

	# Cracked low vaultable/jumpable stone rubble barrier at Z = +1.4 (height 0.62m -> easy Jump or Mantle!)
	_box(root, Vector3(0.0, 0.31, 1.4), Vector3(6.2, 0.62, 0.85), mats["stone_light"])
	_box(root, Vector3(-2.1, 0.56, 1.4), Vector3(1.2, 0.52, 0.95), mats["stone_dark"])
	_box(root, Vector3( 2.1, 0.48, 1.4), Vector3(1.2, 0.46, 0.95), mats["stone_dark"])

	# =========================================================================
	# CHAMBER 3: HOLLOW TRAINING CRYPT (Z = -2 .. -18, W = 14m) — COMBAT TRIAL
	# =========================================================================
	_box(root, Vector3(0.0, -0.40, -10.0), Vector3(15.2, 0.80, 16.8), mats["flagstone"])
	_box(root, Vector3(0.0,  7.20, -10.0), Vector3(15.4, 0.80, 16.8), mats["stone_dark"])
	_box(root, Vector3(-7.4, 3.4,  -10.0), Vector3( 0.9, 7.6, 16.8), mats["dungeon_wall"])
	_box(root, Vector3( 7.4, 3.4,  -10.0), Vector3( 0.9, 7.6, 16.8), mats["dungeon_wall"])
	# South wall flanking entry from Chamber 2
	_box(root, Vector3(-5.5, 3.4,   -2.0), Vector3( 3.8, 7.6, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 5.5, 3.4,   -2.0), Vector3( 3.8, 7.6, 0.9), mats["dungeon_wall"])
	# North wall flanking exit tunnel toward daylight
	_box(root, Vector3(-4.9, 3.4,  -18.0), Vector3( 5.0, 7.6, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 4.9, 3.4,  -18.0), Vector3( 5.0, 7.6, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 0.0, 5.6,  -18.0), Vector3( 5.2, 3.2, 0.9), mats["stone_dark"])

	for sx: float in [-5.4, 5.4]:
		for sz: float in [-5.5, -14.5]:
			_box(root, Vector3(sx, 3.4, sz), Vector3(1.10, 6.8, 1.10), mats["stone_light"])

	# Weak Tutorial Fodder Wither Hound + Practice Skeleton Dummy!
	var tut_hound := WITHER_HOUND_SCENE.instantiate()
	tut_hound.name = "TutorialFodderHound"
	tut_hound.position = Vector3(-1.5, 0.12, -11.5)
	tut_hound.set("initial_facing_yaw", 0.15)
	tut_hound.set("max_hp", 38.0)
	tut_hound.set("attack_damage", 5.0)
	tut_hound.set("can_stumble_fodder", true)
	tut_hound.set("stumble_chance", 0.35)
	tut_hound.set("use_territory_aggro", true)
	tut_hound.set("territory_half_extents", Vector3(8.5, 6.0, 9.0))
	root.add_child(tut_hound)

	var tut_dummy := DUMMY_SCENE.instantiate()
	tut_dummy.name = "TutorialTrainingDummy"
	tut_dummy.position = Vector3(3.8, 0.12, -9.2)
	tut_dummy.set("initial_facing_yaw", -0.65)
	tut_dummy.set("max_hp", 140.0)
	root.add_child(tut_dummy)

	# =========================================================================
	# CHAMBER 4: DAYLIGHT ASCENT TUNNEL (Z = -18 .. -29) -> EXIT PORTAL TO LAKE!
	# =========================================================================
	_box(root, Vector3( 0.0, 5.2, -29.4), Vector3(6.4, 8.8, 0.9), mats["stone_dark"])
	_box(root, Vector3(-3.0, 4.0, -23.5), Vector3(0.9, 8.4, 11.4), mats["dungeon_wall"])
	_box(root, Vector3( 3.0, 4.0, -23.5), Vector3(0.9, 8.4, 11.4), mats["dungeon_wall"])
	_box(root, Vector3( 0.0, 8.2, -23.5), Vector3(6.8, 0.9, 11.4), mats["stone_dark"])
	# Smooth Sloped Stone Stairs ascending Z = -18.2 (y=0.0) -> Z = -24.2 (y=2.0) (Sloped-Stair Rule!)
	ModularStairs.build_sloped_stair_between(
		root,
		Vector3(0.0, 0.0, -18.2),
		Vector3(0.0, 2.0, -24.2),
		4.6,
		10,
		mats["stair_stone"],
		mats["stone_dark"]
	)
	_box(root, Vector3(0.0, 1.60, -26.8), Vector3(5.6, 0.80, 5.4), mats["flagstone"])

	# Bright Golden-Sage Daylight Shaft pulling the player toward the world exit!
	_mount_shaft(root, Vector3(0.0, 7.6, -26.6), Vector3(-18.0, 0.0, 0.0), Color(0.96, 0.92, 0.72, 1.0), 0.22, 6.8, 1.8, 4.6)

	var exit_portal := PORTAL_SCENE.instantiate() as AreaTransitionPortalRef
	exit_portal.name = "AwakeningCaveExitPortal"
	exit_portal.position = Vector3(0.0, 2.0, -27.4)
	exit_portal.portal_label = "Wakeshore Lakeside Overlook"
	exit_portal.prompt_verb = "Step Outside to"
	exit_portal.destination_pos = overworld_exit_pos
	exit_portal.destination_yaw_rad = overworld_exit_yaw
	exit_portal.destination_area_name = "WAKESHORE"
	exit_portal.destination_subtitle = "LAKESIDE OVERLOOK"
	exit_portal.interact_range = 3.2
	exit_portal.marker_color = Color(0.96, 0.92, 0.68, 0.80)
	if on_exit_cb.is_valid():
		exit_portal.teleported.connect(on_exit_cb)
	root.add_child(exit_portal)

	return {
		"root": root,
		"atmo": atmo,
		"spawn_local": Vector3(0.0, 0.14, 21.6),
		"return_local": Vector3(0.0, 2.12, -25.4),
		"shrine": shrine_in,
		"stick": stick,
		"exit_portal": exit_portal,
	}


static func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, solid: bool = true) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not solid:
		mi.position = pos
		parent.add_child(mi)
		return mi
	var sb := StaticBody3D.new()
	sb.position = pos
	parent.add_child(sb)
	sb.add_child(mi)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)
	return sb


static func _mount_shaft(parent: Node3D, pos: Vector3, rot_deg: Vector3, col: Color, alpha: float, length: float, top_s: float, bot_s: float) -> void:
	var s := LIGHT_SHAFT_SCENE.instantiate() as Node3D
	s.position = pos
	s.rotation_degrees = rot_deg
	s.set("shaft_shape", "cone")
	s.set("light_color", col)
	s.set("beam_alpha", alpha)
	s.set("length", length)
	s.set("top_size", top_s)
	s.set("bottom_size", bot_s)
	s.set("spawn_dust_motes", true)
	parent.add_child(s)
