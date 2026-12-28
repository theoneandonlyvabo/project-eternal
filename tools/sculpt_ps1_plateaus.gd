extends SceneTree

# ETERNAFALL — Deterministic PS1 Tabletop Plateau & Road-Pass Sculptor for Wakeshore
# Converts Wakeshore into an authentic PS1 / N64 flat-plateau world:
#   - 6 crisp flat tabletop tiers: 4.5m, 14.0m, 26.0m, 35.0m, 46.0m, 64.0m
#   - Wide literally-flat playable plateaus (<4 deg) separated by bold sheer cliff walls (45-75 deg)
#   - Main roads carve flat ~14m tabletop terraces along their plateau tier (zero side-slope tilt!)
#     and ONLY ramp smoothly across short intentional passes (~40m) at true along-road tier crossings
#   - Preserves 100% of island coastline, ocean/fjord/Sea Cave water, landmarks, bridges & U-rivers
#
# Run:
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

# Explicit landmark tabletop pads: [world_x, world_z, target_tier_y, flat_radius_m, blend_m]
const LANDMARK_PADS: Array = [
	[-580.0, -339.0, 14.0, 26.0, 10.0], # lookout_a_nw_islet
	[-574.0, -335.0, 14.0, 16.0,  6.0], # Bridge_NW_A
	[-502.0, -300.0, 14.0, 20.0,  8.0], # Bridge_NW_B
	[ 108.0, -352.0,  4.5, 16.0,  6.0], # Bridge_NE_A
	[ 164.0, -359.0,  4.5, 16.0,  6.0], # Bridge_NE_B
	[ 198.0, -364.0, 14.0, 18.0,  8.0], # lookout_b_ne_islet
	[ 196.0, -376.0, 14.0, 16.0,  8.0], # GreatBridge launch pad
	[ 572.0,  -27.0, 14.0, 24.0, 10.0], # lookout_c_east_cape
	[ 178.0,  236.0,  4.5, 18.0,  8.0], # Bridge_S_A
	[ 176.0,  353.0,  4.5, 24.0,  8.0], # Bridge_S_B + lookout_d_south_islet
	[-486.0,   48.0, 14.0, 36.0, 10.0], # village_a_sw
	[-133.0, -260.0, 14.0, 36.0, 10.0], # village_b_nw_bay
	[ -14.0, -374.0, 14.0, 34.0, 10.0], # village_c_north_pen
	[ 220.0,  -66.0, 35.0, 42.0, 10.0], # village_d_central_hub (>30m spawn tier!)
	[ 259.0,  138.0, 14.0, 36.0, 10.0], # village_e_se_beach
	[-112.0, -145.0, 46.0, 28.0, 10.0], # mine_a
	[  29.0, -378.0, 14.0, 22.0,  8.0], # mine_b_north_pen
	[ 198.0, -138.0, 64.0, 28.0, 10.0], # mine_c
	[ 266.0,   74.0, 35.0, 24.0,  8.0], # mine_d
	[ 266.0, -217.0, 14.0, 34.0, 10.0], # fort_ne_coast
	[ -14.0,  195.0, 26.0, 34.0, 10.0], # ruined_temple_south
	[ 160.0,  -40.0, 26.0, 14.0,  5.0], # LadderTop cliff rim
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


func _snap_tier(y: float) -> float:
	if y <= 2.2:
		return y
	var t_idx := 0
	for c in CUTS:
		if y >= c:
			t_idx += 1
	return TIERS[t_idx]


func _quantize_plateau(y: float) -> float:
	# Hard PS1 tabletop terrace curve: flat 0-deg interior + crisp sheer cliff wall at CUTS!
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

	# Step 3: Stamp flat tabletop pads on every major landmark & bridge landing!
	for pad in LANDMARK_PADS:
		var wx: float = float(pad[0]); var wz: float = float(pad[1])
		var ty: float = float(pad[2]); var r_flat: float = float(pad[3]); var r_blend: float = float(pad[4])
		var r_tot := r_flat + r_blend
		var c_px := _world_to_px(wx, wz, w, h)
		var rx := int(ceilf(r_tot / dx)) + 1
		var rz := int(ceilf(r_tot / dz)) + 1
		for py in range(maxi(1, int(c_px.y) - rz), mini(h - 1, int(c_px.y) + rz + 1)):
			var row := py * w
			for px in range(maxi(1, int(c_px.x) - rx), mini(w - 1, int(c_px.x) + rx + 1)):
				var idx := row + px
				if land[idx] < 0.70 or river[idx] > 0.12:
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

	# Step 4A: FLAT ROAD-SHELF TERRACING!
	# Every main road pixel snaps to a clean dominant walkable plateau tier (<=35m so roads NEVER needlessly
	# climb 46m mountain shoulders and plunge back down!) and carves a wide ~22m flat PS1 plateau terrace!
	var r_tier := PackedFloat32Array(); r_tier.resize(n)
	for i in range(n):
		if road[i] >= 0.12 and land[i] >= 0.72 and river[i] < 0.15:
			r_tier[i] = minf(35.0, _snap_tier(out[i]))
		else:
			r_tier[i] = -999.0

	# Strong along-road tier consolidation (14 passes -> long flat plateau stretches, zero rapid tier hopping!)
	for _sm in range(14):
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

	# Carve generous flat ~22m-wide roadbed terrace onto `out` at each road pixel's exact plateau tier!
	var shelf_h := PackedFloat32Array(); shelf_h.resize(n)
	var shelf_w := PackedFloat32Array(); shelf_w.resize(n)
	for py in range(3, h - 3):
		var row := py * w
		for px in range(3, w - 3):
			var idx := row + px
			if r_tier[idx] < -500.0 or road[idx] < 0.14:
				continue
			var ty := r_tier[idx]
			for dy_i in range(-3, 4):
				for dx_i in range(-3, 4):
					var d2 := float(dx_i * dx_i + dy_i * dy_i)
					if d2 > 10.0:
						continue
					var nbi: int = (py + dy_i) * w + (px + dx_i)
					if land[nbi] < 0.72 or river[nbi] > 0.14:
						continue
					var wt := 1.0 if d2 <= 5.0 else 0.55
					if wt > shelf_w[nbi]:
						shelf_w[nbi] = wt
						shelf_h[nbi] = ty
	for i in range(n):
		if shelf_w[i] > 0.0:
			out[i] = lerpf(out[i], shelf_h[i], shelf_w[i])

	# Step 4B: SHORT INTENTIONAL CLIFF-PASS RAMPS AT TRUE ALONG-ROAD TIER CROSSINGS ONLY!
	var pass_mask := PackedByteArray(); pass_mask.resize(n)
	for py in range(2, h - 2):
		var row := py * w
		for px in range(2, w - 2):
			var idx := row + px
			if r_tier[idx] < -500.0:
				continue
			var my_t := r_tier[idx]
			var is_crossing := false
			for dy_i in range(-2, 3):
				for dx_i in range(-2, 3):
					var nbi: int = (py + dy_i) * w + (px + dx_i)
					if r_tier[nbi] > -500.0 and absf(r_tier[nbi] - my_t) > 4.0:
						is_crossing = true
						break
				if is_crossing:
					break
			if is_crossing:
				pass_mask[idx] = 1

	# Dilate ONLY along road pixels by 7 steps (~25m each side -> clean ~11-14 deg PS1 pass ramp!)
	for _d in range(7):
		var next_m := pass_mask.duplicate()
		for py in range(1, h - 1):
			var row := py * w
			for px in range(1, w - 1):
				var idx := row + px
				if pass_mask[idx] == 1 or r_tier[idx] < -500.0:
					continue
				if pass_mask[idx - 1] == 1 or pass_mask[idx + 1] == 1 or pass_mask[idx - w] == 1 or pass_mask[idx + w] == 1:
					next_m[idx] = 1
		pass_mask = next_m

	# Widen each carved road pass sideways by 3 pixels (~22m wide flat-cross-section canyon pass!)
	var pass_weight := PackedFloat32Array(); pass_weight.resize(n)
	for i in range(n):
		pass_weight[i] = 1.0 if pass_mask[i] == 1 else 0.0
	for _ws in range(3):
		var nw := pass_weight.duplicate()
		for py in range(1, h - 1):
			var row := py * w
			for px in range(1, w - 1):
				var idx := row + px
				if land[idx] < 0.70 or river[idx] > 0.16:
					continue
				var mx := maxf(maxf(pass_weight[idx - 1], pass_weight[idx + 1]), maxf(pass_weight[idx - w], pass_weight[idx + w]))
				nw[idx] = maxf(pass_weight[idx], mx * 0.80)
		pass_weight = nw

	# Solve smooth even ramp strictly inside each short cliff pass (leaving 100% of flat plateau roads untouched!)
	for _iter in range(52):
		var nxt := out.duplicate()
		for py in range(1, h - 1):
			var row := py * w
			for px in range(1, w - 1):
				var idx := row + px
				var pw := pass_weight[idx]
				if pw < 0.20 or river[idx] > 0.16:
					continue
				var sum := 0.0
				var wt := 0.0
				for nb in [idx - 1, idx + 1, idx - w, idx + w]:
					if land[nb] >= 0.68 and river[nb] <= 0.16:
						var rb := 8.0 if (road[nb] >= 0.14 or pass_weight[nb] >= 0.65) else 0.08
						sum += out[nb] * rb
						wt += rb
				if wt > 0.0:
					nxt[idx] = lerpf(out[idx], sum / wt, pw * 0.82)
		out = nxt

	# Step 5: Re-enforce crisp concave U-shaped river troughs strictly below flanking plateaus!
	for py in range(2, h - 2):
		var row := py * w
		for px in range(2, w - 2):
			var idx := row + px
			var rw := river[idx]
			if rw <= 0.06 or land[idx] < 0.40:
				continue
			var min_bank := 999.0
			for dy_i in [-4, 0, 4]:
				for dx_i in [-4, 0, 4]:
					if dx_i == 0 and dy_i == 0:
						continue
					var nbx := clampi(px + dx_i, 0, w - 1)
					var nby := clampi(py + dy_i, 0, h - 1)
					var nbi := nby * w + nbx
					if river[nbi] < 0.05 and land[nbi] > 0.75:
						min_bank = minf(min_bank, out[nbi])
			if min_bank < 900.0:
				var trough_depth := 3.6 * smoothstep(0.06, 0.65, rw)
				var target_bed := maxf(-1.2, min_bank - trough_depth)
				out[idx] = minf(out[idx], lerpf(out[idx], target_bed, smoothstep(0.06, 0.38, rw)))

	# Step 6: Save lossless 16-bit RG heightmap PNG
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
		print("Sculpted flat PS1 tabletop plateaus + terraced road shelves -> ", HM_PATH)
