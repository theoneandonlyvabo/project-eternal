extends SceneTree

# ETERNAFALL — Context-Driven PSX Hero Prop Texture Generator
# Follows the Readability Test rule: identity-critical props with structural micro-components
# (e.g. a medieval dark-fantasy door: outer frame, bottom threshold kick-plate, overlapping vertical
# planks, horizontal ledges, diagonal Z-brace, iron hinge straps + rivets/nails, wrought-iron handle)
# get dedicated higher resolution (64x128 Nearest, clean PS1 15-bit CLUT, zero dither) so a single
# texture patch makes the object unmistakably readable!
#
# Run:
#   godot --headless --path . -s res://tools/generate_psx_prop_textures.gd

const OUT_DIR := "res://assets/textures/props"
const PREVIEW_OUT := "/Users/bytedance/.gemini/antigravity/brain/5bc0ff86-425a-4a21-a768-532a56ce9dcb/scratch/psx_door_medieval_preview.png"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var door_img := _generate_medieval_door()
	var out_path := OUT_DIR + "/psx_door_medieval.png"
	if door_img.save_png(ProjectSettings.globalize_path(out_path)) != OK:
		push_error("Failed to save " + out_path)
		quit(1)
		return
	print("OK: Generated %s (%dx%d, medieval dark-fantasy door w/ micro-details)" % [out_path, door_img.get_width(), door_img.get_height()])

	# Save crisp 4x magnified preview for visual inspection
	var prev := door_img.duplicate() as Image
	prev.resize(door_img.get_width() * 4, door_img.get_height() * 4, Image.INTERPOLATE_NEAREST)
	prev.save_png(PREVIEW_OUT)
	quit(0)


