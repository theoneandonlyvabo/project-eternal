extends SceneTree

# ETERNAFALL — Organic Wilderness Footpath & Y-Fork Junction Sculptor for Wakeshore
# Re-authors ONLY the R (road) channel of `assets/terrain/wakeshore_features.png` (leaving rivers, beach & land
# 100% intact!) so NO natural footpath is straight, ruler-symmetric, or meets at sharp 90-deg T/X corners:
#   1. Asymmetric multi-frequency meander warp (strictly constrained to dry walkable terrain!)
#   2. Wide sweeping curved fillets & asymmetric trodden-earth clearings at all 5 road junctions
#      (turns every sharp 90-deg T-junction into a natural curved Y-fork / grassy island split!)
#   3. Independent asymmetric left/right edge erosion & organic width pinching/widening along trails
#   4. Smooth feathered falloff so both fragment shader & DynamicGrassBubble blend organically!
#
# Run (idempotent when reset from clean base features mask):
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/organic_roads.gd

const FT_PATH := "res://assets/terrain/wakeshore_features.png"
const HM_PATH := "res://assets/terrain/wakeshore_heightmap.png"

const WORLD_MIN_X: float = -720.0
const WORLD_MAX_X: float = 720.0
const WORLD_MIN_Z: float = -464.0
const WORLD_MAX_Z: float = 464.0
const HEIGHT_MIN_Y: float = -22.0
const HEIGHT_MAX_Y: float = 118.0

# All 5 detected road junctions in Wakeshore (world XZ) -> converted from 90-deg T-corners to sweeping Y-forks!
const JUNCTIONS: Array[Vector2] = [
	Vector2( 135.0, -201.0), # North Peninsula / Fort NE split
	Vector2(-283.0, -115.0), # Western Bay / SW Village split
	Vector2( 153.0,  -90.0), # Central Crossroads (was sharp 90-deg T!)
	Vector2( 424.0,  -65.0), # East Cape split (was sharp 90-deg T!)
	Vector2( 247.0,  -54.0), # Village D Central Hub fork
]


func _initialize() -> void:
	_run()
	quit(0)


func _sample_f(arr: PackedFloat32Array, fx: float, fy: float, w: int, h: int) -> float:
	var x0 := clampi(int(floor(fx)), 0, w - 1)
	var y0 := clampi(int(floor(fy)), 0, h - 1)
	var x1 := mini(w - 1, x0 + 1)
	var y1 := mini(h - 1, y0 + 1)
	var tx := clampf(fx - float(x0), 0.0, 1.0)
	var ty := clampf(fy - float(y0), 0.0, 1.0)
	return lerpf(
		lerpf(arr[y0 * w + x0], arr[y0 * w + x1], tx),
		lerpf(arr[y1 * w + x0], arr[y1 * w + x1], tx),
		ty
	)


