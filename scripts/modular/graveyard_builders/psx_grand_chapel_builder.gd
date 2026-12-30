@tool
extends Object
class_name PsxGrandChapelBuilder

# Grand Ruined Gothic Chapel — 100% Seamless Enterable Cathedral-Chapel Landmark
# Faithfully translated from the 9 Gothic Church reference images (exterior bell-tower spire,
# buttress pinnacles, triple-aisle vaulted brick nave, massive chunky ringed columns, 3 rear stained-glass
# lancets + high circular rose window, crimson aisle runner, raised altar dais) — weathered & time-ravaged:
#   - Open tall pointed Gothic entrance archway (NO doors!)
#   - Collapsed mid-right nave roof & breached clerestory letting stormy daylight pour onto broken pews
#   - Cracked side wall breach, overgrown climbing ivy vines, overturned/snapped wooden pews,
#     toppled brass candelabras, and fallen stone masonry rubble across the flagstones!
#   - Sloped-Stair Rule compliant smooth sloped entry & altar-dais stairs!
#   - Altar Sword Pedestal world-local anchor: Vector3(0.0, 1.18 + 0.94, -10.80)

const Lib := preload("res://scripts/modular/graveyard_builders/psx_graveyard_primitives.gd")

const ALTAR_SWORD_LOCAL_POS := Vector3(0.0, 2.12, -10.80)


static func get_entries() -> Dictionary:
	return {
		"grand_ruined_chapel": {
			"category": "chapel",
			"budget": 3800, # Grand multi-aisle Gothic cathedral-chapel hero landmark!
			"collider": "trimesh",
			"label": "Grand Ruined Gothic Chapel",
		},
	}


