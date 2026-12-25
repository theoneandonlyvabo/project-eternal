extends SceneTree

# ETERNAFALL — Context-Driven PSX Hero Prop Texture Generator (Clean Nearest, Zero Dither!)
# Follows the Readability Test rule: identity-critical props with structural micro-components
# (doors, chests, dungeon gates, carved shrines, crates, barrels, leaded windows) get dedicated
# 64x64 / 64x128 Nearest textures with crisp 15-bit PS1 CLUT color bands and ZERO dither so
# every single prop is unmistakably recognizable at a glance!
#
# Run:
#   godot --headless --path . -s res://tools/generate_psx_prop_textures.gd

const OUT_DIR := "res://assets/textures/props"
const SHEET_OUT := "/Users/bytedance/.gemini/antigravity/brain/5bc0ff86-425a-4a21-a768-532a56ce9dcb/scratch/psx_props_contact_sheet.png"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var props := [
		{"name": "door_medieval",   "img": _generate_medieval_door()},
		{"name": "chest_medieval",  "img": _generate_medieval_chest()},
		{"name": "gate_portcullis", "img": _generate_portcullis_gate()},
		{"name": "shrine_carved",   "img": _generate_carved_shrine()},
		{"name": "crate_medieval",  "img": _generate_medieval_crate()},
		{"name": "barrel_medieval", "img": _generate_medieval_barrel()},
		{"name": "window_medieval", "img": _generate_medieval_window()},
	]

	for entry in props:
		var img: Image = entry["img"]
		var out_path := OUT_DIR + "/psx_" + str(entry["name"]) + ".png"
		if img.save_png(ProjectSettings.globalize_path(out_path)) != OK:
			push_error("Failed to save " + out_path)
			quit(1)
			return
		print("OK: Generated %s (%dx%d, clean Nearest PS1 prop texture, zero dither)" % [out_path, img.get_width(), img.get_height()])

	_save_prop_sheet(props)
	print("Saved prop contact sheet -> " + SHEET_OUT)
	quit(0)


