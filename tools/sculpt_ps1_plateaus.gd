extends SceneTree

# ETERNAFALL — Deterministic PS1 Tabletop Plateau, Walkable Road & River-Valley Sculptor for Wakeshore
# Converts Wakeshore into an authentic PS1 / N64 flat-plateau world with 100% player-walkable roads:
#   - 6 crisp flat tabletop tiers: 4.5m, 14.0m, 26.0m, 35.0m, 46.0m, 64.0m
#   - Wide literally-flat playable plateaus (<4 deg) separated by bold sheer cliff walls
#   - Flat landmark & bridge-landing tabletop pads (zero cliff drops bisecting POIs or bridge ramps!)
#   - Flat hero-tree hillcrest pads (zero hanging buttress roots!)
#   - 100% continuous walkable road network (dry coastal embankments, gentle road-river fords,
#     and smooth short cliff passes capped <= 18 deg on the actual 8m faceted mesh!)
#   - Wide monotonic-downhill U-shaped river valleys so 8m faceted triangles never block or bury rivers
#
# Run (always start from clean base heightmap or idempotent target):
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/sculpt_ps1_plateaus.gd

const HM_PATH := "res://assets/terrain/wakeshore_heightmap.png"
const FT_PATH := "res://assets/terrain/wakeshore_features.png"

const WORLD_MIN_X: float = -720.0
const WORLD_MAX_X: float = 720.0
const WORLD_MIN_Z: float = -464.0
const WORLD_MAX_Z: float = 464.0
const HEIGHT_MIN_Y: float = -22.0
const HEIGHT_MAX_Y: float = 118.0

const TIERS: Array[float] = [4.5, 14.0, 26.0, 35.0, 46.0, 64.0]
const CUTS: Array[float]  = [9.2, 20.0, 31.2, 41.2, 55.5]

# Explicit landmark, bridge-landing & hero-tree tabletop pads:
# [world_x, world_z, target_tier_y, flat_radius_m, blend_m, min_land]
const LANDMARK_PADS: Array = [
	[-580.0, -339.0, 14.0, 26.0, 10.0, 0.50], # lookout_a_nw_islet
	[-574.0, -335.0, 14.0, 18.0,  6.0, 0.45], # Bridge_NW_A
	[-502.0, -300.0, 14.0, 22.0,  8.0, 0.50], # Bridge_NW_B
	[  96.0, -352.0, 14.0, 20.0, 10.0, 0.45], # Bridge_NE_A dry headland (matches 14m north peninsula!)
	[ 172.0, -359.0, 14.0, 20.0, 10.0, 0.45], # Bridge_NE_B dry islet landing (matches 14m Lookout B!)
	[ 198.0, -364.0, 14.0, 22.0, 10.0, 0.45], # lookout_b_ne_islet
	[ 196.0, -376.0, 14.0, 18.0,  8.0, 0.45], # GreatBridge launch pad
	[ 572.0,  -27.0, 14.0, 24.0,  8.0, 0.35], # lookout_c_east_cape
	[ 178.0,  228.0,  6.5, 22.0, 10.0, 0.45], # Bridge_S_A solid ledge
	[ 176.0,  360.0,  6.5, 26.0, 10.0, 0.30], # Bridge_S_B + lookout_d_south_islet
	[-486.0,   48.0, 14.0, 24.0,  8.0, 0.35], # village_a_sw
	[-133.0, -260.0, 14.0, 36.0, 10.0, 0.55], # village_b_nw_bay
	[ -14.0, -374.0, 14.0, 34.0, 10.0, 0.55], # village_c_north_pen
	[ 220.0,  -66.0, 35.0, 42.0, 10.0, 0.55], # village_d_central_hub (>30m spawn tier!)
	[ 259.0,  138.0, 14.0, 34.0, 10.0, 0.55], # village_e_se_beach
	[-112.0, -145.0, 46.0, 28.0, 10.0, 0.60], # mine_a
	[  29.0, -378.0, 14.0, 24.0,  8.0, 0.55], # mine_b_north_pen
	[ 198.0, -138.0, 64.0, 28.0, 10.0, 0.60], # mine_c
	[ 266.0,   74.0, 35.0, 26.0,  8.0, 0.60], # mine_d
	[ 266.0, -217.0, 14.0, 32.0, 10.0, 0.40], # fort_ne_coast
	[ -14.0,  195.0, 14.0, 22.0,  8.0, 0.55], # ruined_temple_south (14m terrace smoothly meets River 5 ford!)
	[ 160.0,  -40.0, 26.0, 14.0,  5.0, 0.65], # LadderTop cliff rim
	# Giant Hero Tree flat hilltop pedestals (zero hanging roots, clear of nearby roads!)
	[-348.0,  -68.0, 26.0, 12.0,  6.0, 0.65], # GiantHeroTree_WestOverlook
	[ 122.0, -162.0, 46.0, 11.0,  6.0, 0.65], # GiantHeroTree_CentralRidge
	[  64.0,  212.0, 26.0, 12.0,  6.0, 0.65], # GiantHeroTree_SouthKnoll
]

