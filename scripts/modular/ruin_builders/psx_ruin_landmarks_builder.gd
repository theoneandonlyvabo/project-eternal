@tool
extends Object
class_name PsxRuinLandmarksBuilder

# 5 Hero Stone Landmarks, Abbey Gatehouse, Ruined Chapel, Mine Portal & Stone Archway
# Strictly obeys VISUAL_STYLE.md & AGENTS.md:
#   - Pure PSX Gouraud, 100% existing 64x64 Nearest textures, deep grounding foundations (min_y <= -0.60m)
#   - Sloped-Stair Rule: all approach stairs use smooth sloped stone prisms + psx_stair_stone UVs!

const Lib := preload("res://scripts/modular/ruin_builders/psx_ruin_primitives.gd")


static func get_entries() -> Dictionary:
	return {
		"awakening_altar_chamber": {
			"category": "landmarks", "budget": 550, "tier": "large",
			"collider": "trimesh", "walkable": true, "enterable": true,
			"footprint": Vector3(7.6, 5.4, 8.6), "label": "Ancient Stone Awakening Altar Chamber",
		},
		"hilltop_abbey_gatehouse": {
			"category": "landmarks", "budget": 550, "tier": "large",
			"collider": "trimesh", "walkable": true, "enterable": false,
			"footprint": Vector3(16.0, 16.0, 14.2), "label": "Hilltop Stone Abbey & Catacomb Gatehouse",
		},
		"ruined_gothic_chapel": {
			"category": "landmarks", "budget": 550, "tier": "large",
			"collider": "trimesh", "walkable": true, "enterable": true,
			"footprint": Vector3(10.6, 8.0, 14.2), "label": "Ruined Abandoned Gothic Chapel",
		},
		"mine_portal_timber": {
			"category": "quarry", "budget": 250, "tier": "env",
			"collider": "trimesh", "walkable": true, "enterable": true,
			"footprint": Vector3(5.8, 4.4, 5.0), "label": "Timber-Braced Quarry & Mine Portal",
		},
		"stone_gateway_arch": {
			"category": "ruins", "budget": 250, "tier": "env",
			"collider": "trimesh", "walkable": false, "enterable": true,
			"footprint": Vector3(5.8, 5.0, 1.9), "label": "Mossy Stone Road Gateway Arch",
		},
	}


static func build(asset_id: String, buckets: Dictionary) -> void:
	match asset_id:
		"awakening_altar_chamber": _build_awakening_chamber(buckets)
		"hilltop_abbey_gatehouse": _build_hilltop_abbey(buckets)
		"ruined_gothic_chapel":    _build_ruined_chapel(buckets)
		"mine_portal_timber":      _build_mine_portal(buckets)
		"stone_gateway_arch":      _build_stone_gateway_arch(buckets)