func _h(x: int, y: int, s: int) -> float:
	var n := (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


func _quant15(c: Color, allow_bright: bool = false) -> Color:
	var hi := 0.98 if allow_bright else 0.86
	return Color(
		clampf(floor(c.r * 16.0 + 0.5) / 16.0, 0.08, hi),
		clampf(floor(c.g * 16.0 + 0.5) / 16.0, 0.08, hi),
		clampf(floor(c.b * 16.0 + 0.5) / 16.0, 0.08, hi),
		1.0
	)


func _wood_grain(x: int, y: int, plank_id: int, base: Color, horizontal: bool = false) -> Color:
	var gx := y if horizontal else x
	var gy := x if horizontal else y
	var streak := sin(float(gx) * 0.85 + float(plank_id) * 2.1 + sin(float(gy) * 0.14) * 1.6) * 0.042
	var micro := (_h(gx, gy / 3, 19 + plank_id * 7) - 0.5) * 0.045
	var v_var := streak + micro
	return Color(base.r + v_var, base.g + v_var * 0.82, base.b + v_var * 0.62, 1.0)


func _stone_grain(x: int, y: int, seed_v: int, base: Color) -> Color:
	var n1 := (_h(x / 2, y / 2, seed_v) - 0.5) * 0.08
	var n2 := (_h(x, y, seed_v + 31) - 0.5) * 0.04
	return Color(base.r + n1 + n2, base.g + n1 + n2, base.b + n1 * 0.9 + n2, 1.0)


func _quantize_img(img: Image, allow_bright: bool = false) -> Image:
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			img.set_pixel(x, y, _quant15(img.get_pixel(x, y), allow_bright))
	return img


# ---------------------------------------------------------------------------
# 1. MEDIEVAL DARK-FANTASY DOOR (64x128)
# ---------------------------------------------------------------------------
func _generate_medieval_door() -> Image:
	var w := 64
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)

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
			var damp := lerpf(1.04, 0.84, float(y) / float(h))
			c = Color(c.r * damp, c.g * damp, c.b * damp)
			if is_seam:
				c = seam_dark
			elif is_plank_hi:
				c = Color(c.r * 1.09, c.g * 1.08, c.b * 1.06)
			img.set_pixel(x, y, c)

	# Diagonal Z-brace w/ cast shadow
	var bx0 := 52.0; var by0 := 28.0; var bx1 := 11.0; var by1 := 94.0
	var bdx := bx1 - bx0; var bdy := by1 - by0
	var blen := sqrt(bdx * bdx + bdy * bdy)
	var bnx := -bdy / blen; var bny := bdx / blen
	var half_bw := 4.4
	for y in range(26, 98):
		for x in range(6, 58):
			var px := float(x) - bx0; var py := float(y) - by0
			var along := (px * bdx + py * bdy) / (blen * blen)
			if along < 0.0 or along > 1.0:
				continue
			var perp := px * bnx + py * bny
			if perp > half_bw and perp <= half_bw + 2.5:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(shadow_cast, 0.55))
			elif absf(perp) <= half_bw:
				var c := _wood_grain(int(along * 60.0), int(perp + 10.0), 9, oak_brace, true)
				if perp < -half_bw + 1.1:
					c = Color(c.r * 1.12, c.g * 1.10, c.b * 1.07)
				elif perp > half_bw - 1.1:
					c = Color(c.r * 0.72, c.g * 0.72, c.b * 0.74)
				img.set_pixel(x, y, c)

	# Overlapping horizontal cross-ledges
	for ledge_y in [21, 93]:
		var lh := 9
		for sy in range(ledge_y + lh, mini(h, ledge_y + lh + 3)):
			for x in range(4, w - 4):
				img.set_pixel(x, sy, img.get_pixel(x, sy).lerp(shadow_cast, 0.58 if sy == ledge_y + lh else 0.30))
		for y in range(ledge_y, ledge_y + lh):
			for x in range(4, w - 4):
				var c := _wood_grain(x, y, ledge_y, oak_brace, true)
				if y == ledge_y:
					c = Color(c.r * 1.14, c.g * 1.12, c.b * 1.08)
				elif y == ledge_y + lh - 1:
					c = seam_dark
				elif y == ledge_y + lh - 2:
					c = Color(c.r * 0.78, c.g * 0.78, c.b * 0.80)
				img.set_pixel(x, y, c)

	# Nails/rivets on ledges & Z-brace
	for ny in [25, 97]:
		for nx in [10, 20, 31, 42, 53]:
			img.set_pixel(nx, ny, iron_dark); img.set_pixel(nx + 1, ny, iron_mid)
			img.set_pixel(nx, ny + 1, seam_dark); img.set_pixel(nx + 1, ny + 1, iron_dark)
	for pt in [Vector2i(46, 36), Vector2i(32, 60), Vector2i(18, 84)]:
		img.set_pixel(pt.x, pt.y, iron_hi); img.set_pixel(pt.x + 1, pt.y + 1, iron_dark)

	# Outer recessed timber frame
	for y in range(h):
		for x in range(w):
			var in_l := x < 5; var in_r := x >= w - 5; var in_t := y < 6
			if in_l or in_r or in_t:
				var c := _wood_grain(x, y, 21, oak_frame, in_t and not (in_l or in_r))
				if x == 4 or x == w - 5 or y == 5:
					c = seam_dark
				elif x == 0 or x == w - 1 or y == 0:
					c = Color(c.r * 0.72, c.g * 0.72, c.b * 0.75)
				elif x == 1 or y == 1:
					c = Color(c.r * 1.10, c.g * 1.08, c.b * 1.05)
				img.set_pixel(x, y, c)
			elif x == 5 or x == w - 6 or y == 6:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(shadow_cast, 0.50))

	# Bottom iron-bound kick-plate / threshold divider
	var kick_y := h - 11
	for x in range(w):
		img.set_pixel(x, kick_y - 1, iron_hi)
		for y in range(kick_y, h):
			var c := iron_mid if (y < kick_y + 2) else iron_dark
			if y >= kick_y + 2 and y < h - 2:
				var wear := (_h(x / 2, y / 2, 91) - 0.5) * 0.08
				c = Color(iron_dark.r + wear, iron_dark.g + wear, iron_dark.b + wear)
			elif y >= h - 2:
				c = Color(0.11, 0.12, 0.14)
			img.set_pixel(x, y, c)
	for rx in [7, 16, 25, 34, 43, 52, 57]:
		img.set_pixel(rx, kick_y + 4, iron_hi); img.set_pixel(rx, kick_y + 5, seam_dark)

	# Forged wrought-iron hinge straps (left side)
	for hy in [23, 95]:
		for y in range(hy, hy + 5):
			for x in range(1, 24):
				if x >= 21 and (y == hy or y == hy + 4):
					continue
				var c := iron_mid
				if y == hy: c = iron_hi
				elif y == hy + 4: c = Color(0.11, 0.12, 0.14)
				elif x < 5: c = iron_dark
				img.set_pixel(x, y, c)
		for hx in [8, 14, 19]:
			img.set_pixel(hx, hy + 2, iron_hi); img.set_pixel(hx + 1, hy + 2, seam_dark)

	# Escutcheon, keyhole & brass drop-ring door handle (right side)
	var gx := 49; var gy := 60
	for y in range(gy, gy + 15):
		for x in range(gx - 2, gx + 4):
			if (y == gy or y == gy + 14) and (x == gx - 2 or x == gx + 3):
				continue
			var c := iron_mid if (x == gx - 1 or y == gy + 1) else iron_dark
			if x == gx + 3 or y == gy + 14: c = Color(0.10, 0.11, 0.13)
			img.set_pixel(x, y, c)
	img.set_pixel(gx + 1, gy + 10, Color(0.06, 0.06, 0.07))
	img.set_pixel(gx + 1, gy + 11, Color(0.06, 0.06, 0.07))
	img.set_pixel(gx + 1, gy + 12, Color(0.06, 0.06, 0.07))
	var rcx := float(gx) + 0.5; var rcy := float(gy + 6)
	for y in range(gy + 2, gy + 11):
		for x in range(gx - 4, gx + 6):
			var d := Vector2(float(x) - rcx, float(y) - rcy).length()
			if d >= 2.2 and d <= 3.6:
				img.set_pixel(x, y, brass_hi if (y < gy + 6) else brass_ring)
	img.set_pixel(gx, gy + 3, brass_hi); img.set_pixel(gx + 1, gy + 3, brass_ring)
	return _quantize_img(img)


