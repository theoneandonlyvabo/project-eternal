class_name WakeshoreBarrowBuilder
extends RefCounted

# Chapter 1 Top-Down Subterranean Dungeon: WAKESHORE CATACOMBS & QUARRY
# Reverse-engineered from Skyrim: Dungeons - Revisited + Hammet's Dungeon Pack 3 SE (Skeldrun02 top-to-bottom
# spiral descent + Dunrock01 quarry density + dense peripheral clutter ~44 props/100m^2).
#
# Spatial Blueprint (Nested inside the Southwest / Bottom-Left Mountain Massif):
#   Entry Gatehouse (Exterior Hilltop Abbey): (-104, 27.0, 96) -> Smooth sloped stairs down West to Y=22
#   Room 1 — Abbey Entry Crypt & Abandoned Dig Camp : X[-132..-116], Z[88..104], Y=22.0 (Tablet I: LUCIAN, Note #4)
#   Room 2 — West Catacomb Gallery & Dart Corridor  : X[-148..-122], Z[62..78],  Y=18.0 (Tablet II: DRAEL, 2 Wall Dart Traps, Fireball Vault)
#   Room 3 — Subterranean Quarry & Timber Cavern    : X[-144..-122], Z[38..54],  Y=14.0 (Crane, Cart, Drill, Tablet III: ORION, Sanctum Key)
#   Room 4 — Lower Pantheon Vault (4-God Lock)      : X[-116..-104], Z[44..60],  Y=12.0 (Tablet IV: ETERNA, 4 Rotating God Pillars + Lever)
#   Pre-Boss Antechamber                            : X[-104..-96],  Z[47..57],  Y=12.0 (Soul Shrine #3 + Key-Locked Sanctum Door + Emerald Boss Fog Gate)
#   Room 5 — Cracked Skylit Shard Golem Boss Dome   : Center (-80, 12.0, 52), R=16.5m  (3 Stone Cover Pillars, Shard Golem -> golem_heart)
#   One-Way Shortcut Exit                           : (-80, 12.0, 35.5) -> emerges north at (-80, 12.0, 22) right near Village & Old Shepherd!

const Y_R1: float = 22.0
const Y_R2: float = 18.0
const Y_R3: float = 14.0
const Y_R4: float = 12.0

const SOUL_SHRINE_SCENE: PackedScene = preload("res://scenes/props/soul_shrine.tscn")
const TREASURE_CHEST_SCENE: PackedScene = preload("res://scenes/modular/interactables/treasure_chest.tscn")
const PICKUP_PEDESTAL_SCENE: PackedScene = preload("res://scenes/modular/interactables/item_pickup_pedestal.tscn")
const WITHER_HOUND_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wither_hound.tscn")
const WRAITH_ENEMY_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wraith.tscn")
const SHARD_GOLEM_SCENE: PackedScene = preload("res://scenes/entities/bosses/boss_shard_golem.tscn")
const SHORTCUT_LADDER_SCENE: PackedScene = preload("res://scenes/modular/architecture/shortcut_drop_ladder.tscn")
const UNIVERSAL_PICKUP_SCENE: PackedScene = preload("res://scenes/modular/interactables/universal_item_pickup.tscn")
const LOCKED_GATE_SCRIPT: Script = preload("res://scripts/world/interactable_locked_gate.gd")