static func _build_awakening_chamber(buckets: Dictionary) -> void:
	# Small enterable ancient stone awakening altar sanctuary (+Z doorway, skylight roof, carved inner altar!)
	var ashlar := Lib.get_bucket(buckets, "ashlar")
	var moss := Lib.get_bucket(buckets, "ashlar_moss")
	var floor_st := Lib.get_bucket(buckets, "flagstone")
	var slate := Lib.get_bucket(buckets, "slate_dark")
	var frieze := Lib.get_bucket(buckets, "gothic_frieze")
	var stair := Lib.get_bucket(buckets, "stair_stone")
	var altar := Lib.get_bucket(buckets, "altar_glow")

	var w := 7.0
	var d := 7.6
	var floor_y := 0.55
	var wall_h := 3.65

	# Grounded stone foundation plinth (-0.80m -> +0.55m)
	Lib.add_box(slate, Vector3(0.0, (floor_y - 0.80) * 0.5, 0.0), Vector3(w + 0.5, floor_y + 0.80, d + 0.5), Vector3.ZERO, 0.42, 63 - 8 - 4)
	Lib.add_box(floor_st, Vector3(0.0, floor_y - 0.06, 0.0), Vector3(w + 0.3, 0.12, d + 0.3), Vector3.ZERO, 0.50, 4)

	# Smooth sloped entry stair ascending from ground (+Z) to floor_y
	Lib.add_sloped_stone_stair(stair, slate, Vector3(0.0, 0.0, d * 0.5 + 1.55), Vector3(0.0, floor_y, d * 0.5 + 0.15), 2.8, -0.75, 4.0)

	# Back wall, left wall, right wall (thick ancient masonry)
	var wy := floor_y + wall_h * 0.5
	Lib.add_box(ashlar, Vector3(0.0, wy, -d * 0.5 + 0.32), Vector3(w, wall_h, 0.64), Vector3.ZERO, 0.44, 63 - 8)
	Lib.add_box(moss, Vector3(-w * 0.5 + 0.32, wy, 0.0), Vector3(0.64, wall_h, d - 1.2), Vector3.ZERO, 0.44, 63 - 8)
	Lib.add_box(moss, Vector3( w * 0.5 - 0.32, wy, 0.0), Vector3(0.64, wall_h, d - 1.2), Vector3.ZERO, 0.44, 63 - 8)

	# Front wall (+Z) with wide open doorway (2.4m wide x 2.75m tall!)
	var side_w := (w - 2.4) * 0.5
	Lib.add_box(ashlar, Vector3(-1.2 - side_w * 0.5, wy, d * 0.5 - 0.32), Vector3(side_w, wall_h, 0.64), Vector3.ZERO, 0.44, 63 - 8)
	Lib.add_box(ashlar, Vector3( 1.2 + side_w * 0.5, wy, d * 0.5 - 0.32), Vector3(side_w, wall_h, 0.64), Vector3.ZERO, 0.44, 63 - 8)
	Lib.add_box(frieze, Vector3(0.0, floor_y + 3.20, d * 0.5 - 0.30), Vector3(2.65, 0.90, 0.72), Vector3.ZERO, 0.50)

	# 4 corner stone buttress piers
	for sx: float in [-w * 0.5, w * 0.5]:
		for sz: float in [-d * 0.5, d * 0.5]:
			Lib.add_box(slate, Vector3(sx, floor_y + 1.9, sz), Vector3(0.85, 4.6, 0.85), Vector3.ZERO, 0.45, 63 - 8)

	# Partial broken stone roof beams leaving dramatic central skylight opening!
	var roof_y := floor_y + wall_h + 0.25
	Lib.add_box(slate, Vector3(0.0, roof_y, -d * 0.32), Vector3(w + 0.4, 0.50, d * 0.38), Vector3.ZERO, 0.42)
	Lib.add_box(slate, Vector3(0.0, roof_y,  d * 0.34), Vector3(w + 0.4, 0.50, d * 0.34), Vector3.ZERO, 0.42)
	Lib.add_box(moss, Vector3(-w * 0.36, roof_y, 0.0), Vector3(w * 0.32, 0.50, d * 0.42), Vector3.ZERO, 0.42)
	Lib.add_box(moss, Vector3( w * 0.36, roof_y, 0.0), Vector3(w * 0.32, 0.50, d * 0.42), Vector3.ZERO, 0.42)

	# Carved Central Awakening Altar Slab under skylight!
	Lib.add_box(slate, Vector3(0.0, floor_y + 0.14, -0.55), Vector3(2.4, 0.28, 1.8), Vector3.ZERO, 0.55, 63 - 8)
	Lib.add_box(altar, Vector3(0.0, floor_y + 0.68, -0.55), Vector3(1.5, 0.80, 1.0), Vector3.ZERO, 1.0, 63 - 8, true)


