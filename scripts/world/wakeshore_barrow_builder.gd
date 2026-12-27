class_name WakeshoreBarrowBuilder
extends RefCounted

# Builds the full Two-Tier Multi-Loop Chapter 1 Dungeon ("Wakeshore Barrow", Point 5 -> 6),
# reverse-engineered from Skyrim: Dungeons - Revisited (BleakFallsBarrow03 2-tier overpass
# rotunda + BleakFallsBarrow01 6-beat pacing + XCLL damp teal-slate fog + ER_barredDoorMessage
# + TrapLever) and ETERNAFALL's 4 layout blueprints + locked Puzzles A & B.
#
# Spatial Blueprint (2 Vertical Tiers: Y_UP = 18.0m, Y_LOW = 14.0m, DeltaY = 4.0m):
#   1. Entry Crypt Hub            X[-116..-98],  Z[-55..-41], Y=18 (Puzzle A Pt B Altar + Tablet I: STORM)
#   2. Flooded Stream Cavern      X[-122..-100], Z[-80..-65], Y=14 (Waterfall, Stream, Wraith, 2 West loops)
#   3. Two-Tier Overpass Rotunda  X[-146..-122], Z[-70..-44], Y=14/18 (Overpass bridge above sunken stream &
#                                 skylit raised central dais with Tablet II: SERPENT)
#   4. Western Relic Crypt        X[-166..-146], Z[-64..-46], Y=14 (Puzzle A Pt A Core + Warden)
#   5. Secret Reliquary Vault (S) X[-175..-166], Z[-60..-50], Y=14 (Hidden pull-chain wall + measured chest)
#   6. Blade Trap Corridor (T)    X[-158..-118], Z[-38..-32], Y=18 (3 swinging blades + disarm lever + Barred Door)
#   7. South Guard Antechamber    X[-118..-104], Z[-41..-32], Y=18 (Teases barred shortcut early from Entry Hub)
#   8. North Sanctum Lock Gallery X[-155..-130], Z[-86..-70], Y=18 (Tablet III: SPIRE, Conduit Gate, Puzzle B
#                                 3-Pillar Symbol Lock -> Boss Entry Tunnel -> Point 6 Shattered Dome)

const Y_UP: float = 18.0
const Y_LOW: float = 14.0

const TREASURE_CHEST_SCENE: PackedScene = preload("res://scenes/modular/interactables/treasure_chest.tscn")
const PICKUP_PEDESTAL_SCENE: PackedScene = preload("res://scenes/modular/interactables/item_pickup_pedestal.tscn")
const WITHER_HOUND_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wither_hound.tscn")
const WRAITH_ENEMY_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_wraith.tscn")
const SKELETON_ENEMY_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_skeleton.tscn")
const SHIELD_KNIGHT_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_shield_knight.tscn")
const ARCANE_ACOLYTE_SCENE: PackedScene = preload("res://scenes/entities/enemies/enemy_arcane_acolyte.tscn")