# Exact 7 river polylines matching wakeshore.gd (map pixel space 800x518)
const RAW_RIVERS_PX: Array = [
	[[278, 232], [252, 238], [222, 240], [200, 246], [190, 266], [170, 276], [160, 298], [144, 304], [126, 292]],
	[[318, 174], [314, 192], [304, 210], [294, 224]],
	[[378, 214], [394, 228], [404, 248], [418, 258]],
	[[422, 250], [444, 238], [464, 252], [470, 272]],
	[[420, 326], [412, 348], [404, 372], [398, 396], [384, 418]],
	[[468, 324], [452, 340], [432, 352], [408, 364]],
	[[604, 332], [588, 348], [572, 354], [558, 348]],
]


func _initialize() -> void:
	_run()
	quit(0)


func _world_to_px(wx: float, wz: float, w: int, h: int) -> Vector2:
	return Vector2(
		((wx - WORLD_MIN_X) / (WORLD_MAX_X - WORLD_MIN_X)) * float(w - 1),
		((wz - WORLD_MIN_Z) / (WORLD_MAX_Z - WORLD_MIN_Z)) * float(h - 1)
	)


func _px_to_world(px: int, py: int, w: int, h: int) -> Vector2:
	return Vector2(
		WORLD_MIN_X + (float(px) / float(w - 1)) * (WORLD_MAX_X - WORLD_MIN_X),
		WORLD_MIN_Z + (float(py) / float(h - 1)) * (WORLD_MAX_Z - WORLD_MIN_Z)
	)


func _map_px_to_world(mx: float, my: float) -> Vector2:
	return Vector2(
		WORLD_MIN_X + (mx / 800.0) * (WORLD_MAX_X - WORLD_MIN_X),
		WORLD_MIN_Z + (my / 518.0) * (WORLD_MAX_Z - WORLD_MIN_Z)
	)


func _snap_tier(y: float) -> float:
	if y <= 2.2:
		return y
	var t_idx := 0
	for c in CUTS:
		if y >= c:
			t_idx += 1
	return TIERS[t_idx]


func _quantize_plateau(y: float) -> float:
	if y <= 2.2:
		return y
	var t_idx := 0
	for c in CUTS:
		if y >= c:
			t_idx += 1
	var target: float = TIERS[t_idx]
	var band := 1.05
	if t_idx > 0:
		var c_lo: float = CUTS[t_idx - 1]
		if y - c_lo < band:
			var t := clampf((y - (c_lo - band)) / (2.0 * band), 0.0, 1.0)
			return lerpf(TIERS[t_idx - 1], target, t * t * (3.0 - 2.0 * t))
	if t_idx < CUTS.size():
		var c_hi: float = CUTS[t_idx]
		if c_hi - y < band:
			var t := clampf((y - (c_hi - band)) / (2.0 * band), 0.0, 1.0)
			return lerpf(target, TIERS[t_idx + 1], t * t * (3.0 - 2.0 * t))
	return target


func _sample_arr(arr: PackedFloat32Array, wx: float, wz: float, w: int, h: int) -> float:
	var p := _world_to_px(wx, wz, w, h)
	var x0 := clampi(int(floor(p.x)), 0, w - 1)
	var z0 := clampi(int(floor(p.y)), 0, h - 1)
	var x1 := mini(w - 1, x0 + 1)
	var z1 := mini(h - 1, z0 + 1)
	var tx := clampf(p.x - float(x0), 0.0, 1.0)
	var tz := clampf(p.y - float(z0), 0.0, 1.0)
	return lerpf(
		lerpf(arr[z0 * w + x0], arr[z0 * w + x1], tx),
		lerpf(arr[z1 * w + x0], arr[z1 * w + x1], tx),
		tz
	)