# ---------------------------------------------------------------------------
# 2. IRON-BOUND MEDIEVAL TREASURE CHEST (64x64)
# ---------------------------------------------------------------------------
func _generate_medieval_chest() -> Image:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var oak_base := Color(0.39, 0.24, 0.14)
	var seam := Color(0.13, 0.09, 0.07)
	var iron_d := Color(0.17, 0.19, 0.22)
	var iron_m := Color(0.28, 0.31, 0.35)
	var iron_h := Color(0.45, 0.48, 0.52)
	var brass_m := Color(0.60, 0.48, 0.24)
	var brass_h := Color(0.78, 0.65, 0.35)

	# Horizontal oak planks (4 planks across height)
	for y in range(sz):
		var pid := y / 16
		var ly := y % 16
		var shift := (_h(pid, 7, 13) - 0.5) * 0.08
		var pcol := Color(oak_base.r + shift, oak_base.g + shift * 0.8, oak_base.b + shift * 0.6)
		for x in range(sz):
			var c := _wood_grain(x, y, pid + 4, pcol, true)
			if ly == 0: c = seam
			elif ly == 1: c = Color(c.r * 1.10, c.g * 1.08, c.b * 1.05)
			elif ly == 15: c = Color(c.r * 0.78, c.g * 0.78, c.b * 0.80)
			img.set_pixel(x, y, c)

	# Heavy forged iron perimeter rim (top, bottom, left, right)
	for y in range(sz):
		for x in range(sz):
			if x < 4 or x >= sz - 4 or y < 4 or y >= sz - 4:
				var c := iron_m if (x == 1 or y == 1 or x == sz - 4 or y == sz - 4) else iron_d
				if x == 3 or x == sz - 4 or y == 3 or y == sz - 4:
					c = iron_h if (x == sz - 4 or y == sz - 4) else seam
				img.set_pixel(x, y, c)
			elif x == 4 or x == sz - 5 or y == 4 or y == sz - 5:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(seam, 0.52))

	# Two vertical iron reinforcement straps (x=12..17 and x=46..51) w/ rivets & shadow
	for sx0 in [12, 46]:
		for y in range(4, sz - 4):
			for x in range(sx0, sx0 + 6):
				var c := iron_m
				if x == sx0: c = iron_h
				elif x == sx0 + 5: c = seam
				elif x == sx0 + 4: c = iron_d
				img.set_pixel(x, y, c)
			img.set_pixel(sx0 + 6, y, img.get_pixel(sx0 + 6, y).lerp(seam, 0.50))
		for ry in [10, 22, 36, 50]:
			img.set_pixel(sx0 + 2, ry, iron_h); img.set_pixel(sx0 + 3, ry + 1, seam)

	# Centered ornate tarnished-brass lock escutcheon + keyhole + latch bar
	for y in range(8, 28):
		for x in range(25, 39):
			if (y == 8 or y == 27) and (x < 27 or x > 36):
				continue
			var c := brass_m
			if y == 8 or x == 25: c = brass_h
			elif y == 27 or x == 38: c = seam
			elif y >= 11 and y <= 24 and x >= 27 and x <= 36:
				c = Color(brass_m.r * 0.88, brass_m.g * 0.86, brass_m.b * 0.84)
			img.set_pixel(x, y, c)
	# Dark keyhole + corner brass rivets
	for ky in range(15, 22):
		img.set_pixel(31, ky, Color(0.06, 0.06, 0.07))
		img.set_pixel(32, ky, Color(0.06, 0.06, 0.07))
	img.set_pixel(30, 16, Color(0.06, 0.06, 0.07)); img.set_pixel(33, 16, Color(0.06, 0.06, 0.07))
	for rpt in [Vector2i(27, 10), Vector2i(36, 10), Vector2i(27, 25), Vector2i(36, 25)]:
		img.set_pixel(rpt.x, rpt.y, brass_h)
	return _quantize_img(img)


