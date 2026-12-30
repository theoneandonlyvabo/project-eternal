class_name WakeshoreAwakeningBuilder
extends RefCounted

# Area 1 — Spawn Cave (Non-Euclidean Underground Awakening & Core Mechanics Onboarding)
# Mounted underground inside the central hill belly at AWAKENING_OFFSET = Vector3(-320, -160, 0).
# Connected via fade portal (AreaTransitionPortal) out to Area 2 — Lakeside (-104, 14, -14).
#
# Spatial Flow (+Z -> -Z):
#   1. Chamber 1 — Ritual Henge Chamber (Z = +30..+14, y=0.0):
#        Eterna awakens straight on a circular megalithic Ritual Henge ringed by stones & rubble
#        (NO coffin, NO altar, NO Soul Shrine — Village D holds the player's first Soul Shrine!).
#        Collapsed rubble narrows the north exit into a Crouch passage (C / L3).
#   2. Chamber 2 — Abandoned Camp Vestibule & Vertical Rolling Stone Door (Z = +10..-2, y=0.0):
#        Abandoned human expedition camp (bonfire, tent, firewood, bench, openable chest, torches,
#        lanterns, readable explorer note) leading to an interactive Vertical Rolling Stone Door.
#   3. Chamber 3 — Subterranean Water Cavern: Parkour, Climbing & Vaulting (Z = -2..-24):
#        Flooded cave basin (safe shallow water + sloped west recovery ramp) with mossy stepping
#        stones teaching Jump (Space/A) -> 1.18m climbable wet stone ledge (ClimbUp_1m) ->
#        2 thin mossy vaultable boulders (VaultOver) + Roll, flanked by torches & water stash.
#   4. Chamber 4 — Inner Explorer Camp & Grounded Starter Stick (Z = -24..-32, y=1.68):
#        Second abandoned camp (cold bonfire, barrels, chests, lanterns) & grounded Weathered
#        Driftwood Stick (starter_stick), onboarding Lock-On, Light/Heavy, Block & Parry (NO skills!).
#   5. Chamber 5A & 5B — Strictly Separated Natural Mob Encounters (Z = -32..-60, y=1.68):
#        5A Webbed Spider Hollow (1 Cave Spider) -> rock partition arch -> 5B Hound Den (1 Wither Hound).
#        Never mixes unrelated species in one encounter! Clearing both unlocks the Exit Stairway.
#   6. Chamber 6 — Daylight Ascent Stairway (Z = -60..-72):
#        Smooth sloped PS1 stone stairs (Sloped-Stair Rule!) climbing toward warm daylight shaft
#        & AwakeningCaveExitPortal emerging at Area 2 — Lakeside (immediate cut to Grim!).

const CROUCH_TUNNEL_SCENE: PackedScene = preload("res://scenes/modular/architecture/modular_crouch_tunnel.tscn")
const LIGHT_SHAFT_SCENE: PackedScene = preload("res://scenes/modular/atmosphere/psx_light_shaft.tscn")
const UNIV_PICKUP_SCENE: PackedScene = preload("res://scenes/modular/interactables/universal_item_pickup.tscn")
const TREASURE_CHEST_SCENE: PackedScene = preload("res://scenes/modular/interactables/treasure_chest.tscn")
const CAVE_SPIDER_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_cave_spider.tscn")
const WITHER_HOUND_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wither_hound.tscn")
const PORTAL_SCENE: PackedScene = preload("res://scenes/modular/interactables/area_transition_portal.tscn")
const LAMP_POST_SCENE: PackedScene = preload("res://scenes/props/lamp_post.tscn")
const AreaTransitionPortalRef := preload("res://scripts/world/area_transition_portal.gd")
const CaveVerticalStoneDoorRef := preload("res://scripts/world/cave_vertical_stone_door.gd")
const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")