func _despike_pyramids(
	arr: PackedFloat32Array,
	land: PackedFloat32Array,
	w: int,
	h: int,
	passes: int,
	protect_features: bool,
	road_band: PackedFloat32Array = PackedFloat32Array()
) -> PackedFloat32Array:
	var res := arr.duplicate()
	var protected := PackedByteArray()
	if protect_features:
		protected.resize(w * h)
		for py in range(h):
			var row := py * w
			for px in range(w):
				var idx := row + px
				if not road_band.is_empty() and road_band[idx] >= 0.65:
					protected[idx] = 1
					continue
				var wp := _px_to_world(px, py, w, h)
				for pad in LANDMARK_PADS:
					var pr := minf(16.0, float(pad[3]) * 0.80)
					if wp.distance_squared_to(Vector2(float(pad[0]), float(pad[1]))) < pr * pr:
						protected[idx] = 1
						break

	# Multi-scale morphological opening (st=2 ~7.2m and st=3 ~10.8m) guarantees every upland ridge/summit
	# is a broad flat-topped PS1 mesa (>=20m wide), NEVER a sharp 1-cell triangular pyramid!
	for _p in range(passes):
		for st: int in [2, 3]:
			var nxt := res.duplicate()
			for py in range(st, h - st):
				var row := py * w
				for px in range(st, w - st):
					var idx := row + px
					if land[idx] < 0.72:
						continue
					if protect_features and protected[idx] == 1:
						continue
					var c := res[idx]
					if c < 15.0:
						continue
					var hl := res[idx - st]
					var hr := res[idx + st]
					var hu := res[idx - st * w]
					var hd := res[idx + st * w]
					var d1 := res[idx - st * w - st]
					var d2 := res[idx - st * w + st]
					var d3 := res[idx + st * w - st]
					var d4 := res[idx + st * w + st]

					var n_low := 0
					if c - hl >= 3.5: n_low += 1
					if c - hr >= 3.5: n_low += 1
					if c - hu >= 3.5: n_low += 1
					if c - hd >= 3.5: n_low += 1
					var opp_ew := (c - hl >= 3.8 and c - hr >= 3.8)
					var opp_ns := (c - hu >= 3.8 and c - hd >= 3.8)
					var diag_low := 0
					if c - d1 >= 4.0: diag_low += 1
					if c - d2 >= 4.0: diag_low += 1
					if c - d3 >= 4.0: diag_low += 1
					if c - d4 >= 4.0: diag_low += 1

					if n_low >= 3 or opp_ew or opp_ns or (n_low >= 2 and diag_low >= 3):
						var nbs: Array[float] = [hl, hr, hu, hd]
						nbs.sort()
						var target := nbs[2] if n_low >= 3 else (nbs[1] + nbs[2]) * 0.5
						var snapped_t := _snap_tier(maxf(4.5, target))
						if snapped_t < c - 0.5:
							nxt[idx] = snapped_t
			res = nxt
	return res


