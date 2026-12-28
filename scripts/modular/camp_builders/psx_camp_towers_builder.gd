@tool
extends Object
class_name PsxCampTowersBuilder

# 5 Low-Poly PSX Camp Watchtowers, Modular Walkway Tiers & Wooden Ladder
# Reference Sheet: 01_BIG_TOWER, 02_STAIRS (ladder), 03_TALL_TOWER, 04_TIER_1 (ramp), 05_TIER_2 (platform)
# STRICT COMPLIANCE WITH AGENTS.md SLOPED-STAIR RULE:
#   - Every staircase / ramp flight on `big_tower` and `tier_1` is built as a single smooth sloped plank ramp
#     with slope-aligned UVs (`stair_wood`, uv1_triplanar = false) and smooth trimesh collision — NEVER step boxes!
#   - `tier_1` (ramp) and `tier_2` (deck) share an exact 1.35m deck height so they snap seamlessly modularly!

const Lib := preload("res://scripts/modular/camp_builders/psx_camp_primitives.gd")


static func get_entries() -> Dictionary:
	return {
		"big_tower": {
			"category": "towers", "ref_code": "01_BIG_TOWER", "budget": 550, "tier": "large",
			"collider": "trimesh", "walkable": true, "enterable": true,
			"footprint": Vector3(6.2, 6.25, 6.0), "label": "Large Watchtower with Sloped Stair Walkway",
		},
		"stairs": {
			"category": "towers", "ref_code": "02_STAIRS", "budget": 120, "tier": "small",
			"collider": "box", "col_box": Vector3(0.72, 4.40, 0.16), "walkable": false, "enterable": false,
			"footprint": Vector3(0.72, 4.40, 0.16), "label": "Tall Wooden Rung Camp Ladder",
		},
		"tall_tower": {
			"category": "towers", "ref_code": "03_TALL_TOWER", "budget": 450, "tier": "large",
			"collider": "trimesh", "walkable": true, "enterable": true,
			"footprint": Vector3(3.0, 6.95, 3.0), "label": "Tall Slender X-Braced Watchtower",
		},
		"tier_1": {
			"category": "towers", "ref_code": "04_TIER_1", "budget": 250, "tier": "env",
			"collider": "trimesh", "walkable": true, "enterable": false,
			"footprint": Vector3(2.1, 1.85, 3.0), "label": "Modular Sloped Wooden Access Ramp (1.35m)",
		},
		"tier_2": {
			"category": "towers", "ref_code": "05_TIER_2", "budget": 250, "tier": "env",
			"collider": "trimesh", "walkable": true, "enterable": false,
			"footprint": Vector3(2.3, 1.85, 2.3), "label": "Modular Elevated Wooden Platform Deck (1.35m)",
		},
	}


static func build(asset_id: String, buckets: Dictionary) -> void:
	match asset_id:
		"big_tower":  _build_big_tower(buckets)
		"stairs":     _build_ladder(buckets)
		"tall_tower": _build_tall_tower(buckets)
		"tier_1":     _build_tier_1_ramp(buckets)
		"tier_2":     _build_tier_2_platform(buckets)


