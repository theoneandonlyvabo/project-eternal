extends SceneTree

# ETERNAFALL — Wakeshore v3 Progression & Geography Resculptor
# Deterministic surgical terrain & feature-mask update for Wakeshore's revised progression:
#   1. Shorten the 2 overly-long SW jutting peninsulas (Z > -65, X < -350) & far-SW islets while keeping
#      the entire NW Peninsula + Lookout A + Rope Bridge NW 100% untouched! Move Village A pad inward to (-346, -12).
#   2. Sculpt the Central Underground Awakening Cave Overlook Terrace at (-104, -14, y=14m) nestled against
#      the 46m mountain wall at (-104, +14), facing the eastern tip of the inland lake/fjord, with a clear
#      winding dirt path sweeping east toward Village D (and branching west around the lake).
#   3. Carve & paint a smooth, walkable mountain switchback climb road from Village D (35m) up onto the
#      Mine C / Hilltop Abbey summit (198, -138, y=64m) — fixing the previously inaccessible cliff!
#   4. Delete Lookout B islet & Rope Bridge NE entirely (clean deep ocean), elevate the entire North Peninsula
#      (Village C -14,-374 & Mine B 29,-378) from 14m up to a towering 35m..36m highland mesa with a smooth
#      walkable climb up the peninsula neck and a grand elevated Great Bridgehead launch pad north of Mine B!
#   5. Move Lookout D optional treasure islet closer from (176, 356) -> (176, 294) to shorten Rope Bridge South
#      from ~128m to ~64m, widen Sunken Chapel pad at (-14, 195) for the 18m x 28m Grand Ruined Gothic Chapel,
#      and reinforce the Graveyard Gate canyon chokepoint at (262, 106) between Mine D and Village E!
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/resculpt_wakeshore_v3.gd

const HM_PATH := "res://assets/terrain/wakeshore_heightmap.png"
const FT_PATH := "res://assets/terrain/wakeshore_features.png"

const WORLD_MIN_X: float = -720.0
const WORLD_MAX_X: float = 720.0
const WORLD_MIN_Z: float = -464.0
const WORLD_MAX_Z: float = 464.0
const HEIGHT_MIN_Y: float = -22.0
const HEIGHT_MAX_Y: float = 118.0


func _initialize() -> void:
	_run()
	quit(0)


func _px_to_world(px: int, py: int, w: int, h: int) -> Vector2:
	return Vector2(
		WORLD_MIN_X + (float(px) / float(w - 1)) * (WORLD_MAX_X - WORLD_MIN_X),
		WORLD_MIN_Z + (float(py) / float(h - 1)) * (WORLD_MAX_Z - WORLD_MIN_Z)
	)


func _dist_to_seg_info(p: Vector2, a: Vector2, b: Vector2) -> Array:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-6:
		return [p.distance_to(a), 0.0]
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	var proj := a + ab * t
	return [p.distance_to(proj), t]


func _apply_flat_pad(
	heights: PackedFloat32Array,
	land: PackedFloat32Array,
	w: int, h: int,
	cx: float, cz: float, target_y: float,
	flat_r: float, blend_r: float,
	force_land: bool = false
) -> void:
	var outer := flat_r + blend_r
	for py in range(h):
		var row := py * w
		for px in range(w):
			var wp := _px_to_world(px, py, w, h)
			var d := wp.distance_to(Vector2(cx, cz))
			if d > outer:
				continue
			var idx := row + px
			var t := 1.0 if d <= flat_r else (1.0 - smoothstep(flat_r, outer, d))
			if not force_land and land[idx] < 0.35:
				continue
			heights[idx] = lerpf(heights[idx], target_y, t)
			if force_land:
				land[idx] = maxf(land[idx], t)