static func build_catacombs(zone: Node3D, mats: Dictionary, rng: RandomNumberGenerator, boss_defeated_cb: Callable) -> Dictionary:
	var root := Node3D.new()
	root.name = "WakeshoreCatacombsInterior"
	zone.add_child(root)

	# Pitch-dark subterranean atmosphere zone (genuinely dark without Conjure Light / Wither Lantern!)
	var atmo := DungeonAtmosphereZone.new()
	atmo.name = "WakeshoreCatacombsAtmosphere"
	atmo.indoor_zone_name = "WAKESHORE CATACOMBS"
	atmo.outdoor_zone_name = "WAKESHORE"
	atmo.indoor_ambient_color = Color(0.08, 0.11, 0.10, 1.0)
	atmo.indoor_ambient_energy = 0.05
	atmo.indoor_fog_color = Color(0.05, 0.08, 0.07, 1.0)
	atmo.indoor_fog_begin = 1.5
	atmo.indoor_fog_end = 34.0
	atmo.indoor_fog_curve = 0.72
	atmo.indoor_sun_energy = 0.02
	atmo.add_volume_box(Vector3(-158.0, 8.0, 34.0), Vector3(-60.0, 32.0, 108.0))
	root.add_child(atmo)

	# Entry Smooth Sloped Stairs from Hilltop Abbey Gatehouse (-104, 27.0, 96) -> Room 1 (-116, 22.0, 96)
	var entry_stairs := _room(root, "EntryStairDescent")
	_build_stairs_x(entry_stairs, 96.0, -104.0, -116.0, 27.0, Y_R1, 5.4, mats)
	_box(entry_stairs, Vector3(-110.0, 26.5, 92.8), Vector3(13.0, 10.0, 1.0), mats["dungeon_wall"])
	_box(entry_stairs, Vector3(-110.0, 26.5, 99.2), Vector3(13.0, 10.0, 1.0), mats["dungeon_wall"])
	_box(entry_stairs, Vector3(-110.0, 32.0, 96.0), Vector3(13.4, 1.0, 7.6), mats["stone_dark"])

	# -----------------------------------------------------------------------
	# ROOM 1: ABBEY ENTRY CRYPT & ABANDONED DIG CAMP (X[-132..-116], Z[88..104], Y=22.0)
	# -----------------------------------------------------------------------
	var r1 := _room(root, "Room1_AbbeyDigCamp")
	_box(r1, Vector3(-124.0, Y_R1 - 0.35, 96.0), Vector3(17.2, 0.70, 17.2), mats["dungeon_floor"])
	_box(r1, Vector3(-124.0, Y_R1 + 8.6, 96.0), Vector3(17.6, 0.90, 17.6), mats["stone_dark"])
	# East wall (X=-116) open Z[93..99] for Entry Stairs
	_box(r1, Vector3(-116.0, Y_R1 + 4.2, 90.4), Vector3(0.9, 8.6, 5.2), mats["dungeon_wall"])
	_box(r1, Vector3(-116.0, Y_R1 + 4.2, 101.6), Vector3(0.9, 8.6, 5.2), mats["dungeon_wall"])
	_box(r1, Vector3(-116.0, Y_R1 + 7.1, 96.0), Vector3(0.9, 2.8, 6.4), mats["stone_dark"])
	# South & West solid stone walls
	_box(r1, Vector3(-124.0, Y_R1 + 4.2, 104.0), Vector3(17.2, 8.6, 0.9), mats["dungeon_wall"])
	_box(r1, Vector3(-132.0, Y_R1 + 4.2, 96.0), Vector3(0.9, 8.6, 17.2), mats["dungeon_wall"])
	# North wall (Z=88) open X[-130..-124] for Stairs 1->2
	_box(r1, Vector3(-120.0, Y_R1 + 4.2, 88.0), Vector3(8.4, 8.6, 0.9), mats["dungeon_wall"])
	_box(r1, Vector3(-131.0, Y_R1 + 4.2, 88.0), Vector3(2.4, 8.6, 0.9), mats["dungeon_wall"])
	_box(r1, Vector3(-127.0, Y_R1 + 7.1, 88.0), Vector3(6.6, 2.8, 0.9), mats["stone_dark"])

	# Ceiling beams & Gothic columns
	for px: float in [-130.0, -118.0]:
		for pz: float in [90.2, 101.8]:
			_box(r1, Vector3(px, Y_R1 + 4.2, pz), Vector3(1.1, 8.4, 1.1), mats["stone_light"])
	for bx: float in [-128.0, -124.0, -120.0]:
		_mesh(r1, Vector3(bx, Y_R1 + 8.0, 96.0), Vector3(0.45, 0.55, 15.6), mats["wood_dungeon"])

	# Abandoned Expedition Dig Camp Props (worktable, crates, sacks, ore cart, Lore Note #4, rubble)
	_build_worktable(r1, Vector3(-121.0, Y_R1, 100.8), 0.12, mats)
	_build_minecart(r1, Vector3(-128.5, Y_R1, 99.5), -0.45, mats)
	_add_clutter_cluster(r1, Vector3(-118.5, Y_R1, 90.8), mats, rng)
	_add_clutter_cluster(r1, Vector3(-130.0, Y_R1, 95.0), mats, rng)
	_add_rubble_margin(r1, Vector3(-124.0, Y_R1, 102.6), 4, mats, rng)
	_add_sconce(r1, Vector3(-117.2, Y_R1 + 2.8, 99.5), mats, atmo, 1.05, 6.2, 0.3)

	# Pantheon Clue Tablet I: LUCIAN (Crossed-Out Eye) on West Wall
	DungeonRunePillar.build_static_clue_tablet(r1, Vector3(-131.2, Y_R1, 96.0), PI * 0.5, "I", 0, mats["stone_dark"])

	# Readable Lore Note #4 on the Excavation Table
	var note4 := LoreNotePickup.new()
	note4.name = "LoreNote_CatacombDigLedger"
	note4.note_id = "catacomb_dig_ledger"
	note4.note_title = "Quarry Foreman's Ledger (Placeholder)"
	note4.note_body = "Day 19 since the sky broke. Those who swallowed the green splinters keep drawing the same four marks and weeping of a storm tall enough to swallow the sea. We dug deeper beneath the abbey to finish the vault. Half the diggers stopped coming back up."
	note4.position = Vector3(-121.0, Y_R1 + 0.85, 100.8)
	note4.build_visuals()
	r1.add_child(note4)

	if not Engine.is_editor_hint():
		_spawn_clutter_pickup(r1, "CatacombClutter_Coins1", "Old Coin Pouch", "tarnished_coin_pouch", Vector3(-127.2, Y_R1, 101.4))
		_spawn_clutter_pickup(r1, "CatacombClutter_Skull1", "Weathered Skull", "weathered_skull", Vector3(-119.0, Y_R1, 91.8))

	# -----------------------------------------------------------------------
	# STAIRS 1 -> 2 (X[-130..-124], Z[88..78], Y=22 -> Y=18)
	# -----------------------------------------------------------------------
	var s12 := _room(root, "Stairs_1_to_2")
	_build_stairs_z(s12, -127.0, 88.0, 78.0, Y_R1, Y_R2, 5.6, mats)
	_box(s12, Vector3(-130.4, Y_R2 + 5.8, 83.0), Vector3(1.0, 11.4, 11.0), mats["dungeon_wall"])
	_box(s12, Vector3(-123.6, Y_R2 + 5.8, 83.0), Vector3(1.0, 11.4, 11.0), mats["dungeon_wall"])
	_box(s12, Vector3(-127.0, Y_R1 + 6.4, 83.0), Vector3(7.8, 1.0, 11.2), mats["stone_dark"])

	# -----------------------------------------------------------------------
	# ROOM 2: WEST CATACOMB GALLERY, WALL DART TRAPS & FIREBALL VAULT
	#         (X[-148..-122], Z[62..78], Y=18.0 + Hidden West Alcove X[-156..-148])
	# -----------------------------------------------------------------------
	var r2 := _room(root, "Room2_WestCatacombGallery")
	_box(r2, Vector3(-135.0, Y_R2 - 0.35, 70.0), Vector3(27.2, 0.70, 17.2), mats["dungeon_floor"])
	_box(r2, Vector3(-135.0, Y_R2 + 7.6, 70.0), Vector3(27.6, 0.90, 17.6), mats["stone_dark"])
	# South wall (Z=78) open X[-130..-124] for Stairs 1->2
	_box(r2, Vector3(-139.0, Y_R2 + 3.8, 78.0), Vector3(18.4, 7.8, 0.9), mats["dungeon_wall"])
	_box(r2, Vector3(-123.0, Y_R2 + 3.8, 78.0), Vector3(2.4, 7.8, 0.9), mats["dungeon_wall"])
	_box(r2, Vector3(-127.0, Y_R2 + 6.3, 78.0), Vector3(6.6, 2.8, 0.9), mats["stone_dark"])
	# East wall solid (X=-122)
	_box(r2, Vector3(-122.0, Y_R2 + 3.8, 70.0), Vector3(0.9, 7.8, 17.2), mats["dungeon_wall"])
	# North wall (Z=62) open X[-136..-130] for Stairs 2->3
	_box(r2, Vector3(-142.0, Y_R2 + 3.8, 62.0), Vector3(12.4, 7.8, 0.9), mats["dungeon_wall"])
	_box(r2, Vector3(-126.0, Y_R2 + 3.8, 62.0), Vector3(8.4, 7.8, 0.9), mats["dungeon_wall"])
	_box(r2, Vector3(-133.0, Y_R2 + 6.3, 62.0), Vector3(6.6, 2.8, 0.9), mats["stone_dark"])
	# West wall (X=-148) open Z[67..73] into Hidden Fireball Spell Vault
	_box(r2, Vector3(-148.0, Y_R2 + 3.8, 64.5), Vector3(0.9, 7.8, 5.4), mats["dungeon_wall"])
	_box(r2, Vector3(-148.0, Y_R2 + 3.8, 75.5), Vector3(0.9, 7.8, 5.4), mats["dungeon_wall"])
	_box(r2, Vector3(-148.0, Y_R2 + 6.3, 70.0), Vector3(0.9, 2.8, 6.4), mats["stone_dark"])

	# Hidden Fireball Alcove (X[-156..-148], Z[65..75], Y=18.0)
	_box(r2, Vector3(-152.0, Y_R2 - 0.35, 70.0), Vector3(9.2, 0.70, 11.2), mats["dungeon_floor"])
	_box(r2, Vector3(-152.0, Y_R2 + 6.6, 70.0), Vector3(9.6, 0.90, 11.6), mats["stone_dark"])
	_box(r2, Vector3(-156.0, Y_R2 + 3.3, 70.0), Vector3(0.9, 6.8, 11.2), mats["dungeon_wall"])
	_box(r2, Vector3(-152.0, Y_R2 + 3.3, 65.0), Vector3(9.2, 6.8, 0.9), mats["dungeon_wall"])
	_box(r2, Vector3(-152.0, Y_R2 + 3.3, 75.0), Vector3(9.2, 6.8, 0.9), mats["dungeon_wall"])
	_build_worktable(r2, Vector3(-153.5, Y_R2, 70.0), PI * 0.5, mats)

	# Central Catacomb divider wall forming a dart-trapped lane & side bypass!
	_box(r2, Vector3(-135.0, Y_R2 + 3.8, 70.0), Vector3(1.2, 7.6, 7.2), mats["stone_dark"])
	for cx: float in [-144.0, -126.0]:
		_box(r2, Vector3(cx, Y_R2 + 0.55, 76.2), Vector3(2.4, 1.1, 1.3), mats["stone_light"]) # Stone sarcophagus
		_box(r2, Vector3(cx, Y_R2 + 0.55, 63.8), Vector3(2.4, 1.1, 1.3), mats["stone_light"])

	# 2 Sparse Grounded Wall-Mounted Shooting Dart Traps (NO unrealistic swinging sky-axes!)
	var dart1 := DungeonDartTrap.new()
	dart1.name = "CatacombDartTrap_1"
	dart1.position = Vector3(-128.5, Y_R2, 70.0)
	dart1.corridor_width = 11.8
	dart1.fire_dir = Vector3(-1.0, 0.0, 0.0)
	dart1.build_visuals(mats["stone_light"], mats["iron"])
	r2.add_child(dart1)

	var dart2 := DungeonDartTrap.new()
	dart2.name = "CatacombDartTrap_2"
	dart2.position = Vector3(-141.5, Y_R2, 70.0)
	dart2.corridor_width = 11.8
	dart2.fire_dir = Vector3(1.0, 0.0, 0.0)
	dart2.build_visuals(mats["stone_light"], mats["iron"])
	r2.add_child(dart2)

	# Pantheon Clue Tablet II: DRAEL (Lightning / Dragon)
	DungeonRunePillar.build_static_clue_tablet(r2, Vector3(-122.8, Y_R2, 66.0), -PI * 0.5, "II", 1, mats["stone_dark"])
	_add_rubble_margin(r2, Vector3(-139.0, Y_R2, 76.5), 4, mats, rng)
	_add_clutter_cluster(r2, Vector3(-145.5, Y_R2, 64.0), mats, rng)
	_add_sconce(r2, Vector3(-135.0, Y_R2 + 2.8, 74.2), mats, atmo, 0.95, 6.0, 1.4)

	if not Engine.is_editor_hint():
		# Hidden FIREBALL Spell Tome in the West Alcove!
		var fb := PICKUP_PEDESTAL_SCENE.instantiate()
		fb.name = "DungeonFireballSpellTome"
		fb.position = Vector3(-153.5, Y_R2 + 0.85, 70.0)
		fb.set("item_name", "Scorched Fireball Tome")
		fb.set("item_id", "tome_fireball")
		fb.set("grant_withershards", 25)
		fb.set("respawn_ticks", 0)
		fb.set("glow_color", Color(1.0, 0.46, 0.16, 1.0))
		r2.add_child(fb)

		var chest2 := TREASURE_CHEST_SCENE.instantiate()
		chest2.name = "CatacombAlcoveChest"
		chest2.position = Vector3(-153.2, Y_R2, 73.2)
		chest2.rotation.y = PI * 0.5
		chest2.set("loot_name", "Wither Essence")
		chest2.set("loot_item_id", "wither_essence")
		chest2.set("bonus_withershards", 60)
		chest2.set("bonus_coins", 35)
		r2.add_child(chest2)

		var cw := _spawn_wraith(r2, "CatacombWraith_1", Vector3(-140.5, Y_R2 + 0.1, 66.5), 0.4, 88.0, 15.0)
		cw.set("use_territory_aggro", true)
		cw.set("territory_half_extents", Vector3(13.5, 4.0, 8.5))
		var ch := _spawn_hound(r2, "CatacombHound_1", Vector3(-126.5, Y_R2 + 0.1, 73.5), -1.8, 65.0, 11.0)
		ch.set("use_territory_aggro", true)
		ch.set("territory_half_extents", Vector3(13.5, 4.0, 8.5))
		ch.set("can_stumble_fodder", true)
		ch.set("stumble_chance", 0.22)
		_spawn_clutter_pickup(r2, "CatacombClutter_Bone1", "Weathered Bone Shard", "bone_shard", Vector3(-131.5, Y_R2, 75.5))

	# -----------------------------------------------------------------------
	# STAIRS 2 -> 3 (X[-136..-130], Z[62..54], Y=18 -> Y=14)
	# -----------------------------------------------------------------------
	var s23 := _room(root, "Stairs_2_to_3")
	_build_stairs_z(s23, -133.0, 62.0, 54.0, Y_R2, Y_R3, 5.6, mats)
	_box(s23, Vector3(-136.4, Y_R3 + 5.6, 58.0), Vector3(1.0, 11.2, 9.0), mats["cliff_rock"])
	_box(s23, Vector3(-129.6, Y_R3 + 5.6, 58.0), Vector3(1.0, 11.2, 9.0), mats["cliff_rock"])
	_box(s23, Vector3(-133.0, Y_R2 + 6.2, 58.0), Vector3(7.8, 1.0, 9.2), mats["cliff_rock"])

	# -----------------------------------------------------------------------
	# ROOM 3: SUBTERRANEAN QUARRY & TIMBER SCAFFOLDING CAVERN (ref_10!)
	#         (X[-144..-122], Z[38..54], Y=14.0, Tall 12m Rock Ceiling)
	# -----------------------------------------------------------------------
	var r3 := _room(root, "Room3_SubterraneanQuarry")
	_box(r3, Vector3(-133.0, Y_R3 - 0.35, 46.0), Vector3(23.2, 0.70, 17.2), mats["cliff_rock"])
	_box(r3, Vector3(-133.0, Y_R3 + 12.2, 46.0), Vector3(24.0, 1.2, 18.0), mats["cliff_rock"])
	# South wall (Z=54) open X[-136..-130] for Stairs 2->3
	_box(r3, Vector3(-140.0, Y_R3 + 6.0, 54.0), Vector3(8.4, 12.4, 1.2), mats["cliff_rock"])
	_box(r3, Vector3(-126.0, Y_R3 + 6.0, 54.0), Vector3(8.4, 12.4, 1.2), mats["cliff_rock"])
	_box(r3, Vector3(-133.0, Y_R3 + 9.2, 54.0), Vector3(6.6, 6.0, 1.2), mats["cliff_rock"])
	# North & West rugged quarry rock walls
	_box(r3, Vector3(-133.0, Y_R3 + 6.0, 38.0), Vector3(23.6, 12.4, 1.2), mats["cliff_rock"])
	_box(r3, Vector3(-144.0, Y_R3 + 6.0, 46.0), Vector3(1.2, 12.4, 17.6), mats["cliff_rock"])
	# East wall (X=-122) open Z[47..53] for Stairs 3->4 into Pantheon Vault
	_box(r3, Vector3(-122.0, Y_R3 + 6.0, 42.4), Vector3(1.1, 12.4, 9.2), mats["dungeon_wall"])
	_box(r3, Vector3(-122.0, Y_R3 + 9.0, 50.5), Vector3(1.1, 6.4, 7.0), mats["stone_dark"])

	# Abandoned Quarry Machinery (ref_10): Timber Cargo Pulley Crane, Wooden Scaffolding, Boring Drill & Ore Cart!
	_build_quarry_crane(r3, Vector3(-139.0, Y_R3, 42.5), mats)
	_build_boring_drill(r3, Vector3(-130.5, Y_R3, 41.2), mats)
	_build_minecart(r3, Vector3(-135.0, Y_R3, 48.0), 0.35, mats)
	_build_worktable(r3, Vector3(-126.2, Y_R3, 40.5), 0.0, mats)
	# Walkable Upper Timber Quarry Catwalk (Y = Y_R3 + 4.0 = 18.0) + Kick-Down ShortcutDropLadder!
	_box(r3, Vector3(-133.0, Y_R3 + 3.85, 40.0), Vector3(18.0, 0.32, 2.8), mats["wood_dungeon"])
	for sx: float in [-141.0, -133.0, -125.0]:
		_box(r3, Vector3(sx, Y_R3 + 1.92, 40.0), Vector3(0.45, 3.84, 0.45), mats["wood_dark"])
	# Kick-Down ShortcutDropLadder linking the Upper Quarry Catwalk (Y=18.0) down to the Quarry Floor (Y=14.0)
	var q_ladder := SHORTCUT_LADDER_SCENE.instantiate() as Node3D
	q_ladder.name = "QuarryScaffoldingShortcutLadder"
	q_ladder.position = Vector3(-135.0, Y_R3 + 4.0, 41.42)
	q_ladder.set("state_key", "wakeshore_quarry_ladder")
	q_ladder.set("ladder_label", "Quarry Scaffolding Ladder")
	q_ladder.set("segment_count", 4)
	q_ladder.set("segment_height", 1.0)
	r3.add_child(q_ladder)
	_add_clutter_cluster(r3, Vector3(-141.5, Y_R3, 51.0), mats, rng)
	_add_rubble_margin(r3, Vector3(-127.0, Y_R3, 52.0), 5, mats, rng)
	_add_sconce(r3, Vector3(-126.0, Y_R3 + 2.8, 39.2), mats, atmo, 1.15, 7.0, 2.5)
	_add_mist(r3, Vector3(-134.0, Y_R3 + 0.35, 46.0), Vector2(16.0, 2.6), Color(0.20, 0.32, 0.28), 0.16)

	# Pantheon Clue Tablet III: ORION (Flame / Iron Fist)
	DungeonRunePillar.build_static_clue_tablet(r3, Vector3(-143.0, Y_R3, 46.0), PI * 0.5, "III", 2, mats["stone_dark"])

	if not Engine.is_editor_hint():
		# BOSS SANCTUM KEY on Foreman's Worktable (Zero Carry Debuff!)
		var skey := PICKUP_PEDESTAL_SCENE.instantiate()
		skey.name = "CatacombSanctumKeyPickup"
		skey.position = Vector3(-126.2, Y_R3 + 0.85, 40.5)
		skey.set("item_name", "Catacomb Sanctum Key")
		skey.set("item_id", "sanctum_key")
		skey.set("grant_withershards", 40)
		skey.set("respawn_ticks", 0)
		skey.set("glow_color", Color(0.95, 0.84, 0.42, 1.0))
		r3.add_child(skey)

		# Upper Catwalk Explorer Reward using Universal @tool ItemPickup!
		var catwalk_loot := UNIVERSAL_PICKUP_SCENE.instantiate() as Node3D
		catwalk_loot.name = "QuarryCatwalkLucidShard"
		catwalk_loot.position = Vector3(-128.5, Y_R3 + 4.02, 40.0)
		catwalk_loot.set("item_preset", "lucid_shard")
		catwalk_loot.set("display_name_override", "Miner's Lucid Shard")
		catwalk_loot.set("state_key", "wakeshore_quarry_catwalk_shard")
		catwalk_loot.set("grant_withershards", 35)
		catwalk_loot.set("grounded_rest", false)
		r3.add_child(catwalk_loot)

		var qw := _spawn_wraith(r3, "QuarryWraith_1", Vector3(-135.5, Y_R3 + 0.1, 44.5), 1.1, 95.0, 16.0)
		qw.set("use_territory_aggro", true)
		qw.set("territory_half_extents", Vector3(11.5, 5.0, 8.5))
		var qh := _spawn_hound(r3, "QuarryHound_1", Vector3(-127.0, Y_R3 + 0.1, 47.0), -1.2, 72.0, 12.0)
		qh.set("use_territory_aggro", true)
		qh.set("territory_half_extents", Vector3(11.5, 5.0, 8.5))
		_spawn_clutter_pickup(r3, "QuarryClutter_Leather", "Withered Leather", "wither_leather", Vector3(-141.0, Y_R3, 49.5))
		_spawn_clutter_pickup(r3, "QuarryClutter_Iron", "Rusted Iron Scrap", "rusted_iron_scrap", Vector3(-131.0, Y_R3, 43.2))

	# -----------------------------------------------------------------------
	# STAIRS 3 -> 4 (X[-122..-116], Z[47..53], Y=14 -> Y=12)
	# -----------------------------------------------------------------------
	var s34 := _room(root, "Stairs_3_to_4")
	_build_stairs_x(s34, 50.0, -122.0, -116.0, Y_R3, Y_R4, 5.4, mats)
	_box(s34, Vector3(-119.0, Y_R4 + 4.4, 46.8), Vector3(7.0, 8.8, 1.0), mats["dungeon_wall"])
	_box(s34, Vector3(-119.0, Y_R4 + 4.4, 53.2), Vector3(7.0, 8.8, 1.0), mats["dungeon_wall"])
	_box(s34, Vector3(-119.0, Y_R3 + 5.8, 50.0), Vector3(7.4, 1.0, 7.6), mats["stone_dark"])

	# -----------------------------------------------------------------------
	# ROOM 4: LOWER 4-GOD PANTHEON VAULT (X[-116..-104], Z[44..60], Y=12.0)
	# -----------------------------------------------------------------------
	var r4 := _room(root, "Room4_FourGodPantheonVault")
	_box(r4, Vector3(-110.0, Y_R4 - 0.35, 52.0), Vector3(13.2, 0.70, 17.2), mats["dungeon_floor"])
	_box(r4, Vector3(-110.0, Y_R4 + 7.4, 52.0), Vector3(13.6, 0.90, 17.6), mats["stone_dark"])
	# North & South walls
	_box(r4, Vector3(-110.0, Y_R4 + 3.6, 44.0), Vector3(13.2, 7.4, 0.9), mats["dungeon_wall"])
	_box(r4, Vector3(-110.0, Y_R4 + 3.6, 60.0), Vector3(13.2, 7.4, 0.9), mats["dungeon_wall"])
	# West wall (X=-116) open Z[47..53]
	_box(r4, Vector3(-116.0, Y_R4 + 3.6, 45.4), Vector3(0.9, 7.4, 3.2), mats["dungeon_wall"])
	_box(r4, Vector3(-116.0, Y_R4 + 3.6, 56.6), Vector3(0.9, 7.4, 7.2), mats["dungeon_wall"])
	_box(r4, Vector3(-116.0, Y_R4 + 6.1, 50.0), Vector3(0.9, 2.6, 6.4), mats["stone_dark"])
	# East wall (X=-104) open Z[49..55] into Pre-Boss Antechamber (gated by 4-God Pantheon Lock!)
	_box(r4, Vector3(-104.0, Y_R4 + 3.6, 46.4), Vector3(0.9, 7.4, 5.2), mats["dungeon_wall"])
	_box(r4, Vector3(-104.0, Y_R4 + 3.6, 57.6), Vector3(0.9, 7.4, 5.2), mats["dungeon_wall"])
	_box(r4, Vector3(-104.0, Y_R4 + 6.1, 52.0), Vector3(0.9, 2.6, 6.4), mats["stone_dark"])

	# Pantheon Clue Tablet IV: ETERNA (Hourglass) right on the South Vault wall
	DungeonRunePillar.build_static_clue_tablet(r4, Vector3(-110.0, Y_R4, 59.2), PI, "IV", 3, mats["stone_dark"])
	_add_sconce(r4, Vector3(-106.0, Y_R4 + 2.8, 45.2), mats, atmo, 1.10, 6.8, 3.3)

	# Pantheon Gate raised by solving the 4-God Symbol Lock
	var pantheon_gate := StaticBody3D.new()
	pantheon_gate.name = "PantheonSymbolGate"
	pantheon_gate.position = Vector3(-104.0, Y_R4 + 2.5, 52.0)
	r4.add_child(pantheon_gate)
	_mesh(pantheon_gate, Vector3.ZERO, Vector3(0.46, 5.0, 5.8), mats["gate_portcullis"])
	var pg_col := CollisionShape3D.new()
	var pg_box := BoxShape3D.new()
	pg_box.size = Vector3(0.50, 5.0, 5.8)
	pg_col.shape = pg_box
	pantheon_gate.add_child(pg_col)

	# 4 Rotating Pantheon God Pillars (Solution: [0=LUCIAN, 1=DRAEL, 2=ORION, 3=ETERNA])
	var sym_lock := DungeonSymbolLock.new()
	sym_lock.name = "PuzzleB_SanctumSymbolLock"
	sym_lock.solution = PackedInt32Array([0, 1, 2, 3])
	sym_lock.position = Vector3(-106.5, Y_R4, 52.0)
	sym_lock.rotation.y = -PI * 0.5
	sym_lock.build_visuals(mats["stone_light"], mats["iron"], mats["shard_gold"])
	sym_lock.link_gate(pantheon_gate)
	r4.add_child(sym_lock)

	var pillar_specs := [
		{"name": "PantheonPillar_I", "label": "Pillar I (Lucian)", "pos": Vector3(-112.5, Y_R4, 46.8), "init": 2},
		{"name": "PantheonPillar_II", "label": "Pillar II (Drael)", "pos": Vector3(-109.2, Y_R4, 46.8), "init": 3},
		{"name": "PantheonPillar_III", "label": "Pillar III (Orion)", "pos": Vector3(-112.5, Y_R4, 56.5), "init": 0},
		{"name": "PantheonPillar_IV", "label": "Pillar IV (Eterna)", "pos": Vector3(-109.2, Y_R4, 56.5), "init": 1},
	]
	for pi in range(4):
		var sp: Dictionary = pillar_specs[pi]
		var pil := DungeonRunePillar.new()
		pil.name = sp["name"]
		pil.pillar_index = pi
		pil.pillar_label = sp["label"]
		pil.current_symbol = int(sp["init"])
		pil.position = sp["pos"]
		pil.rotation.y = 0.0 if pi < 2 else PI
		pil.build_visuals(mats["stone_dark"], mats["stone_light"])
		r4.add_child(pil)
		sym_lock.pillars.append(pil)

	# -----------------------------------------------------------------------
	# PRE-BOSS ANTECHAMBER (X[-104..-96], Z[47..57], Y=12.0)
	#   -> Soul Shrine #3 (Pre-Boss Checkpoint!)
	#   -> Key-Locked Boss Sanctum Door (requires sanctum_key)
	#   -> Emerald-Green Boss Fog Gate (seals doorway once inside!)
	# -----------------------------------------------------------------------
	var ante := _room(root, "Room4B_PreBossAntechamber")
	_box(ante, Vector3(-100.0, Y_R4 - 0.35, 52.0), Vector3(9.2, 0.70, 11.2), mats["flagstone"])
	_box(ante, Vector3(-100.0, Y_R4 + 6.8, 52.0), Vector3(9.6, 0.90, 11.6), mats["stone_dark"])
	_box(ante, Vector3(-100.0, Y_R4 + 3.4, 47.0), Vector3(9.2, 7.0, 0.9), mats["dungeon_wall"])
	_box(ante, Vector3(-100.0, Y_R4 + 3.4, 57.0), Vector3(9.2, 7.0, 0.9), mats["dungeon_wall"])

	# Shrine #3 — Dedicated Pre-Boss Soul Shrine Checkpoint!
	var shrine3 := SOUL_SHRINE_SCENE.instantiate()
	shrine3.name = "Shrine3_PreBossSanctum"
	shrine3.position = Vector3(-100.2, Y_R4, 49.0)
	shrine3.rotation.y = 0.0
	ante.add_child(shrine3)

	# Key-Locked Boss Sanctum Iron Gate at X=-96.4
	var sanctum_door := StaticBody3D.new()
	sanctum_door.name = "SanctumBossSealGate"
	sanctum_door.position = Vector3(-96.4, Y_R4 + 2.5, 52.0)
	ante.add_child(sanctum_door)
	_mesh(sanctum_door, Vector3.ZERO, Vector3(0.48, 5.0, 5.6), mats["iron_door"])
	var sd_col := CollisionShape3D.new()
	var sd_box := BoxShape3D.new()
	sd_box.size = Vector3(0.52, 5.0, 5.6)
	sd_col.shape = sd_box
	sanctum_door.add_child(sd_col)

	var key_ped := StaticBody3D.new()
	key_ped.name = "SanctumKeyDoorPedestal"
	key_ped.position = Vector3(-98.2, Y_R4, 55.2)
	key_ped.set_script(LOCKED_GATE_SCRIPT)
	key_ped.set("gate_title", "Sanctum Boss Door")
	key_ped.set("required_key_id", "sanctum_key")
	key_ped.set("required_key_name", "Catacomb Sanctum Key")
	key_ped.set("locked_hint_banner", "LOCKED  ·  FIND THE CATACOMB SANCTUM KEY IN THE QUARRY")
	key_ped.set("unlocked_banner", "SANCTUM DOOR UNLOCKED  ·  EMERALD MIST SHIMMERS BEYOND")
	key_ped.set("interact_range", 3.2)
	key_ped.set("gate_lift_height", 5.2)
	key_ped.set("linked_gate_path", NodePath("../SanctumBossSealGate"))
	ante.add_child(key_ped)
	_mesh(key_ped, Vector3(0.0, 0.65, 0.0), Vector3(0.74, 1.30, 0.74), mats["stone_light"])
	_mesh(key_ped, Vector3(0.0, 1.38, 0.0), Vector3(0.36, 0.16, 0.36), mats["shard_gold"])
	var kp_col := CollisionShape3D.new()
	var kp_box := BoxShape3D.new()
	kp_box.size = Vector3(0.78, 1.35, 0.78)
	kp_col.shape = kp_box
	kp_col.position.y = 0.67
	key_ped.add_child(kp_col)

	# EMERALD-GREEN BOSS FOG GATE mounted right in the Boss Doorway (-95.8, 12.0, 52.0)!
	var fog_gate := DungeonBossFogGate.new()
	fog_gate.name = "BossEmeraldFogGate"
	fog_gate.position = Vector3(-95.8, Y_R4, 52.0)
	fog_gate.rotation.y = PI * 0.5
	fog_gate.fog_width = 5.6
	fog_gate.fog_height = 5.2
	fog_gate.arena_enter_dir = Vector3(1.0, 0.0, 0.0) # East (+X) into Boss Dome
	fog_gate.build_visuals()
	ante.add_child(fog_gate)

	if key_ped.has_signal("gate_unlocked"):
		key_ped.gate_unlocked.connect(func(_a: Node3D): fog_gate.unlock_doorway())

	# -----------------------------------------------------------------------
	# ROOM 5: CRACKED SKYLIT SHARD GOLEM BOSS DOME (Center (-80, 12.0, 52), R=16.5m)
	#   + 3 Solid Stone Cover Pillars + Souls-Style One-Way North Shortcut Exit!
	# -----------------------------------------------------------------------
	var dome := _room(root, "Room5_ShardGolemBossDome")
	dome.position = Vector3(-80.0, Y_R4, 52.0)

	# Circular dungeon floor + outer stone wall ring (open West X=-16.5 for Entry, North Z=-16.5 for Shortcut!)
	_cyl(dome, Vector3(0.0, -0.35, 0.0), 17.6, 18.2, 0.70, 16, mats["dungeon_floor"])
	_mesh(dome, Vector3(0.0, 0.03, 0.0), Vector3(8.4, 0.04, 8.4), mats["flagstone"], Vector3(0.0, PI * 0.25, 0.0))

	var segs := 14
	var wall_r := 16.8
	for si in range(segs):
		var ang := (TAU / float(segs)) * float(si)
		var deg_a := fposmod(rad_to_deg(ang), 360.0)
		# Leave West entrance (180 deg) and North shortcut (270 deg) cleanly open!
		if absf(deg_a - 180.0) < 18.0 or absf(deg_a - 270.0) < 18.0:
			continue
		var wx := cos(ang) * wall_r
		var wz := sin(ang) * wall_r
		var wh := 13.5 if si % 2 == 0 else 11.8
		_box(dome, Vector3(wx, wh * 0.5, wz), Vector3(2.0, wh, 8.8), mats["stone_dark"] if si % 2 == 0 else mats["dungeon_wall"], Vector3(0.0, -ang, 0.0))
		_mesh(dome, Vector3(wx * 0.88, wh + 1.4, wz * 0.88), Vector3(4.8, 1.3, 1.5), mats["stone_light"], Vector3(0.0, -ang, 0.44))
		if si % 2 == 1:
			_add_crystal(dome, Vector3(wx * 0.88, 0.6, wz * 0.88), 0.30, rng.randf_range(2.0, 3.4), Vector3(0.18, -ang, -0.22), mats["shard_emerald"])

	# 3 Solid Stone Cover Pillars spaced tactically around the mid-ring (clean center arena!)
	for p_ang_deg in [35.0, 130.0, 315.0]:
		var pa := deg_to_rad(float(p_ang_deg))
		var pp := Vector3(cos(pa) * 9.8, 0.0, sin(pa) * 9.8)
		_box(dome, pp + Vector3(0.0, 4.6, 0.0), Vector3(2.0, 9.2, 2.0), mats["stone_light"])
		_box(dome, pp + Vector3(0.0, 0.45, 0.0), Vector3(2.5, 0.90, 2.5), mats["stone_dark"])

	# Cracked skylight shaft pouring stormy green-pale radiance into the boss dome
	var boss_shaft := PsxLightShaft.new()
	boss_shaft.name = "BossDomeLightShaft"
	boss_shaft.shaft_shape = "cone"
	boss_shaft.light_color = Color(0.46, 0.96, 0.68, 1.0)
	boss_shaft.beam_alpha = 0.20
	boss_shaft.length = 28.0
	boss_shaft.top_size = Vector2(4.6, 4.6)
	boss_shaft.bottom_size = Vector2(13.5, 13.5)
	boss_shaft.radial_segments = 6
	boss_shaft.mote_count = 16
	boss_shaft.position = Vector3(1.0, 26.0, 0.0)
	dome.add_child(boss_shaft)

	var dome_light := OmniLight3D.new()
	dome_light.position = Vector3(0.0, 10.5, 0.0)
	dome_light.light_color = Color(0.50, 0.92, 0.68)
	dome_light.light_energy = 1.9
	dome_light.omni_range = 24.0
	dome_light.shadow_enabled = false
	dome.add_child(dome_light)

	_add_mist(dome, Vector3(0.0, 0.4, 0.0), Vector2(24.0, 3.6), Color(0.28, 0.56, 0.44), 0.20)

	# ONE-WAY SHORTCUT EXIT TUNNEL NORTH (-Z) out onto the mountain flank trail near Village & Old Shepherd!
	_box(dome, Vector3(0.0, -0.35, -23.0), Vector3(6.6, 0.70, 14.0), mats["flagstone"])
	_box(dome, Vector3(-3.4, 3.4, -22.5), Vector3(1.2, 7.0, 13.0), mats["stone_dark"])
	_box(dome, Vector3(3.4, 3.4, -22.5), Vector3(1.2, 7.0, 13.0), mats["stone_dark"])
	_box(dome, Vector3(0.0, 6.6, -22.5), Vector3(8.0, 1.2, 13.2), mats["stone_light"])

	var shortcut_gate := StaticBody3D.new()
	shortcut_gate.name = "BossShortcutPortcullis"
	shortcut_gate.position = Vector3(0.0, 2.6, -16.8)
	dome.add_child(shortcut_gate)
	_mesh(shortcut_gate, Vector3.ZERO, Vector3(5.6, 5.2, 0.50), mats["gate_portcullis"])
	var sc_col := CollisionShape3D.new()
	var sc_box := BoxShape3D.new()
	sc_box.size = Vector3(5.6, 5.2, 0.54)
	sc_col.shape = sc_box
	shortcut_gate.add_child(sc_col)

	# Spawn Shard Golem Boss inside the cracked dome
	var boss_node: Node3D = null
	if not Engine.is_editor_hint():
		var boss := SHARD_GOLEM_SCENE.instantiate()
		boss.name = "WakeshoreBoss_ShardGolem"
		boss.position = Vector3(4.5, 0.10, 0.0)
		boss.rotation.y = -PI * 0.5 # Facing West toward entering player!
		if boss.has_signal("boss_defeated"):
			boss.boss_defeated.connect(func(b: Node3D):
				fog_gate.on_boss_defeated()
				if boss_defeated_cb.is_valid():
					boss_defeated_cb.call(b)
			)
		dome.add_child(boss)
		boss_node = boss

	return {
		"atmosphere": atmo,
		"fog_gate": fog_gate,
		"shortcut_gate": shortcut_gate,
		"boss": boss_node,
		"sanctum_key_pedestal": key_ped,
		"symbol_lock": sym_lock,
	}