func _run() -> void:
	var ft_abs := ProjectSettings.globalize_path(FT_PATH)
	var hm_abs := ProjectSettings.globalize_path(HM_PATH)
	var ft_img := Image.load_from_file(ft_abs)
	var hm_img := Image.load_from_file(hm_abs)
	if ft_img == null or hm_img == null:
		push_error("Cannot load wakeshore_features.png or wakeshore_heightmap.png")
		return
	ft_img.convert(Image.FORMAT_RGBA8)
	hm_img.convert(Image.FORMAT_RGBA8)

	var w := ft_img.get_width()
	var h := ft_img.get_height()
	var n := w * h
	var ft_raw := ft_img.get_data()
	var hm_raw := hm_img.get_data()
	var inv_u16 := (HEIGHT_MAX_Y - HEIGHT_MIN_Y) / 65535.0
	var inv_u8 := 1.0 / 255.0

	var road := PackedFloat32Array(); road.resize(n)
	var river := PackedFloat32Array(); river.resize(n)
	var land := PackedFloat32Array(); land.resize(n)
	var heights := PackedFloat32Array(); heights.resize(n)

	for i in range(n):
		var o := i * 4
		road[i] = float(ft_raw[o]) * inv_u8
		river[i] = float(ft_raw[o + 1]) * inv_u8
		land[i] = float(ft_raw[o + 3]) * inv_u8
		var u16 := (int(hm_raw[o]) << 8) | int(hm_raw[o + 1])
		heights[i] = HEIGHT_MIN_Y + float(u16) * inv_u16

	# Compute walkable safety mask (dry land + reasonable slope so warped footpaths NEVER climb cliffs or dip wet!)
	var dx := (WORLD_MAX_X - WORLD_MIN_X) / float(w - 1)
	var dz := (WORLD_MAX_Z - WORLD_MIN_Z) / float(h - 1)
	var safe := PackedFloat32Array(); safe.resize(n)
	for py in range(1, h - 1):
		var row := py * w
		for px in range(1, w - 1):
			var idx := row + px
			if land[idx] < 0.78 or heights[idx] < 1.6:
				safe[idx] = 0.0
				continue
			var gx := (heights[idx + 1] - heights[idx - 1]) / (2.0 * dx)
			var gz := (heights[idx + w] - heights[idx - w]) / (2.0 * dz)
			var deg := rad_to_deg(atan(sqrt(gx * gx + gz * gz)))
			var base_safe := 1.0 - smoothstep(22.0, 36.0, deg)
			# Protect existing road centerline continuity across cliff-pass ramps (never break a road!)
			if road[idx] >= 0.35 and land[idx] >= 0.78 and heights[idx] >= 1.2:
				base_safe = maxf(base_safe, 0.80)
			safe[idx] = base_safe

	# Step 1: Close any tiny 2-3px accidental road break (e.g. near Fort NE coast) via gentle morphological close
	# ONLY on dry walkable land!
	var filled := road.duplicate()
	for _c in range(2):
		var nxt := filled.duplicate()
		for py in range(2, h - 2):
			var row := py * w
			for px in range(2, w - 2):
				var idx := row + px
				if safe[idx] < 0.5 or filled[idx] > 0.45:
					continue
				var hi_pair := (filled[idx - 2] > 0.55 and filled[idx + 2] > 0.55) or (filled[idx - 2 * w] > 0.55 and filled[idx + 2 * w] > 0.55)
				var diag_pair := (filled[idx - 2 * w - 2] > 0.55 and filled[idx + 2 * w + 2] > 0.55) or (filled[idx - 2 * w + 2] > 0.55 and filled[idx + 2 * w - 2] > 0.55)
				if hi_pair or diag_pair:
					nxt[idx] = maxf(filled[idx], 0.80)
		filled = nxt

	# Step 2: Build smooth rounded Y-fillet curves at EVERY road junction (destroys ALL 90-deg T-corners!)
	# At each junction, blur the road field with a large organic radius (~24m = 6.5 px) and blend via smooth-max
	# so perpendicular branches flare into wide sweeping curved corners instead of sharp 90-deg angles!
	var junc_blur := filled.duplicate()
	for _b in range(10):
		var nxt := junc_blur.duplicate()
		for py in range(1, h - 1):
			var row := py * w
			for px in range(1, w - 1):
				var idx := row + px
				var wx := WORLD_MIN_X + (float(px) / float(w - 1)) * (WORLD_MAX_X - WORLD_MIN_X)
				var wz := WORLD_MIN_Z + (float(py) / float(h - 1)) * (WORLD_MAX_Z - WORLD_MIN_Z)
				var near_j := false
				for jp in JUNCTIONS:
					if Vector2(wx, wz).distance_squared_to(jp) < 42.0 * 42.0:
						near_j = true
						break
				if not near_j or safe[idx] < 0.35:
					continue
				nxt[idx] = (
					junc_blur[idx] * 2.0
					+ junc_blur[idx - 1] + junc_blur[idx + 1]
					+ junc_blur[idx - w] + junc_blur[idx + w]
					+ (junc_blur[idx - w - 1] + junc_blur[idx - w + 1] + junc_blur[idx + w - 1] + junc_blur[idx + w + 1]) * 0.5
				) / 8.0
		junc_blur = nxt

	var rounded := filled.duplicate()
	var n_junc := FastNoiseLite.new()
	n_junc.seed = 4091
	n_junc.noise_type = FastNoiseLite.TYPE_SIMPLEX
	n_junc.frequency = 0.045

	for py in range(2, h - 2):
		var row := py * w
		for px in range(2, w - 2):
			var idx := row + px
			if safe[idx] < 0.35:
				continue
			var wx := WORLD_MIN_X + (float(px) / float(w - 1)) * (WORLD_MAX_X - WORLD_MIN_X)
			var wz := WORLD_MIN_Z + (float(py) / float(h - 1)) * (WORLD_MAX_Z - WORLD_MIN_Z)
			var j_w := 0.0
			var island_cut := 0.0
			for ji in range(JUNCTIONS.size()):
				var jp := JUNCTIONS[ji]
				var d := Vector2(wx, wz).distance_to(jp)
				if d < 40.0:
					j_w = maxf(j_w, 1.0 - smoothstep(10.0, 40.0, d))
					# Carve an organic off-center grassy island right inside wide Y-fork clearings
					# so junctions split gracefully around natural grass/rock instead of forming 90-deg T-corners!
					var ang := float(ji) * 2.1 + 0.55
					var isl_c := jp + Vector2(cos(ang), sin(ang)) * 8.2
					var di := Vector2(wx, wz).distance_to(isl_c) + n_junc.get_noise_2d(wx * 1.4, wz * 1.4) * 3.0
					if di < 6.4:
						island_cut = maxf(island_cut, (1.0 - smoothstep(2.2, 6.4, di)) * 0.68)
			if j_w > 0.01:
				var asym := n_junc.get_noise_2d(wx, wz) * 0.14
				var fillet := smoothstep(0.09 + asym, 0.32 + asym, junc_blur[idx]) * safe[idx]
				rounded[idx] = clampf(maxf(filled[idx], fillet * j_w * 0.96) - island_cut, 0.0, 1.0)

	# Step 3: Asymmetric Multi-Frequency Domain Warp + Organic Width Variation (ZERO ruler-straight / symmetric bands!)
	var n_wx := FastNoiseLite.new()
	n_wx.seed = 2027; n_wx.noise_type = FastNoiseLite.TYPE_SIMPLEX; n_wx.frequency = 0.018
	var n_wz := FastNoiseLite.new()
	n_wz.seed = 3079; n_wz.noise_type = FastNoiseLite.TYPE_SIMPLEX; n_wz.frequency = 0.019
	var n_edge := FastNoiseLite.new()
	n_edge.seed = 5113; n_edge.noise_type = FastNoiseLite.TYPE_SIMPLEX; n_edge.frequency = 0.058
	var n_width := FastNoiseLite.new()
	n_width.seed = 7211; n_width.noise_type = FastNoiseLite.TYPE_SIMPLEX; n_width.frequency = 0.014

	var out_road := PackedFloat32Array(); out_road.resize(n)
	for py in range(2, h - 2):
		var row := py * w
		for px in range(2, w - 2):
			var idx := row + px
			if safe[idx] < 0.25:
				out_road[idx] = 0.0
				continue
			var wx := WORLD_MIN_X + (float(px) / float(w - 1)) * (WORLD_MAX_X - WORLD_MIN_X)
			var wz := WORLD_MIN_Z + (float(py) / float(h - 1)) * (WORLD_MAX_Z - WORLD_MIN_Z)

			# Only allow lateral meander warp where terrain is flat & dry (protects cliff edges & fords!)
			var warp_amp := 1.85 * safe[idx]
			if river[idx] > 0.15 or (road[idx] >= 0.35 and safe[idx] <= 0.82):
				warp_amp *= 0.20
			var off_x := (n_wx.get_noise_2d(wx, wz) * 1.20 + n_edge.get_noise_2d(wx, wz) * 0.45) * warp_amp
			var off_y := (n_wz.get_noise_2d(wx, wz) * 1.20 + n_edge.get_noise_2d(wx + 91.0, wz - 47.0) * 0.45) * warp_amp

			var v_warped := _sample_f(rounded, float(px) + off_x, float(py) + off_y, w, h)
			# Asymmetric edge modulation (organic pinching & widening — never mirrored left vs right!)
			var w_mod := n_width.get_noise_2d(wx, wz) * 0.16 + n_edge.get_noise_2d(wx * 1.3, wz * 1.3) * 0.14
			var shaped := clampf(smoothstep(0.14 + w_mod, 0.76 + w_mod * 0.4, v_warped), 0.0, 1.0)
			# Preserve minimum continuous backbone on steep cliff passes so roads never disconnect!
			if road[idx] >= 0.50 and safe[idx] >= 0.75:
				shaped = maxf(shaped, 0.68)
			out_road[idx] = shaped * clampf(safe[idx] * 1.25, 0.0, 1.0)

	# Step 4: One soft anti-aliased feather pass so bilinear GPU sampling is silky smooth (zero staircase jaggies!)
	var final_r := out_road.duplicate()
	for py in range(1, h - 1):
		var row := py * w
		for px in range(1, w - 1):
			var idx := row + px
			var avg := (
				out_road[idx] * 4.0
				+ out_road[idx - 1] + out_road[idx + 1]
				+ out_road[idx - w] + out_road[idx + w]
			) / 8.0
			final_r[idx] = avg if safe[idx] >= 0.25 else 0.0

	# Write ONLY the R channel back to wakeshore_features.png (G=river, B=beach, A=land untouched!)
	for i in range(n):
		ft_raw[i * 4] = clampi(int(round(final_r[i] * 255.0)), 0, 255)

	var out_img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, ft_raw)
	var err := out_img.save_png(ft_abs)
	if err != OK:
		push_error("Failed saving wakeshore_features.png: %d" % err)
	else:
		print("Sculpted organic asymmetric footpaths & curved Y-fork junctions -> ", FT_PATH)