# ---------------------------------------------------------------------------
# 3. FORGED IRON DUNGEON PORTCULLIS / SLIDING GATE (64x64)
# ---------------------------------------------------------------------------
func _generate_portcullis_gate() -> Image:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var plate_bg := Color(0.14, 0.16, 0.19)
	var bar_d := Color(0.20, 0.23, 0.27)
	var bar_m := Color(0.32, 0.35, 0.40)
	var bar_h := Color(0.49, 0.52, 0.57)
	var rust := Color(0.36, 0.24, 0.18)
	var seam := Color(0.09, 0.10, 0.12)

	# Recessed riveted iron armor backing plate w/ subtle rust patina
	for y in range(sz):
		for x in range(sz):
			var c := _stone_grain(x, y, 41, plate_bg)
			if _h(x / 4, y / 4, 73) > 0.72:
				c = c.lerp(rust, 0.22)
			img.set_pixel(x, y, c)

	# Vertical & horizontal forged iron portcullis grid bars (every 16px)
	var bars := [1, 16, 32, 48, 59]
	for bx in bars:
		var bw := 4
		for y in range(sz):
			for dx in range(bw):
				var x := clampi(bx + dx, 0, sz - 1)
				var c := bar_h if dx == 0 else (bar_m if dx < 3 else seam)
				img.set_pixel(x, y, c)
			if bx + bw < sz:
				img.set_pixel(bx + bw, y, img.get_pixel(bx + bw, y).lerp(seam, 0.60))

	for by in [1, 18, 36, 54]:
		var bh := 4
		for x in range(sz):
			for dy in range(bh):
				var y := clampi(by + dy, 0, sz - 1)
				var c := bar_h if dy == 0 else (bar_m if dy < 3 else seam)
				img.set_pixel(x, y, c)
			if by + bh < sz:
				img.set_pixel(x, by + bh, img.get_pixel(x, by + bh).lerp(seam, 0.62))

	# Heavy square iron collars & hammered rivets at every crossbar intersection
	for by in [1, 18, 36, 54]:
		for bx in bars:
			var cx := clampi(bx + 1, 0, sz - 2)
			var cy := clampi(by + 1, 0, sz - 2)
			img.set_pixel(cx, cy, bar_h)
			img.set_pixel(cx + 1, cy, bar_d)
			img.set_pixel(cx, cy + 1, bar_d)
			img.set_pixel(cx + 1, cy + 1, seam)

	# Forged bottom iron teeth rim along bottom 5px
	for bx in [8, 24, 40, 54]:
		for dy in range(5):
			var half_w := maxi(0, 2 - dy / 2)
			for dx in range(-half_w, half_w + 1):
				var px := clampi(bx + dx, 0, sz - 1)
				var py := sz - 5 + dy
				img.set_pixel(px, py, bar_h if dx <= 0 else bar_d)
	return _quantize_img(img)


