extends SceneTree

# Reroutes the Spawn Canyon North Fork road in `assets/terrain/wakeshore_features.png` (R channel ONLY):
#   1. Erases the old submerged road pixels that ran underwater across the river mouth
#      from (-56, -88) to (-12, -74) and deep inside the river canyon under the new Natural Rock Land-Bridge.
#   2. Paints a clean, organic, 100% dry dirt footpath along the already-flat 13m-14m Western Lakeside Ridge
#      connecting the Spawn Canyon Y-fork (-52, -52) north to (-64, -92) -> Mine A / Village B!
#
# Run:
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://tools/reroute_spawn_canyon_road.gd

const FT_PATH := "res://assets/terrain/wakeshore_features.png"
const HM_PATH := "res://assets/terrain/wakeshore_heightmap.png"

const WORLD_MIN_X: float = -720.0
const WORLD_MAX_X: float = 720.0
const WORLD_MIN_Z: float = -464.0
const WORLD_MAX_Z: float = 464.0
const HEIGHT_MIN_Y: float = -22.0
const HEIGHT_MAX_Y: float = 118.0


func _initialize() -> void:
	_run()
	quit(0)


static func _seg_dist_2d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-6:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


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
	var ft_raw := ft_img.get_data()
	var hm_raw := hm_img.get_data()
	var inv_u16 := (HEIGHT_MAX_Y - HEIGHT_MIN_Y) / 65535.0

	# New dry Western Lakeside Ridge polyline from Y-fork (-52, -52) -> Mine A road (-68, -94)
	var ridge_poly: Array[Vector2] = [
		Vector2(-52.0, -52.0),
		Vector2(-57.0, -58.0),
		Vector2(-60.0, -66.0),
		Vector2(-63.5, -75.0),
		Vector2(-65.0, -83.0),
		Vector2(-64.5, -90.0),
		Vector2(-68.0, -94.0),
	]
	# Natural Rock Bridge clean dry approach aprons
	var approach_segs: Array = [
		[Vector2(-56.0, -48.0), Vector2(-47.0, -50.5)],
		[Vector2(-7.0, -72.0), Vector2(4.0, -74.0)],
	]

	var n_noise := FastNoiseLite.new()
	n_noise.seed = 4077
	n_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	n_noise.frequency = 0.065

	var erased := 0
	var painted := 0
	for py in range(h):
		var wz := WORLD_MIN_Z + (float(py) / float(h - 1)) * (WORLD_MAX_Z - WORLD_MIN_Z)
		if wz < -108.0 or wz > -36.0:
			continue
		for px in range(w):
			var wx := WORLD_MIN_X + (float(px) / float(w - 1)) * (WORLD_MAX_X - WORLD_MIN_X)
			if wx < -80.0 or wx > 10.0:
				continue
			var idx := py * w + px
			var o := idx * 4
			var u16 := (int(hm_raw[o]) << 8) | int(hm_raw[o + 1])
			var elev := HEIGHT_MIN_Y + float(u16) * inv_u16
			var p := Vector2(wx, wz)

			var road_val := float(ft_raw[o]) / 255.0

			# 1. Erase old submerged road stubs inside the river canyon mouth (where elev < 10.0m in the crossing box!)
			if wx >= -58.0 and wx <= -8.0 and wz >= -92.0 and wz <= -52.0 and elev < 10.5:
				if road_val > 0.01:
					road_val = 0.0
					erased += 1

			# 2. Paint organic dry dirt trail along the Western Lakeside Ridge (strictly where elev >= 11.2m!)
			var d_ridge := 1e9
			for si in range(ridge_poly.size() - 1):
				d_ridge = minf(d_ridge, _seg_dist_2d(p, ridge_poly[si], ridge_poly[si + 1]))
			var jit := n_noise.get_noise_2d(wx, wz) * 1.1
			var ridge_r := 4.4 + jit
			if d_ridge <= ridge_r + 2.5 and elev >= 10.8:
				var w_new := 1.0 - smoothstep(ridge_r - 1.6, ridge_r + 2.2, d_ridge)
				var elev_ok := smoothstep(10.8, 12.2, elev)
				var target := w_new * elev_ok * 0.94
				if target > road_val:
					road_val = target
					painted += 1

			# 3. Clean Y-fork clearing around (-53.5, -52.5) + bridge landing aprons
			var d_fork := p.distance_to(Vector2(-53.5, -52.5))
			if d_fork < 9.5 and elev >= 12.5:
				var fw := (1.0 - smoothstep(4.5, 9.5, d_fork)) * 0.92
				road_val = maxf(road_val, fw)
			for aseg: Array in approach_segs:
				var da := _seg_dist_2d(p, aseg[0] as Vector2, aseg[1] as Vector2)
				if da < 6.5 and elev >= 12.0:
					road_val = maxf(road_val, (1.0 - smoothstep(3.2, 6.5, da)) * 0.94)

			ft_raw[o] = clampi(int(roundf(road_val * 255.0)), 0, 255)

	var out_img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, ft_raw)
	var err := out_img.save_png(ft_abs)
	if err != OK:
		push_error("Failed saving wakeshore_features.png: %d" % err)
	else:
		print("Rerouted Spawn Canyon road (erased=%d submerged px, painted=%d dry ridge px) -> %s" % [erased, painted, FT_PATH])