static func _build_hilltop_abbey(buckets: Dictionary) -> void:
	# Monumental St-Michael's-Mount-style Hilltop Abbey & Catacomb Gatehouse (Looming Clock Tower landmark!)
	# Grounded deep to -1.60m so zero edges ever float on the 64m mountain summit.
	var ashlar := Lib.get_bucket(buckets, "ashlar")
	var moss := Lib.get_bucket(buckets, "ashlar_moss")
	var slate := Lib.get_bucket(buckets, "slate_dark")
	var roof := Lib.get_bucket(buckets, "roof_slate")
	var frieze := Lib.get_bucket(buckets, "gothic_frieze")
	var stair := Lib.get_bucket(buckets, "stair_stone")
	var void_st := Lib.get_bucket(buckets, "cave_void")
	var iron := Lib.get_bucket(buckets, "iron")

	var base_y := 1.40
	# Massive grounded cliff citadel plinth (-1.60m -> +1.40m)
	Lib.add_box(slate, Vector3(0.0, (base_y - 1.60) * 0.5, 0.0), Vector3(15.6, base_y + 1.60, 12.6), Vector3.ZERO, 0.34, 63 - 8)

	# Wide ceremonial sloped stone stair ascending up to the Abbey portal (+Z)
	Lib.add_sloped_stone_stair(stair, slate, Vector3(0.0, 0.0, 8.6), Vector3(0.0, base_y, 5.8), 4.6, -1.40, 8.0)

	# Central Nave Hall (7.8m wide x 7.4m tall x 11.4m deep) + steep gothic slate roof!
	var nave_h := 7.40
	Lib.add_box(ashlar, Vector3(0.0, base_y + nave_h * 0.5, -0.2), Vector3(7.8, nave_h, 11.4), Vector3.ZERO, 0.36, 63 - 8)
	Lib.add_gable_prism(roof, ashlar, Vector3(0.0, base_y + nave_h, -0.2), 7.8, 11.4, 4.10, 0.55)

	# Twin Soaring Gothic Belfry Spires flanking the Abbey facade (asymmetric heights for organic ruin silhouette!)
	var towers := [
		[-5.45, 2.2, 3.8, 10.6, 4.4], # West Spire (peak ~16.4m!)
		[ 5.45, 2.2, 3.8,  9.4, 3.8], # East Spire (peak ~14.6m)
	]
	for tw: Array in towers:
		var tx: float = float(tw[0])
		var tz: float = float(tw[1])
		var tw_sz: float = float(tw[2])
		var th: float = float(tw[3])
		var sh: float = float(tw[4])
		Lib.add_box(moss, Vector3(tx, base_y + th * 0.5, tz), Vector3(tw_sz, th, tw_sz), Vector3.ZERO, 0.38, 63 - 8)
		# Stepped upper cornice band
		Lib.add_box(frieze, Vector3(tx, base_y + th - 0.35, tz), Vector3(tw_sz + 0.36, 0.72, tw_sz + 0.36), Vector3.ZERO, 0.44)
		# Steep pyramid slate spire crown
		Lib.add_pyramid_spire(roof, Vector3(tx, base_y + th, tz), tw_sz + 0.55, tw_sz + 0.55, sh, 1.8)

	# Side abbey buttresses along nave flanks
	for sx: float in [-4.45, 4.45]:
		for sz: float in [-2.0, -5.2]:
			Lib.add_box(slate, Vector3(sx, base_y + 2.8, sz), Vector3(1.2, 5.6, 1.2), Vector3.ZERO, 0.42, 63 - 8)

	# Deep Recessed Catacomb Gatehouse Portal on +Z Facade (dark shadow throat + gothic arch frieze + iron portcullis)
	Lib.add_box(frieze, Vector3(0.0, base_y + 4.35, 5.75), Vector3(4.8, 1.15, 0.95), Vector3.ZERO, 0.45)
	Lib.add_box(slate, Vector3(-2.15, base_y + 2.0, 5.72), Vector3(0.90, 4.0, 0.92), Vector3.ZERO, 0.44, 63 - 8)
	Lib.add_box(slate, Vector3( 2.15, base_y + 2.0, 5.72), Vector3(0.90, 4.0, 0.92), Vector3.ZERO, 0.44, 63 - 8)
	# Pitch-dark recessed catacomb doorway throat
	Lib.add_box(void_st, Vector3(0.0, base_y + 1.90, 5.42), Vector3(3.40, 3.80, 0.40), Vector3.ZERO, 0.50)
	# Upper gothic rose-window frieze plaque above portal
	Lib.add_box(frieze, Vector3(0.0, base_y + 6.15, 5.58), Vector3(2.4, 2.0, 0.35), Vector3.ZERO, 0.50)
	# Iron portcullis top grate teeth hinting at dungeon descent
	Lib.add_box(iron, Vector3(0.0, base_y + 3.45, 5.65), Vector3(3.35, 0.55, 0.16), Vector3.ZERO, 0.80)