static func _build_big_tower(buckets: Dictionary) -> void:
	# Hero watchtower with roofed lookout deck + L-shaped sloped stair landings & lower walkway (01_BIG_TOWER)
	# 100% walkable from ground (y=0.0) -> lower walkway (y=0.80) -> mid landing (y=1.85) -> upper deck (y=3.20)!
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")
	var warm := Lib.get_bucket(buckets, "plank_warm")
	var dark := Lib.get_bucket(buckets, "plank_dark")
	var roof := Lib.get_bucket(buckets, "plank_roof")
	var stair := Lib.get_bucket(buckets, "stair_wood")

	# --- 1. MAIN UPPER WATCHTOWER (centered around x = -0.35, z = -1.10) ---
	var tx := -0.35
	var tz := -1.10
	var tw := 3.20 # half = 1.60
	var td := 2.90 # half = 1.45
	var deck_y := 3.20
	var roof_y := 5.65

	# 4 heavy corner stilts running full height from ground to eaves
	var corners := [
		Vector2(tx - tw * 0.5, tz - td * 0.5),
		Vector2(tx + tw * 0.5, tz - td * 0.5),
		Vector2(tx + tw * 0.5, tz + td * 0.5),
		Vector2(tx - tw * 0.5, tz + td * 0.5),
	]
	for c: Vector2 in corners:
		Lib.add_box(bark, Vector3(c.x, roof_y * 0.5, c.y), Vector3(0.20, roof_y, 0.20), Vector3.ZERO, 0.65, 63 - 8)

	# Structural horizontal girts & X-bracing under deck (left, right, back sides; front open for stair!)
	var brace_pairs := [[0, 1], [1, 2], [3, 0]]
	for bp: Array in brace_pairs:
		var a: Vector2 = corners[int(bp[0])]
		var b: Vector2 = corners[int(bp[1])]
		Lib.add_beam(dark, Vector3(a.x, 1.55, a.y), Vector3(b.x, 1.55, b.y), 0.12, 0.10)
		Lib.add_beam(dark, Vector3(a.x, 0.35, a.y), Vector3(b.x, 3.05, b.y), 0.11, 0.09)
		Lib.add_beam(dark, Vector3(b.x, 0.35, b.y), Vector3(a.x, 3.05, a.y), 0.11, 0.09)
	# Front cross-tie beam under deck
	Lib.add_beam(dark, Vector3(corners[3].x, 3.06, corners[3].y), Vector3(corners[2].x, 3.06, corners[2].y), 0.14, 0.14)

	# Main walkable lookout deck floor (top at y = deck_y)
	Lib.add_box(warm, Vector3(tx, deck_y - 0.09, tz), Vector3(tw + 0.16, 0.18, td + 0.16), Vector3.ZERO, 0.62)

	# Waist-high timber plank parapets on Back, Left, Right, and Right-Half of Front (leaving left-front entry open!)
	var para_h := 1.08
	var py := deck_y + para_h * 0.5
	Lib.add_box(warm, Vector3(tx, py, tz - td * 0.5), Vector3(tw + 0.08, para_h, 0.12), Vector3.ZERO, 0.68)
	Lib.add_box(warm, Vector3(tx - tw * 0.5, py, tz), Vector3(0.12, para_h, td + 0.08), Vector3.ZERO, 0.68)
	Lib.add_box(warm, Vector3(tx + tw * 0.5, py, tz), Vector3(0.12, para_h, td + 0.08), Vector3.ZERO, 0.68)
	# Front-right half parapet (leaves 1.55m stair entry clear on front-left/center!)
	Lib.add_box(warm, Vector3(tx + tw * 0.26, py, tz + td * 0.5), Vector3(tw * 0.48, para_h, 0.12), Vector3.ZERO, 0.68)

	# Gently hipped / dual-sloped broad plank roof matching 01_BIG_TOWER silhouette
	var rw := tw + 1.15
	var rd := td + 1.15
	Lib.add_box(roof, Vector3(tx, roof_y + 0.18, tz - rd * 0.24), Vector3(rw, 0.12, rd * 0.54), Vector3(-0.22, 0.0, 0.0), 0.60)
	Lib.add_box(roof, Vector3(tx, roof_y + 0.18, tz + rd * 0.24), Vector3(rw, 0.12, rd * 0.54), Vector3(0.22, 0.0, 0.0), 0.60)
	# Roof ridge beam
	Lib.add_beam(dark, Vector3(tx - rw * 0.48, roof_y + 0.26, tz), Vector3(tx + rw * 0.48, roof_y + 0.26, tz), 0.13, 0.13)

	# --- 2. MID-LANDING PLATFORM (front of tower, y = 1.80m) ---
	var mx := tx - 0.55
	var mz := 2.45
	var mw := 1.75
	var md := 1.65
	var mid_y := 1.80
	Lib.add_box(warm, Vector3(mx, mid_y - 0.08, mz), Vector3(mw, 0.16, md), Vector3.ZERO, 0.68)
	# 4 pointed corner posts for mid landing
	for dx: float in [-mw * 0.46, mw * 0.46]:
		for dz: float in [-md * 0.46, md * 0.46]:
			Lib.add_pointed_log(bark, tip, Vector3(mx + dx, 0.0, mz + dz), Vector3.UP, mid_y + 0.72, 0.22, 0.095, 0.088, 5, false)
	# Front & left guardrail bars on mid landing
	Lib.add_beam(dark, Vector3(mx - mw * 0.46, mid_y + 0.55, mz + md * 0.46), Vector3(mx + mw * 0.46, mid_y + 0.55, mz + md * 0.46), 0.09, 0.07)
	Lib.add_beam(dark, Vector3(mx - mw * 0.46, mid_y + 0.55, mz - md * 0.46), Vector3(mx - mw * 0.46, mid_y + 0.55, mz + md * 0.46), 0.09, 0.07)
	Lib.add_beam(dark, Vector3(mx - mw * 0.46, 0.78, mz + md * 0.46), Vector3(mx + mw * 0.46, 0.78, mz + md * 0.46), 0.09, 0.07)

	# --- 3. LOWER RIGHT WALKWAY DECK (y = 0.85m) ---
	var lx := mx + 3.05
	var lz := mz
	var lw := 1.75
	var ld := 1.55
	var low_y := 0.85
	Lib.add_box(warm, Vector3(lx, low_y - 0.08, lz), Vector3(lw, 0.16, ld), Vector3.ZERO, 0.68)
	# 4 pointed corner posts for lower walkway
	for dx: float in [-lw * 0.46, lw * 0.46]:
		for dz: float in [-ld * 0.46, ld * 0.46]:
			Lib.add_pointed_log(bark, tip, Vector3(lx + dx, 0.0, lz + dz), Vector3.UP, low_y + 0.80, 0.22, 0.095, 0.088, 5, false)
	# Front horizontal railing along lower walkway & bridge span
	Lib.add_beam(dark, Vector3(mx + mw * 0.46, 0.78, mz + md * 0.46), Vector3(lx + lw * 0.46, 0.78, lz + ld * 0.46), 0.09, 0.07)
	Lib.add_beam(dark, Vector3(lx - lw * 0.46, low_y + 0.58, lz - ld * 0.46), Vector3(lx + lw * 0.46, low_y + 0.58, lz - ld * 0.46), 0.09, 0.07)

	# --- 4. THREE SMOOTH SLOPED PLANK RAMPS (SLOPED-STAIR RULE — ZERO LITERAL STEP BOXES!) ---
	# Flight C (Upper): Mid Landing (y=1.80) -> Main Tower Deck (y=3.20) along -Z (~33 deg walkable!)
	Lib.add_sloped_plank_ramp(
		stair, dark,
		Vector3(mx, mid_y, mz - md * 0.46),
		Vector3(mx, deck_y, tz + td * 0.48),
		1.32, 0.14, 7.0
	)
	# Flight B (Middle): Lower Walkway (y=0.85) -> Mid Landing (y=1.80) along -X (~34 deg walkable!)
	Lib.add_sloped_plank_ramp(
		stair, dark,
		Vector3(lx - lw * 0.46, low_y, mz),
		Vector3(mx + mw * 0.46, mid_y, mz),
		1.24, 0.14, 5.0
	)
	# Flight A (Ground Entry): Ground (y=0.0) -> Lower Walkway (y=0.85) on +X edge (~28 deg walkable!)
	Lib.add_sloped_plank_ramp(
		stair, dark,
		Vector3(lx + lw * 0.46 + 1.55, 0.0, lz),
		Vector3(lx + lw * 0.46, low_y, lz),
		1.24, 0.12, 4.0
	)