# ---------------------------------------------------------------------------
# QUARRY / EXCAVATION PROPS & SLOPED STAIR HELPERS
# ---------------------------------------------------------------------------

static func _build_worktable(parent: Node3D, pos: Vector3, yaw: float, mats: Dictionary) -> void:
	var t := Node3D.new()
	t.position = pos
	t.rotation.y = yaw
	parent.add_child(t)
	_box(t, Vector3(0.0, 0.78, 0.0), Vector3(2.2, 0.12, 1.15), mats["wood_planks"])
	for lx: float in [-0.95, 0.95]:
		for lz: float in [-0.45, 0.45]:
			_mesh(t, Vector3(lx, 0.38, lz), Vector3(0.14, 0.76, 0.14), mats["wood_dark"])
	# Left-behind sack & tools on top
	_mesh(t, Vector3(-0.72, 1.00, 0.18), Vector3(0.42, 0.34, 0.36), mats["plaster_weathered"], Vector3(0.0, 0.4, 0.12))
	_mesh(t, Vector3(0.66, 0.88, -0.18), Vector3(0.55, 0.08, 0.14), mats["iron"], Vector3(0.0, -0.5, 0.0))


static func _build_minecart(parent: Node3D, pos: Vector3, yaw: float, mats: Dictionary) -> void:
	var mc := Node3D.new()
	mc.position = pos
	mc.rotation.y = yaw
	parent.add_child(mc)
	_box(mc, Vector3(0.0, 0.62, 0.0), Vector3(1.25, 0.72, 1.85), mats["wood_dark"])
	_mesh(mc, Vector3(0.0, 0.96, 0.0), Vector3(1.02, 0.24, 1.55), mats["cliff_rock"])
	for wx: float in [-0.66, 0.66]:
		for wz: float in [-0.58, 0.58]:
			_cyl(mc, Vector3(wx, 0.26, wz), 0.26, 0.26, 0.12, 6, mats["iron"], Vector3(0.0, 0.0, PI * 0.5))