static func _build_ruined_chapel(buckets: Dictionary) -> void:
	# Abandoned roofless gothic stone chapel / Ruined Temple (100% enterable nave + rear cracked altar slab!)
	var ashlar := Lib.get_bucket(buckets, "ashlar")
	var moss := Lib.get_bucket(buckets, "ashlar_moss")
	var floor_st := Lib.get_bucket(buckets, "flagstone")
	var slate := Lib.get_bucket(buckets, "slate_dark")
	var frieze := Lib.get_bucket(buckets, "gothic_frieze")
	var stair := Lib.get_bucket(buckets, "stair_stone")
	var altar := Lib.get_bucket(buckets, "altar_glow")

	var w := 9.2
	var d := 12.6
	var floor_y := 0.48

	# Grounded stone slab foundation (-0.85m -> +0.48m)
	Lib.add_box(slate, Vector3(0.0, (floor_y - 0.85) * 0.5, 0.0), Vector3(w + 0.6, floor_y + 0.85, d + 0.6), Vector3.ZERO, 0.40, 63 - 8 - 4)
	Lib.add_box(floor_st, Vector3(0.0, floor_y - 0.06, 0.0), Vector3(w + 0.4, 0.12, d + 0.4), Vector3.ZERO, 0.46, 4)

	# Smooth sloped entry stair on +Z
	Lib.add_sloped_stone_stair(stair, slate, Vector3(0.0, 0.0, d * 0.5 + 1.55), Vector3(0.0, floor_y, d * 0.5 + 0.15), 3.2, -0.80, 4.0)

	# Iconic Standing Gothic Bell-Gable Front Facade (+Z) with open 2.8m wide archway!
	var fw_h := 5.20
	var side_w := (w - 2.8) * 0.5
	Lib.add_box(ashlar, Vector3(-1.4 - side_w * 0.5, floor_y + fw_h * 0.5, d * 0.5 - 0.36), Vector3(side_w, fw_h, 0.72), Vector3.ZERO, 0.42, 63 - 8)
	Lib.add_box(ashlar, Vector3( 1.4 + side_w * 0.5, floor_y + fw_h * 0.5, d * 0.5 - 0.36), Vector3(side_w, fw_h, 0.72), Vector3.ZERO, 0.42, 63 - 8)
	Lib.add_box(frieze, Vector3(0.0, floor_y + 4.35, d * 0.5 - 0.36), Vector3(3.1, 1.70, 0.76), Vector3.ZERO, 0.48)
	# Stepped bell-cote gable crown peaking at ~7.8m
	Lib.add_box(moss, Vector3(0.0, floor_y + fw_h + 0.75, d * 0.5 - 0.36), Vector3(5.6, 1.50, 0.66), Vector3.ZERO, 0.44)
	Lib.add_box(moss, Vector3(-1.25, floor_y + fw_h + 2.05, d * 0.5 - 0.36), Vector3(1.1, 1.35, 0.62), Vector3.ZERO, 0.44)
	Lib.add_box(moss, Vector3( 1.25, floor_y + fw_h + 2.05, d * 0.5 - 0.36), Vector3(1.1, 1.35, 0.62), Vector3.ZERO, 0.44)
	Lib.add_box(slate, Vector3(0.0, floor_y + fw_h + 2.85, d * 0.5 - 0.36), Vector3(3.6, 0.45, 0.70), Vector3.ZERO, 0.44)

	# Stepped/Crumbling Roofless Side Nave Walls (varying ruined heights + tall window bays!)
	var left_segs := [
		[ 3.6, 3.8, 3.8],
		[ 0.0, 3.2, 2.2],
		[-3.6, 3.8, 3.4],
	]
	for seg: Array in left_segs:
		var sz: float = float(seg[0]); var sl: float = float(seg[1]); var sh: float = float(seg[2])
		Lib.add_box(moss, Vector3(-w * 0.5 + 0.34, floor_y + sh * 0.5, sz), Vector3(0.68, sh, sl), Vector3.ZERO, 0.44, 63 - 8)
	var right_segs := [
		[ 3.6, 3.8, 3.5],
		[ 0.0, 3.2, 1.6], # Collapsed side breach!
		[-3.6, 3.8, 4.1],
	]
	for seg: Array in right_segs:
		var sz: float = float(seg[0]); var sl: float = float(seg[1]); var sh: float = float(seg[2])
		Lib.add_box(moss, Vector3(w * 0.5 - 0.34, floor_y + sh * 0.5, sz), Vector3(0.68, sh, sl), Vector3.ZERO, 0.44, 63 - 8)

	# Rear Sanctuary Apse Wall (-Z) with ruined central arch window & raised stone Altar Dais!
	Lib.add_box(ashlar, Vector3(-2.8, floor_y + 2.35, -d * 0.5 + 0.36), Vector3(3.6, 4.70, 0.72), Vector3.ZERO, 0.42, 63 - 8)
	Lib.add_box(ashlar, Vector3( 2.8, floor_y + 2.15, -d * 0.5 + 0.36), Vector3(3.6, 4.30, 0.72), Vector3.ZERO, 0.42, 63 - 8)
	Lib.add_box(moss, Vector3(0.0, floor_y + 0.95, -d * 0.5 + 0.36), Vector3(2.2, 1.90, 0.72), Vector3.ZERO, 0.44, 63 - 8)

	# Raised Sanctuary Dais + Cracked Stone Altar Slab (ideal pedestal for Ancient Steel Sword!)
	Lib.add_box(slate, Vector3(0.0, floor_y + 0.16, -d * 0.5 + 2.2), Vector3(4.8, 0.32, 3.0), Vector3.ZERO, 0.50, 63 - 8)
	Lib.add_box(altar, Vector3(0.0, floor_y + 0.72, -d * 0.5 + 2.0), Vector3(2.1, 0.84, 1.05), Vector3.ZERO, 1.0, 63 - 8, true)