static func build_barrow(zone: Node3D, mats: Dictionary, rng: RandomNumberGenerator) -> DungeonAtmosphereZone:
	var barrow := Node3D.new()
	barrow.name = "WakeshoreBarrowInterior"
	zone.add_child(barrow)

	# Dungeon-specific unshaded water & blade-glint materials (pure PSX, zero specular)
	var stream_mat := StandardMaterial3D.new()
	stream_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stream_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stream_mat.albedo_color = Color(0.14, 0.34, 0.36, 0.78)

	var blade_edge_mat := StandardMaterial3D.new()
	blade_edge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blade_edge_mat.albedo_color = Color(0.92, 0.24, 0.20)

	# Global Skyrim Dungeons-Revisited Subterranean Atmosphere Zone (XCLL teal-slate fog + dim stone ambient)
	var atmo := DungeonAtmosphereZone.new()
	atmo.name = "WakeshoreBarrowAtmosphere"
	atmo.indoor_zone_name = "WAKESHORE BARROW"
	atmo.outdoor_zone_name = "WAKESHORE"
	atmo.add_volume_box(Vector3(-178.0, 10.0, -96.0), Vector3(-93.0, 33.0, -30.0))
	atmo.add_volume_box(Vector3(-172.0, 14.0, -142.0), Vector3(-126.0, 36.0, -95.0))
	barrow.add_child(atmo)

	# -----------------------------------------------------------------------
	# 1. ENTRY CRYPT HUB (X[-116..-98], Z[-55..-41], Y=18, Ceiling=27.2)
	# -----------------------------------------------------------------------
	var entry := _room_group(barrow, "Room1_EntryCryptHub")
	_box(entry, Vector3(-107.0, Y_UP - 0.35, -48.0), Vector3(19.2, 0.70, 15.2), mats["dungeon_floor"])
	_box(entry, Vector3(-107.0, Y_UP + 9.4, -48.0), Vector3(19.6, 0.90, 15.6), mats["stone_dark"])
	# East wall (X=-98) leaving Z[-51..-45] open for Entry Stairs
	_box(entry, Vector3(-98.0, Y_UP + 4.6, -53.0), Vector3(0.9, 9.2, 4.4), mats["dungeon_wall"])
	_box(entry, Vector3(-98.0, Y_UP + 4.6, -43.0), Vector3(0.9, 9.2, 4.4), mats["dungeon_wall"])
	_box(entry, Vector3(-98.0, Y_UP + 7.6, -48.0), Vector3(0.9, 3.2, 6.2), mats["stone_dark"])
	# West wall (X=-116) leaving Z[-51..-45] open toward Two-Tier Rotunda Overpass Bridge
	_box(entry, Vector3(-116.0, Y_UP + 4.6, -53.0), Vector3(0.9, 9.2, 4.4), mats["dungeon_wall"])
	_box(entry, Vector3(-116.0, Y_UP + 4.6, -43.0), Vector3(0.9, 9.2, 4.4), mats["dungeon_wall"])
	_box(entry, Vector3(-116.0, Y_UP + 7.6, -48.0), Vector3(0.9, 3.2, 6.2), mats["stone_dark"])
	# North wall (Z=-55) leaving X[-111..-105] open for North Cavern Stairs down to Stream Cavern
	_box(entry, Vector3(-113.5, Y_UP + 4.6, -55.0), Vector3(5.4, 9.2, 0.9), mats["dungeon_wall"])
	_box(entry, Vector3(-101.5, Y_UP + 4.6, -55.0), Vector3(7.4, 9.2, 0.9), mats["dungeon_wall"])
	_box(entry, Vector3(-108.0, Y_UP + 7.4, -55.0), Vector3(6.4, 3.6, 0.9), mats["cliff_rock"])
	# South wall (Z=-41) leaving X[-113..-107] open for South Guard Antechamber & Barred Door
	_box(entry, Vector3(-114.5, Y_UP + 4.6, -41.0), Vector3(3.4, 9.2, 0.9), mats["dungeon_wall"])
	_box(entry, Vector3(-102.5, Y_UP + 4.6, -41.0), Vector3(9.4, 9.2, 0.9), mats["dungeon_wall"])
	_box(entry, Vector3(-110.0, Y_UP + 7.6, -41.0), Vector3(6.4, 3.2, 0.9), mats["stone_dark"])
	# 4 corner gothic pillars + ceiling timber beams
	for px: float in [-114.0, -100.0]:
		for pz: float in [-53.2, -42.8]:
			_box(entry, Vector3(px, Y_UP + 4.5, pz), Vector3(1.25, 9.0, 1.25), mats["stone_light"])
	for bx: float in [-112.0, -107.0, -102.0]:
		_mesh(entry, Vector3(bx, Y_UP + 8.75, -48.0), Vector3(0.55, 0.65, 13.8), mats["wood_dungeon"])

	# Upper East Bridge Connector (X[-122..-116], Z[-51..-45], Y=18, compression ceiling=23.6)
	_box(entry, Vector3(-119.0, Y_UP - 0.35, -48.0), Vector3(6.6, 0.70, 6.8), mats["dungeon_floor"])
	_box(entry, Vector3(-119.0, Y_UP + 5.8, -48.0), Vector3(6.8, 0.85, 7.2), mats["stone_dark"])
	_box(entry, Vector3(-119.0, Y_UP + 2.8, -51.2), Vector3(6.4, 5.8, 0.8), mats["dungeon_wall"])
	_box(entry, Vector3(-119.0, Y_UP + 2.8, -44.8), Vector3(6.4, 5.8, 0.8), mats["dungeon_wall"])

	# Selective tight sconces (Dungeons Revisited XRDS small-pool philosophy -> Conjure Light shines!)
	_add_sconce(entry, Vector3(-101.0, Y_UP + 3.0, -44.6), mats, atmo, 1.35, 7.5, 0.4)
	_add_sconce(entry, Vector3(-114.2, Y_UP + 3.0, -51.8), mats, atmo, 1.25, 7.2, 1.9)
	_add_mist(entry, Vector3(-107.0, Y_UP + 0.3, -48.0), Vector2(14.0, 2.2), Color(0.32, 0.48, 0.46), 0.14)

	# Clue Tablet I: STORM (Gold Diamond) prominently placed on NE Entry wall
	DungeonRunePillar.build_static_clue_tablet(entry, Vector3(-101.6, Y_UP, -54.2), 0.0, "I", 0, mats["stone_dark"])

	# Puzzle A (Point B): Conduit Receptor Altar centered in Entry Crypt Hub
	var socket := DungeonRelicSocket.new()
	socket.name = "PuzzleA_ConduitReceptorAltar"
	socket.position = Vector3(-107.0, Y_UP, -48.0)
	socket.build_visuals(mats["stone_light"], mats["shard_emerald"])
	entry.add_child(socket)
	_mesh(entry, Vector3(-107.0, Y_UP + 0.03, -48.0), Vector3(4.2, 0.05, 4.2), mats["flagstone"], Vector3(0.0, PI * 0.25, 0.0))

	if not Engine.is_editor_hint():
		var vial := PICKUP_PEDESTAL_SCENE.instantiate()
		vial.name = "DungeonCrimsonVial"
		vial.position = Vector3(-101.0, Y_UP, -43.5)
		vial.set("item_name", "Crimson Vial")
		vial.set("item_id", "crimson_vial")
		vial.set("grant_withershards", 0)
		vial.set("respawn_ticks", 0)
		vial.set("glow_color", Color(0.95, 0.28, 0.28, 1.0))
		entry.add_child(vial)

	# -----------------------------------------------------------------------
	# 2. NORTH CAVERN STAIRS & FLOODED STREAM CAVERN (Y=18 -> Y=14, Raw Cave!)
	# -----------------------------------------------------------------------
	var cavern := _room_group(barrow, "Room2_FloodedStreamCavern")
	# North Cavern Stairs descending Z[-55..-65], X[-111..-105], Y=18 -> Y=14 (smooth sloped stair ramp!)
	_build_stairs_z(cavern, -108.0, -55.0, -65.0, Y_UP, Y_LOW, 5.8, 12, mats.get("stair_dungeon", mats["stair_stone"]), mats["dungeon_wall"])
	_box(cavern, Vector3(-111.4, Y_LOW + 5.8, -60.0), Vector3(1.1, 11.6, 11.0), mats["cliff_rock"])
	_box(cavern, Vector3(-104.6, Y_LOW + 5.8, -60.0), Vector3(1.1, 11.6, 11.0), mats["cliff_rock"])
	_box(cavern, Vector3(-108.0, Y_UP + 6.4, -60.0), Vector3(7.6, 1.1, 11.2), mats["cliff_rock"])

	# Main Flooded Cavern Basin: X[-122..-100], Z[-80..-65], Y=14.0, tall cave roof Y=25.0
	_box(cavern, Vector3(-111.0, Y_LOW - 0.35, -72.5), Vector3(23.2, 0.70, 16.2), mats["cliff_rock"])
	_box(cavern, Vector3(-111.0, Y_LOW + 11.2, -72.5), Vector3(24.0, 1.2, 17.0), mats["cliff_rock"])
	# Shallow glowing underground stream ribbon (ankle-deep, 100% walkable!)
	_mesh(cavern, Vector3(-112.0, Y_LOW + 0.08, -70.5), Vector3(21.5, 0.08, 7.6), stream_mat)
	# Cavern North wall (Z=-80) & East wall (X=-100) + jagged rock boulders
	_box(cavern, Vector3(-111.0, Y_LOW + 5.5, -80.2), Vector3(23.5, 11.4, 1.4), mats["cliff_rock"])
	_box(cavern, Vector3(-99.8, Y_LOW + 5.5, -72.5), Vector3(1.4, 11.4, 16.5), mats["cliff_rock"])
	# Cavern South wall (Z=-65) leaving X[-111..-105] open for North Cavern Stairs
	_box(cavern, Vector3(-116.5, Y_LOW + 5.5, -65.0), Vector3(11.4, 11.4, 1.2), mats["cliff_rock"])
	_box(cavern, Vector3(-102.5, Y_LOW + 5.5, -65.0), Vector3(5.6, 11.4, 1.2), mats["cliff_rock"])
	# Cavern West wall (X=-122): leaves Z[-70..-65] open (Underpass!) and Z[-79..-73] open (NW Stairs!)
	_box(cavern, Vector3(-122.0, Y_LOW + 5.5, -71.5), Vector3(1.4, 11.4, 3.2), mats["cliff_rock"])
	_box(cavern, Vector3(-122.0, Y_LOW + 7.6, -67.5), Vector3(1.2, 7.2, 5.4), mats["cliff_rock"])

	# Subterranean Waterfall Cascade along NE cavern cliff wall (-101, 14..22.5, -76)
	_mesh(cavern, Vector3(-100.8, Y_LOW + 4.2, -76.0), Vector3(0.45, 8.6, 3.4), stream_mat)
	var wf_light := OmniLight3D.new()
	wf_light.position = Vector3(-103.0, Y_LOW + 2.8, -76.0)
	wf_light.light_color = Color(0.32, 0.72, 0.74)
	wf_light.light_energy = 1.45
	wf_light.omni_range = 10.0
	wf_light.shadow_enabled = false
	cavern.add_child(wf_light)
	_add_mist(cavern, Vector3(-106.0, Y_LOW + 0.35, -74.0), Vector2(15.0, 2.8), Color(0.34, 0.62, 0.64), 0.22)
	_add_crystal(cavern, Vector3(-102.2, Y_LOW, -78.4), 0.28, 2.2, Vector3(0.18, 0.5, -0.22), mats["shard_emerald"])
	_add_crystal(cavern, Vector3(-118.5, Y_LOW, -78.6), 0.22, 1.6, Vector3(-0.15, 1.2, 0.16), mats["shard_emerald"])
	_add_sconce(cavern, Vector3(-113.5, Y_LOW + 2.8, -65.8), mats, atmo, 1.20, 7.5, 2.8)

	# NW Cavern Stairs climbing West X[-122..-130], Z[-79..-73], Y=14 -> Y=18 up to North Sanctum Balcony!
	_build_stairs_x(cavern, -76.0, -122.0, -130.0, Y_LOW, Y_UP, 5.8, 12, mats.get("stair_dungeon", mats["stair_stone"]), mats["dungeon_wall"])
	_box(cavern, Vector3(-126.0, Y_LOW + 5.6, -79.4), Vector3(9.2, 11.2, 1.0), mats["cliff_rock"])
	_box(cavern, Vector3(-126.0, Y_LOW + 5.6, -72.6), Vector3(9.2, 11.2, 1.0), mats["cliff_rock"])
	_box(cavern, Vector3(-126.0, Y_UP + 6.4, -76.0), Vector3(9.4, 1.0, 7.6), mats["cliff_rock"])

	# -----------------------------------------------------------------------
	# 3. TWO-TIER OVERPASS ROTUNDA (X[-146..-122], Z[-70..-44], Y=14 & Y=18!)
	#    Direct architectural homage to BleakFallsBarrow03's 53-overlap-column
	#    upper balcony + overpass bridge stacking 4m over sunken river & dais!
	# -----------------------------------------------------------------------
	var rotunda := _room_group(barrow, "Room3_TwoTierOverpassRotunda")
	# Lower Basin Floor (Y=14.0) & Underground River running diagonally NE -> SW beneath the bridge
	_box(rotunda, Vector3(-134.0, Y_LOW - 0.35, -57.0), Vector3(25.2, 0.70, 27.2), mats["cliff_rock"])
	_mesh(rotunda, Vector3(-133.5, Y_LOW + 0.08, -62.0), Vector3(23.2, 0.08, 9.2), stream_mat)
	_mesh(rotunda, Vector3(-136.0, Y_LOW + 0.08, -51.0), Vector3(11.0, 0.08, 13.0), stream_mat)
	# Vaulted 16.5m-tall roof (Y=30.5) leaving a 6x6m skylight aperture right over the Raised Central Dais!
	_box(rotunda, Vector3(-134.0, Y_LOW + 16.8, -65.0), Vector3(26.0, 1.2, 12.0), mats["stone_dark"])
	_box(rotunda, Vector3(-134.0, Y_LOW + 16.8, -46.5), Vector3(26.0, 1.2, 6.2), mats["stone_dark"])
	_box(rotunda, Vector3(-142.5, Y_LOW + 16.8, -54.0), Vector3(9.2, 1.2, 10.5), mats["stone_dark"])
	_box(rotunda, Vector3(-125.5, Y_LOW + 16.8, -54.0), Vector3(9.2, 1.2, 10.5), mats["stone_dark"])

	# Rotunda Outer Walls (Y=14..30.5):
	# East wall (X=-122): Lower Underpass open Z[-70..-65] (Y=14..18); Upper Entry Arch open Z[-51..-45] (Y=18..24)
	_box(rotunda, Vector3(-122.0, Y_LOW + 8.4, -58.0), Vector3(1.0, 16.8, 14.2), mats["dungeon_wall"])
	_box(rotunda, Vector3(-122.0, Y_LOW + 1.8, -48.0), Vector3(1.0, 4.2, 6.4), mats["dungeon_wall"])
	_box(rotunda, Vector3(-122.0, Y_UP + 9.2, -48.0), Vector3(1.0, 6.6, 6.4), mats["dungeon_wall"])
	_box(rotunda, Vector3(-122.0, Y_UP + 6.4, -67.5), Vector3(1.0, 12.8, 5.4), mats["cliff_rock"])
	# South wall (Z=-44): solid dramatic Gothic wall with emerald Withershard veins
	_box(rotunda, Vector3(-134.0, Y_LOW + 8.4, -44.0), Vector3(25.2, 16.8, 1.0), mats["dungeon_wall"])
	# West wall (X=-146): Lower Arch open Z[-58..-52] (Y=14..19.8) into Western Relic Crypt!
	_box(rotunda, Vector3(-146.0, Y_LOW + 8.4, -64.0), Vector3(1.0, 16.8, 12.4), mats["dungeon_wall"])
	_box(rotunda, Vector3(-146.0, Y_LOW + 8.4, -48.0), Vector3(1.0, 16.8, 8.4), mats["dungeon_wall"])
	_box(rotunda, Vector3(-146.0, Y_LOW + 11.4, -55.0), Vector3(1.0, 11.0, 6.4), mats["stone_dark"])
	# North wall (Z=-70): Upper Arch open X[-137..-131] (Y=18..24) into Sanctum Gallery; solid below Y=18!
	_box(rotunda, Vector3(-141.5, Y_LOW + 8.4, -70.0), Vector3(9.4, 16.8, 1.0), mats["dungeon_wall"])
	_box(rotunda, Vector3(-126.5, Y_LOW + 8.4, -70.0), Vector3(9.4, 16.8, 1.0), mats["dungeon_wall"])
	_box(rotunda, Vector3(-134.0, Y_LOW + 2.0, -70.0), Vector3(6.4, 4.0, 1.0), mats["stone_dark"])
	_box(rotunda, Vector3(-134.0, Y_UP + 9.2, -70.0), Vector3(6.4, 6.6, 1.0), mats["stone_dark"])

	# UPPER TIER BALCONY & 3D OVERPASS BRIDGE (Y=18.0 -> 3.5m clear headroom over lower stream!)
	# East Upper Balcony (X[-126.4..-122], Z[-63..-44], supported on gothic piers leaving Z[-70..-64] clear!)
	_box(rotunda, Vector3(-124.2, Y_UP - 0.25, -53.5), Vector3(4.6, 0.50, 19.2), mats["flagstone"])
	_box(rotunda, Vector3(-126.0, Y_LOW + 2.0, -47.0), Vector3(1.1, 4.0, 1.1), mats["stone_dark"])
	_box(rotunda, Vector3(-126.0, Y_LOW + 2.0, -56.0), Vector3(1.1, 4.0, 1.1), mats["stone_dark"])
	_box(rotunda, Vector3(-126.0, Y_LOW + 2.0, -62.5), Vector3(1.1, 4.0, 1.1), mats["stone_dark"])
	# Low broken balcony parapet (keeps vista open over Central Dais!)
	_box(rotunda, Vector3(-126.3, Y_UP + 0.45, -48.5), Vector3(0.45, 0.90, 5.0), mats["stone_parapet"])
	_box(rotunda, Vector3(-126.3, Y_UP + 0.45, -55.5), Vector3(0.45, 0.90, 4.2), mats["stone_parapet"])

	# Central Stone Overpass Bridge crossing East->West over the underground river (X[-144..-126], Z[-63..-59], Y=18)
	_box(rotunda, Vector3(-135.0, Y_UP - 0.25, -61.0), Vector3(18.4, 0.50, 4.4), mats["flagstone"])
	# Bridge piers straddling the stream with wide 9m central underpass clearance
	_box(rotunda, Vector3(-140.5, Y_LOW + 2.0, -61.0), Vector3(1.2, 4.0, 4.2), mats["stone_dark"])
	_box(rotunda, Vector3(-129.5, Y_LOW + 2.0, -61.0), Vector3(1.2, 4.0, 4.2), mats["stone_dark"])
	# Bridge low stone curbs
	_box(rotunda, Vector3(-135.0, Y_UP + 0.35, -59.0), Vector3(16.0, 0.70, 0.36), mats["stone_parapet"])
	_box(rotunda, Vector3(-138.8, Y_UP + 0.35, -63.0), Vector3(5.6, 0.70, 0.36), mats["stone_parapet"])
	_box(rotunda, Vector3(-128.5, Y_UP + 0.35, -63.0), Vector3(4.6, 0.70, 0.36), mats["stone_parapet"])

	# North Bridge Spur connecting Overpass Bridge directly North to Sanctum Gallery Arch (X[-137..-131], Z[-70..-63], Y=18)
	_box(rotunda, Vector3(-134.0, Y_UP - 0.25, -66.5), Vector3(6.2, 0.50, 7.2), mats["flagstone"])
	_box(rotunda, Vector3(-136.9, Y_UP + 0.35, -66.5), Vector3(0.36, 0.70, 6.8), mats["stone_parapet"])
	_box(rotunda, Vector3(-131.1, Y_UP + 0.35, -66.5), Vector3(0.36, 0.70, 6.8), mats["stone_parapet"])

	# West Overlook Balcony (X[-146..-142], Z[-64..-58], Y=18 — lets player peer down into Relic Crypt Arch!)
	_box(rotunda, Vector3(-144.0, Y_UP - 0.25, -61.0), Vector3(4.2, 0.50, 6.4), mats["flagstone"])
	_add_sconce(rotunda, Vector3(-145.3, Y_UP + 2.8, -61.0), mats, atmo, 1.35, 8.5, 4.2)

	# RAISED CENTRAL ISLAND DAIS (Y=15.0, directly under the towering PS1 skylight shaft!)
	_box(rotunda, Vector3(-134.0, Y_LOW + 0.25, -52.0), Vector3(8.4, 0.50, 8.4), mats["stone_dark"])
	_box(rotunda, Vector3(-134.0, Y_LOW + 0.75, -52.0), Vector3(6.8, 0.50, 6.8), mats["flagstone"])
	# Clue Tablet II: SERPENT (Emerald Twin-Coil) facing North toward the Overpass Bridge & underpass!
	DungeonRunePillar.build_static_clue_tablet(rotunda, Vector3(-134.0, Y_LOW + 1.0, -52.0), PI, "II", 1, mats["stone_dark"])

	# Dramatic Hero PS1 Skylight Shaft plunging 17m down onto the Central Dais (XRDS hero light!)
	var rot_shaft := PsxLightShaft.new()
	rot_shaft.name = "RotundaSkylightShaft"
	rot_shaft.shaft_shape = "cone"
	rot_shaft.light_color = Color(0.56, 0.90, 0.78, 1.0)
	rot_shaft.beam_alpha = 0.20
	rot_shaft.length = 17.5
	rot_shaft.top_size = Vector2(2.6, 2.6)
	rot_shaft.bottom_size = Vector2(7.8, 7.8)
	rot_shaft.radial_segments = 6
	rot_shaft.mote_count = 14
	rot_shaft.position = Vector3(-134.0, Y_LOW + 16.5, -52.0)
	rot_shaft.rotation = Vector3(0.06, 0.0, -0.05)
	rotunda.add_child(rot_shaft)

	var sky_pool := OmniLight3D.new()
	sky_pool.position = Vector3(-134.0, Y_LOW + 6.5, -52.0)
	sky_pool.light_color = Color(0.54, 0.88, 0.78)
	sky_pool.light_energy = 1.95
	sky_pool.omni_range = 15.0
	sky_pool.shadow_enabled = false
	rotunda.add_child(sky_pool)

	_add_mist(rotunda, Vector3(-134.0, Y_LOW + 0.4, -58.0), Vector2(20.0, 3.2), Color(0.32, 0.58, 0.56), 0.22)
	_add_sconce(rotunda, Vector3(-122.7, Y_UP + 2.8, -52.5), mats, atmo, 1.30, 8.0, 1.1)
	_add_crystal(rotunda, Vector3(-143.5, Y_LOW, -46.0), 0.34, 3.0, Vector3(0.22, 0.4, 0.16), mats["shard_emerald"])
	_add_crystal(rotunda, Vector3(-125.0, Y_LOW, -45.8), 0.26, 2.3, Vector3(-0.18, 1.6, -0.15), mats["shard_gold"])

	# -----------------------------------------------------------------------
	# 4. WESTERN RELIC CRYPT (X[-166..-146], Z[-64..-46], Y=14) &
	# 5. SECRET RELIQUARY VAULT (S) (X[-175..-166], Z[-60..-50], Y=14)
	# -----------------------------------------------------------------------
	var crypt := _room_group(barrow, "Room4_WesternRelicCrypt")
	_box(crypt, Vector3(-156.0, Y_LOW - 0.35, -55.0), Vector3(21.2, 0.70, 19.2), mats["dungeon_floor"])
	_box(crypt, Vector3(-156.0, Y_LOW + 8.2, -55.0), Vector3(21.8, 0.95, 19.8), mats["stone_dark"])
	# North wall (Z=-64)
	_box(crypt, Vector3(-156.0, Y_LOW + 4.1, -64.0), Vector3(21.0, 8.2, 0.9), mats["dungeon_wall"])
	# South wall (Z=-46) leaving X[-158..-152] open for SW Stairs climbing to Trap Corridor!
	_box(crypt, Vector3(-162.0, Y_LOW + 4.1, -46.0), Vector3(8.4, 8.2, 0.9), mats["dungeon_wall"])
	_box(crypt, Vector3(-149.0, Y_LOW + 4.1, -46.0), Vector3(6.4, 8.2, 0.9), mats["dungeon_wall"])
	_box(crypt, Vector3(-155.0, Y_LOW + 6.6, -46.0), Vector3(6.4, 3.2, 0.9), mats["stone_dark"])
	# West wall (X=-166) leaving Z[-58..-52] sealed by the SLIDING SECRET MASONRY SLAB!
	_box(crypt, Vector3(-166.0, Y_LOW + 4.1, -61.0), Vector3(0.9, 8.2, 6.4), mats["dungeon_wall"])
	_box(crypt, Vector3(-166.0, Y_LOW + 4.1, -49.0), Vector3(0.9, 8.2, 6.4), mats["dungeon_wall"])
	_box(crypt, Vector3(-166.0, Y_LOW + 6.4, -55.0), Vector3(0.9, 3.6, 6.2), mats["stone_dark"])
	# Pillars & atmospheric crypt braziers
	for cpx: float in [-161.5, -150.5]:
		for cpz: float in [-60.5, -49.5]:
			_box(crypt, Vector3(cpx, Y_LOW + 4.0, cpz), Vector3(1.3, 8.0, 1.3), mats["stone_moss"])
	_add_sconce(crypt, Vector3(-156.0, Y_LOW + 3.0, -63.3), mats, atmo, 1.25, 8.0, 3.5)

	# Puzzle A (Point A): Warden's Conduit Core Cradle (Carry/Escort CTF objective!)
	var cradle := DungeonRelicCradle.new()
	cradle.name = "PuzzleA_WardenCoreCradle"
	cradle.position = Vector3(-156.0, Y_LOW, -55.0)
	cradle.build_visuals(mats["stone_light"], mats["shard_emerald"])
	crypt.add_child(cradle)
	socket.linked_cradle = cradle

	# Secret Sliding Masonry Slab (X=-166, Z=-55) + Hidden Pull-Chain tucked behind NW mossy pillar!
	var secret_slab := StaticBody3D.new()
	secret_slab.name = "SecretVaultStoneSlab"
	secret_slab.position = Vector3(-166.0, Y_LOW + 2.3, -55.0)
	crypt.add_child(secret_slab)
	_mesh(secret_slab, Vector3.ZERO, Vector3(0.86, 4.6, 6.0), mats["stone_moss"])
	_mesh(secret_slab, Vector3(0.45, 0.2, 0.0), Vector3(0.08, 1.6, 1.6), mats["crypt_skull"])
	var slab_col := CollisionShape3D.new()
	var slab_box := BoxShape3D.new()
	slab_box.size = Vector3(0.86, 4.6, 6.0)
	slab_col.shape = slab_box
	secret_slab.add_child(slab_col)

	var secret_switch := DungeonSecretWall.new()
	secret_switch.name = "SecretVaultPullChain"
	secret_switch.position = Vector3(-163.5, Y_LOW, -62.9)
	secret_switch.slide_offset = Vector3(0.0, 0.0, 5.6)
	secret_switch.build_switch_visuals(mats["iron"])
	secret_switch.link_wall(secret_slab)
	crypt.add_child(secret_switch)

	# Room 5: Hidden Reliquary Vault (X[-175..-166], Z[-60..-50], Y=14)
	var vault := _room_group(barrow, "Room5_SecretReliquaryVault")
	_box(vault, Vector3(-170.5, Y_LOW - 0.35, -55.0), Vector3(10.0, 0.70, 11.2), mats["flagstone"])
	_box(vault, Vector3(-170.5, Y_LOW + 5.6, -55.0), Vector3(10.4, 0.90, 11.6), mats["stone_dark"])
	_box(vault, Vector3(-175.0, Y_LOW + 2.8, -55.0), Vector3(0.9, 5.8, 11.2), mats["dungeon_wall"])
	_box(vault, Vector3(-170.5, Y_LOW + 2.8, -60.2), Vector3(9.8, 5.8, 0.9), mats["dungeon_wall"])
	_box(vault, Vector3(-170.5, Y_LOW + 2.8, -49.8), Vector3(9.8, 5.8, 0.9), mats["dungeon_wall"])
	_add_sconce(vault, Vector3(-174.3, Y_LOW + 2.6, -55.0), mats, atmo, 1.5, 8.5, 5.1)
	if not Engine.is_editor_hint():
		var chest := TREASURE_CHEST_SCENE.instantiate()
		chest.name = "BarrowSecretReliquaryChest"
		chest.position = Vector3(-172.2, Y_LOW, -55.0)
		chest.rotation.y = deg_to_rad(90.0)
		chest.set("loot_name", "Barrow Warden's Reliquary")
		chest.set("loot_item_id", "crimson_vial")
		chest.set("bonus_withershards", 65)
		chest.set("bonus_coins", 85)
		vault.add_child(chest)

	# -----------------------------------------------------------------------
	# 6. SW STAIRS, SWINGING-BLADE TRAP CORRIDOR (T) & ONE-WAY BARRED DOOR
	# 7. SOUTH GUARD ANTECHAMBER (Looping directly back to Entry Crypt Hub!)
	# -----------------------------------------------------------------------
	var south_wing := _room_group(barrow, "Room6_BladeTrapAndBarredShortcut")
	# SW Stairs climbing South Z[-46..-38], X[-158..-152], Y=14 -> Y=18 (flush with Blade Trap Corridor floor!)
	_build_stairs_z(south_wing, -155.0, -46.0, -38.0, Y_LOW, Y_UP, 5.8, 12, mats.get("stair_dungeon", mats["stair_stone"]), mats["dungeon_wall"])
	_box(south_wing, Vector3(-158.4, Y_LOW + 5.4, -41.0), Vector3(1.0, 10.8, 11.2), mats["dungeon_wall"])
	_box(south_wing, Vector3(-151.6, Y_LOW + 5.4, -41.0), Vector3(1.0, 10.8, 11.2), mats["dungeon_wall"])
	_box(south_wing, Vector3(-155.0, Y_UP + 5.8, -41.0), Vector3(7.6, 1.0, 11.4), mats["stone_dark"])

	# Blade Trap Corridor (X[-158..-118], Z[-38..-32], Y=18, tight 5.4m compression height!)
	_box(south_wing, Vector3(-138.0, Y_UP - 0.35, -35.0), Vector3(41.2, 0.70, 7.2), mats["dungeon_floor"])
	_box(south_wing, Vector3(-138.0, Y_UP + 5.6, -35.0), Vector3(41.6, 0.90, 7.6), mats["stone_dark"])
	# South wall (Z=-32) continuous
	_box(south_wing, Vector3(-138.0, Y_UP + 2.8, -32.0), Vector3(41.2, 5.8, 0.9), mats["dungeon_wall"])
	# West wall (X=-158.4) closing the SW stair landing cleanly
	_box(south_wing, Vector3(-158.4, Y_UP + 2.8, -35.0), Vector3(0.9, 5.8, 7.0), mats["dungeon_wall"])
	# North wall (Z=-38) leaving X[-158..-152] open to SW Stairs
	_box(south_wing, Vector3(-135.0, Y_UP + 2.8, -38.0), Vector3(34.4, 5.8, 0.9), mats["dungeon_wall"])
	_add_sconce(south_wing, Vector3(-151.0, Y_UP + 2.9, -32.7), mats, atmo, 1.30, 8.0, 0.8)
	_add_sconce(south_wing, Vector3(-124.0, Y_UP + 2.9, -32.7), mats, atmo, 1.30, 8.0, 2.3)

	# 3 Oscillating Iron Pendulum Blade Traps (Bleak Falls Barrow + Spellzog T!)
	var traps: Array[DungeonBladeTrap] = []
	var trap_xs: Array[float] = [-142.0, -135.0, -128.0]
	for ti in range(trap_xs.size()):
		var trap := DungeonBladeTrap.new()
		trap.name = "SwingingBladeTrap_%d" % (ti + 1)
		trap.position = Vector3(trap_xs[ti], Y_UP, -35.0)
		trap.phase_offset = float(ti) * 1.85
		trap.swing_axis = "x"
		trap.build_visuals(mats["iron"], blade_edge_mat, mats["stone_dark"])
		south_wing.add_child(trap)
		traps.append(trap)

	# Wall Disarm Lever (Dungeons Revisited TrapLever) placed BEFORE the blades on the West landing!
	var trap_lever := DungeonTrapLever.new()
	trap_lever.name = "BladeCorridorDisarmLever"
	trap_lever.position = Vector3(-148.5, Y_UP, -37.2)
	trap_lever.linked_traps = traps
	trap_lever.build_visuals(mats["stone_dark"], mats["iron"], mats["ember"])
	south_wing.add_child(trap_lever)

	# One-Way Barred Shortcut Door (Dungeons Revisited ER_barredDoorMessage / barredDoor!)
	# East side (Entry Hub Antechamber): "Barred from the Other Side"
	# West side (Trap Corridor): "Lift Bar & Open Barred Crypt Shortcut"
	var barred_door := DungeonBarredDoor.new()
	barred_door.name = "BarredCryptShortcutDoor"
	barred_door.position = Vector3(-118.0, Y_UP, -35.0)
	barred_door.unbar_side_normal = Vector3(-1.0, 0.0, 0.0)
	barred_door.setup(Vector3(0.50, 4.6, 5.6), mats["iron_door"], mats["wood_dark"])
	south_wing.add_child(barred_door)

	# Room 7: South Guard Antechamber (X[-118..-104], Z[-41..-32], Y=18)
	_box(south_wing, Vector3(-111.0, Y_UP - 0.35, -36.5), Vector3(15.0, 0.70, 10.0), mats["dungeon_floor"])
	_box(south_wing, Vector3(-111.0, Y_UP + 5.8, -36.5), Vector3(15.4, 0.90, 10.4), mats["stone_dark"])
	_box(south_wing, Vector3(-104.0, Y_UP + 2.9, -36.5), Vector3(0.9, 6.0, 10.0), mats["dungeon_wall"])
	_box(south_wing, Vector3(-111.0, Y_UP + 2.9, -32.0), Vector3(15.0, 6.0, 0.9), mats["dungeon_wall"])
	_box(south_wing, Vector3(-118.0, Y_UP + 2.9, -39.5), Vector3(0.9, 6.0, 3.4), mats["dungeon_wall"])
	_box(south_wing, Vector3(-118.0, Y_UP + 5.2, -35.0), Vector3(0.9, 1.4, 6.0), mats["stone_dark"])
	_box(south_wing, Vector3(-115.5, Y_UP + 2.9, -41.0), Vector3(5.4, 6.0, 0.9), mats["dungeon_wall"])
	_box(south_wing, Vector3(-105.5, Y_UP + 2.9, -41.0), Vector3(3.4, 6.0, 0.9), mats["dungeon_wall"])
	_add_sconce(south_wing, Vector3(-115.2, Y_UP + 2.8, -32.7), mats, atmo, 1.25, 7.5, 3.1)

	# -----------------------------------------------------------------------
	# 8. NORTH SANCTUM LOCK GALLERY & PUZZLE B (3-PILLAR PATTERN-MATCH LOCK!)
	# -----------------------------------------------------------------------
	var sanctum := _room_group(barrow, "Room8_SanctumLockGallery")
	# Full Sanctum Floor & Vaulted Ceiling: X[-155..-130], Z[-86..-70], Y=18, Ceiling=26.4
	_box(sanctum, Vector3(-142.5, Y_UP - 0.35, -78.0), Vector3(26.2, 0.70, 17.2), mats["dungeon_floor"])
	_box(sanctum, Vector3(-142.5, Y_UP + 8.6, -78.0), Vector3(26.8, 1.0, 17.8), mats["stone_dark"])
	# West wall (X=-155)
	_box(sanctum, Vector3(-155.0, Y_UP + 4.3, -78.0), Vector3(0.9, 8.6, 17.0), mats["dungeon_wall"])
	# East wall (X=-130) leaving Z[-79..-73] open for NW Cavern Stairs!
	_box(sanctum, Vector3(-130.0, Y_UP + 4.3, -82.5), Vector3(0.9, 8.6, 7.4), mats["dungeon_wall"])
	_box(sanctum, Vector3(-130.0, Y_UP + 4.3, -71.5), Vector3(0.9, 8.6, 3.4), mats["dungeon_wall"])
	_box(sanctum, Vector3(-130.0, Y_UP + 7.2, -76.0), Vector3(0.9, 2.8, 6.4), mats["stone_dark"])
	# South wall (Z=-70) leaving X[-137..-131] open from Rotunda North Bridge Spur!
	_box(sanctum, Vector3(-146.0, Y_UP + 4.3, -70.0), Vector3(18.4, 8.6, 0.9), mats["dungeon_wall"])
	# North wall (Z=-86) leaving X[-151..-145] open into Boss Entry Tunnel!
	_box(sanctum, Vector3(-153.2, Y_UP + 4.3, -86.0), Vector3(4.0, 8.6, 0.9), mats["dungeon_wall"])
	_box(sanctum, Vector3(-137.5, Y_UP + 4.3, -86.0), Vector3(15.4, 8.6, 0.9), mats["dungeon_wall"])
	_box(sanctum, Vector3(-148.0, Y_UP + 7.0, -86.0), Vector3(6.4, 3.2, 0.9), mats["stone_dark"])

	# Interior divider wall at X=-141 separating East Landing from Puzzle B Chamber
	# Leaving Z[-81..-75] gated by the CONDUIT PORTCULLIS (raised when Puzzle A is completed!)
	_box(sanctum, Vector3(-141.0, Y_UP + 4.3, -83.5), Vector3(0.9, 8.6, 5.4), mats["dungeon_wall"])
	_box(sanctum, Vector3(-141.0, Y_UP + 4.3, -72.5), Vector3(0.9, 8.6, 5.4), mats["dungeon_wall"])
	_box(sanctum, Vector3(-141.0, Y_UP + 7.0, -78.0), Vector3(0.9, 3.2, 6.4), mats["stone_dark"])

	var conduit_gate := StaticBody3D.new()
	conduit_gate.name = "SanctumConduitPortcullis"
	conduit_gate.position = Vector3(-141.0, Y_UP + 2.4, -78.0)
	sanctum.add_child(conduit_gate)
	_mesh(conduit_gate, Vector3.ZERO, Vector3(0.42, 4.8, 5.8), mats["gate_portcullis"])
	var cg_col := CollisionShape3D.new()
	var cg_box := BoxShape3D.new()
	cg_box.size = Vector3(0.46, 4.8, 5.8)
	cg_col.shape = cg_box
	conduit_gate.add_child(cg_col)
	socket.link_gate(conduit_gate)

	# Clue Tablet III: SPIRE (Cyan Twin-Obelisk) on East Sanctum Landing North wall!
	var t3_light := DungeonRunePillar.build_static_clue_tablet(sanctum, Vector3(-135.5, Y_UP, -85.2), 0.0, "III", 2, mats["stone_dark"])
	socket.linked_clue_lights.append(t3_light)

	# Boss Sanctum Portcullis at Z=-86, X=-148 (raised by Puzzle B: 3-Pillar Pattern Lock!)
	var boss_gate := StaticBody3D.new()
	boss_gate.name = "SanctumBossSealGate"
	boss_gate.position = Vector3(-148.0, Y_UP + 2.6, -86.0)
	sanctum.add_child(boss_gate)
	_mesh(boss_gate, Vector3.ZERO, Vector3(5.8, 5.2, 0.46), mats["gate_portcullis"])
	var bg_col := CollisionShape3D.new()
	var bg_box := BoxShape3D.new()
	bg_box.size = Vector3(5.8, 5.2, 0.50)
	bg_col.shape = bg_box
	boss_gate.add_child(bg_col)

	# Puzzle B: 3 Rotating Rune Pillars (Solution: STORM=0, SERPENT=1, SPIRE=2)
	var pillar_specs := [
		{"name": "RunePillar_Left", "label": "Left Pillar (I)", "pos": Vector3(-152.2, Y_UP, -81.0), "start": 1},
		{"name": "RunePillar_Center", "label": "Center Pillar (II)", "pos": Vector3(-148.0, Y_UP, -82.8), "start": 2},
		{"name": "RunePillar_Right", "label": "Right Pillar (III)", "pos": Vector3(-143.8, Y_UP, -81.0), "start": 0},
	]
	var pillars: Array[DungeonRunePillar] = []
	for pi in range(pillar_specs.size()):
		var spec: Dictionary = pillar_specs[pi]
		var pil := DungeonRunePillar.new()
		pil.name = str(spec["name"])
		pil.pillar_index = pi
		pil.pillar_label = str(spec["label"])
		pil.current_symbol = int(spec["start"])
		pil.position = spec["pos"]
		pil.build_visuals(mats["stone_light"], mats["stone_dark"])
		sanctum.add_child(pil)
		pillars.append(pil)

	var symbol_lock := DungeonSymbolLock.new()
	symbol_lock.name = "PuzzleB_SanctumSymbolLock"
	symbol_lock.position = Vector3(-148.0, Y_UP, -77.5)
	symbol_lock.pillars = pillars
	symbol_lock.solution = PackedInt32Array([0, 1, 2])
	symbol_lock.build_visuals(mats["stone_dark"], mats["iron"], mats["shard_gold"])
	symbol_lock.link_gate(boss_gate)
	sanctum.add_child(symbol_lock)

	_add_sconce(sanctum, Vector3(-154.3, Y_UP + 3.2, -78.0), mats, atmo, 1.40, 9.0, 1.5)
	_add_sconce(sanctum, Vector3(-131.0, Y_UP + 3.2, -82.0), mats, atmo, 1.30, 8.5, 4.7)
	_add_mist(sanctum, Vector3(-148.0, Y_UP + 0.3, -80.0), Vector2(12.0, 2.2), Color(0.36, 0.60, 0.56), 0.16)

	# Boss Entry Tunnel connecting Z=-86 cleanly North into Point 6 Shattered Dome (Z=-96)
	_box(sanctum, Vector3(-148.0, Y_UP - 0.35, -91.5), Vector3(8.2, 0.70, 11.4), mats["dungeon_floor"])
	_box(sanctum, Vector3(-148.0, Y_UP + 6.4, -91.5), Vector3(8.6, 0.90, 11.6), mats["stone_dark"])
	_box(sanctum, Vector3(-152.0, Y_UP + 3.2, -91.5), Vector3(0.9, 6.4, 11.2), mats["dungeon_wall"])
	_box(sanctum, Vector3(-144.0, Y_UP + 3.2, -91.5), Vector3(0.9, 6.4, 11.2), mats["dungeon_wall"])
	_add_sconce(sanctum, Vector3(-151.3, Y_UP + 2.8, -93.5), mats, atmo, 1.55, 9.5, 0.2)
	_add_sconce(sanctum, Vector3(-144.7, Y_UP + 2.8, -93.5), mats, atmo, 1.55, 9.5, 2.7)

	# -----------------------------------------------------------------------
	# PACED ENCOUNTERS (~1 enemy / 240 m2 — matching BleakFallsBarrow03!)
	# -----------------------------------------------------------------------
	if not Engine.is_editor_hint():
		_spawn_enemy(cavern, WRAITH_ENEMY_SCENE, "BarrowStreamWraith", Vector3(-112.0, Y_LOW + 0.15, -73.0), deg_to_rad(25.0), 72.0, 13.0)
		_spawn_enemy(rotunda, WITHER_HOUND_SCENE, "BarrowBasinHound", Vector3(-128.0, Y_LOW + 0.10, -64.0), deg_to_rad(-90.0), 64.0, 12.0)
		_spawn_enemy(rotunda, SKELETON_ENEMY_SCENE, "BarrowRotundaSkeleton", Vector3(-139.0, Y_LOW + 0.10, -55.0), deg_to_rad(65.0), 76.0, 14.0)
		_spawn_enemy(crypt, SHIELD_KNIGHT_SCENE, "BarrowRelicWarden", Vector3(-154.0, Y_LOW + 0.10, -59.5), deg_to_rad(15.0), 92.0, 16.0)
		_spawn_enemy(south_wing, SKELETON_ENEMY_SCENE, "BarrowTrapCorridorSkeleton", Vector3(-123.0, Y_UP + 0.10, -35.0), deg_to_rad(-90.0), 72.0, 13.0)
		_spawn_enemy(sanctum, ARCANE_ACOLYTE_SCENE, "BarrowSanctumAcolyte", Vector3(-135.5, Y_UP + 0.10, -78.0), deg_to_rad(180.0), 68.0, 14.0)

	# Ignore unused rng warning cleanly via subtle decorative rubble placement
	for _ri in range(4):
		var rx := rng.randf_range(-162.0, -150.0)
		var rz := rng.randf_range(-62.5, -61.5)
		_box(crypt, Vector3(rx, Y_LOW + 0.35, rz), Vector3(0.95, 0.72, 0.85), mats["cliff_rock"], Vector3(0.1, rng.randf_range(0.0, TAU), -0.08))

	return atmo