func _carve_sloped_road_polyline(
	heights: PackedFloat32Array,
	road: PackedFloat32Array,
	land: PackedFloat32Array,
	w: int, h: int,
	pts: Array, # Array of Vector3(wx, target_y, wz)
	road_half_w: float,
	grade_blend_w: float,
	paint_road: bool = true
) -> void:
	var outer := road_half_w + grade_blend_w
	for py in range(h):
		var row := py * w
		for px in range(w):
			var wp := _px_to_world(px, py, w, h)
			var best_d := 1e9
			var best_y := 0.0
			for i in range(pts.size() - 1):
				var p0: Vector3 = pts[i]
				var p1: Vector3 = pts[i + 1]
				var info := _dist_to_seg_info(wp, Vector2(p0.x, p0.z), Vector2(p1.x, p1.z))
				var d: float = float(info[0])
				if d < best_d:
					best_d = d
					best_y = lerpf(p0.y, p1.y, float(info[1]))
			if best_d > outer:
				continue
			var idx := row + px
			var grade_w := 1.0 if best_d <= road_half_w else (1.0 - smoothstep(road_half_w, outer, best_d))
			heights[idx] = lerpf(heights[idx], best_y, grade_w)
			if grade_w > 0.35:
				land[idx] = maxf(land[idx], clampf(grade_w * 1.25, 0.0, 1.0))
			if paint_road:
				var paint_w := 1.0 - smoothstep(road_half_w * 0.45, road_half_w * 1.15, best_d)
				road[idx] = maxf(road[idx], paint_w * 0.96)