const UPPER_Y: float = 1.68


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

	# Atmospheric subterranean cave lighting (readable mossy dark stone — never pitch-black!)
	var atmo := DungeonAtmosphereZone.new()
	atmo.name = "WakeshoreAwakeningAtmosphere"
	atmo.indoor_zone_name = "SPAWN CAVE"
	atmo.outdoor_zone_name = "WAKESHORE"
	atmo.show_enter_banner = false
	atmo.indoor_ambient_color = Color(0.45, 0.49, 0.44, 1.0)
	atmo.indoor_ambient_energy = 0.80
	atmo.indoor_fog_color = Color(0.14, 0.19, 0.18, 1.0)
	atmo.indoor_fog_begin = 11.0
	atmo.indoor_fog_end = 62.0
	atmo.indoor_fog_curve = 0.86
	atmo.indoor_sun_energy = 0.28
	atmo.add_volume_box(Vector3(-22.0, -6.0, -78.0), Vector3(22.0, 16.0, 36.0))
	root.add_child(atmo)

	var wood_mat := PsxTexturePalette.make_psx_material(Color(0.86, 0.78, 0.66), "psx_dirty_wood", 0.58)
	var iron_mat := PsxTexturePalette.make_psx_material(Color(0.44, 0.46, 0.48), "metal_iron", 0.65)
	var water_mat := StandardMaterial3D.new()
	water_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	water_mat.albedo_color = Color(0.10, 0.28, 0.26, 0.76)
	water_mat.roughness = 0.22

	# =========================================================================
	# CHAMBER 1: RITUAL HENGE CHAMBER (Z = +30.5 .. +13.5, W = 14.4m, H = 7.4m)
	# NO coffin, NO altar, NO Soul Shrine — pure circular megalithic Ritual Henge + rubble!
	# =========================================================================
	_box(root, Vector3(0.0, -0.80, 22.0), Vector3(15.2, 1.60, 18.0), mats["flagstone"])
	_box(root, Vector3(0.0,  7.40, 22.0), Vector3(15.4, 0.80, 18.2), mats["stone_dark"])
	_box(root, Vector3( 0.0, 3.6,  30.6), Vector3(15.2, 8.0, 0.9), mats["dungeon_wall"])
	_box(root, Vector3(-7.2, 3.6,  22.0), Vector3( 0.9, 8.0, 18.0), mats["dungeon_wall"])
	_box(root, Vector3( 7.2, 3.6,  22.0), Vector3( 0.9, 8.0, 18.0), mats["dungeon_wall"])
	# North rubble-choked wall framing the crouch opening (x = -1.7..+1.7)
	_box(root, Vector3(-4.5, 3.6,  13.6), Vector3( 5.6, 8.0, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 4.5, 3.6,  13.6), Vector3( 5.6, 8.0, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 0.0, 5.6,  13.6), Vector3( 4.0, 3.6, 0.9), mats["stone_dark"])

	# Circular Megalithic Ritual Henge centered at (0, 0, 22.0)
	_build_ritual_henge(root, Vector3(0.0, 0.0, 22.0), mats)

	# Rubble & fallen stones ringing the chamber perimeter & choking the crouch entrance
	for rb: Array in [
		[Vector3(-5.6, 0.52, 26.8), Vector3(2.2, 1.10, 2.0), Vector3(0.0, 0.4, 0.0)],
		[Vector3( 5.5, 0.62, 27.2), Vector3(2.4, 1.30, 2.1), Vector3(0.0, -0.5, 0.0)],
		[Vector3(-5.8, 0.48, 17.6), Vector3(2.0, 1.00, 2.4), Vector3(0.0, 0.3, 0.0)],
		[Vector3( 5.7, 0.56, 17.2), Vector3(2.2, 1.15, 2.2), Vector3(0.0, -0.35, 0.0)],
		[Vector3(-3.0, 0.60, 14.5), Vector3(2.4, 1.25, 1.5), Vector3(0.0, 0.18, 0.0)],
		[Vector3( 3.1, 0.65, 14.5), Vector3(2.5, 1.35, 1.6), Vector3(0.0, -0.22, 0.0)],
	]:
		_rubble_boulder(root, rb[0] as Vector3, rb[1] as Vector3, rb[2] as Vector3, mats["stone_dark"])

	_mount_shaft(root, Vector3(0.0, 7.0, 22.0), Vector3(8.0, 0.0, 0.0), Color(0.62, 0.94, 0.74, 1.0), 0.20, 7.6, 1.8, 4.8)
	_mount_light(root, atmo, Vector3( 0.0, 4.8, 22.0), Color(0.76, 0.94, 0.80), 2.5, 17.0, 0.0)
	_mount_torch(root, atmo, Vector3(-2.3, 1.9, 14.3), 0.0, wood_mat, 1.1)
	_mount_torch(root, atmo, Vector3( 2.3, 1.9, 14.3), 0.0, wood_mat, 2.4)

	# Low Rubble Crouch Passage (Z = +12.0, clearance 1.44m -> teaches Crouch organically!)
	var ct := CROUCH_TUNNEL_SCENE.instantiate() as Node3D
	ct.name = "TutorialCrouchTunnel"
	ct.position = Vector3(0.0, 0.0, 12.0)
	ct.set("clearance_height", 1.44)
	ct.set("opening_width", 3.4)
	ct.set("tunnel_length", 3.4)
	ct.set("total_height", 5.4)
	root.add_child(ct)

	# =========================================================================
	# CHAMBER 2: ABANDONED CAMP VESTIBULE & VERTICAL ROLLING STONE DOOR (Z = +10.5 .. -2.0)
	# Human activity remains: campsite, cold bonfire, tent, chest, torches, lanterns, note!
	# =========================================================================
	_box(root, Vector3(0.0, -0.80,  4.2), Vector3(11.6, 1.60, 13.0), mats["dungeon_floor"])
	_box(root, Vector3(0.0,  6.20,  4.2), Vector3(11.6, 0.80, 13.0), mats["stone_dark"])
	_box(root, Vector3(-5.5, 3.0,   4.2), Vector3( 0.9, 6.8, 13.0), mats["dungeon_wall"])
	_box(root, Vector3( 5.5, 3.0,   4.2), Vector3( 0.9, 6.8, 13.0), mats["dungeon_wall"])
	# South seam wall sealing Chamber 1 -> Chamber 2 ceiling step
	_box(root, Vector3(-3.6, 3.0,  10.4), Vector3( 4.0, 6.8, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 3.6, 3.0,  10.4), Vector3( 4.0, 6.8, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 0.0, 5.2,  10.4), Vector3( 4.2, 2.2, 0.9), mats["stone_dark"])
	# North wall flanking the Vertical Rolling Stone Door (gap x = -1.9..+1.9)
	_box(root, Vector3(-3.8, 3.0,  -1.6), Vector3( 3.6, 6.8, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 3.8, 3.0,  -1.6), Vector3( 3.6, 6.8, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 0.0, 5.5,  -1.6), Vector3( 4.6, 1.8, 0.9), mats["stone_dark"])

	# Abandoned Expedition Campsite (West & East alcoves of Chamber 2)
	_place_camp_prop(root, "tent", Vector3(-3.8, 0.0, 6.4), 0.72)
	_place_camp_prop(root, "bonfire", Vector3(-2.6, 0.0, 3.4), 0.0)
	_place_camp_prop(root, "holder", Vector3(-2.6, 0.0, 3.4), 0.45)
	_place_camp_prop(root, "pot", Vector3(-1.9, 0.0, 3.0), 0.2)
	_place_camp_prop(root, "firewood", Vector3(-4.2, 0.0, 2.0), 0.25)
	_place_camp_prop(root, "bench", Vector3(3.6, 0.0, 6.2), -0.65)
	_place_camp_prop(root, "barrel", Vector3(4.2, 0.0, 3.2), 0.15)
	_place_camp_prop(root, "open_chest", Vector3(3.8, 0.0, 2.1), -0.45)
	_mount_cave_lantern(root, Vector3(-1.2, 0.0, 6.6), 0.2)
	_mount_torch(root, atmo, Vector3(-4.8, 2.0, 0.6), PI * 0.5, wood_mat, 0.7)
	_mount_torch(root, atmo, Vector3( 4.8, 2.0, 0.6), -PI * 0.5, wood_mat, 1.9)
	_mount_light(root, atmo, Vector3(0.0, 4.0, 4.2), Color(0.98, 0.80, 0.54), 2.3, 15.0, 0.8)

	# Openable Abandoned Supply Stash Chest
	var vest_chest := TREASURE_CHEST_SCENE.instantiate() as Node3D
	vest_chest.name = "CaveCampSupplyChest"
	vest_chest.position = Vector3(3.8, 0.0, 4.4)
	vest_chest.rotation.y = -PI * 0.55
	vest_chest.set("state_key", "wakeshore_cave_camp_chest")
	vest_chest.set("loot_name", "Abandoned Explorer's Stash")
	vest_chest.set("loot_item_id", "crimson_vial")
	vest_chest.set("bonus_withershards", 12)
	vest_chest.set("bonus_coins", 16)
	root.add_child(vest_chest)

	# Readable Expedition Note explaining the abandoned cave & vertical door
	var note := LoreNotePickup.new()
	note.name = "LoreNote_AwakeningTablet"
	note.note_id = "wakeshore_note_awakening_tablet"
	note.note_title = "Weathered Camp Journal"
	note.note_body = "We sealed the vertical rolling stone door behind us when the green storm broke over Wakeshore. Beyond the flooded stepping-stones lie cave spiders and feral hounds. Whoever wakes in the henge behind us—lift the stone door, clear the cavern, and climb the north stairs to daylight."
	note.visual_style = "journal"
	note.position = Vector3(-1.8, 0.04, 5.2)
	note.build_visuals()
	if on_note_read_cb.is_valid():
		note.note_read.connect(on_note_read_cb)
	root.add_child(note)

	# Interactive Vertical Rolling Stone Door ("pintu angkat") at Z = -1.6
	var stone_door := CaveVerticalStoneDoorRef.new()
	stone_door.name = "CaveVerticalStoneDoor"
	stone_door.position = Vector3(0.0, 0.0, -1.6)
	stone_door.state_key = "wakeshore_spawn_cave_stone_door"
	stone_door.build_visuals(mats["stone_light"], mats["stone_dark"], wood_mat, iron_mat)
	root.add_child(stone_door)

	# =========================================================================
	# CHAMBER 3: FLOODED WATER PARKOUR & VAULTING CAVERN (Z = -2.0 .. -24.0)
	# Stepping stones over underground water (Jump) -> 1.18m Wet Ledge (Climb) -> Vault Boulders!
	# =========================================================================
	# Outer cavern shell enclosing the flooded basin & upper vault ledge
	_box(root, Vector3(0.0, -2.35, -10.0), Vector3(13.6, 1.60, 17.0), mats["stone_dark"]) # Submerged walkable cobble bed (top y=-1.55)
	_box(root, Vector3(0.0,  7.80, -13.0), Vector3(13.6, 0.80, 23.0), mats["stone_dark"])
	_box(root, Vector3(-6.4, 3.2,  -13.0), Vector3( 0.9, 9.6, 23.0), mats["dungeon_wall"])
	_box(root, Vector3( 6.4, 3.2,  -13.0), Vector3( 0.9, 9.6, 23.0), mats["dungeon_wall"])

	# Translucent subterranean cave pool surface at y = -0.92 (non-solid visual water!)
	var pool_mi := MeshInstance3D.new()
	pool_mi.name = "CaveWaterPool"
	var pool_pm := PlaneMesh.new()
	pool_pm.size = Vector2(12.2, 13.8)
	pool_pm.subdivide_width = 4
	pool_pm.subdivide_depth = 5
	pool_mi.mesh = pool_pm
	pool_mi.position = Vector3(0.0, -0.92, -10.2)
	pool_mi.material_override = water_mat
	pool_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pool_mi)

	# South entry bank (Z = -2.0 .. -4.8, top y = 0.0)
	_box(root, Vector3(0.0, -0.80, -3.4), Vector3(12.6, 1.60, 2.8), mats["flagstone"])

	# Safe recovery sloped stone ramp on West edge so falling in the water climbs right back out!
	ModularStairs.build_sloped_stair_between(
		root,
		Vector3(-4.8, -1.55, -8.8),
		Vector3(-4.8, 0.0, -4.4),
		2.0,
		6,
		mats["stair_stone"],
		mats["stone_dark"]
	)

	# Stepping-stone rocks over water (Jump parkour!)
	# Gap 1: Z=-4.8 -> Rock1 (-1.5, Z=-7.0, top y=0.05) -> ~1.0m clean hop
	_box(root, Vector3(-1.5, -0.85,  -7.0), Vector3(2.8, 1.80, 2.5), mats["stone_light"])
	# Gap 2: Rock1 -> Rock2 (+1.4, Z=-10.2, top y=0.25) -> ~1.3m hop
	_box(root, Vector3( 1.4, -0.80, -10.2), Vector3(2.8, 2.10, 2.5), mats["stone_light"])
	# Gap 3: Rock2 -> Rock3 (-0.6, Z=-13.4, top y=0.50) -> ~1.3m hop
	_box(root, Vector3(-0.6, -0.68, -13.4), Vector3(3.0, 2.36, 2.6), mats["stone_light"])
	# Optional East side stash rock (explorable jump detour!)
	_box(root, Vector3( 4.3, -0.78,  -7.8), Vector3(2.2, 1.90, 2.2), mats["stone_dark"])
	var water_stash := UNIV_PICKUP_SCENE.instantiate() as Node3D
	water_stash.name = "CaveWaterStashPickup"
	water_stash.position = Vector3(4.3, 0.18, -7.8)
	water_stash.set("item_preset", "custom")
	water_stash.set("custom_item_id", "tarnished_coin_pouch")
	water_stash.set("display_name_override", "Sunken Explorer's Pouch")
	water_stash.set("state_key", "wakeshore_cave_water_stash")
	water_stash.set("grounded_rest", true)
	water_stash.set("grant_coins", 15)
	water_stash.set("grant_withershards", 15)
	root.add_child(water_stash)

	# Upper Parkour & Vaulting Ledge (Z = -16.4 .. -24.0, top y = UPPER_Y = 1.68m!)
	# Height delta from Rock 3 (0.50m) -> Ledge (1.68m) is exactly 1.18m (ideal ClimbUp_1m ledge mantle!)
	_box(root, Vector3(0.0, UPPER_Y - 1.65, -20.2), Vector3(12.6, 3.30, 7.6), mats["flagstone"])
	# Secondary helper rock step on East side (top y=1.08m) so jumping OR mantling both work smoothly
	_box(root, Vector3( 3.2, -0.30, -15.6), Vector3(2.4, 2.76, 1.8), mats["stone_dark"])

	# Two staggered thin mossy vaultable boulders (height = 1.22m, depth = 0.56m -> ideal VaultOver!)
	var vault1 := _box(root, Vector3(0.0, UPPER_Y + 0.61, -19.2), Vector3(9.4, 1.22, 0.56), mats["stone_light"])
	vault1.name = "TutorialVaultRock_1"
	_rubble_boulder(root, Vector3(-5.1, UPPER_Y + 0.85, -19.2), Vector3(1.5, 1.70, 1.3), Vector3(0.0, 0.3, 0.0), mats["stone_dark"])
	_rubble_boulder(root, Vector3( 5.1, UPPER_Y + 0.85, -19.2), Vector3(1.5, 1.70, 1.3), Vector3(0.0, -0.4, 0.0), mats["stone_dark"])

	var vault2 := _box(root, Vector3(0.0, UPPER_Y + 0.61, -22.2), Vector3(9.4, 1.22, 0.56), mats["stone_light"])
	vault2.name = "TutorialVaultRock_2"
	_rubble_boulder(root, Vector3(-5.0, UPPER_Y + 0.90, -22.2), Vector3(1.6, 1.80, 1.4), Vector3(0.0, -0.2, 0.0), mats["stone_dark"])
	_rubble_boulder(root, Vector3( 5.0, UPPER_Y + 0.90, -22.2), Vector3(1.6, 1.80, 1.4), Vector3(0.0, 0.35, 0.0), mats["stone_dark"])

	_mount_torch(root, atmo, Vector3(-5.7, 2.1, -4.0), PI * 0.5, wood_mat, 1.3)
	_mount_torch(root, atmo, Vector3( 5.7, 2.1, -11.0), -PI * 0.5, wood_mat, 2.7)
	_mount_torch(root, atmo, Vector3(-5.7, UPPER_Y + 2.0, -20.6), PI * 0.5, wood_mat, 0.5)
	_mount_light(root, atmo, Vector3(0.0, 4.4, -10.5), Color(0.56, 0.86, 0.82), 2.4, 18.0, 1.5)
	_mount_light(root, atmo, Vector3(0.0, UPPER_Y + 3.6, -20.6), Color(0.92, 0.82, 0.62), 2.2, 15.0, 2.2)

	# Onboarding Trigger Zone 1 — Water Parkour (Jump / Climb / Vault / Roll)
	_mount_onboarding_zone(
		root,
		"CaveParkourHintZone",
		Vector3(0.0, 1.2, -3.5),
		Vector3(10.0, 4.0, 3.0),
		[["A", "Jump / Climb / Vault"], ["B", "Roll / Sprint"]],
		[["SPACE", "Jump / Climb / Vault"], ["SHIFT", "Roll / Sprint"]]
	)

	# =========================================================================
	# CHAMBER 4: INNER ABANDONED CAMP & GROUNDED STARTER STICK (Z = -24.0 .. -32.0, y=UPPER_Y)
	# =========================================================================
	_box(root, Vector3(0.0, UPPER_Y - 0.80, -28.0), Vector3(14.4, 1.60, 8.8), mats["dungeon_floor"])
	_box(root, Vector3(0.0, UPPER_Y + 6.40, -28.0), Vector3(14.4, 0.80, 8.8), mats["stone_dark"])
	_box(root, Vector3(-6.8, UPPER_Y + 3.0, -28.0), Vector3( 0.9, 7.2, 8.8), mats["dungeon_wall"])
	_box(root, Vector3( 6.8, UPPER_Y + 3.0, -28.0), Vector3( 0.9, 7.2, 8.8), mats["dungeon_wall"])

	# Abandoned camp props beside the Starter Stick!
	_place_camp_prop(root, "bonfire", Vector3(-3.8, UPPER_Y, -27.6), 0.0)
	_place_camp_prop(root, "firewood", Vector3(-5.0, UPPER_Y, -26.4), 0.4)
	_place_camp_prop(root, "barrel", Vector3(4.6, UPPER_Y, -26.8), 0.2)
	_place_camp_prop(root, "closed_chest", Vector3(4.4, UPPER_Y, -28.4), -0.6)
	_mount_cave_lantern(root, Vector3(-2.4, UPPER_Y, -28.8), -0.3)
	_mount_light(root, atmo, Vector3(0.0, UPPER_Y + 4.2, -28.0), Color(0.98, 0.86, 0.62), 2.5, 16.0, 3.0)

	# Grounded Starter Stick resting clearly near the combat approach!
	var stick := UNIV_PICKUP_SCENE.instantiate() as Node3D
	stick.name = "WakeshoreStarterStick"
	stick.position = Vector3(0.0, UPPER_Y, -28.4)
	stick.set("item_preset", "starter_stick")
	stick.set("state_key", "wakeshore_starter_stick")
	stick.set("grounded_rest", true)
	root.add_child(stick)

	# Onboarding Trigger Zone 2 — Melee Combat Controls (Lock-On, Light/Heavy, Block, Parry — NO Skills!)
	_mount_onboarding_zone(
		root,
		"CaveCombatHintZone",
		Vector3(0.0, UPPER_Y + 1.5, -28.8),
		Vector3(11.0, 4.0, 3.6),
		[["R3", "Lock-On"], ["RB", "Light"], ["RT", "Heavy"], ["LB", "Block"], ["LT", "Parry"]],
		[["TAB", "Lock-On"], ["LMB", "Light"], ["Q", "Heavy"], ["RMB", "Block"], ["F", "Parry"]]
	)

	# =========================================================================
	# CHAMBER 5A: WEBBED SPIDER HOLLOW (Z = -32.0 .. -45.5, y=UPPER_Y) — ENCOUNTER 1 (SPIDER ONLY!)
	# =========================================================================
	_box(root, Vector3(0.0, UPPER_Y - 0.80, -38.8), Vector3(15.2, 1.60, 14.0), mats["flagstone"])
	_box(root, Vector3(0.0, UPPER_Y + 6.80, -38.8), Vector3(15.2, 0.80, 14.0), mats["stone_dark"])
	_box(root, Vector3(-7.2, UPPER_Y + 3.2, -38.8), Vector3( 0.9, 7.6, 14.0), mats["dungeon_wall"])
	_box(root, Vector3( 7.2, UPPER_Y + 3.2, -38.8), Vector3( 0.9, 7.6, 14.0), mats["dungeon_wall"])
	_mount_light(root, atmo, Vector3(0.0, UPPER_Y + 4.8, -38.8), Color(0.76, 0.88, 0.70), 2.4, 17.0, 1.1)
	_mount_torch(root, atmo, Vector3(-6.4, UPPER_Y + 2.1, -35.0), PI * 0.5, wood_mat, 0.4)
	_mount_torch(root, atmo, Vector3( 6.4, UPPER_Y + 2.1, -42.0), -PI * 0.5, wood_mat, 2.2)

	# Rocky cover boulders & low-poly PSX spiderweb corner sheets
	_rubble_boulder(root, Vector3(-4.6, UPPER_Y + 0.70, -37.2), Vector3(2.2, 1.45, 2.0), Vector3(0.0, 0.4, 0.0), mats["stone_dark"])
	_rubble_boulder(root, Vector3( 4.8, UPPER_Y + 0.65, -40.6), Vector3(2.0, 1.35, 2.2), Vector3(0.0, -0.5, 0.0), mats["stone_dark"])
	_mount_cobweb_drape(root, Vector3(-5.8, UPPER_Y + 3.2, -36.5), 0.4)
	_mount_cobweb_drape(root, Vector3( 5.8, UPPER_Y + 3.4, -41.5), -0.6)

	var tut_spider := CAVE_SPIDER_SCENE.instantiate()
	tut_spider.name = "TutorialCaveSpider"
	tut_spider.position = Vector3(-0.6, UPPER_Y + 0.12, -39.5)
	tut_spider.set("initial_facing_yaw", 0.15)
	tut_spider.set("max_hp", 36.0)
	tut_spider.set("attack_damage", 6.0)
	tut_spider.set("can_stumble_fodder", true)
	tut_spider.set("stumble_chance", 0.30)
	tut_spider.set("use_territory_aggro", true)
	tut_spider.set("territory_half_extents", Vector3(7.0, 5.0, 6.2))
	root.add_child(tut_spider)

	# Narrow rocky arch separator at Z = -45.5 so Spider Hollow & Hound Den stay naturally isolated!
	_box(root, Vector3(-4.8, UPPER_Y + 3.2, -45.5), Vector3(5.0, 7.6, 1.2), mats["dungeon_wall"])
	_box(root, Vector3( 4.8, UPPER_Y + 3.2, -45.5), Vector3(5.0, 7.6, 1.2), mats["dungeon_wall"])
	_box(root, Vector3( 0.0, UPPER_Y + 5.6, -45.5), Vector3(5.2, 2.8, 1.2), mats["stone_dark"])

	# =========================================================================
	# CHAMBER 5B: HOUND DEN (Z = -45.5 .. -60.0, y=UPPER_Y) — ENCOUNTER 2 (HOUND ONLY!)
	# =========================================================================
	_box(root, Vector3(0.0, UPPER_Y - 0.80, -52.8), Vector3(15.2, 1.60, 14.8), mats["flagstone"])
	_box(root, Vector3(0.0, UPPER_Y + 6.80, -52.8), Vector3(15.2, 0.80, 14.8), mats["stone_dark"])
	_box(root, Vector3(-7.2, UPPER_Y + 3.2, -52.8), Vector3( 0.9, 7.6, 14.8), mats["dungeon_wall"])
	_box(root, Vector3( 7.2, UPPER_Y + 3.2, -52.8), Vector3( 0.9, 7.6, 14.8), mats["dungeon_wall"])
	# North wall flanking exit stairway (x = -2.3..+2.3)
	_box(root, Vector3(-4.9, UPPER_Y + 3.2, -60.0), Vector3(5.0, 7.6, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 4.9, UPPER_Y + 3.2, -60.0), Vector3(5.0, 7.6, 0.9), mats["dungeon_wall"])
	_box(root, Vector3( 0.0, UPPER_Y + 5.8, -60.0), Vector3(5.6, 2.6, 0.9), mats["stone_dark"])
	_mount_light(root, atmo, Vector3(0.0, UPPER_Y + 4.8, -52.8), Color(0.94, 0.84, 0.66), 2.5, 17.0, 2.1)
	_mount_torch(root, atmo, Vector3(-6.4, UPPER_Y + 2.1, -55.0), PI * 0.5, wood_mat, 1.4)
	_mount_torch(root, atmo, Vector3( 6.4, UPPER_Y + 2.1, -50.0), -PI * 0.5, wood_mat, 3.1)

	# Abandoned supply crate & bones in side alcove
	_place_camp_prop(root, "barrel", Vector3(5.2, UPPER_Y, -54.2), 0.3)
	_place_camp_prop(root, "open_chest", Vector3(4.8, UPPER_Y, -56.2), -0.5)
	_mount_cave_lantern(root, Vector3(-4.6, UPPER_Y, -56.8), 0.4)

	var tut_hound := WITHER_HOUND_SCENE.instantiate()
	tut_hound.name = "TutorialFodderHound"
	tut_hound.position = Vector3(0.8, UPPER_Y + 0.12, -53.2)
	tut_hound.set("initial_facing_yaw", -0.15)
	tut_hound.set("max_hp", 42.0)
	tut_hound.set("attack_damage", 6.5)
	tut_hound.set("can_stumble_fodder", true)
	tut_hound.set("stumble_chance", 0.32)
	tut_hound.set("use_territory_aggro", true)
	tut_hound.set("territory_half_extents", Vector3(7.0, 5.0, 6.4))
	root.add_child(tut_hound)

	# =========================================================================
	# CHAMBER 6: DAYLIGHT ASCENT STAIRWAY (Z = -60.0 .. -72.0) -> EXIT TO AREA 2 LAKESIDE!
	# =========================================================================
	var top_y := UPPER_Y + 2.20
	_box(root, Vector3( 0.0, UPPER_Y + 5.4, -71.8), Vector3(6.4, 9.2, 0.9), mats["stone_dark"])
	_box(root, Vector3(-3.0, UPPER_Y + 4.2, -65.8), Vector3(0.9, 8.8, 12.2), mats["dungeon_wall"])
	_box(root, Vector3( 3.0, UPPER_Y + 4.2, -65.8), Vector3(0.9, 8.8, 12.2), mats["dungeon_wall"])
	_box(root, Vector3( 0.0, UPPER_Y + 8.6, -65.8), Vector3(6.8, 0.9, 12.2), mats["stone_dark"])

	# Smooth Sloped Stone Stairs ascending Z = -60.2 (UPPER_Y) -> Z = -66.6 (top_y) (Sloped-Stair Rule!)
	ModularStairs.build_sloped_stair_between(
		root,
		Vector3(0.0, UPPER_Y, -60.2),
		Vector3(0.0, top_y, -66.6),
		4.6,
		11,
		mats["stair_stone"],
		mats["stone_dark"]
	)
	_box(root, Vector3(0.0, top_y - 0.40, -69.1), Vector3(5.6, 0.80, 5.2), mats["flagstone"])

	_mount_shaft(root, Vector3(0.0, top_y + 5.6, -69.0), Vector3(-18.0, 0.0, 0.0), Color(0.96, 0.92, 0.72, 1.0), 0.25, 6.8, 1.8, 4.6)
	_mount_light(root, atmo, Vector3(0.0, top_y + 3.4, -68.2), Color(1.0, 0.94, 0.76), 3.0, 16.0, 3.1)

	var exit_portal := PORTAL_SCENE.instantiate() as AreaTransitionPortalRef
	exit_portal.name = "AwakeningCaveExitPortal"
	exit_portal.position = Vector3(0.0, top_y, -69.8)
	exit_portal.portal_label = "Wakeshore Lakeside"
	exit_portal.prompt_verb = "Climb Out to"
	exit_portal.destination_pos = overworld_exit_pos
	exit_portal.destination_yaw_rad = overworld_exit_yaw
	exit_portal.destination_area_name = "WAKESHORE"
	exit_portal.destination_subtitle = "LAKESIDE"
	exit_portal.interact_range = 3.2
	exit_portal.required_world_event = "wakeshore_spawn_cave_cleared"
	exit_portal.locked_hint = "CAVE CREATURES STILL PROWL BELOW  ·  CLEAR THE SPIDER & HOUND FIRST"
	exit_portal.marker_color = Color(0.96, 0.92, 0.68, 0.80)
	if on_exit_cb.is_valid():
		exit_portal.teleported.connect(on_exit_cb)
	root.add_child(exit_portal)

	# Unlock the surface stairway once both separated cave encounters (Spider + Hound) are defeated!
	var clear_state := {"spider": false, "hound": false}
	var check_cave_cleared := func(mob_key: String) -> void:
		clear_state[mob_key] = true
		if bool(clear_state["spider"]) and bool(clear_state["hound"]):
			WorldStateBankRef.set_world_event("wakeshore_spawn_cave_cleared", 1)
			var pl := root.get_tree().root.find_child("Player", true, false) if root.is_inside_tree() else null
			if pl != null and pl.has_signal("banner_requested"):
				pl.banner_requested.emit("SPAWN CAVE CLEARED  ·  ASCEND THE STAIRS TO LAKESIDE", Color(0.68, 0.96, 0.72), 110)

	if tut_spider.has_signal("enemy_defeated"):
		tut_spider.enemy_defeated.connect(func(_e: Node) -> void: check_cave_cleared.call("spider"))
	if tut_hound.has_signal("enemy_defeated"):
		tut_hound.enemy_defeated.connect(func(_e: Node) -> void: check_cave_cleared.call("hound"))

	return {
		"root": root,
		"atmo": atmo,
		"spawn_local": Vector3(0.0, 0.18, 22.0),
		"return_local": Vector3(0.0, top_y + 0.12, -67.8),
		"stone_door": stone_door,
		"stick": stick,
		"spider": tut_spider,
		"hound": tut_hound,
		"exit_portal": exit_portal,
	}