static func _build_quarry_crane(parent: Node3D, pos: Vector3, mats: Dictionary) -> void:
	var cr := Node3D.new()
	cr.position = pos
	parent.add_child(cr)
	# Heavy A-frame timber pulley crane (ref_10)
	_box(cr, Vector3(0.0, 3.2, 0.0), Vector3(0.45, 6.4, 0.45), mats["wood_dark"])
	_box(cr, Vector3(1.4, 5.6, 0.0), Vector3(4.2, 0.38, 0.38), mats["wood_dark"], Vector3(0.0, 0.0, 0.24))
	_mesh(cr, Vector3(0.9, 3.8, 0.0), Vector3(2.4, 0.28, 0.28), mats["wood_planks"], Vector3(0.0, 0.0, 0.78))
	# Hanging rope + suspended crate
	_mesh(cr, Vector3(3.1, 3.9, 0.0), Vector3(0.07, 3.8, 0.07), mats["plaster_weathered"])
	_box(cr, Vector3(3.1, 1.75, 0.0), Vector3(1.05, 1.05, 1.05), mats["crate"])
	# Winding wheel
	_cyl(cr, Vector3(-0.35, 1.6, 0.0), 0.85, 0.85, 0.18, 8, mats["wood_planks"], Vector3(0.0, 0.0, PI * 0.5))