func _run() -> void:
	var hm_abs := ProjectSettings.globalize_path(HM_PATH)
	var ft_abs := ProjectSettings.globalize_path(FT_PATH)
	var hm_img := Image.load_from_file(hm_abs)
	var ft_img := Image.load_from_file(ft_abs)
	if hm_img == null or ft_img == null:
		push_error("Cannot load wakeshore terrain PNGs")
		return
	hm_img.convert(Image.FORMAT_RGBA8)
	ft_img.convert(Image.FORMAT_RGBA8)

	var w := hm_img.get_width()
	var h := hm_img.get_height()
	var n := w * h
	var hm_raw := hm_img.get_data()
	var ft_raw := ft_img.get_data()
	var inv_u16 := (HEIGHT_MAX_Y - HEIGHT_MIN_Y) / 65535.0
	var inv_u8 := 1.0 / 255.0

	var heights := PackedFloat32Array(); heights.resize(n)
	var mtn := PackedFloat32Array(); mtn.resize(n)
	var road := PackedFloat32Array(); road.resize(n)
	var river := PackedFloat32Array(); river.resize(n)
	var beach := PackedFloat32Array(); beach.resize(n)
	var land := PackedFloat32Array(); land.resize(n)

	for i in range(n):
		var o := i * 4
		var u16 := (int(hm_raw[o]) << 8) | int(hm_raw[o + 1])
		heights[i] = HEIGHT_MIN_Y + float(u16) * inv_u16
		mtn[i] = float(hm_raw[o + 2]) * inv_u8
		road[i] = float(ft_raw[o]) * inv_u8
		river[i] = float(ft_raw[o + 1]) * inv_u8
		beach[i] = float(ft_raw[o + 2]) * inv_u8
		land[i] = float(ft_raw[o + 3]) * inv_u8

	var noise := FastNoiseLite.new()
	noise.seed = 9187
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.022

	# =========================================================================
	# 1. SHORTEN THE TWO SW JUTTING FINGERS + FAR-SW ISLETS (KEEP NW & LOOKOUT A!)
	#    Upper SW finger trimmed around X = -395 (Village A moved inward to -346, -12)
	#    Lower SW finger (below fjord) trimmed around X = -332
	# =========================================================================
	for py in range(h):
		var row := py * w
		for px in range(w):
			var idx := row + px
			var wp := _px_to_world(px, py, w, h)
			var coast_jitter := noise.get_noise_2d(wp.x, wp.y) * 18.0
			# Only affect Southwest quadrant (Z > -75); NW Peninsula & Lookout A (Z < -95) are 100% untouched!
			if wp.y > -75.0:
				var sw_cut_w := 0.0
				# Upper SW finger (around Village A, Z in [-75..+55]): trim west of X = -392
				if wp.y <= 55.0:
					var cut_x := -392.0 + coast_jitter
					var z_blend := smoothstep(-75.0, -35.0, wp.y)
					sw_cut_w = (1.0 - smoothstep(cut_x - 24.0, cut_x + 14.0, wp.x)) * z_blend
				# Lower SW finger below fjord & far-SW archipelago islets (Z > +10): trim west of X = -332
				if wp.y > 10.0:
					var cut_x2 := -332.0 + coast_jitter
					var z_blend2 := smoothstep(10.0, 42.0, wp.y)
					var w2 := (1.0 - smoothstep(cut_x2 - 22.0, cut_x2 + 16.0, wp.x)) * z_blend2
					sw_cut_w = maxf(sw_cut_w, w2)
				# Also trim trailing SW islet tail below Z=+100, X < -260
				if wp.y > 90.0 and wp.x < -240.0:
					var w3 := (1.0 - smoothstep(-285.0, -240.0, wp.x)) * smoothstep(90.0, 125.0, wp.y)
					sw_cut_w = maxf(sw_cut_w, w3)

				if sw_cut_w > 0.001:
					heights[idx] = lerpf(heights[idx], -14.5, sw_cut_w)
					land[idx] = lerpf(land[idx], 0.0, sw_cut_w)
					road[idx] = lerpf(road[idx], 0.0, clampf(sw_cut_w * 2.0, 0.0, 1.0))
					beach[idx] = lerpf(beach[idx], 0.0, sw_cut_w)
					river[idx] = lerpf(river[idx], 0.0, sw_cut_w)
			# Erase old road stub beyond new Village A tip (-360)
			if wp.y > -45.0 and wp.x < -360.0:
				road[idx] = 0.0

	# Flat tabletop pad for relocated Village A at (-346, -12, y=14.0m) + smooth road link from existing SW trail
	_apply_flat_pad(heights, land, w, h, -346.0, -12.0, 14.0, 24.0, 12.0, true)
	_carve_sloped_road_polyline(heights, road, land, w, h, [
		Vector3(-286.0, 14.0, -68.0),
		Vector3(-316.0, 14.0, -40.0),
		Vector3(-346.0, 14.0, -12.0),
	], 6.5, 9.0, true)

	# =========================================================================
	# 2. CENTRAL UNDERGROUND AWAKENING CAVE OVERLOOK AT (-104, -14, y=14m)
	#    Backed by sheer 46m mountain wall at (-104, +18); faces inland lake/fjord (-100, -55)!
	#    Clear trail sweeps east around lake tip straight onto Village D highway, + fork west!
	# =========================================================================
	_apply_flat_pad(heights, land, w, h, -104.0, -14.0, 14.0, 17.0, 10.0, true)
	# Carve clean cave-overlook path east -> main road to Village D
	_carve_sloped_road_polyline(heights, road, land, w, h, [
		Vector3(-104.0, 14.0, -14.0),
		Vector3( -76.0, 14.0, -24.0),
		Vector3( -54.0, 14.0, -48.0),
		Vector3( -28.0, 14.0, -68.0),
		Vector3(  10.0, 14.0, -76.0),
		Vector3(  55.0, 20.0, -82.0),
		Vector3( 105.0, 26.0, -86.0),
	], 6.5, 9.0, true)

	# =========================================================================
	# 3. CARVE WALKABLE SWITCHBACK CLIMB ROAD TO MINE C · HILLTOP ABBEY (198, -138, y=64m)
	#    Fixes previously inaccessible cliff summit! Smooth ~13 deg winding climb from Village D (35m)!
	# =========================================================================
	_carve_sloped_road_polyline(heights, road, land, w, h, [
		Vector3(164.0, 35.0,  -88.0),
		Vector3(152.0, 41.0, -112.0),
		Vector3(148.0, 47.5, -142.0),
		Vector3(162.0, 54.0, -162.0),
		Vector3(186.0, 60.5, -158.0),
		Vector3(198.0, 64.0, -142.0),
	], 7.0, 12.0, true)
	_apply_flat_pad(heights, land, w, h, 198.0, -138.0, 64.0, 26.0, 10.0, true)

	# =========================================================================
	# 4. REMOVE LOOKOUT B ENTIRELY + ELEVATE NORTH PENINSULA (VILLAGE C, MINE B, GREAT BRIDGE!)
	# =========================================================================
	for py in range(h):
		var row := py * w
		for px in range(w):
			var idx := row + px
			var wp := _px_to_world(px, py, w, h)
			# A. Delete Lookout B offshore islet completely (X in [125..280], Z in [-430..-305])
			if wp.x >= 122.0 and wp.x <= 282.0 and wp.y <= -305.0:
				var del_w := smoothstep(122.0, 146.0, wp.x) * (1.0 - smoothstep(255.0, 282.0, wp.x)) * (1.0 - smoothstep(-328.0, -305.0, wp.y))
				if del_w > 0.001:
					heights[idx] = lerpf(heights[idx], -16.5, del_w)
					land[idx] = lerpf(land[idx], 0.0, del_w)
					road[idx] = 0.0
					beach[idx] = 0.0
			# B. Elevate the ENTIRE North Peninsula headland (Village C & Mine B -> 35m towering mesa!)
			if wp.x >= -105.0 and wp.x <= 122.0 and wp.y <= -308.0 and land[idx] >= 0.35:
				var elev_mask := smoothstep(-105.0, -76.0, wp.x) * (1.0 - smoothstep(95.0, 122.0, wp.x)) * (1.0 - smoothstep(-338.0, -308.0, wp.y))
				var land_edge := smoothstep(0.35, 0.72, land[idx])
				var target_h := maxf(heights[idx], 35.0)
				heights[idx] = lerpf(heights[idx], target_h, elev_mask * land_edge)

	# Flat highland pads for Village C (-14, -374), Mine B (29, -378), and Great Bridgehead Launch (34, -402)
	_apply_flat_pad(heights, land, w, h, -14.0, -374.0, 35.0, 26.0, 10.0, true)
	_apply_flat_pad(heights, land, w, h,  29.0, -378.0, 35.0, 24.0, 10.0, true)
	_apply_flat_pad(heights, land, w, h,  34.0, -404.0, 36.0, 20.0, 10.0, true)
	# Erase old NE rope-bridge spur road pointing east toward deleted Lookout B
	for py in range(h):
		var row := py * w
		for px in range(w):
			var wp := _px_to_world(px, py, w, h)
			if wp.x > 74.0 and wp.y < -342.0:
				road[row + px] = 0.0

	# Smooth walkable uphill approach along North Peninsula neck -> Mine B -> Great Bridgehead + branch to Village C!
	_carve_sloped_road_polyline(heights, road, land, w, h, [
		Vector3(122.0, 16.0, -242.0),
		Vector3(108.0, 21.0, -276.0),
		Vector3( 94.0, 26.5, -310.0),
		Vector3( 76.0, 31.5, -344.0),
		Vector3( 52.0, 35.0, -366.0),
		Vector3( 29.0, 35.0, -378.0),
		Vector3( 34.0, 36.0, -404.0),
	], 7.0, 11.0, true)
	_carve_sloped_road_polyline(heights, road, land, w, h, [
		Vector3( 29.0, 35.0, -378.0),
		Vector3(  8.0, 35.0, -376.0),
		Vector3(-14.0, 35.0, -374.0),
	], 6.5, 8.0, true)

	# =========================================================================
	# 5. SHORTEN ROPE BRIDGE SOUTH (MOVE LOOKOUT D CLOSER TO 176, 294!),
	#    WIDEN GRAND RUINED CHAPEL PAD (-14, 195), AND SEAL GRAVEYARD GATE CHOKEPOINT!
	# =========================================================================
	for py in range(h):
		var row := py * w
		for px in range(w):
			var idx := row + px
			var wp := _px_to_world(px, py, w, h)
			# A. Sink old far-south Lookout D islet (around 176, 356, Z > 328) cleanly into deep ocean!
			if wp.y > 324.0 and wp.x > 110.0 and wp.x < 260.0:
				var sink_w := smoothstep(324.0, 342.0, wp.y)
				heights[idx] = lerpf(heights[idx], -15.0, sink_w)
				land[idx] = lerpf(land[idx], 0.0, sink_w)
				beach[idx] = 0.0
				road[idx] = 0.0
			# B. Raise closer Lookout D Optional Treasure Islet centered at (176, 298, y=6.5m) -> ~64m bridge!
			var d_isl := wp.distance_to(Vector2(176.0, 300.0)) + noise.get_noise_2d(wp.x * 1.4, wp.y * 1.4) * 5.0
			if d_isl < 34.0:
				var isl_w := 1.0 - smoothstep(18.0, 34.0, d_isl)
				heights[idx] = lerpf(heights[idx], 6.5, isl_w)
				land[idx] = maxf(land[idx], isl_w)
			# C. Reinforce central-south mountain barrier (Z in [52..92], X in [-130..215]) so players CANNOT
			#    cheese-drop from central hills into the Graveyard without unlocking the gate at Mine D!
			if wp.x >= -130.0 and wp.x <= 228.0 and wp.y >= 46.0 and wp.y <= 98.0 and land[idx] >= 0.45:
				var bar_x := smoothstep(-130.0, -108.0, wp.x) * (1.0 - smoothstep(208.0, 228.0, wp.x))
				var bar_z := smoothstep(46.0, 62.0, wp.y) * (1.0 - smoothstep(82.0, 98.0, wp.y))
				var bw := bar_x * bar_z
				if bw > 0.01:
					heights[idx] = maxf(heights[idx], lerpf(heights[idx], 46.0, bw))
			# D. Pinch canyon walls tightly on left & right of Graveyard Gate Chokepoint (262, 106)
			#    so the locked iron cemetery gate + flanking fence wings completely seal the southern pass!
			if wp.y >= 94.0 and wp.y <= 118.0:
				var cz_w := smoothstep(94.0, 102.0, wp.y) * (1.0 - smoothstep(110.0, 118.0, wp.y))
				if wp.x >= 218.0 and wp.x <= 250.0:
					var lw := smoothstep(218.0, 228.0, wp.x) * (1.0 - smoothstep(243.0, 250.0, wp.x)) * cz_w
					heights[idx] = maxf(heights[idx], lerpf(heights[idx], 42.0, lw))
				elif wp.x >= 274.0 and wp.x <= 316.0:
					var rw := smoothstep(274.0, 281.0, wp.x) * (1.0 - smoothstep(304.0, 316.0, wp.x)) * cz_w
					heights[idx] = maxf(heights[idx], lerpf(heights[idx], 42.0, rw))

	# Clean flat pad for new Lookout D Treasure Islet (176, 298) & Bridge_S_A ledge (178, 226)
	_apply_flat_pad(heights, land, w, h, 176.0, 298.0, 6.5, 19.0, 8.0, true)
	_apply_flat_pad(heights, land, w, h, 178.0, 226.0, 6.5, 16.0, 8.0, true)
	# Flat gate pad at Graveyard Entrance Gate (262, 106, y=22.0m) + smooth road through Mine D -> Gate -> Village E!
	_apply_flat_pad(heights, land, w, h, 262.0, 106.0, 22.0, 11.0, 7.0, true)
	_carve_sloped_road_polyline(heights, road, land, w, h, [
		Vector3(266.0, 34.0,  74.0),
		Vector3(263.0, 27.0,  90.0),
		Vector3(262.0, 22.0, 106.0),
		Vector3(260.0, 18.0, 122.0),
		Vector3(259.0, 14.0, 138.0),
	], 6.5, 8.0, true)

	# Generous flat tabletop pad for the 18m x 28m Grand Ruined Gothic Chapel at (-14, 195, y=14.0m)!
	_apply_flat_pad(heights, land, w, h, -14.0, 195.0, 14.0, 28.0, 12.0, true)

	# =========================================================================
	# 6. RE-PACK 16-BIT HEIGHTMAP & FEATURE MASK SAFELY TO DISK!
	# =========================================================================
	var span_y := HEIGHT_MAX_Y - HEIGHT_MIN_Y
	for i in range(n):
		var o := i * 4
		var u16 := clampi(int(round(((heights[i] - HEIGHT_MIN_Y) / span_y) * 65535.0)), 0, 65535)
		hm_raw[o] = (u16 >> 8) & 0xFF
		hm_raw[o + 1] = u16 & 0xFF
		hm_raw[o + 2] = clampi(int(round(mtn[i] * 255.0)), 0, 255)
		hm_raw[o + 3] = 255
		ft_raw[o] = clampi(int(round(clampf(road[i], 0.0, 1.0) * 255.0)), 0, 255)
		ft_raw[o + 1] = clampi(int(round(clampf(river[i], 0.0, 1.0) * 255.0)), 0, 255)
		ft_raw[o + 2] = clampi(int(round(clampf(beach[i], 0.0, 1.0) * 255.0)), 0, 255)
		ft_raw[o + 3] = clampi(int(round(clampf(land[i], 0.0, 1.0) * 255.0)), 0, 255)

	var out_hm := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, hm_raw)
	var out_ft := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, ft_raw)
	var e1 := out_hm.save_png(hm_abs)
	var e2 := out_ft.save_png(ft_abs)
	if e1 != OK or e2 != OK:
		push_error("Failed saving Wakeshore v3 terrain PNGs: %d / %d" % [e1, e2])
	else:
		print("Wakeshore v3 resculpt complete! SW trimmed, Cave Overlook carved, Mine C climb road built, Lookout B removed, North Peninsula elevated to 35-36m, Lookout D moved closer, Graveyard Gate chokepoint & Chapel pad sculpted.")