static func _build_ritual_henge(parent: Node3D, center: Vector3, mats: Dictionary) -> void:
	var henge := Node3D.new()
	henge.name = "SpawnRitualHenge"
	henge.position = center
	parent.add_child(henge)

	# Low circular weathered dais slab (12-sided PS1 cylinder, walkable step height 0.14m!)
	var dais_sb := StaticBody3D.new()
	dais_sb.name = "HengeDais"
	dais_sb.position = Vector3(0.0, 0.07, 0.0)
	henge.add_child(dais_sb)
	var dais_mi := MeshInstance3D.new()
	var dc := CylinderMesh.new()
	dc.top_radius = 3.20
	dc.bottom_radius = 3.45
	dc.height = 0.14
	dc.radial_segments = 12
	dais_mi.mesh = dc
	dais_mi.material_override = mats["stone_light"]
	dais_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dais_sb.add_child(dais_mi)
	var dais_col := CollisionShape3D.new()
	var dshape := CylinderShape3D.new()
	dshape.radius = 3.30
	dshape.height = 0.14
	dais_col.shape = dshape
	dais_sb.add_child(dais_col)

	# Subtle carved emerald ritual ring inlaid flush on the stone slab
	var rune_mi := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 2.05
	rc.bottom_radius = 2.05
	rc.height = 0.02
	rc.radial_segments = 12
	rune_mi.mesh = rc
	rune_mi.position = Vector3(0.0, 0.145, 0.0)
	rune_mi.material_override = mats["shard_emerald"]
	rune_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	henge.add_child(rune_mi)

	# 6 Standing Monolith Stones forming an open henge ring (wide opening on -Z toward cave exit!)
	var angles_deg: Array[float] = [38.0, 92.0, 146.0, -146.0, -92.0, -38.0]
	var heights: Array[float] = [3.15, 3.65, 3.55, 3.55, 3.65, 3.15]
	var ring_r := 4.15
	var stone_positions: Array[Vector3] = []
	for i in range(angles_deg.size()):
		var ang := deg_to_rad(angles_deg[i])
		var pos := Vector3(sin(ang) * ring_r, heights[i] * 0.5, -cos(ang) * ring_r)
		stone_positions.append(pos)
		var st := _box(henge, pos, Vector3(0.96, heights[i], 0.72), mats["stone_light"] if i % 2 == 0 else mats["stone_dark"])
		st.rotation.y = -ang
		st.rotation.z = deg_to_rad(-3.5 if i % 2 == 0 else 3.0)

	# 2 Heavy Trilithon Lintel Capstones bridging rear/side monolith pairs
	for pair: Array in [[1, 2], [3, 4]]:
		var p_a: Vector3 = stone_positions[int(pair[0])]
		var p_b: Vector3 = stone_positions[int(pair[1])]
		var mid := (p_a + p_b) * 0.5
		mid.y = 3.85
		var span := p_a.distance_to(p_b) + 0.75
		var yaw := atan2(p_b.x - p_a.x, p_b.z - p_a.z)
		var lintel := _box(henge, mid, Vector3(0.86, 0.58, span), mats["stone_light"])
		lintel.rotation.y = yaw