# ---------------------------------------------------------------------------
# 4. CARVED ANCIENT SOUL SHRINE STONE (64x64)
# ---------------------------------------------------------------------------
func _generate_carved_shrine() -> Image:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var stone_mid := Color(0.44, 0.47, 0.45)
	var stone_hi := Color(0.58, 0.61, 0.58)
	var stone_dark := Color(0.24, 0.27, 0.26)
	var moss := Color(0.28, 0.42, 0.30)
	var rune_teal := Color(0.26, 0.56, 0.42)

	for y in range(sz):
		for x in range(sz):
			var c := _stone_grain(x, y, 55, stone_mid)
			# Weathered horizontal stone strata + damp moss near base & crown
			if y < 6 or y >= sz - 6 or x < 6 or x >= sz - 6:
				# Carved stepped border frame around shrine face
				c = _stone_grain(x, y, 61, stone_hi)
				if x == 5 or x == sz - 6 or y == 5 or y == sz - 6:
					c = stone_dark
				elif x == 0 or x == sz - 1 or y == 0 or y == sz - 1:
					c = stone_dark
			elif x == 6 or x == sz - 7 or y == 6 or y == sz - 7:
				c = c.lerp(stone_dark, 0.48)
			elif x >= 11 and x <= sz - 12 and y >= 11 and y <= sz - 12:
				# Inner recessed sacred stone tablet
				if x == 11 or x == sz - 12 or y == 11 or y == sz - 12:
					c = stone_dark
				elif x == 12 or y == 12:
					c = stone_hi
				else:
					c = _stone_grain(x, y, 67, Color(0.36, 0.39, 0.37))

			# Creeping moss in bottom corners & upper rim crevices
			var mn := _h(x / 3, y / 3, 89)
			if (y > sz - 16 or y < 10) and mn > 0.62:
				c = c.lerp(moss, 0.52)
			img.set_pixel(x, y, c)

	# Carved ancient geometric Soul Shrine sigil (diamond + vertical spire + side wings in center!)
	for y in range(18, 46):
		for x in range(18, 46):
			var dx := absf(float(x) - 31.5)
			var dy := absf(float(y) - 31.5)
			var manh := dx + dy
			var is_sigil := (absf(manh - 11.0) < 1.1) or (dx < 1.2 and dy < 12.0) or (dy < 1.2 and dx < 7.0)
			if is_sigil:
				img.set_pixel(x, y, rune_teal if (dx + dy < 9.0) else stone_dark)
				if y + 1 < sz:
					img.set_pixel(x, y + 1, img.get_pixel(x, y + 1).lerp(stone_hi, 0.32))
	return _quantize_img(img)