static func build(buckets: Dictionary) -> void:
	var wall_w := Lib.get_bucket(buckets, "stone_weathered")
	var wall_m := Lib.get_bucket(buckets, "stone_mossy")
	var wall_dk := Lib.get_bucket(buckets, "stone_dark")
	var pale := Lib.get_bucket(buckets, "stone_pale")
	var vault := Lib.get_bucket(buckets, "brick_vault")
	var floor_st := Lib.get_bucket(buckets, "flagstone")
	var frieze := Lib.get_bucket(buckets, "gothic_frieze")
	var roof := Lib.get_bucket(buckets, "roof_slate")
	var stair_st := Lib.get_bucket(buckets, "stair_stone")
	var stair_red := Lib.get_bucket(buckets, "stair_carpet")
	var carpet := Lib.get_bucket(buckets, "carpet_worn")
	var glass := Lib.get_bucket(buckets, "stained_glass")
	var rose := Lib.get_bucket(buckets, "rose_window")
	var pew_wd := Lib.get_bucket(buckets, "wood_pew")
	var cof_wd := Lib.get_bucket(buckets, "wood_coffin")
	var brass := Lib.get_bucket(buckets, "brass_tarnished")
	var vines := Lib.get_bucket(buckets, "vine_ivy")
	var altar := Lib.get_bucket(buckets, "altar_stone")

	var half_w := 8.80 # 17.6m total width (4.2m side aisle + 9.2m central nave + 4.2m side aisle)
	var half_d := 13.80 # 27.6m total depth (+Z front entrance -> -Z rear altar apse)
	var floor_y := 0.56
	var base_sink := -1.65

	# =========================================================================
	# 1. GROUNDED FOUNDATION PLINTH, NAVE FLOOR & SMOOTH SLOPED ENTRY STAIRS
	# =========================================================================
	Lib.add_box(wall_dk, Vector3(0.0, (floor_y + base_sink) * 0.5, 0.0), Vector3(half_w * 2.0 + 1.2, floor_y - base_sink, half_d * 2.0 + 1.2), Vector3.ZERO, 0.36, 63 - 4 - 8)
	Lib.add_box(floor_st, Vector3(0.0, floor_y - 0.06, 0.0), Vector3(half_w * 2.0 + 0.6, 0.12, half_d * 2.0 + 0.6), Vector3.ZERO, 0.42, 4)

	# Smooth sloped entry stair on +Z front facade (Sloped-Stair Rule compliant!)
	Lib.add_sloped_stair(stair_st, wall_dk, Vector3(0.0, 0.0, half_d + 2.55), Vector3(0.0, floor_y, half_d + 0.25), 4.6, -1.35, 5.0)

	# Faded, tattered crimson central aisle runner carpet (broken segments for aged wear!)
	Lib.add_box(carpet, Vector3(0.0, floor_y + 0.015, 6.4), Vector3(2.35, 0.03, 9.8), Vector3.ZERO, 0.58, 4)
	Lib.add_box(carpet, Vector3(0.0, floor_y + 0.015, -3.1), Vector3(2.35, 0.03, 7.6), Vector3.ZERO, 0.58, 4)
	# Faded side aisle runners (matching Ref Images 2 & 6!)
	for sx: float in [-6.8, 6.8]:
		Lib.add_box(carpet, Vector3(sx, floor_y + 0.012, 1.0), Vector3(1.55, 0.024, 15.6), Vector3.ZERO, 0.58, 4)

	# =========================================================================
	# 2. FRONT GOTHIC FACADE (+Z), OPEN DOORLESS ARCHWAY & SOARING BELL TOWER
	#    (Matching Exterior Refs 7, 8, 9 & Interior Reverse Refs 5, 6!)
	# =========================================================================
	var fz := half_d - 0.55
	# Wide open pointed Gothic portal: 3.8m clear opening (x = -1.9..+1.9), ZERO DOORS!
	Lib.add_box(wall_w, Vector3(-5.35, floor_y + 4.8, fz), Vector3(6.90, 9.6, 1.10), Vector3.ZERO, 0.36, 63 - 8)
	Lib.add_box(wall_w, Vector3( 5.35, floor_y + 4.8, fz), Vector3(6.90, 9.6, 1.10), Vector3.ZERO, 0.36, 63 - 8)
	# Portal recessed jamb columns & pointed gable hood above open doorway (clear height 5.3m!)
	for sx: float in [-2.12, 2.12]:
		Lib.add_cylinder(pale, pale, Vector3(sx, floor_y, fz + 0.58), Vector3(sx, floor_y + 5.10, fz + 0.58), 0.36, 0.32, 6, false, true)
		Lib.add_box(wall_dk, Vector3(sx * 1.18, floor_y + 2.6, fz + 0.36), Vector3(0.76, 5.2, 0.92), Vector3.ZERO, 0.44, 63 - 8)
	# Pointed arch hood lintel & front gable pediment
	Lib.add_beam(frieze, Vector3(-2.40, floor_y + 4.95, fz + 0.35), Vector3(0.0, floor_y + 6.55, fz + 0.35), 0.62, 0.98, true, true)
	Lib.add_beam(frieze, Vector3( 2.40, floor_y + 4.95, fz + 0.35), Vector3(0.0, floor_y + 6.55, fz + 0.35), 0.62, 0.98, true, true)
	Lib.add_box(wall_m, Vector3(0.0, floor_y + 8.05, fz), Vector3(4.60, 3.25, 1.06), Vector3.ZERO, 0.38)

	# Flanking front stained-glass lancets (matching Ref Images 5 & 6!) + Front Rose Window
	for sx: float in [-4.55, 4.55]:
		Lib.add_box(glass, Vector3(sx, floor_y + 3.55, fz), Vector3(1.85, 4.60, 0.16), Vector3.ZERO, 1.0, 16 + 32, true)
		Lib.add_box(frieze, Vector3(sx, floor_y + 6.02, fz + 0.08), Vector3(2.15, 0.42, 0.92), Vector3.ZERO, 0.50)
	Lib.add_box(rose, Vector3(0.0, floor_y + 8.20, fz), Vector3(3.10, 3.10, 0.22), Vector3.ZERO, 1.0, 16 + 32, true)

	# Soaring Front Square Gothic Bell Tower & Dark Slate Spire (Reaches ~24.8m!)
	var tw_z := fz - 1.55
	var tw_w := 5.80
	Lib.add_box(wall_w, Vector3(0.0, floor_y + 13.8, tw_z), Vector3(tw_w, 8.80, 5.40), Vector3.ZERO, 0.34)
	Lib.add_box(frieze, Vector3(0.0, floor_y + 18.35, tw_z), Vector3(tw_w + 0.55, 0.65, 5.95), Vector3.ZERO, 0.44)
	# Belfry dark recessed arch openings on all 4 sides of tower
	Lib.add_box(wall_dk, Vector3(0.0, floor_y + 15.8, tw_z + 2.74), Vector3(2.20, 2.50, 0.18), Vector3.ZERO, 0.55)
	Lib.add_box(wall_dk, Vector3(0.0, floor_y + 15.8, tw_z - 2.74), Vector3(2.20, 2.50, 0.18), Vector3.ZERO, 0.55)
	# Steep dark-slate Gothic church spire + weathered iron finial cross
	Lib.add_pyramid_spire(roof, Vector3(0.0, floor_y + 18.65, tw_z), tw_w - 0.35, 5.10, 6.40, 2.2)
	Lib.add_box(wall_dk, Vector3(0.0, floor_y + 25.45, tw_z), Vector3(0.16, 1.35, 0.16), Vector3.ZERO, 0.80)
	Lib.add_box(wall_dk, Vector3(0.0, floor_y + 25.68, tw_z), Vector3(0.76, 0.15, 0.15), Vector3.ZERO, 0.80)
	# 4 Corner Gothic tower pinnacles (front-right pinnacle snapped short for weathered age!)
	var tower_pins := [
		[-2.80, tw_z + 2.65, 2.45],
		[ 2.80, tw_z + 2.65, 1.10], # Broken pinnacle!
		[-2.80, tw_z - 2.65, 2.35],
		[ 2.80, tw_z - 2.65, 2.25],
	]
	for tp: Array in tower_pins:
		Lib.add_box(wall_m, Vector3(float(tp[0]), floor_y + 18.65 + float(tp[2]) * 0.45, float(tp[1])), Vector3(0.66, float(tp[2]) * 0.90, 0.66), Vector3.ZERO, 0.52)
		if float(tp[2]) > 1.8:
			Lib.add_pyramid_spire(wall_dk, Vector3(float(tp[0]), floor_y + 18.65 + float(tp[2]) * 0.90, float(tp[1])), 0.62, 0.62, 1.35, 1.0)

	# =========================================================================
	# 3. OUTER AISLE WALLS, STEPPED GOTHIC BUTTRESSES, PINNACLES & BREACHES
	# =========================================================================
	var bay_zs := [9.2, 4.6, 0.0, -4.6, -9.2]
	for side_idx in range(2):
		var sx := -half_w if side_idx == 0 else half_w
		var wall_x := sx + (0.48 if side_idx == 0 else -0.48)
		var out_sign := -1.0 if side_idx == 0 else 1.0
		# Exterior stepped buttresses + spire pinnacles between every bay (matching Ref Images 7–9!)
		var butt_zs := [13.2, 7.0, 2.3, -2.3, -7.0, -13.2]
		for bi in range(butt_zs.size()):
			var bz: float = float(butt_zs[bi])
			var is_broken_b := (side_idx == 1 and bi == 2) # Broken buttress next to collapsed roof!
			var bh := 4.40 if is_broken_b else 7.40
			Lib.add_box(wall_dk, Vector3(sx + out_sign * 0.55, floor_y + bh * 0.5, bz), Vector3(1.22, bh, 1.10), Vector3.ZERO, 0.40, 63 - 8)
			if not is_broken_b:
				var pin_h := 2.85 if (bi % 2 == 0) else 2.15
				Lib.add_box(wall_m, Vector3(sx + out_sign * 0.48, floor_y + bh + pin_h * 0.42, bz), Vector3(0.68, pin_h * 0.84, 0.68), Vector3.ZERO, 0.50)
				Lib.add_pyramid_spire(wall_dk, Vector3(sx + out_sign * 0.48, floor_y + bh + pin_h * 0.84, bz), 0.64, 0.64, 1.65, 1.2)

		# Side aisle wall bays with tall gothic stained-glass lancets (breached wall on right mid bay!)
		for bi in range(bay_zs.size()):
			var bz: float = float(bay_zs[bi])
			if side_idx == 1 and bi == 1:
				# Collapsed cracked wall breach on right nave flank (weathered decay!)
				Lib.add_box(wall_m, Vector3(wall_x, floor_y + 0.85, bz), Vector3(0.92, 1.70, 4.40), Vector3.ZERO, 0.44, 63 - 8)
				Lib.add_box(wall_m, Vector3(wall_x, floor_y + 2.15, bz + 1.45), Vector3(0.88, 1.45, 1.35), Vector3(0.06, 0.0, -0.05), 0.46)
				continue
			# Lower wainscot wall + upper lintel framing stained-glass lancet
			Lib.add_box(wall_w, Vector3(wall_x, floor_y + 0.72, bz), Vector3(0.92, 1.44, 4.50), Vector3.ZERO, 0.42, 63 - 8)
			Lib.add_box(wall_w, Vector3(wall_x, floor_y + 6.45, bz), Vector3(0.92, 1.65, 4.50), Vector3.ZERO, 0.42)
			Lib.add_box(wall_m, Vector3(wall_x, floor_y + 3.55, bz - 1.55), Vector3(0.92, 4.30, 1.30), Vector3.ZERO, 0.42)
			Lib.add_box(wall_m, Vector3(wall_x, floor_y + 3.55, bz + 1.55), Vector3(0.92, 4.30, 1.30), Vector3.ZERO, 0.42)
			# Stained glass pane (leave 1 bay shattered open on left for natural decay!)
			if not (side_idx == 0 and bi == 2):
				Lib.add_box(glass, Vector3(wall_x, floor_y + 3.55, bz), Vector3(0.16, 4.15, 1.85), Vector3.ZERO, 1.0, 1 + 2, true)

	# =========================================================================
	# 4. REAR APSE SANCTUARY (-Z): 3 STAINED-GLASS LANCETS + HIGH ROSE WINDOW
	#    (Matching Iconic Interior Hero Shot Ref Images 1, 2, 4!)
	# =========================================================================
	var rz := -half_d + 0.55
	Lib.add_box(wall_w, Vector3(0.0, floor_y + 1.10, rz), Vector3(half_w * 2.0, 2.20, 1.10), Vector3.ZERO, 0.38, 63 - 8)
	# Vertical masonry piers framing the 3 grand rear stained-glass lancets
	for px: float in [-7.65, -3.95, -1.60, 1.60, 3.95, 7.65]:
		var pw := 2.20 if absf(px) > 6.0 else 0.78
		Lib.add_box(wall_w, Vector3(px, floor_y + 5.75, rz), Vector3(pw, 7.50, 1.10), Vector3.ZERO, 0.40)
	# Upper rear gothic gable wall housing the circular Rose Window
	Lib.add_box(wall_m, Vector3(-4.20, floor_y + 10.6, rz), Vector3(5.40, 3.40, 1.06), Vector3.ZERO, 0.38)
	Lib.add_box(wall_m, Vector3( 4.20, floor_y + 10.6, rz), Vector3(5.40, 3.40, 1.06), Vector3.ZERO, 0.38)
	Lib.add_box(wall_dk, Vector3(0.0, floor_y + 12.6, rz), Vector3(6.20, 1.45, 1.12), Vector3.ZERO, 0.40)
	# 3 Tall Stained Glass Lancets (center taller!) + Iconic Circular Rose Window above
	Lib.add_box(glass, Vector3( 0.00, floor_y + 5.55, rz), Vector3(2.45, 6.90, 0.18), Vector3.ZERO, 1.0, 16 + 32, true)
	Lib.add_box(glass, Vector3(-2.78, floor_y + 4.95, rz), Vector3(1.62, 5.70, 0.18), Vector3.ZERO, 1.0, 16 + 32, true)
	Lib.add_box(glass, Vector3( 2.78, floor_y + 4.95, rz), Vector3(1.62, 5.70, 0.18), Vector3.ZERO, 1.0, 16 + 32, true)
	Lib.add_box(rose,  Vector3( 0.00, floor_y + 10.35, rz), Vector3(3.60, 3.60, 0.22), Vector3.ZERO, 1.0, 16 + 32, true)

	# =========================================================================
	# 5. MASSIVE CHUNKY RINGED NAVE COLUMNS, GOTHIC ARCADES & PARTIALLY COLLAPSED VAULT ROOF
	#    (Matching Ref Images 1, 2, 3, 4 — thick PS1/N64 pillar radii r = 0.48m!)
	# =========================================================================
	var col_zs := [9.2, 4.6, 0.0, -4.6, -9.2]
	var col_x := 4.45
	for side_idx in range(2):
		var cx := -col_x if side_idx == 0 else col_x
		for ci in range(col_zs.size()):
			var cz: float = float(col_zs[ci])
			var is_broken_col := (side_idx == 1 and ci == 1) # Snapped/half-collapsed column under roof breach!
			var ch := 3.45 if is_broken_col else 6.10
			# Stepped circular/octagonal plinth base
			Lib.add_box(pale, Vector3(cx, floor_y + 0.24, cz), Vector3(1.42, 0.48, 1.42), Vector3.ZERO, 0.50, 63 - 8)
			# Chunky ringed stone drum column shaft (r = 0.48m!)
			Lib.add_cylinder(pale, pale, Vector3(cx, floor_y + 0.48, cz), Vector3(cx, floor_y + ch, cz), 0.48, 0.44, 8, false, true)
			if not is_broken_col:
				# Multi-tier Gothic flared stone capital (matching Ref Image 3!)
				Lib.add_cylinder(frieze, frieze, Vector3(cx, floor_y + ch, cz), Vector3(cx, floor_y + ch + 0.65, cz), 0.46, 0.72, 8, false, true)
				Lib.add_box(pale, Vector3(cx, floor_y + ch + 0.78, cz), Vector3(1.48, 0.26, 1.48), Vector3.ZERO, 0.52)
				# Pointed longitudinal arcade arch ribs connecting adjacent columns
				if ci < col_zs.size() - 1 and not (side_idx == 1 and ci == 0):
					var nz: float = float(col_zs[ci + 1])
					var mid_z := (cz + nz) * 0.5
					Lib.add_beam(pale, Vector3(cx, floor_y + ch + 0.84, cz), Vector3(cx, floor_y + 8.95, mid_z), 0.46, 0.52, true, true)
					Lib.add_beam(pale, Vector3(cx, floor_y + ch + 0.84, nz), Vector3(cx, floor_y + 8.95, mid_z), 0.46, 0.52, true, true)
				# Overhead transverse pointed vault arch ribs spanning across central nave!
				if side_idx == 0 and not (ci == 1):
					Lib.add_beam(pale, Vector3(-col_x, floor_y + 6.90, cz), Vector3(0.0, floor_y + 11.45, cz), 0.46, 0.52, true, true)
					Lib.add_beam(pale, Vector3( col_x, floor_y + 6.90, cz), Vector3(0.0, floor_y + 11.45, cz), 0.46, 0.52, true, true)

	# Upper Clerestory Walls + Vaulted Brick Ceiling & Steep Slate Exterior Roof
	# Leave a dramatic COLLAPSED ROOF BREACH over mid-right bay (z = +1.5 .. +7.2) so sunlight pours in!
	var roof_sections := [
		[-13.6, -6.4, true,  true],  # Sanctuary Apse roof intact (both sides!)
		[ -6.4,  0.8, true,  true],  # Mid-rear nave roof intact
		[  0.8,  7.6, true,  false], # Mid-front: LEFT intact, RIGHT COLLAPSED OPEN TO SKY!
		[  7.6, 13.4, true,  true],  # Front entrance nave roof intact beneath tower
	]
	for sec: Array in roof_sections:
		var z0: float = float(sec[0]); var z1: float = float(sec[1])
		var zm := (z0 + z1) * 0.5; var zl := z1 - z0
		var has_l: bool = bool(sec[2]); var has_r: bool = bool(sec[3])
		if has_l:
			# Left pitched nave roof + underside brick vault + left aisle lean-to roof
			Lib.add_box(roof,  Vector3(-2.85, floor_y + 10.65, zm), Vector3(6.65, 0.45, zl + 0.15), Vector3(0.0, 0.0,  0.64), 0.34)
			Lib.add_box(vault, Vector3(-2.65, floor_y + 10.22, zm), Vector3(6.20, 0.32, zl), Vector3(0.0, 0.0,  0.64), 0.38)
			Lib.add_box(roof,  Vector3(-6.75, floor_y +  7.55, zm), Vector3(4.95, 0.38, zl + 0.10), Vector3(0.0, 0.0,  0.28), 0.36)
		if has_r:
			Lib.add_box(roof,  Vector3( 2.85, floor_y + 10.65, zm), Vector3(6.65, 0.45, zl + 0.15), Vector3(0.0, 0.0, -0.64), 0.34)
			Lib.add_box(vault, Vector3( 2.65, floor_y + 10.22, zm), Vector3(6.20, 0.32, zl), Vector3(0.0, 0.0, -0.64), 0.38)
			Lib.add_box(roof,  Vector3( 6.75, floor_y +  7.55, zm), Vector3(4.95, 0.38, zl + 0.10), Vector3(0.0, 0.0, -0.28), 0.36)
		else:
			# Broken jagged roof timber rafters jutting into the collapsed opening!
			Lib.add_beam(cof_wd, Vector3(0.15, floor_y + 12.15, 2.2), Vector3(2.85, floor_y + 10.15, 2.4), 0.24, 0.24, true, true)
			Lib.add_beam(cof_wd, Vector3(0.15, floor_y + 12.15, 5.4), Vector3(3.40, floor_y +  9.75, 5.1), 0.24, 0.24, true, true)

	# =========================================================================
	# 6. RAISED SANCTUARY ALTAR DAIS (SLOPED STAIRS!) & HIGH ALTAR FOR SWORD
	# =========================================================================
	var dais_y := floor_y + 0.62 # 1.18m
	Lib.add_box(wall_dk, Vector3(0.0, (floor_y + dais_y) * 0.5, -10.55), Vector3(11.4, 0.62, 5.20), Vector3.ZERO, 0.42, 63 - 4 - 8)
	Lib.add_box(carpet, Vector3(0.0, dais_y - 0.04, -10.55), Vector3(11.2, 0.08, 5.05), Vector3.ZERO, 0.50, 4)
	# Smooth sloped red-carpeted sanctuary dais steps (Sloped-Stair Rule compliant!)
	Lib.add_sloped_stair(stair_red, wall_dk, Vector3(0.0, floor_y, -6.75), Vector3(0.0, dais_y, -7.95), 5.6, floor_y - 0.15, 4.0)

	# Carved Cracked High Stone Altar at (-10.80) — Ancient Steel Sword rests atop y = 2.12m!
	Lib.add_box(wall_dk, Vector3(0.0, dais_y + 0.14, -10.80), Vector3(3.30, 0.28, 1.55), Vector3.ZERO, 0.50, 63 - 8)
	Lib.add_box(altar,   Vector3(0.0, dais_y + 0.60, -10.80), Vector3(2.65, 0.66, 1.15), Vector3.ZERO, 1.0, 63 - 8, true)
	Lib.add_box(pale,    Vector3(0.0, dais_y + 0.94, -10.80), Vector3(2.95, 0.14, 1.32), Vector3.ZERO, 0.55)

	# =========================================================================
	# 7. WEATHERED DECAY INSIDE NAVE: BROKEN PEWS, FALLEN CANDELABRAS, RUBBLE & VINES
	#    (Central 2.8m walkway strictly clear for snag-free movement & Wraith combat!)
	# =========================================================================
	var pew_rows := [7.8, 5.6, 3.4, 1.2, -1.0, -3.2]
	for ri in range(pew_rows.size()):
		var pz: float = float(pew_rows[ri])
		for side: float in [-1.0, 1.0]:
			var px := side * 2.85
			if side > 0.0 and ri == 1:
				# Snapped & overturned pew crushed beneath collapsed roof breach!
				_add_pew(pew_wd, cof_wd, Vector3(px + 0.35, floor_y + 0.34, pz + 0.25), Vector3(0.55, 0.42, 0.85), 1.65)
				continue
			if side < 0.0 and ri == 3:
				# Askew broken pew shifted off-axis
				_add_pew(pew_wd, cof_wd, Vector3(px - 0.18, floor_y, pz - 0.12), Vector3(0.0, -0.24, 0.06), 2.15)
				continue
			if side > 0.0 and ri == 2:
				# Splintered half-pew leaving shattered plank debris
				Lib.add_box(pew_wd, Vector3(px + 0.45, floor_y + 0.08, pz), Vector3(1.55, 0.12, 0.34), Vector3(0.05, 0.38, 0.12), 0.72)
				Lib.add_box(cof_wd, Vector3(px - 0.35, floor_y + 0.08, pz + 0.38), Vector3(1.20, 0.12, 0.28), Vector3(-0.04, -0.52, 0.06), 0.72)
				continue
			# Standing weathered pew (slightly irregular yaw for aged natural feel!)
			var jitter_yaw := sin(float(ri) * 2.3 + side) * 0.045
			_add_pew(pew_wd, cof_wd, Vector3(px, floor_y, pz), Vector3(0.0, jitter_yaw, 0.0), 2.35)

	# Standing & Toppled Ornate Chunky Brass Candelabras along inner nave columns!
	for ci in range(4):
		var cz: float = float(col_zs[ci])
		# Left aisle candelabras: 3 standing, 1 fallen
		if ci == 2:
			_add_candelabra(brass, pale, Vector3(-3.35, floor_y, cz + 0.85), true, 0.65)
		else:
			_add_candelabra(brass, pale, Vector3(-3.55, floor_y, cz), false, 0.0)
		# Right aisle candelabras: 2 standing, 2 toppled sideways under roof collapse
		if ci == 1 or ci == 2:
			_add_candelabra(brass, pale, Vector3(3.30, floor_y, cz - 0.65), true, -0.85 + float(ci) * 0.4)
		else:
			_add_candelabra(brass, pale, Vector3(3.55, floor_y, cz), false, 0.0)

	# Fallen Stone Masonry Rubble & Broken Column Drum pooled under collapsed roof & breached wall!
	var rubble_specs := [
		[Vector3( 4.15, floor_y + 0.42,  4.10), Vector3(1.15, 0.86, 1.05), Vector3(0.22, 0.48, 0.34)],
		[Vector3( 5.65, floor_y + 0.34,  5.25), Vector3(1.30, 0.68, 0.92), Vector3(-0.18, 0.72, 0.24)],
		[Vector3( 2.85, floor_y + 0.24,  4.90), Vector3(0.82, 0.48, 0.76), Vector3(0.14, 1.12, -0.20)],
		[Vector3( 6.80, floor_y + 0.40,  3.60), Vector3(1.40, 0.82, 1.15), Vector3(0.12, -0.45, 0.28)],
		[Vector3(-5.80, floor_y + 0.26,  0.40), Vector3(0.95, 0.52, 0.84), Vector3(0.16, 0.62, -0.18)],
		[Vector3( 3.10, floor_y + 0.20, -2.20), Vector3(0.76, 0.40, 0.68), Vector3(-0.10, 0.90, 0.14)],
		[Vector3(-2.60, floor_y + 0.18,  9.85), Vector3(0.74, 0.36, 0.64), Vector3(0.12, -0.35, 0.10)],
	]
	for rb: Array in rubble_specs:
		Lib.add_box(wall_m, rb[0] as Vector3, rb[1] as Vector3, rb[2] as Vector3, 0.55)
	# Snapped column drum lying across right aisle
	Lib.add_cylinder(pale, pale, Vector3(4.55, floor_y + 0.46, 2.85), Vector3(6.25, floor_y + 0.46, 3.65), 0.45, 0.44, 7, true, true)

	# Creeping Overgrown Ivy / Vines climbing exterior facade, buttresses, roof breach & inner arches!
	var vine_strips := [
		# Front facade vines flanking open archway
		[Vector3(-3.05, floor_y + 3.2, fz + 0.62), Vector3(1.15, 5.8, 0.12), Vector3(0.0, 0.0, 0.08)],
		[Vector3( 3.15, floor_y + 4.4, fz + 0.62), Vector3(1.25, 6.4, 0.12), Vector3(0.0, 0.0, -0.06)],
		# Hanging vines draping down through the collapsed mid-right roof breach!
		[Vector3( 1.85, floor_y + 7.8, 4.4), Vector3(0.65, 5.2, 0.14), Vector3(0.08, 0.35, 0.05)],
		[Vector3( 3.60, floor_y + 6.4, 2.8), Vector3(0.72, 4.8, 0.14), Vector3(-0.06, -0.25, 0.08)],
		[Vector3( 4.45, floor_y + 2.6, 4.6), Vector3(1.10, 3.6, 1.05), Vector3(0.0, 0.2, 0.0)],
		# Exterior wall & rear apse creeping ivy
		[Vector3(-half_w - 0.14, floor_y + 3.8, -1.8), Vector3(0.16, 6.2, 2.10), Vector3(0.0, 0.0, 0.0)],
		[Vector3( half_w + 0.14, floor_y + 3.1, -6.2), Vector3(0.16, 5.6, 2.20), Vector3(0.0, 0.0, 0.0)],
		[Vector3(-4.20, floor_y + 5.2, rz + 0.60), Vector3(1.15, 6.8, 0.14), Vector3(0.0, 0.0, 0.06)],
	]
	for vn: Array in vine_strips:
		Lib.add_box(vines, vn[0] as Vector3, vn[1] as Vector3, vn[2] as Vector3, 0.65)