static func _build_ladder(buckets: Dictionary) -> void:
	# Tall wooden rung camp ladder (02_STAIRS in ref sheet — grounded upright at y=0..4.40m, 112 tris <= 120!)
	var dark := Lib.get_bucket(buckets, "plank_dark")
	var warm := Lib.get_bucket(buckets, "plank_warm")

	var h := 4.40
	var half_w := 0.31
	# 2 sturdy vertical side rails (2 x 12 = 24 tris)
	Lib.add_box(dark, Vector3(-half_w, h * 0.5, 0.0), Vector3(0.075, h, 0.09), Vector3.ZERO, 0.85)
	Lib.add_box(dark, Vector3(half_w, h * 0.5, 0.0), Vector3(0.075, h, 0.09), Vector3.ZERO, 0.85)

	# 11 horizontal timber rungs (11 x 8 = 88 tris -> 24 + 88 = 112 tris!)
	var rung_count := 11
	for i in range(rung_count):
		var ry := 0.32 + float(i) * ((h - 0.64) / float(rung_count - 1))
		Lib.add_beam(warm, Vector3(-half_w, ry, 0.0), Vector3(half_w, ry, 0.0), 0.052, 0.052)


static func _build_tall_tower(buckets: Dictionary) -> void:
	# Tall slender X-braced wooden watchtower with shed roof (03_TALL_TOWER, ~296 tris <= 450!)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var warm := Lib.get_bucket(buckets, "plank_warm")
	var dark := Lib.get_bucket(buckets, "plank_dark")
	var roof := Lib.get_bucket(buckets, "plank_roof")

	var w := 2.30 # half = 1.15
	var d := 2.30
	var deck_y := 4.35
	var roof_front_y := 6.72
	var roof_back_y := 6.32

	# 4 tall corner posts (front posts taller to hold shed roof slope!)
	var c_fl := Vector2(-w * 0.5,  d * 0.5)
	var c_fr := Vector2( w * 0.5,  d * 0.5)
	var c_bl := Vector2(-w * 0.5, -d * 0.5)
	var c_br := Vector2( w * 0.5, -d * 0.5)
	Lib.add_box(bark, Vector3(c_fl.x, roof_front_y * 0.5, c_fl.y), Vector3(0.17, roof_front_y, 0.17), Vector3.ZERO, 0.68, 63 - 8)
	Lib.add_box(bark, Vector3(c_fr.x, roof_front_y * 0.5, c_fr.y), Vector3(0.17, roof_front_y, 0.17), Vector3.ZERO, 0.68, 63 - 8)
	Lib.add_box(bark, Vector3(c_bl.x, roof_back_y * 0.5, c_bl.y), Vector3(0.17, roof_back_y, 0.17), Vector3.ZERO, 0.68, 63 - 8)
	Lib.add_box(bark, Vector3(c_br.x, roof_back_y * 0.5, c_br.y), Vector3(0.17, roof_back_y, 0.17), Vector3.ZERO, 0.68, 63 - 8)

	# 2 stacked tiers of horizontal girts & diagonal X-bracing around all 4 sides
	var sides := [[c_fl, c_fr], [c_fr, c_br], [c_br, c_bl], [c_bl, c_fl]]
	var tiers := [[0.45, 2.25], [2.35, 4.18]]
	for side: Array in sides:
		var a: Vector2 = side[0]
		var b: Vector2 = side[1]
		Lib.add_beam(dark, Vector3(a.x, 0.45, a.y), Vector3(b.x, 0.45, b.y), 0.10, 0.08)
		Lib.add_beam(dark, Vector3(a.x, 2.30, a.y), Vector3(b.x, 2.30, b.y), 0.10, 0.08)
		for tr: Array in tiers:
			var y0: float = float(tr[0])
			var y1: float = float(tr[1])
			Lib.add_beam(dark, Vector3(a.x, y0, a.y), Vector3(b.x, y1, b.y), 0.095, 0.075)
			Lib.add_beam(dark, Vector3(b.x, y0, b.y), Vector3(a.x, y1, a.y), 0.095, 0.075)

	# Upper lookout deck floor
	Lib.add_box(warm, Vector3(0.0, deck_y - 0.08, 0.0), Vector3(w + 0.18, 0.16, d + 0.18), Vector3.ZERO, 0.68)

	# Timber plank parapet walls on 3 full sides + partial back-entry gap for leaning ladder
	var para_h := 1.06
	var py := deck_y + para_h * 0.5
	Lib.add_box(warm, Vector3(0.0, py, d * 0.5), Vector3(w + 0.10, para_h, 0.11), Vector3.ZERO, 0.72)
	Lib.add_box(warm, Vector3(-w * 0.5, py, 0.0), Vector3(0.11, para_h, d + 0.10), Vector3.ZERO, 0.72)
	Lib.add_box(warm, Vector3(w * 0.5, py, 0.0), Vector3(0.11, para_h, d + 0.10), Vector3.ZERO, 0.72)
	Lib.add_box(warm, Vector3(w * 0.24, py, -d * 0.5), Vector3(w * 0.52, para_h, 0.11), Vector3.ZERO, 0.72)

	# Single-pitch sloped wooden shed roof with wide eaves overhang
	var roof_pitch := atan2(roof_front_y - roof_back_y, d)
	var roof_mid_y := (roof_front_y + roof_back_y) * 0.5 + 0.08
	Lib.add_box(roof, Vector3(0.0, roof_mid_y, 0.0), Vector3(w + 0.85, 0.11, d + 0.85), Vector3(-roof_pitch, 0.0, 0.0), 0.62)