# ---------------------------------------------------------------------------
# 5. MEDIEVAL CARGO CRATE (64x64)
# ---------------------------------------------------------------------------
func _generate_medieval_crate() -> Image:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var plank := Color(0.46, 0.31, 0.19)
	var frame := Color(0.36, 0.24, 0.14)
	var seam := Color(0.15, 0.10, 0.07)
	var iron := Color(0.20, 0.22, 0.25)
	var iron_hi := Color(0.44, 0.46, 0.50)

	# Horizontal interior wood slats (4 slats)
	for y in range(sz):
		var sid := y / 14
		var ly := y % 14
		var sh := (_h(sid, 2, 19) - 0.5) * 0.08
		var pcol := Color(plank.r + sh, plank.g + sh * 0.8, plank.b + sh * 0.6)
		for x in range(sz):
			var c := _wood_grain(x, y, sid + 2, pcol, true)
			if ly == 0: c = seam
			elif ly == 1: c = Color(c.r * 1.09, c.g * 1.07, c.b * 1.04)
			img.set_pixel(x, y, c)

	# Diagonal timber brace across interior w/ cast shadow
	for y in range(8, sz - 8):
		for x in range(8, sz - 8):
			var d := float(x - y) * 0.7071
			if d > 4.2 and d <= 6.8:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(seam, 0.52))
			elif absf(d) <= 4.2:
				var c := _wood_grain(x + y, int(d + 10.0), 17, frame * 1.18, true)
				if d < -3.0: c = Color(c.r * 1.12, c.g * 1.10, c.b * 1.06)
				elif d > 3.0: c = Color(c.r * 0.74, c.g * 0.74, c.b * 0.76)
				img.set_pixel(x, y, c)

	# Heavy square outer frame (8px wide border all around)
	for y in range(sz):
		for x in range(sz):
			var border := x < 8 or x >= sz - 8 or y < 8 or y >= sz - 8
			if border:
				var horiz := (y < 8 or y >= sz - 8) and not (x < 8 or x >= sz - 8)
				var c := _wood_grain(x, y, 27, frame, horiz)
				if x == 7 or x == sz - 8 or y == 7 or y == sz - 8 or x == 0 or y == 0 or x == sz - 1 or y == sz - 1:
					c = seam
				elif x == 1 or y == 1:
					c = Color(c.r * 1.12, c.g * 1.10, c.b * 1.06)
				img.set_pixel(x, y, c)
			elif x == 8 or x == sz - 9 or y == 8 or y == sz - 9:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(seam, 0.50))

	# Forged iron corner L-brackets & nail heads
	for cy in [0, sz - 9]:
		for cx in [0, sz - 9]:
			for dy in range(9):
				for dx in range(9):
					if (dy < 4 or dx < 4) if (cy == 0 and cx == 0) else (
						(dy < 4 or dx >= 5) if (cy == 0 and cx > 0) else (
						(dy >= 5 or dx < 4) if (cy > 0 and cx == 0) else (dy >= 5 or dx >= 5))):
						img.set_pixel(cx + dx, cy + dy, iron_hi if (dx == 1 or dy == 1) else iron)
			img.set_pixel(cx + 2, cy + 2, iron_hi)
			img.set_pixel(cx + 6, cy + 6, iron_hi)
	return _quantize_img(img)


# ---------------------------------------------------------------------------
# 6. IRON-HOOPED MEDIEVAL OAK BARREL (64x64)
# ---------------------------------------------------------------------------
func _generate_medieval_barrel() -> Image:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var oak := Color(0.40, 0.25, 0.15)
	var seam := Color(0.13, 0.09, 0.07)
	var iron_d := Color(0.16, 0.18, 0.21)
	var iron_m := Color(0.27, 0.30, 0.34)
	var iron_h := Color(0.45, 0.48, 0.52)

	# 8 vertical curved oak staves across 64px (8px per stave)
	for y in range(sz):
		# Slight bulge highlight near barrel equator (y=32), darker near ends
		var bulge := 1.06 - absf(float(y) / 31.5 - 1.0) * 0.20
		for x in range(sz):
			var sid := x / 8
			var lx := x % 8
			var sh := (_h(sid, 5, 37) - 0.5) * 0.08
			var base := Color(oak.r + sh, oak.g + sh * 0.8, oak.b + sh * 0.6)
			var c := _wood_grain(x, y, sid + 10, base, false)
			c = Color(c.r * bulge, c.g * bulge, c.b * bulge)
			if lx == 0: c = seam
			elif lx == 1: c = Color(c.r * 1.10, c.g * 1.08, c.b * 1.05)
			elif lx == 7: c = Color(c.r * 0.80, c.g * 0.80, c.b * 0.82)
			img.set_pixel(x, y, c)

	# Two forged iron barrel hoops (y=11..17 and y=46..52) w/ rivets & cast shadows
	for hy in [11, 46]:
		for x in range(sz):
			for sy in range(hy + 7, mini(sz, hy + 10)):
				img.set_pixel(x, sy, img.get_pixel(x, sy).lerp(seam, 0.55 if sy == hy + 7 else 0.28))
			for y in range(hy, hy + 7):
				var c := iron_m
				if y == hy: c = iron_h
				elif y == hy + 6: c = seam
				elif y >= hy + 4: c = iron_d
				img.set_pixel(x, y, c)
		for rx in [4, 20, 36, 52]:
			img.set_pixel(rx, hy + 3, iron_h); img.set_pixel(rx + 1, hy + 4, seam)
	return _quantize_img(img)


