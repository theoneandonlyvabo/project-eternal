extends SceneTree
# Carves strictly monotonic downhill riverbeds (Y_high -> Y_low, NEVER uphill!) into
# assets/terrain/wakeshore_heightmap.png and updates the river channel mask in wakeshore_features.png.
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/fix_wakeshore_rivers_monotonic.gd

const HM_PATH := "res://assets/terrain/wakeshore_heightmap.png"
const FT_PATH := "res://assets/terrain/wakeshore_features.png"

const WORLD_MIN_X := -720.0
const WORLD_MAX_X := 720.0
const WORLD_MIN_Z := -464.0
const WORLD_MAX_Z := 464.0
const HEIGHT_MIN_Y := -22.0
const HEIGHT_MAX_Y := 118.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var hm_abs := ProjectSettings.globalize_path(HM_PATH)
	var ft_abs := ProjectSettings.globalize_path(FT_PATH)
	var hm := Image.load_from_file(hm_abs)
	var ft := Image.load_from_file(ft_abs)
	if hm == null or ft == null:
		push_error("Failed to load Wakeshore terrain PNGs")
		quit(1)
		return
	hm.convert(Image.FORMAT_RGBA8)
	ft.convert(Image.FORMAT_RGBA8)

	var w := hm.get_width()
	var h := hm.get_height()
	var heights := PackedFloat32Array()
	heights.resize(w * h)
	var mtn := PackedByteArray()
	mtn.resize(w * h)
	var hm_raw := hm.get_data()
	for i in range(w * h):
		var o := i * 4
		var norm := (float(hm_raw[o]) + float(hm_raw[o + 1]) / 255.0) / 255.0
		heights[i] = HEIGHT_MIN_Y + norm * (HEIGHT_MAX_Y - HEIGHT_MIN_Y)
		mtn[i] = hm_raw[o + 2]

	var ft_raw := ft.get_data()
	# Clear stale green-channel river mask on land so we repaint strictly monotonic channels cleanly
	for i in range(w * h):
		ft_raw[i * 4 + 1] = 0

	# All 5 strictly monotonic downhill river systems (headwater high Y -> mouth low Y <= sea/lake!)
	# Format: Array of [x, z, target_bed_y, half_width_m]
	var river_specs: Array = [
		# 1. NW Mountain Stream -> Western Fjord
		[
			Vector4(-148.0, -152.0, 21.0, 7.5),
			Vector4(-156.0, -120.0, 14.5, 8.0),
			Vector4(-172.0,  -88.0,  4.0, 8.5),
			Vector4(-192.0,  -62.0, -2.5, 9.5),
		],
		# 2. Central Highland Stream (unified old Rivers 3 + 2) -> Inland Lake (strictly East->West downhill!)
		[
			Vector4(126.0,  22.0, 16.0, 7.5),
			Vector4(110.0, -12.0, 12.2, 8.0),
			Vector4( 78.0, -34.0,  9.2, 8.5),
			Vector4( 36.0, -12.0,  6.4, 8.5),
			Vector4(  6.0, -22.0,  4.2, 8.8),
			Vector4(-16.0, -54.0,  1.4, 9.2),
			Vector4(-44.0, -78.0, -2.4, 10.0),
		],
		# 3. Southern Graveyard Main Stream (flows cleanly east of Grand Ruined Chapel pad at X=16..22!) -> South Sea
		[
			Vector4( 36.0, 120.0, 11.8, 7.5),
			Vector4( 24.0, 158.0,  8.6, 8.2),
			Vector4( 16.0, 198.0,  5.6, 8.5),
			Vector4(  4.0, 240.0,  2.4, 9.0),
			Vector4(-18.0, 278.0, -2.8, 10.0),
		],
		# 4. Southern Graveyard East Tributary -> joins Southern Main Stream cleanly at (18, 186, y=6.4)
		[
			Vector4(122.0, 116.0, 16.2, 7.0),
			Vector4( 90.0, 145.0, 11.6, 7.5),
			Vector4( 56.0, 168.0,  8.4, 7.8),
			Vector4( 18.0, 186.0,  6.4, 8.0),
		],
		# 5. SE Coastal Stream -> SE Bay
		[
			Vector4(367.0, 131.0,  9.6, 7.5),
			Vector4(338.0, 159.0,  3.2, 8.0),
			Vector4(310.0, 170.0, -0.4, 8.5),
			Vector4(284.0, 159.0, -2.8, 9.5),
		],
	]

	for r_pts in river_specs:
		var samples: Array[Vector4] = []
		for si in range(r_pts.size() - 1):
			var a: Vector4 = r_pts[si]
			var b: Vector4 = r_pts[si + 1]
			var dist := Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y))
			var steps := maxi(4, int(ceilf(dist / 2.2)))
			for k in range(steps):
				var t := float(k) / float(steps)
				samples.append(a.lerp(b, t))
		samples.append(r_pts[r_pts.size() - 1] as Vector4)

		# Guarantee strictly non-increasing target bed elevation along sample polyline
		for si in range(1, samples.size()):
			if samples[si].z > samples[si - 1].z:
				samples[si].z = samples[si - 1].z

		for sp: Vector4 in samples:
			var cx := sp.x
			var cz := sp.y
			var bed_y := sp.z
			var hw := sp.w
			var bank_r := hw + 10.0
			var min_px := maxi(0, int(floorf(((cx - bank_r) - WORLD_MIN_X) / (WORLD_MAX_X - WORLD_MIN_X) * float(w - 1))))
			var max_px := mini(w - 1, int(ceilf(((cx + bank_r) - WORLD_MIN_X) / (WORLD_MAX_X - WORLD_MIN_X) * float(w - 1))))
			var min_py := maxi(0, int(floorf(((cz - bank_r) - WORLD_MIN_Z) / (WORLD_MAX_Z - WORLD_MIN_Z) * float(h - 1))))
			var max_py := mini(h - 1, int(ceilf(((cz + bank_r) - WORLD_MIN_Z) / (WORLD_MAX_Z - WORLD_MIN_Z) * float(h - 1))))

			for py in range(min_py, max_py + 1):
				var wz := WORLD_MIN_Z + (float(py) / float(h - 1)) * (WORLD_MAX_Z - WORLD_MIN_Z)
				for px in range(min_px, max_px + 1):
					var wx := WORLD_MIN_X + (float(px) / float(w - 1)) * (WORLD_MAX_X - WORLD_MIN_X)
					var d := Vector2(wx - cx, wz - cz).length()
					if d > bank_r:
						continue
					var idx := py * w + px
					var cur_h := heights[idx]
					# Concave U-shaped riverbed carving: ONLY lowers higher terrain down to bed_y (or raises deep holes smoothly inside core)
					if d <= hw * 0.65:
						var core_t := 1.0 - (d / (hw * 0.65))
						var target_y := bed_y + (1.0 - core_t) * 0.35
						heights[idx] = minf(cur_h, target_y) if cur_h > target_y else lerpf(cur_h, target_y, 0.55)
						var rv_val := int(roundf(clampf(lerpf(0.65, 1.0, core_t), 0.0, 1.0) * 255.0))
						if rv_val > ft_raw[idx * 4 + 1]:
							ft_raw[idx * 4 + 1] = rv_val
					elif d <= bank_r:
						var wall_t := clampf((d - hw * 0.65) / (bank_r - hw * 0.65), 0.0, 1.0)
						var smooth_w := wall_t * wall_t * (3.0 - 2.0 * wall_t)
						var bank_target := lerpf(bed_y + 0.35, maxf(cur_h, bed_y + 2.8), smooth_w)
						if cur_h > bank_target:
							heights[idx] = lerpf(cur_h, bank_target, 1.0 - smooth_w * 0.65)
						if d <= hw:
							var rv_edge := int(roundf(clampf(1.0 - (d - hw * 0.65) / (hw * 0.35), 0.0, 1.0) * 165.0))
							if rv_edge > ft_raw[idx * 4 + 1]:
								ft_raw[idx * 4 + 1] = rv_edge

	# Pack heights back into 16-bit RG channels losslessly
	var out_hm := PackedByteArray()
	out_hm.resize(w * h * 4)
	for i in range(w * h):
		var norm := clampf((heights[i] - HEIGHT_MIN_Y) / (HEIGHT_MAX_Y - HEIGHT_MIN_Y), 0.0, 1.0)
		var q := clampf(norm * 255.0, 0.0, 255.0)
		var r_hi := int(floorf(q))
		var g_lo := int(clampf(roundf((q - float(r_hi)) * 255.0), 0.0, 255.0))
		if r_hi >= 255:
			r_hi = 255
			g_lo = 0
		var o := i * 4
		out_hm[o] = r_hi
		out_hm[o + 1] = g_lo
		out_hm[o + 2] = mtn[i]
		out_hm[o + 3] = 255

	var img_hm_out := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out_hm)
	var img_ft_out := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, ft_raw)
	img_hm_out.save_png(hm_abs)
	img_ft_out.save_png(ft_abs)
	print("Carved strictly monotonic downhill riverbeds into wakeshore_heightmap.png & wakeshore_features.png!")
	quit(0)