static func _add_pew(st_seat: SurfaceTool, st_leg: SurfaceTool, base_pos: Vector3, rot_euler: Vector3, width: float) -> void:
	var b := Basis.from_euler(rot_euler)
	# Seat plank, tall wooden backrest, and 2 chunky solid end legs
	Lib.add_box(st_seat, base_pos + b * Vector3(0.0, 0.46, 0.0), Vector3(width, 0.11, 0.46), rot_euler, 0.72)
	Lib.add_box(st_seat, base_pos + b * Vector3(0.0, 0.86, 0.20), Vector3(width, 0.56, 0.11), rot_euler, 0.72)
	for lx: float in [-width * 0.42, width * 0.42]:
		Lib.add_box(st_leg, base_pos + b * Vector3(lx, 0.48, 0.04), Vector3(0.14, 0.96, 0.48), rot_euler, 0.72, 63 - 8)


static func _add_candelabra(st_brass: SurfaceTool, st_wax: SurfaceTool, pos: Vector3, fallen: bool, yaw: float) -> void:
	if not fallen:
		# Standing chunky brass 3-branch Gothic candelabra (height 1.78m)
		Lib.add_cylinder(st_brass, st_brass, pos, pos + Vector3(0, 0.24, 0), 0.28, 0.14, 6, false, true)
		Lib.add_cylinder(st_brass, st_brass, pos + Vector3(0, 0.24, 0), pos + Vector3(0, 1.56, 0), 0.075, 0.062, 6, false, true)
		Lib.add_beam(st_brass, pos + Vector3(-0.38, 1.58, 0), pos + Vector3(0.38, 1.58, 0), 0.095, 0.095, true, true)
		for cx: float in [-0.34, 0.0, 0.34]:
			Lib.add_cylinder(st_wax, st_wax, pos + Vector3(cx, 1.62, 0), pos + Vector3(cx, 1.84, 0), 0.056, 0.055, 5, false, true)
	else:
		var dir := Vector3(cos(yaw), 0.0, sin(yaw))
		var side := Vector3(-dir.z, 0.0, dir.x)
		var b0 := pos + Vector3(0.0, 0.14, 0.0)
		var tip := b0 + dir * 1.48
		Lib.add_cylinder(st_brass, st_brass, b0 - dir * 0.22, b0, 0.26, 0.14, 6, true, true)
		Lib.add_cylinder(st_brass, st_brass, b0, tip, 0.072, 0.062, 6, false, true)
		Lib.add_beam(st_brass, tip - side * 0.36, tip + side * 0.36, 0.095, 0.095, true, true)