# ---------------------------------------------------------------------------
# 7. WARM LEADED DIAMOND-PANE COTTAGE WINDOW (64x64)
# ---------------------------------------------------------------------------
func _generate_medieval_window() -> Image:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var frame := Color(0.24, 0.16, 0.11)
	var lead := Color(0.14, 0.13, 0.14)
	var warm_core := Color(0.98, 0.82, 0.44)
	var warm_edge := Color(0.68, 0.40, 0.18)

	for y in range(sz):
		for x in range(sz):
			# Heavy dark oak outer window border (4px)
			if x < 4 or x >= sz - 4 or y < 4 or y >= sz - 4:
				var c := _wood_grain(x, y, 3, frame, y < 4 or y >= sz - 4)
				if x == 3 or x == sz - 4 or y == 3 or y == sz - 4:
					c = lead
				img.set_pixel(x, y, c)
				continue

			# Warm candlelit amber-gold glow strongest in lower-center interior!
			var nx := (float(x) - 31.5) / 28.0
			var ny := (float(y) - 36.0) / 30.0
			var r := clampf(sqrt(nx * nx + ny * ny), 0.0, 1.0)
			var pane_id := ((x + y) / 14) * 31 + ((x - y + 64) / 14) * 17
			var pane_tint := (_h(pane_id, 3, 29) - 0.5) * 0.10
			var g := warm_core.lerp(warm_edge, pow(r, 1.25))
			g = Color(g.r + pane_tint, g.g + pane_tint * 0.85, g.b + pane_tint * 0.45)

			# Crisp diagonal diamond lead mullions + central vertical/horizontal muntins
			var d1 := (x + y) % 14
			var d2 := (x - y + 128) % 14
			var is_lead := (d1 == 0 or d2 == 0 or absi(x - 32) <= 1 or absi(y - 32) <= 1)
			if is_lead:
				g = lead
			elif d1 == 1 or d2 == 1:
				g = g.lerp(lead, 0.28) # Soft lead edge shadow on glass
			img.set_pixel(x, y, g)

	return _quantize_img(img, true)


func _save_prop_sheet(items: Array) -> void:
	var cell := 256
	var pad := 16
	var cols := 4
	var rows := 2
	var sheet := Image.create(cols * cell + (cols + 1) * pad, rows * cell + (rows + 1) * pad, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.08, 0.10, 0.14, 1.0))

	for idx in range(items.size()):
		var img: Image = items[idx]["img"]
		var iw := img.get_width()
		var ih := img.get_height()
		var col_i := idx % cols
		var row_i := idx / cols
		var ox := pad + col_i * (cell + pad)
		var oy := pad + row_i * (cell + pad)
		# Fit aspect cleanly inside 256x256 cell with Nearest magnification
		var sc := mini(cell / iw, cell / ih)
		var dw := iw * sc
		var dh := ih * sc
		var dx0 := ox + (cell - dw) / 2
		var dy0 := oy + (cell - dh) / 2
		for py in range(dh):
			var sy := py / sc
			for px in range(dw):
				var sx := px / sc
				sheet.set_pixel(dx0 + px, dy0 + py, img.get_pixel(sx, sy))
	sheet.save_png(SHEET_OUT)