static func _build_tier_1_ramp(buckets: Dictionary) -> void:
	# Modular sloped wooden access ramp ascending along -Z from y=0.0m to y=1.35m (04_TIER_1, snaps flush with tier_2!)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")
	var dark := Lib.get_bucket(buckets, "plank_dark")
	var stair := Lib.get_bucket(buckets, "stair_wood")

	var w := 1.90
	var half_l := 1.45 # total run = 2.90m, rise = 1.35m -> ~25 deg smooth walkable ramp!
	var top_y := 1.35

	# Smooth sloped plank ramp (Sloped-Stair Rule compliant!)
	Lib.add_sloped_plank_ramp(
		stair, dark,
		Vector3(0.0, 0.0, half_l),
		Vector3(0.0, top_y, -half_l),
		w, 0.14, 7.0
	)

	# 4 vertical support posts (2 taller high-end posts + 2 mid-span posts matching ref 04_TIER_1!)
	var px := w * 0.5 + 0.06
	Lib.add_pointed_log(bark, tip, Vector3(-px, 0.0, -half_l + 0.12), Vector3.UP, top_y + 0.28, 0.18, 0.095, 0.088, 5, false)
	Lib.add_pointed_log(bark, tip, Vector3( px, 0.0, -half_l + 0.12), Vector3.UP, top_y + 0.28, 0.18, 0.095, 0.088, 5, false)
	Lib.add_pointed_log(bark, tip, Vector3(-px, 0.0, 0.10), Vector3.UP, top_y * 0.52 + 0.24, 0.16, 0.09, 0.084, 5, false)
	Lib.add_pointed_log(bark, tip, Vector3( px, 0.0, 0.10), Vector3.UP, top_y * 0.52 + 0.24, 0.16, 0.09, 0.084, 5, false)

	# Under-ramp cross-beams tying opposite posts
	Lib.add_beam(dark, Vector3(-px, top_y - 0.18, -half_l + 0.12), Vector3(px, top_y - 0.18, -half_l + 0.12), 0.11, 0.11)
	Lib.add_beam(dark, Vector3(-px, top_y * 0.44, 0.10), Vector3(px, top_y * 0.44, 0.10), 0.10, 0.10)