static func _build_boring_drill(parent: Node3D, pos: Vector3, mats: Dictionary) -> void:
	var dr := Node3D.new()
	dr.position = pos
	parent.add_child(dr)
	_box(dr, Vector3(0.0, 0.55, 0.0), Vector3(1.4, 1.1, 1.1), mats["wood_dark"])
	_cyl(dr, Vector3(0.0, 0.82, -1.25), 0.08, 0.36, 2.2, 6, mats["iron"], Vector3(PI * 0.5, 0.0, 0.0))


static func _add_clutter_cluster(parent: Node3D, pos: Vector3, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	_box(parent, pos + Vector3(0.0, 0.42, 0.0), Vector3(0.86, 0.84, 0.86), mats["crate"], Vector3(0.0, rng.randf_range(0.0, 1.2), 0.0))
	_cyl(parent, pos + Vector3(0.92, 0.46, 0.24), 0.30, 0.32, 0.92, 7, mats["barrel"])
	_mesh(parent, pos + Vector3(-0.78, 0.28, 0.38), Vector3(0.54, 0.56, 0.46), mats["plaster_weathered"], Vector3(0.14, 0.6, -0.10))


static func _add_rubble_margin(parent: Node3D, center: Vector3, count: int, mats: Dictionary, rng: RandomNumberGenerator) -> void:
	for _i in range(count):
		var off := Vector3(rng.randf_range(-2.6, 2.6), 0.24, rng.randf_range(-0.9, 0.9))
		var sz := Vector3(rng.randf_range(0.4, 1.1), rng.randf_range(0.25, 0.65), rng.randf_range(0.4, 1.0))
		_mesh(parent, center + off, sz, mats["stone_dark"], Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, TAU), rng.randf_range(-0.3, 0.3)))