static func _rubble_boulder(parent: Node3D, pos: Vector3, sz: Vector3, rot: Vector3, mat: Material) -> Node3D:
	var b := _box(parent, pos, sz, mat, true)
	b.rotation = rot
	return b


static func _place_camp_prop(parent: Node3D, asset_id: String, pos: Vector3, yaw: float) -> void:
	var p := PsxCampProp.new()
	p.name = "CaveProp_" + asset_id
	p.asset_id = asset_id
	p.position = pos
	p.rotation.y = yaw
	parent.add_child(p)


static func _mount_cave_lantern(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var l := LAMP_POST_SCENE.instantiate() as Node3D
	l.position = pos
	l.rotation.y = yaw
	l.scale = Vector3(0.75, 0.75, 0.75)
	parent.add_child(l)


static func _mount_torch(parent: Node3D, atmo: DungeonAtmosphereZone, pos: Vector3, yaw: float, wood_mat: Material, phase: float) -> void:
	var t := Node3D.new()
	t.name = "CaveWallTorch"
	t.position = pos
	t.rotation.y = yaw
	parent.add_child(t)
	# Chunky torch shaft (r = 0.08m obeying PS1 Chunky Minimum Radius Rule!)
	var handle := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = 0.08
	hc.bottom_radius = 0.07
	hc.height = 0.85
	hc.radial_segments = 6
	handle.mesh = hc
	handle.rotation_degrees.x = 22.0
	handle.material_override = wood_mat
	handle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(handle)
	# Emissive PS1 flame diamond
	var flame := MeshInstance3D.new()
	var fm := PrismMesh.new()
	fm.size = Vector3(0.22, 0.34, 0.22)
	flame.mesh = fm
	flame.position = Vector3(0.0, 0.46, 0.16)
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color(1.0, 0.76, 0.30)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.56, 0.14)
	fmat.emission_energy_multiplier = 2.6
	flame.material_override = fmat
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(flame)
	_mount_light(t, atmo, Vector3(0.0, 0.54, 0.28), Color(1.0, 0.72, 0.36), 1.35, 9.5, phase)