static func _room_group(parent: Node3D, node_name: String) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	parent.add_child(n)
	return n


static func _spawn_enemy(parent: Node3D, scene: PackedScene, node_name: String, pos: Vector3, yaw: float, hp_val: float, dmg_val: float) -> void:
	var en := scene.instantiate()
	en.name = node_name
	en.position = pos
	en.rotation.y = yaw
	en.set("max_hp", hp_val)
	en.set("attack_damage", dmg_val)
	parent.add_child(en)


static func _build_stairs_z(parent: Node3D, center_x: float, z_start: float, z_end: float, y_start: float, y_end: float, width: float, steps: int, mat: Material, side_mat: Material = null) -> void:
	ModularStairs.build_sloped_stair_between(
		parent,
		Vector3(center_x, y_start, z_start),
		Vector3(center_x, y_end, z_end),
		width,
		steps,
		mat,
		side_mat,
		0.75,
		4.0,
		2.0,
		"SlopedStairsZ"
	)


static func _build_stairs_x(parent: Node3D, center_z: float, x_start: float, x_end: float, y_start: float, y_end: float, width: float, steps: int, mat: Material, side_mat: Material = null) -> void:
	ModularStairs.build_sloped_stair_between(
		parent,
		Vector3(x_start, y_start, center_z),
		Vector3(x_end, y_end, center_z),
		width,
		steps,
		mat,
		side_mat,
		0.75,
		4.0,
		2.0,
		"SlopedStairsX"
	)