static func _spawn_clutter_pickup(parent: Node3D, node_name: String, item_label: String, item_id: String, pos: Vector3) -> void:
	var pk := PICKUP_PEDESTAL_SCENE.instantiate()
	pk.name = node_name
	pk.position = pos
	pk.set("item_name", item_label)
	pk.set("item_id", item_id)
	pk.set("grant_withershards", 0)
	pk.set("respawn_ticks", 0)
	pk.set("glow_color", Color(0.84, 0.78, 0.56, 1.0))
	parent.add_child(pk)


static func _build_stairs_x(parent: Node3D, z_center: float, x_from: float, x_to: float, y_from: float, y_to: float, width: float, mats: Dictionary) -> void:
	ModularStairs.build_sloped_stair_between(
		parent,
		Vector3(x_from, y_from, z_center),
		Vector3(x_to, y_to, z_center),
		width,
		12,
		mats.get("stair_dungeon", mats["stair_stone"]),
		mats["dungeon_wall"],
		0.75,
		8.0,
		1.0,
		"CatacombStairSlope"
	)


static func _build_stairs_z(parent: Node3D, x_center: float, z_from: float, z_to: float, y_from: float, y_to: float, width: float, mats: Dictionary) -> void:
	ModularStairs.build_sloped_stair_between(
		parent,
		Vector3(x_center, y_from, z_from),
		Vector3(x_center, y_to, z_to),
		width,
		12,
		mats.get("stair_dungeon", mats["stair_stone"]),
		mats["dungeon_wall"],
		0.75,
		8.0,
		1.0,
		"CatacombStairSlope"
	)