func _h(x: int, y: int, s: int) -> float:
	var n := (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


func _quant15(c: Color) -> Color:
	return Color(
		clampf(floor(c.r * 16.0 + 0.5) / 16.0, 0.08, 0.88),
		clampf(floor(c.g * 16.0 + 0.5) / 16.0, 0.08, 0.86),
		clampf(floor(c.b * 16.0 + 0.5) / 16.0, 0.08, 0.84),
		1.0
	)


func _wood_grain(x: int, y: int, plank_id: int, base: Color, horizontal: bool = false) -> Color:
	var gx := y if horizontal else x
	var gy := x if horizontal else y
	var streak := sin(float(gx) * 0.85 + float(plank_id) * 2.1 + sin(float(gy) * 0.14) * 1.6) * 0.045
	var micro := (_h(gx, gy / 3, 19 + plank_id * 7) - 0.5) * 0.05
	var v_var := streak + micro
	return Color(base.r + v_var, base.g + v_var * 0.82, base.b + v_var * 0.62, 1.0)


func _generate_medieval_door() -> Image:
	var w := 64
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)

	# Balanced dark-fantasy weathered oak & wrought-iron palette (zero harsh shimmer!)
	var oak_plank := Color(0.42, 0.27, 0.16)
	var oak_frame := Color(0.30, 0.20, 0.12)
	var oak_brace := Color(0.47, 0.31, 0.19)
	var seam_dark := Color(0.14, 0.10, 0.08)
	var shadow_cast := Color(0.18, 0.13, 0.10)
	var iron_dark := Color(0.18, 0.20, 0.23)
	var iron_mid := Color(0.29, 0.32, 0.36)
	var iron_hi := Color(0.46, 0.48, 0.51)
	var brass_ring := Color(0.60, 0.49, 0.26)
	var brass_hi := Color(0.76, 0.64, 0.36)

	# 1. Base Layer: 5 Overlapping Vertical Medieval Oak Planks
	var plank_xs := [4, 15, 26, 37, 48, 60]
	for y in range(h):
		for x in range(w):
			var pid := 0
			var is_seam := false
			var is_plank_hi := false
			for i in range(plank_xs.size() - 1):
				if x >= plank_xs[i] and x < plank_xs[i + 1]:
					pid = i
					if x == plank_xs[i]:
						is_seam = true
					elif x == plank_xs[i] + 1:
						is_plank_hi = true
					break
			var tone_shift := ((_h(pid, 3, 11) - 0.5) * 0.09)
			var pcol := Color(oak_plank.r + tone_shift, oak_plank.g + tone_shift * 0.8, oak_plank.b + tone_shift * 0.6)
			var c := _wood_grain(x, y, pid, pcol, false)
			# Subtle vertical aging gradient (slightly darker toward damp floor)
			var damp := lerpf(1.04, 0.84, float(y) / float(h))
			c = Color(c.r * damp, c.g * damp, c.b * damp)
			if is_seam:
				c = seam_dark
			elif is_plank_hi:
				c = Color(c.r * 1.09, c.g * 1.08, c.b * 1.06)
			img.set_pixel(x, y, c)

	# 2. Overlapping Diagonal Z-Brace Timber (runs from upper-right ledge down to lower-left ledge!)
	# Centerline from (x=54, y=28) -> (x=10, y=94)
	var bx0 := 52.0
	var by0 := 28.0
	var bx1 := 11.0
	var by1 := 94.0
	var bdx := bx1 - bx0
	var bdy := by1 - by0
	var blen := sqrt(bdx * bdx + bdy * bdy)
	var bnx := -bdy / blen
	var bny := bdx / blen
	var half_bw := 4.4

	for y in range(26, 98):
		for x in range(6, 58):
			var px := float(x) - bx0
			var py := float(y) - by0
			var along := (px * bdx + py * bdy) / (blen * blen)
			if along < 0.0 or along > 1.0:
				continue
			var perp := px * bnx + py * bny
			# Drop shadow cast onto vertical planks behind the overlapping diagonal brace!
			if perp > half_bw and perp <= half_bw + 2.5:
				var cur := img.get_pixel(x, y)
				img.set_pixel(x, y, cur.lerp(shadow_cast, 0.55))
			elif absf(perp) <= half_bw:
				var c := _wood_grain(int(along * 60.0), int(perp + 10.0), 9, oak_brace, true)
				if perp < -half_bw + 1.1:
					c = Color(c.r * 1.12, c.g * 1.10, c.b * 1.07) # Upper caught bevel
				elif perp > half_bw - 1.1:
					c = Color(c.r * 0.72, c.g * 0.72, c.b * 0.74) # Lower edge bevel
				img.set_pixel(x, y, c)

	# 3. Overlapping Horizontal Top & Bottom Cross-Ledges (battens locking the planks & Z-brace!)
	for ledge_y in [21, 93]:
		var lh := 9
		# Cast shadow underneath overlapping horizontal ledge
		for sy in range(ledge_y + lh, mini(h, ledge_y + lh + 3)):
			for x in range(4, w - 4):
				var cur := img.get_pixel(x, sy)
				img.set_pixel(x, sy, cur.lerp(shadow_cast, 0.58 if sy == ledge_y + lh else 0.30))
		for y in range(ledge_y, ledge_y + lh):
			for x in range(4, w - 4):
				var c := _wood_grain(x, y, ledge_y, oak_brace, true)
				if y == ledge_y:
					c = Color(c.r * 1.14, c.g * 1.12, c.b * 1.08) # Top catching rim
				elif y == ledge_y + lh - 1:
					c = seam_dark
				elif y == ledge_y + lh - 2:
					c = Color(c.r * 0.78, c.g * 0.78, c.b * 0.80)
				img.set_pixel(x, y, c)

	# 4. Iron Nails / Rivets (paku) along vertical planks & horizontal cross-ledges!
	for ny in [25, 97]:
		for nx in [10, 20, 31, 42, 53]:
			img.set_pixel(nx, ny, iron_dark)
			img.set_pixel(nx + 1, ny, iron_mid)
			img.set_pixel(nx, ny + 1, seam_dark)
			img.set_pixel(nx + 1, ny + 1, iron_dark)
	# Extra rivets along diagonal Z-brace endpoints & center
	for pt in [Vector2i(46, 36), Vector2i(32, 60), Vector2i(18, 84)]:
		img.set_pixel(pt.x, pt.y, iron_hi)
		img.set_pixel(pt.x + 1, pt.y + 1, iron_dark)

	# 5. Outer Heavy Timber Door Frame (left, right, top border with recessed inner step!)
	for y in range(h):
		for x in range(w):
			var in_left := x < 5
			var in_right := x >= w - 5
			var in_top := y < 6
			if in_left or in_right or in_top:
				var c := _wood_grain(x, y, 21, oak_frame, in_top and not (in_left or in_right))
				if x == 4 or x == w - 5 or y == 5:
					c = seam_dark # Crisp recessed frame groove
				elif x == 0 or x == w - 1 or y == 0:
					c = Color(c.r * 0.72, c.g * 0.72, c.b * 0.75)
				elif x == 1 or y == 1:
					c = Color(c.r * 1.10, c.g * 1.08, c.b * 1.05)
				img.set_pixel(x, y, c)
			elif x == 5 or x == w - 6 or y == 6:
				# Recessed inner frame shadow on door planks
				var cur := img.get_pixel(x, y)
				img.set_pixel(x, y, cur.lerp(shadow_cast, 0.50))

	# 6. Bottom Kick-Plate / Threshold Divider (pembatas bawah w/ iron rim & rivets!)
	var kick_y := h - 11
	for x in range(w):
		img.set_pixel(x, kick_y - 1, iron_hi) # Crisp top iron edge bevel
		for y in range(kick_y, h):
			var c := iron_mid if (y < kick_y + 2) else iron_dark
			if y >= kick_y + 2 and y < h - 2:
				# Dark charcoal kick plate with subtle hammered wear
				var wear := (_h(x / 2, y / 2, 91) - 0.5) * 0.08
				c = Color(iron_dark.r + wear, iron_dark.g + wear, iron_dark.b + wear)
			elif y >= h - 2:
				c = Color(0.11, 0.12, 0.14)
			img.set_pixel(x, y, c)
	# Rivets along bottom threshold kick-plate
	for rx in [7, 16, 25, 34, 43, 52, 57]:
		img.set_pixel(rx, kick_y + 4, iron_hi)
		img.set_pixel(rx, kick_y + 5, seam_dark)

	# 7. Two Forged Wrought-Iron Hinge Straps (left side, overlapping the two cross-ledges!)
	for hy in [23, 95]:
		for y in range(hy, hy + 5):
			for x in range(1, 24):
				# Tapered medieval spear-tip iron strap end at x=20..23
				if x >= 21 and (y == hy or y == hy + 4):
					continue
				var c := iron_mid
				if y == hy:
					c = iron_hi
				elif y == hy + 4:
					c = Color(0.11, 0.12, 0.14)
				elif x < 5:
					c = iron_dark # Hinge knuckle barrel
				img.set_pixel(x, y, c)
		# Hinge strap bolts
		for hx in [8, 14, 19]:
			img.set_pixel(hx, hy + 2, iron_hi)
			img.set_pixel(hx + 1, hy + 2, seam_dark)

	# 8. Forged Iron Lock Escutcheon, Keyhole & Brass Drop-Ring Door Handle (right side, y=58..74)
	var gx := 49
	var gy := 60
	# Escutcheon backplate (5x15 px)
	for y in range(gy, gy + 15):
		for x in range(gx - 2, gx + 4):
			if (y == gy or y == gy + 14) and (x == gx - 2 or x == gx + 3):
				continue
			var c := iron_mid if (x == gx - 1 or y == gy + 1) else iron_dark
			if x == gx + 3 or y == gy + 14:
				c = Color(0.10, 0.11, 0.13)
			img.set_pixel(x, y, c)
	# Dark keyhole cutout
	img.set_pixel(gx + 1, gy + 10, Color(0.06, 0.06, 0.07))
	img.set_pixel(gx + 1, gy + 11, Color(0.06, 0.06, 0.07))
	img.set_pixel(gx + 1, gy + 12, Color(0.06, 0.06, 0.07))
	# Forged brass/bronze drop-ring handle (clear circular ring + central stud!)
	var rcx := float(gx) + 0.5
	var rcy := float(gy + 6)
	for y in range(gy + 2, gy + 11):
		for x in range(gx - 4, gx + 6):
			var d := Vector2(float(x) - rcx, float(y) - rcy).length()
			if d >= 2.2 and d <= 3.6:
				var c := brass_hi if (y < gy + 6) else brass_ring
				img.set_pixel(x, y, c)
	# Central handle boss stud
	img.set_pixel(gx, gy + 3, brass_hi)
	img.set_pixel(gx + 1, gy + 3, brass_ring)

	# Final clean PS1 15-bit quantization (no checkerboard dither!)
	for y in range(h):
		for x in range(w):
			img.set_pixel(x, y, _quant15(img.get_pixel(x, y)))

	return img