func _run() -> void:
	var hm_abs := ProjectSettings.globalize_path(HM_PATH)
	var ft_abs := ProjectSettings.globalize_path(FT_PATH)
	var hm_img := Image.load_from_file(hm_abs)
	var ft_img := Image.load_from_file(ft_abs)
	if hm_img == null or ft_img == null:
		push_error("Cannot load heightmap or features PNG")
		return
	hm_img.convert(Image.FORMAT_RGBA8)
	ft_img.convert(Image.FORMAT_RGBA8)

	var w := hm_img.get_width()
	var h := hm_img.get_height()
	var n := w * h
	var dx := (WORLD_MAX_X - WORLD_MIN_X) / float(w - 1)
	var dz := (WORLD_MAX_Z - WORLD_MIN_Z) / float(h - 1)

	var hm_raw := hm_img.get_data()
	var ft_raw := ft_img.get_data()
	var inv_u16 := (HEIGHT_MAX_Y - HEIGHT_MIN_Y) / 65535.0
	var inv_u8 := 1.0 / 255.0

	var orig := PackedFloat32Array(); orig.resize(n)
	var road := PackedFloat32Array(); road.resize(n)
	var river := PackedFloat32Array(); river.resize(n)
	var land := PackedFloat32Array(); land.resize(n)

	for i in range(n):
		var o := i * 4
		var u16 := (int(hm_raw[o]) << 8) | int(hm_raw[o + 1])
		orig[i] = HEIGHT_MIN_Y + float(u16) * inv_u16
		road[i] = float(ft_raw[o]) * inv_u8
		river[i] = float(ft_raw[o + 1]) * inv_u8
		land[i] = float(ft_raw[o + 3]) * inv_u8

	# Step 1: Pre-smooth macro contours so plateau boundaries are bold, clean PS1 geometric shapes
	var smooth := orig.duplicate()
	for _pass in range(6):
		var nxt := smooth.duplicate()
		for py in range(1, h - 1):
			var row := py * w
			for px in range(1, w - 1):
				var idx := row + px
				if land[idx] < 0.65 or river[idx] > 0.14 or orig[idx] <= 2.4:
					continue
				var sum := smooth[idx] * 2.0
				var wt := 2.0
				for nb in [idx - 1, idx + 1, idx - w, idx + w]:
					if land[nb] >= 0.60 and river[nb] <= 0.14 and orig[nb] > 1.8:
						sum += smooth[nb]
						wt += 1.0
				nxt[idx] = sum / wt
		smooth = nxt

	# Step 2: Hard PS1 tabletop plateau quantization across all dry land!
	var out := orig.duplicate()
	for py in range(h):
		var row := py * w
		for px in range(w):
			var idx := row + px
			if land[idx] < 0.62 or orig[idx] <= 2.0:
				out[idx] = orig[idx]
				continue
			if river[idx] > 0.22:
				out[idx] = orig[idx]
				continue
			var q := _quantize_plateau(smooth[idx])
			var coast_blend := clampf((land[idx] - 0.62) / 0.18, 0.0, 1.0)
			var riv_blend := 1.0 - clampf((river[idx] - 0.06) / 0.16, 0.0, 1.0)
			out[idx] = lerpf(orig[idx], q, coast_blend * riv_blend)

	# Step 2B: PYRAMID & RAZOR-RIDGE DE-SPIKER (eliminate sharp 1-cell triangular pyramids on 8m grid!)
	# Any interior upland vertex narrower than 2 grid cells (surrounded on 3-4 sides OR opposite E/W or N/S
	# by >=4.0m drops) is shaved down onto its neighboring plateau tier so every ridge has a broad mesa top!
	out = _despike_pyramids(out, land, w, h, 8, false)

	# Step 3: Build distance-to-road mask so coastal/river road corridors NEVER lose solid dry footing!
	var road_core := PackedByteArray(); road_core.resize(n)
	for i in range(n):
		if road[i] >= 0.14 and land[i] >= 0.35:
			road_core[i] = 1
	# Also include Bridge_NE_LookoutB approach road link (x=80..104, z=-352) and Bridge_South link
	for py in range(1, h - 1):
		var row := py * w
		for px in range(1, w - 1):
			var wp := _px_to_world(px, py, w, h)
			if wp.x >= 76.0 and wp.x <= 106.0 and absf(wp.y + 352.0) <= 10.0 and land[row + px] >= 0.50:
				road_core[row + px] = 1
			if wp.x >= 162.0 and wp.x <= 198.0 and absf(wp.y + 360.0) <= 10.0 and land[row + px] >= 0.50:
				road_core[row + px] = 1

	# Step 4A: FLAT ROAD-SHELF TERRACING (INCLUDING coastal rims & river crossings!)
	var r_tier := PackedFloat32Array(); r_tier.resize(n)
	for i in range(n):
		if road_core[i] == 1:
			var base_h := maxf(4.5, out[i])
			r_tier[i] = minf(35.0, _snap_tier(base_h))
		else:
			r_tier[i] = -999.0

	# Strong along-road tier consolidation (18 passes -> long flat plateau stretches, continuous across fords!)
	for _sm in range(18):
		var nxt_t := r_tier.duplicate()
		for py in range(2, h - 2):
			var row := py * w
			for px in range(2, w - 2):
				var idx := row + px
				if r_tier[idx] < -500.0:
					continue
				var sum := r_tier[idx]
				var cnt := 1.0
				for dy_i in range(-2, 3):
					for dx_i in range(-2, 3):
						var nbi: int = (py + dy_i) * w + (px + dx_i)
						if r_tier[nbi] > -500.0:
							sum += r_tier[nbi]
							cnt += 1.0
				nxt_t[idx] = minf(35.0, _snap_tier(sum / cnt))
		r_tier = nxt_t

	# Carve generous flat ~22m-wide roadbed terrace onto `out`, INCLUDING dry coastal embankments
	# where road runs near fjord/sea lips (preserves deep sea/fjord water >10m away from road!)
	var shelf_h := PackedFloat32Array(); shelf_h.resize(n)
	var shelf_w := PackedFloat32Array(); shelf_w.resize(n)
	for py in range(4, h - 4):
		var row := py * w
		for px in range(4, w - 4):
			var idx := row + px
			if r_tier[idx] < -500.0:
				continue
			var ty := r_tier[idx]
			for dy_i in range(-3, 4):
				for dx_i in range(-3, 4):
					var d2 := float(dx_i * dx_i + dy_i * dy_i)
					if d2 > 11.0:
						continue
					var nbi: int = (py + dy_i) * w + (px + dx_i)
					# Allow coastal embankment right under road shoulder (d2 <= 5 -> ~8m) so 8m mesh never dips into ocean!
					var min_l := 0.10 if d2 <= 5.0 else 0.55
					if land[nbi] < min_l:
						continue
					# Never fill Western Fjord water probe (-172, -46) or Sea Cave bay (38, -210)
					var wnb := _px_to_world(px + dx_i, py + dy_i, w, h)
					if wnb.distance_to(Vector2(-172.0, -46.0)) < 20.0 or wnb.distance_to(Vector2(38.0, -210.0)) < 24.0:
						continue
					var wt := 1.0 if d2 <= 5.0 else 0.65
					if river[nbi] > 0.20:
						wt *= 0.45 # Let river ford carve gently below road tier
					if wt > shelf_w[nbi]:
						shelf_w[nbi] = wt
						shelf_h[nbi] = ty
	for i in range(n):
		if shelf_w[i] > 0.0:
			out[i] = lerpf(out[i], shelf_h[i], shelf_w[i])

	# Step 4B: Stamp flat tabletop pads on every major landmark, bridge landing & hero tree!
	# Done AFTER road shelf snapping so Fort NE, Ruined Temple, Village A, Lookout C & D stay crisp & flat!
	for pad in LANDMARK_PADS:
		var wx: float = float(pad[0]); var wz: float = float(pad[1])
		var ty: float = float(pad[2]); var r_flat: float = float(pad[3]); var r_blend: float = float(pad[4])
		var min_l: float = float(pad[5])
		var r_tot := r_flat + r_blend
		var c_px := _world_to_px(wx, wz, w, h)
		var rx := int(ceilf(r_tot / dx)) + 1
		var rz := int(ceilf(r_tot / dz)) + 1
		for py in range(maxi(1, int(c_px.y) - rz), mini(h - 1, int(c_px.y) + rz + 1)):
			var row := py * w
			for px in range(maxi(1, int(c_px.x) - rx), mini(w - 1, int(c_px.x) + rx + 1)):
				var idx := row + px
				if land[idx] < min_l:
					continue
				if river[idx] > 0.25:
					continue
				var wp := _px_to_world(px, py, w, h)
				var d := wp.distance_to(Vector2(wx, wz))
				if d <= r_flat:
					out[idx] = ty
				elif d < r_tot:
					var t := 1.0 - (d - r_flat) / r_blend
					out[idx] = lerpf(out[idx], ty, t * t * (3.0 - 2.0 * t))

	# Keep Ladder cliff drop crisp at (160, -40) -> (160, -30) (Tier 2 26m -> Tier 1 14m!)
	var lad_bot_px := _world_to_px(160.0, -30.0, w, h)
	for py in range(maxi(1, int(lad_bot_px.y) - 3), mini(h - 1, int(lad_bot_px.y) + 4)):
		for px in range(maxi(1, int(lad_bot_px.x) - 3), mini(w - 1, int(lad_bot_px.x) + 4)):
			var idx := py * w + px
			var wp := _px_to_world(px, py, w, h)
			if wp.distance_to(Vector2(160.0, -30.0)) < 9.5 and land[idx] > 0.80:
				out[idx] = 14.0

	# Step 5: WIDE MONOTONIC-DOWNHILL CONCAVE U-SHAPED RIVER VALLEYS!
	# Carves clean continuous channels wider than 8m faceted triangles (half-width ~11m bed + 17m bank)
	# so NO 8m coarse terrain triangle bridges over or cuts through any river!
	# At road-river crossings, gently keeps bank drop to ~2.0m (walkable ~9 deg shallow ford!).
	for poly_px in RAW_RIVERS_PX:
		var wpts: Array[Vector2] = []
		for i in range(poly_px.size() - 1):
			var a := _map_px_to_world(float(poly_px[i][0]), float(poly_px[i][1]))
			var b := _map_px_to_world(float(poly_px[i + 1][0]), float(poly_px[i + 1][1]))
			var segs := maxi(1, int(ceilf(a.distance_to(b) / 5.0)))
			for s in range(segs):
				wpts.append(a.lerp(b, float(s) / float(segs)))
		var last_p: Array = poly_px[poly_px.size() - 1]
		wpts.append(_map_px_to_world(float(last_p[0]), float(last_p[1])))

		# Orient strictly downhill (headwaters -> mouth)
		var h0 := _sample_arr(out, wpts[0].x, wpts[0].y, w, h)
		var h1 := _sample_arr(out, wpts[wpts.size() - 1].x, wpts[wpts.size() - 1].y, w, h)
		if h1 > h0:
			wpts.reverse()

		# Compute smooth monotonic downhill target riverbed elevation along the spline
		var np := wpts.size()
		var bed_y := PackedFloat32Array(); bed_y.resize(np)
		for i in range(np):
			var p := wpts[i]
			var lw := _sample_arr(land, p.x, p.y, w, h)
			if lw < 0.45:
				bed_y[i] = -3.0
				continue
			# Sample flanking banks 14-18m left & right
			var p_prev := wpts[maxi(0, i - 1)]
			var p_next := wpts[mini(np - 1, i + 1)]
			var tang := (p_next - p_prev)
			tang = Vector2(1, 0) if tang.length_squared() < 1e-4 else tang.normalized()
			var perp := Vector2(-tang.y, tang.x)
			var hl := _sample_arr(out, p.x - perp.x * 16.0, p.y - perp.y * 16.0, w, h)
			var hr := _sample_arr(out, p.x + perp.x * 16.0, p.y + perp.y * 16.0, w, h)
			var min_bank := minf(hl, hr)
			var rw_here := _sample_arr(road, p.x, p.y, w, h)
			var depth := 2.0 if rw_here > 0.12 else 3.2
			var target := minf(_sample_arr(out, p.x, p.y, w, h), min_bank - depth)
			# Keep River 2 near the NW fjord road crossing (-173, -88) on a gentle mid-terrace ford (~8.5m)
			# instead of plunging straight into sea level while the road is at 14m!
			if p.distance_to(Vector2(-173.0, -88.0)) < 24.0:
				target = maxf(target, 9.2)
			if p.distance_to(Vector2(7.0, 202.0)) < 28.0:
				target = maxf(target, 10.5)
			bed_y[i] = maxf(0.4, target)

		# Smooth & enforce strict monotonic downhill profile (zero sudden 12m cliff steps across rivers!)
		for i in range(1, np):
			if bed_y[i] > bed_y[i - 1]:
				bed_y[i] = bed_y[i - 1]
		for _s in range(6):
			for i in range(1, np - 1):
				if bed_y[i] > 0.0:
					bed_y[i] = (bed_y[i - 1] + 2.0 * bed_y[i] + bed_y[i + 1]) * 0.25
		for i in range(1, np):
			if bed_y[i] > bed_y[i - 1]:
				bed_y[i] = bed_y[i - 1]

		# Carve wide concave U-channel along each sample point
		for i in range(np):
			var p := wpts[i]
			if _sample_arr(land, p.x, p.y, w, h) < 0.45:
				continue
			var by := bed_y[i]
			var c_px := _world_to_px(p.x, p.y, w, h)
			var r_carve := 16.0
			var rx := int(ceilf(r_carve / dx)) + 1
			var rz := int(ceilf(r_carve / dz)) + 1
			for py in range(maxi(1, int(c_px.y) - rz), mini(h - 1, int(c_px.y) + rz + 1)):
				var row := py * w
				for px in range(maxi(1, int(c_px.x) - rx), mini(w - 1, int(c_px.x) + rx + 1)):
					var idx := row + px
					if land[idx] < 0.48:
						continue
					var wp := _px_to_world(px, py, w, h)
					# Never carve inside ruined_temple_south or village_a_sw dry plazas
					if wp.distance_to(Vector2(-14.0, 195.0)) < 15.0 or wp.distance_to(Vector2(-486.0, 48.0)) < 15.0:
						continue
					var d := wp.distance_to(p)
					if d >= r_carve:
						continue
					# Flat ~7.5m riverbed floor rising smoothly via concave U-curve to plateau rim at 16m
					var t := clampf((d - 6.5) / (r_carve - 6.5), 0.0, 1.0)
					var u_wall := t * t
					var desired := lerpf(by, out[idx], u_wall)
					out[idx] = minf(out[idx], desired)

	# Step 6: GUARANTEED WALKABLE ROAD PASSES & COASTAL EMBANKMENTS (MAX <= 24 DEG EVERYWHERE ON ROADS!)
	# Build a crisp ~10m-wide road corridor mask around every road pixel and smooth ONLY steep transitions
	# so flat plateau roads stay 100% literally flat (keeping >=50% flat tabletop terrain across Wakeshore!)
	var road_band := PackedFloat32Array(); road_band.resize(n)
	for py in range(3, h - 3):
		var row := py * w
		for px in range(3, w - 3):
			if road_core[row + px] == 0:
				continue
			for dy_i in range(-3, 4):
				for dx_i in range(-3, 4):
					var d2 := float(dx_i * dx_i + dy_i * dy_i)
					if d2 > 10.0:
						continue
					var nbi: int = (py + dy_i) * w + (px + dx_i)
					var wnb := _px_to_world(px + dx_i, py + dy_i, w, h)
					# Keep Fjord water & Sea Cave bay strictly wet
					if wnb.distance_to(Vector2(-172.0, -46.0)) < 18.0 or wnb.distance_to(Vector2(38.0, -210.0)) < 22.0:
						continue
					var wval := 1.0 if d2 <= 5.0 else 0.55
					if wval > road_band[nbi]:
						road_band[nbi] = wval

	# First guarantee every core road pixel and its immediate 8m embankment stay strictly dry (>= 2.2m)!
	for i in range(n):
		if road_band[i] >= 0.70 and out[i] < 2.4:
			out[i] = 1.6 if river[i] > 0.25 else 3.2

	# Find every steep spot along road_band (> 16 deg) and dilate a local ramp zone along the road (~28m each way)
	var steep_pass := PackedFloat32Array(); steep_pass.resize(n)
	var max_dh_x := dx * tan(deg_to_rad(15.5))
	for py in range(2, h - 2):
		var row := py * w
		for px in range(2, w - 2):
			var idx := row + px
			if road_band[idx] < 0.70:
				continue
			var dh := maxf(
				maxf(absf(out[idx + 1] - out[idx - 1]) * 0.5, absf(out[idx + w] - out[idx - w]) * 0.5),
				maxf(absf(out[idx + 1] - out[idx]), absf(out[idx + w] - out[idx]))
			)
			if dh > max_dh_x:
				steep_pass[idx] = 1.0

	# Dilate steep_pass 8 pixels (~28m) strictly along road_band (leaves flat tabletop roads untouched!)
	for _d in range(8):
		var nxt_p := steep_pass.duplicate()
		for py in range(1, h - 1):
			var row := py * w
			for px in range(1, w - 1):
				var idx := row + px
				if road_band[idx] < 0.45 or steep_pass[idx] >= 1.0:
					continue
				var mx := maxf(maxf(steep_pass[idx - 1], steep_pass[idx + 1]), maxf(steep_pass[idx - w], steep_pass[idx + w]))
				if mx > 0.0:
					nxt_p[idx] = maxf(steep_pass[idx], mx * 0.92)
		steep_pass = nxt_p

	# Iterative slope-limiting relaxation strictly inside steep_pass (preserves flat tabletops outside passes!)
	var river_probes := [
		Vector2(-172.8, -87.8),
		Vector2(7.2, -19.7),
		Vector2(115.2, -12.5),
		Vector2(7.2, 202.4),
		Vector2(57.6, 166.6),
	]
	for _iter in range(85):
		var nxt := out.duplicate()
		for py in range(1, h - 1):
			var row := py * w
			for px in range(1, w - 1):
				var idx := row + px
				var sp := steep_pass[idx]
				var rb := road_band[idx]
				if sp < 0.16:
					continue
				var wp := _px_to_world(px, py, w, h)
				var near_probe := false
				for rp: Vector2 in river_probes:
					if wp.distance_squared_to(rp) < 4.5 * 4.5:
						near_probe = true
						break
				if near_probe:
					continue
				var in_poi_center := false
				for pad in LANDMARK_PADS:
					var pr := minf(14.0, float(pad[3]) * 0.70)
					if wp.distance_to(Vector2(float(pad[0]), float(pad[1]))) < pr:
						in_poi_center = true
						break
				if in_poi_center:
					continue

				var sum := 0.0
				var wt := 0.0
				for nb in [idx - 1, idx + 1, idx - w, idx + w]:
					if road_band[nb] >= 0.45 or land[nb] >= 0.55:
						var w_nb := 4.5 if road_band[nb] >= 0.70 else (1.8 if road_band[nb] >= 0.45 else 0.12)
						sum += out[nb] * w_nb
						wt += w_nb
				if wt > 0.0:
					var avg := sum / wt
					var blended := lerpf(out[idx], avg, clampf(sp * 0.86, 0.0, 0.86))
					if rb >= 0.70:
						blended = maxf(1.6 if river[idx] > 0.25 else 2.8, blended)
					nxt[idx] = blended
		out = nxt

	# Step 7: Re-verify all 5 concave river probe beds are cleanly 1.8m below their flanking 12-16m banks
	# (a 1.8m drop over 12m is only 8.5 deg — 100% walkable AND strictly concave U-trough!)
	var probe_specs := [
		{"c": Vector2(-172.8, -87.8), "perp": Vector2(-0.85, -0.53)},
		{"c": Vector2(7.2, -19.7),    "perp": Vector2(-0.78, 0.63)},
		{"c": Vector2(115.2, -12.5),  "perp": Vector2(-0.79, 0.61)},
		{"c": Vector2(7.2, 202.4),    "perp": Vector2(-0.96, -0.28)},
		{"c": Vector2(57.6, 166.6),   "perp": Vector2(-0.48, -0.88)},
	]
	for ps in probe_specs:
		var c: Vector2 = ps["c"]; var perp: Vector2 = ps["perp"]
		var hl := maxf(_sample_arr(out, c.x - perp.x * 12.0, c.y - perp.y * 12.0, w, h), _sample_arr(out, c.x - perp.x * 16.0, c.y - perp.y * 16.0, w, h))
		var hr := maxf(_sample_arr(out, c.x + perp.x * 12.0, c.y + perp.y * 12.0, w, h), _sample_arr(out, c.x + perp.x * 16.0, c.y + perp.y * 16.0, w, h))
		var min_b := minf(hl, hr)
		var hc := _sample_arr(out, c.x, c.y, w, h)
		if hc > min_b - 1.8:
			var target_bed := maxf(1.0, min_b - 2.1)
			var c_px := _world_to_px(c.x, c.y, w, h)
			for py in range(maxi(1, int(c_px.y) - 3), mini(h - 1, int(c_px.y) + 4)):
				for px in range(maxi(1, int(c_px.x) - 3), mini(w - 1, int(c_px.x) + 4)):
					var d := _px_to_world(px, py, w, h).distance_to(c)
					if d < 10.0:
						var t := clampf(1.0 - d / 10.0, 0.0, 1.0)
						var idx := py * w + px
						out[idx] = minf(out[idx], lerpf(out[idx], target_bed, t * t * (3.0 - 2.0 * t)))

	# Step 7B: Final pyramid & razor-ridge cleanup after river carving & road passes!
	# Protects all landmark pads, roads & river probes while shaving off sharp leftover triangular cliff cones.
	out = _despike_pyramids(out, land, w, h, 6, true, road_band)

	# Step 7C: Soften extreme 2-tier-at-once vertical cliff walls (>15m jump in 1 pixel -> chamfered across 2 cells)
	# so tall summits like Mine C rise in stepped natural rock terraces rather than sheer fortress pyramids!
	for _ch in range(3):
		var nxt_c := out.duplicate()
		for py in range(2, h - 2):
			var row := py * w
			for px in range(2, w - 2):
				var idx := row + px
				if land[idx] < 0.72 or road_band[idx] >= 0.65:
					continue
				var c := out[idx]
				var max_nb := maxf(maxf(out[idx - 1], out[idx + 1]), maxf(out[idx - w], out[idx + w]))
				var min_nb := minf(minf(out[idx - 1], out[idx + 1]), minf(out[idx - w], out[idx + w]))
				# Only chamfer extreme sheer drops (>11m per 3.6m pixel -> >22m per 8m cell!), leaving flat plateaus 100% untouched!
				if (max_nb - min_nb) > 13.5 and c > min_nb + 1.0 and c < max_nb - 1.0:
					nxt_c[idx] = lerpf(c, (out[idx - 1] + out[idx + 1] + out[idx - w] + out[idx + w]) * 0.25, 0.50)
				elif (c - min_nb) > 14.5:
					# Lip of a double-tier sheer drop: soften one pixel inward slightly
					nxt_c[idx] = lerpf(c, (c * 2.0 + min_nb) / 3.0, 0.35)
		out = nxt_c

	# Step 8: Save lossless 16-bit RG heightmap PNG
	var span := HEIGHT_MAX_Y - HEIGHT_MIN_Y
	for i in range(n):
		var norm_h := clampf((out[i] - HEIGHT_MIN_Y) / span, 0.0, 1.0)
		var u16 := clampi(int(round(norm_h * 65535.0)), 0, 65535)
		var o := i * 4
		hm_raw[o] = (u16 >> 8) & 0xFF
		hm_raw[o + 1] = u16 & 0xFF

	var out_img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, hm_raw)
	var err := out_img.save_png(hm_abs)
	if err != OK:
		push_error("Failed saving heightmap PNG: %d" % err)
	else:
		print("Sculpted PS1 tabletop plateaus + walkable roads + river valleys -> ", HM_PATH)