static func _spawn_wraith(parent: Node3D, node_name: String, pos: Vector3, yaw: float, hp_val: float, dmg_val: float) -> Node3D:
	var e := WRAITH_ENEMY_SCENE.instantiate() as Node3D
	e.name = node_name
	e.position = pos
	e.set("initial_facing_yaw", yaw)
	e.set("max_hp", hp_val)
	e.set("attack_damage", dmg_val)
	parent.add_child(e)
	return e


static func _spawn_hound(parent: Node3D, node_name: String, pos: Vector3, yaw: float, hp_val: float, dmg_val: float) -> Node3D:
	var e := WITHER_HOUND_SCENE.instantiate() as Node3D
	e.name = node_name
	e.position = pos
	e.set("initial_facing_yaw", yaw)
	e.set("max_hp", hp_val)
	e.set("attack_damage", dmg_val)
	parent.add_child(e)
	return e


static func _add_sconce(parent: Node3D, pos: Vector3, mats: Dictionary, atmo: DungeonAtmosphereZone, energy: float, range_m: float, phase: float) -> void:
	_mesh(parent, pos, Vector3(0.22, 0.30, 0.22), mats["iron"])
	_mesh(parent, pos + Vector3(0.0, 0.22, 0.0), Vector3(0.20, 0.20, 0.20), mats["ember"])
	var l := OmniLight3D.new()
	l.position = pos + Vector3(0.0, 0.32, 0.0)
	l.light_color = Color(1.0, 0.66, 0.28)
	l.light_energy = energy
	l.omni_range = range_m
	l.shadow_enabled = false
	parent.add_child(l)
	if atmo != null:
		atmo.register_flicker_light(l, phase)


static func _add_mist(parent: Node3D, pos: Vector3, sz: Vector2, col: Color, alpha: float) -> void:
	var m := PsxMistCard.new()
	m.position = pos
	m.card_size = sz
	m.mist_color = col
	m.mist_alpha = alpha
	m.layer_count = 2
	m.drift_speed = 0.011
	parent.add_child(m)


static func _add_crystal(parent: Node3D, pos: Vector3, rad: float, height: float, rot: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = rad
	cm.height = height
	cm.radial_segments = 5
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos + Vector3(0.0, height * 0.45, 0.0)
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func _room(parent: Node3D, room_name: String) -> Node3D:
	var n := Node3D.new()
	n.name = room_name
	parent.add_child(n)
	return n


static func _mesh(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation = rot
	parent.add_child(sb)
	_mesh(sb, Vector3.ZERO, sz, mat)
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)


static func _cyl(parent: Node3D, pos: Vector3, tr: float, br: float, h: float, segs: int, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation = rot
	parent.add_child(sb)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = tr
	cm.bottom_radius = br
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)
	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = maxf(tr, br)
	cs.height = h
	col.shape = cs
	sb.add_child(col)