static func _build_mine_portal(buckets: Dictionary) -> void:
	# Recessed dark quarry/mine tunnel portal braced by heavy timber cribbing (5.6m x 4.2m x 4.8m, <= 250 tris!)
	var rock := Lib.get_bucket(buckets, "rock_quarry")
	var void_st := Lib.get_bucket(buckets, "cave_void")
	var dark := Lib.get_bucket(buckets, "timber_dark")
	var warm := Lib.get_bucket(buckets, "timber_warm")

	# Heavy angular quarry stone surround housing the tunnel mouth (grounded to -0.90m!)
	Lib.add_box(rock, Vector3(-2.15, 1.45, -0.45), Vector3(1.50, 4.70, 3.80), Vector3(0.0, 0.0, -0.06), 0.36, 63 - 8)
	Lib.add_box(rock, Vector3( 2.15, 1.45, -0.45), Vector3(1.50, 4.70, 3.80), Vector3(0.0, 0.0,  0.06), 0.36, 63 - 8)
	Lib.add_box(rock, Vector3(0.0, 3.65, -0.55), Vector3(5.60, 1.35, 3.90), Vector3(-0.08, 0.0, 0.0), 0.36)
	# Pitch-dark mine throat interior backing
	Lib.add_box(void_st, Vector3(0.0, 1.45, -2.05), Vector3(3.10, 3.20, 0.50), Vector3.ZERO, 0.50)
	Lib.add_box(void_st, Vector3(0.0, 2.95, -0.45), Vector3(3.00, 0.25, 3.20), Vector3.ZERO, 0.50)

	# 3 Heavy timber mine-shaft support bents (front, mid, inner) + overhead lagging planks
	for sz: float in [1.42, 0.25, -0.95]:
		Lib.add_box(dark, Vector3(-1.38, 1.35, sz), Vector3(0.28, 3.40, 0.28), Vector3.ZERO, 0.65, 63 - 8)
		Lib.add_box(dark, Vector3( 1.38, 1.35, sz), Vector3(0.28, 3.40, 0.28), Vector3.ZERO, 0.65, 63 - 8)
		Lib.add_box(dark, Vector3(0.0, 3.04, sz), Vector3(3.30, 0.30, 0.30), Vector3.ZERO, 0.65)
	# Front diagonal knee braces & overhead plank roof lagging
	Lib.add_beam(dark, Vector3(-1.26, 2.18, 1.42), Vector3(-0.62, 2.92, 1.42), 0.16, 0.16)
	Lib.add_beam(dark, Vector3( 1.26, 2.18, 1.42), Vector3( 0.62, 2.92, 1.42), 0.16, 0.16)
	Lib.add_box(warm, Vector3(0.0, 3.24, 0.25), Vector3(3.15, 0.14, 2.75), Vector3.ZERO, 0.60)