static func _mount_cobweb_drape(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "SpiderCobweb"
	var qm := QuadMesh.new()
	qm.size = Vector2(2.6, 2.4)
	mi.mesh = qm
	mi.position = pos
	mi.rotation = Vector3(0.18, yaw, 0.24)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.82, 0.86, 0.80, 0.22)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func _mount_onboarding_zone(parent: Node3D, zname: String, pos: Vector3, sz: Vector3, pad_entries: Array, kbm_entries: Array) -> void:
	var area := Area3D.new()
	area.name = zname
	area.position = pos
	area.monitoring = true
	area.monitorable = false
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	area.add_child(col)
	var fired := {"done": false}
	area.body_entered.connect(func(body: Node) -> void:
		if bool(fired["done"]) or body == null or not body.is_in_group("player"):
			return
		fired["done"] = true
		var tree := area.get_tree()
		var ov := tree.root.find_child("AreaTitleOverlay", true, false) as AreaTitleOverlay if tree != null else null
		if ov != null:
			var has_pad := Input.get_connected_joypads().size() > 0
			ov.show_onboarding_controls(pad_entries if has_pad else kbm_entries, has_pad, 220)
	)
	parent.add_child(area)


static func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, solid: bool = true) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.subdivide_width = clampi(int(sz.x / 2.5), 0, 8)
	bm.subdivide_height = clampi(int(sz.y / 2.5), 0, 4)
	bm.subdivide_depth = clampi(int(sz.z / 2.5), 0, 8)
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


static func _mount_light(parent: Node3D, atmo: DungeonAtmosphereZone, pos: Vector3, col: Color, energy: float, rng_m: float, phase: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	l.omni_attenuation = 1.15
	l.shadow_enabled = false
	parent.add_child(l)
	if atmo != null:
		atmo.register_flicker_light(l, phase)