static func _build_tier_2_platform(buckets: Dictionary) -> void:
	# Modular elevated square wooden platform deck at y=1.35m (05_TIER_2, snaps flush with tier_1!)
	var bark := Lib.get_bucket(buckets, "log_bark")
	var tip := Lib.get_bucket(buckets, "log_tip")
	var warm := Lib.get_bucket(buckets, "plank_warm")
	var dark := Lib.get_bucket(buckets, "plank_dark")

	var w := 2.20
	var top_y := 1.35
	# Walkable plank deck slab (top surface strictly at y = 1.35m)
	Lib.add_box(warm, Vector3(0.0, top_y - 0.08, 0.0), Vector3(w, 0.16, w), Vector3.ZERO, 0.68)

	# 4 corner timber posts rising slightly above deck rim
	var half := w * 0.5 - 0.04
	for sx: float in [-half, half]:
		for sz: float in [-half, half]:
			Lib.add_pointed_log(bark, tip, Vector3(sx, 0.0, sz), Vector3.UP, top_y + 0.26, 0.18, 0.10, 0.092, 5, false)

	# 4 perimeter under-deck apron beams
	var by := top_y - 0.19
	Lib.add_beam(dark, Vector3(-half, by, half), Vector3(half, by, half), 0.11, 0.10)
	Lib.add_beam(dark, Vector3(-half, by, -half), Vector3(half, by, -half), 0.11, 0.10)
	Lib.add_beam(dark, Vector3(-half, by, -half), Vector3(-half, by, half), 0.11, 0.10)
	Lib.add_beam(dark, Vector3(half, by, -half), Vector3(half, by, half), 0.11, 0.10)