static func _build_stone_gateway_arch(buckets: Dictionary) -> void:
	# Weathered mossy stone trail archway (3.8m clear passage width x 3.4m tall, <= 250 tris!)
	var ashlar := Lib.get_bucket(buckets, "ashlar")
	var moss := Lib.get_bucket(buckets, "ashlar_moss")
	var slate := Lib.get_bucket(buckets, "slate_dark")
	var frieze := Lib.get_bucket(buckets, "gothic_frieze")

	var half_span := 2.38 # clear opening = 3.76m!
	# 2 heavy stepped stone piers (grounded to -0.75m)
	for sx: float in [-half_span, half_span]:
		Lib.add_box(slate, Vector3(sx, 0.15, 0.0), Vector3(1.26, 1.80, 1.75), Vector3.ZERO, 0.45, 63 - 8)
		Lib.add_box(moss, Vector3(sx, 2.30, 0.0), Vector3(1.02, 2.90, 1.42), Vector3.ZERO, 0.45, 63 - 8)
		Lib.add_box(ashlar, Vector3(sx, 3.85, 0.0), Vector3(1.22, 0.36, 1.62), Vector3.ZERO, 0.48)

	# Heavy carved stone arch lintel & asymmetric broken upper parapet crown
	Lib.add_box(frieze, Vector3(0.0, 3.88, 0.0), Vector3(half_span * 2.0 + 0.55, 0.92, 1.38), Vector3.ZERO, 0.45)
	# Angled arch corner haunches softening the inner top corners into a medieval arch!
	Lib.add_beam(slate, Vector3(-1.90, 2.75, 0.0), Vector3(-1.18, 3.48, 0.0), 0.42, 1.24)
	Lib.add_beam(slate, Vector3( 1.90, 2.75, 0.0), Vector3( 1.18, 3.48, 0.0), 0.42, 1.24)
	# Asymmetric ruined masonry blocks along the top
	Lib.add_box(moss, Vector3(-1.35, 4.62, 0.0), Vector3(2.2, 0.62, 1.12), Vector3.ZERO, 0.48)
	Lib.add_box(ashlar, Vector3( 1.55, 4.50, 0.0), Vector3(1.6, 0.42, 1.08), Vector3.ZERO, 0.48)