static func _add_sconce(parent: Node3D, pos: Vector3, mats: Dictionary, atmo: DungeonAtmosphereZone, energy: float, rng_m: float, phase: float) -> void:
	_mesh(parent, pos, Vector3(0.24, 0.34, 0.24), mats["iron"])
	_mesh(parent, pos + Vector3(0.0, 0.24, 0.0), Vector3(0.22, 0.22, 0.22), mats["ember"])
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 0.36, 0.0)
	light.light_color = Color(1.0, 0.66, 0.28)
	light.light_energy = energy
	light.omni_range = rng_m
	light.shadow_enabled = false
	parent.add_child(light)
	atmo.register_flicker_light(light, phase)


static func _add_mist(parent: Node3D, pos: Vector3, sz: Vector2, col: Color, alpha: float) -> void:
	var mist := PsxMistCard.new()
	mist.mist_color = col
	mist.mist_alpha = alpha
	mist.card_size = sz
	mist.layer_count = 2
	mist.drift_speed = 0.014
	mist.position = pos
	parent.add_child(mist)


static func _add_crystal(parent: Node3D, pos: Vector3, rad: float, height: float, rot: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = rad
	cm.height = height
	cm.radial_segments = 5
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos + Vector3(0.0, height * 0.45, 0.0)
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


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

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)
