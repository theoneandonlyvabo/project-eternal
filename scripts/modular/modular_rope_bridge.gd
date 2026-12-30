@tool
extends Node3D
class_name ModularRopeBridge

# Reusable PS1/N64 weathered wooden-plank & knotted-rope suspension bridge.
# Modeled directly after docs/assets/wakeshore_refs/bridges/bridge_ref_01..09:
#   - Twin weathered timber anchor posts at both ends wrapped in double rope coils
#   - Diagonal guy-ropes anchored to wooden shore stakes behind each post
#   - Twin lower load-bearing catenary ropes lashed onto irregular wooden planks
#   - Twin upper catenary handrail ropes with knotted vertical hanger cords & dangling loose tails
#   - Smooth segmented catenary ramp collider + invisible handrail side guards (zero plank-gap snagging)
#   - Fully batched into 3 SurfaceTool ArrayMeshes (Planks, Bark Posts/Stakes, Ropes) for ultra-low draw calls!

@export var span_length: float = 44.0:
	set(v):
		span_length = maxf(6.0, v)
		_rebuild()
@export var bridge_width: float = 2.6:
	set(v):
		bridge_width = clampf(v, 1.4, 5.0)
		_rebuild()
@export var sag_depth: float = 2.8:
	set(v):
		sag_depth = clampf(v, 0.2, 12.0)
		_rebuild()
@export var end_height_offset: float = 0.0:
	set(v):
		end_height_offset = v
		_rebuild()
@export var plank_spacing: float = 0.56:
	set(v):
		plank_spacing = clampf(v, 0.36, 0.95)
		_rebuild()
@export var handrail_height: float = 1.32:
	set(v):
		handrail_height = clampf(v, 0.85, 1.9)
		_rebuild()
@export var post_height: float = 2.55:
	set(v):
		post_height = clampf(v, 1.6, 4.2)
		_rebuild()
@export var weathering_seed: int = 101:
	set(v):
		weathering_seed = v
		_rebuild()
@export var missing_plank_chance: float = 0.03:
	set(v):
		missing_plank_chance = clampf(v, 0.0, 0.25)
		_rebuild()
@export var include_anchor_stakes: bool = true:
	set(v):
		include_anchor_stakes = v
		_rebuild()

const HOLDER_NAME := "_BridgeVisuals"


func _ready() -> void:
	_rebuild()


static func create_between(
	parent: Node3D,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float = 2.6,
	sag: float = -1.0,
	seed_val: int = 101,
	node_name: String = "ModularRopeBridge",
	missing_chance: float = 0.03
) -> ModularRopeBridge:
	var bridge := ModularRopeBridge.new()
	bridge.name = node_name
	var dx := end_pos.x - start_pos.x
	var dz := end_pos.z - start_pos.z
	var horiz := maxf(6.0, sqrt(dx * dx + dz * dz))
	var yaw := atan2(dx, dz)

	bridge.position = start_pos
	bridge.rotation = Vector3(0.0, yaw, 0.0)
	bridge.span_length = horiz
	bridge.bridge_width = width
	bridge.end_height_offset = end_pos.y - start_pos.y
	bridge.sag_depth = clampf(horiz * 0.052, 1.4, 5.4) if sag < 0.0 else sag
	bridge.weathering_seed = seed_val
	bridge.missing_plank_chance = missing_chance
	parent.add_child(bridge)
	return bridge


func _deck_y(t: float) -> float:
	return lerpf(0.0, end_height_offset, t) - sin(t * PI) * sag_depth


func _handrail_y(t: float) -> float:
	# Handrails anchor higher on the end posts and droop naturally with the deck catenary
	var end_lift := (1.0 - sin(t * PI)) * 0.38
	return _deck_y(t) + handrail_height + end_lift


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var old := get_node_or_null(HOLDER_NAME)
	if old:
		remove_child(old)
		old.queue_free()

	var holder := Node3D.new()
	holder.name = HOLDER_NAME
	add_child(holder)

	var rng := RandomNumberGenerator.new()
	rng.seed = weathering_seed

	var st_planks := SurfaceTool.new()
	st_planks.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_posts := SurfaceTool.new()
	st_posts.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_ropes := SurfaceTool.new()
	st_ropes.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_w := bridge_width * 0.5
	var rope_x := half_w * 0.80
	var rail_x := half_w * 1.04
	var post_x := half_w * 1.08

	# 1. Twin Heavy Timber Anchor Posts at Both Ends + Coiled Rope Wraps + Diagonal Guy-Ropes & Ground Stakes
	var end_specs := [
		{"z": 0.0, "y": 0.0, "back_dir": -1.0},
		{"z": span_length, "y": end_height_offset, "back_dir": 1.0},
	]
	for spec in end_specs:
		var ez: float = float(spec["z"])
		var ey: float = float(spec["y"])
		var bdir: float = float(spec["back_dir"])
		for side: float in [-1.0, 1.0]:
			var px := side * post_x
			var base_p := Vector3(px, ey - 1.35, ez)
			var top_p := Vector3(px + side * 0.14, ey + post_height, ez + bdir * 0.12)
			_add_cylinder_segment(st_posts, base_p, top_p, 0.28, 0.24, 7)

			# Lower & upper thick coiled rope wraps around the post (matching bridge_ref_04 & 07!)
			var low_wrap_y := ey + 0.14
			var high_wrap_y := ey + handrail_height + 0.36
			for wrap_y: float in [low_wrap_y, high_wrap_y]:
				var t_p := clampf((wrap_y - base_p.y) / maxf(0.1, top_p.y - base_p.y), 0.0, 1.0)
				var wc := base_p.lerp(top_p, t_p)
				for k in range(5):
					var oy := (float(k) - 2.0) * 0.095
					_add_cylinder_segment(st_ropes, wc + Vector3(0.0, oy - 0.045, 0.0), wc + Vector3(0.0, oy + 0.045, 0.0), 0.33, 0.33, 7)

			# Diagonal guy-rope anchored behind post to an angled timber ground stake!
			if include_anchor_stakes:
				var stake_ground := Vector3(px + side * 1.35, ey - 0.35, ez + bdir * 3.6)
				var stake_top := stake_ground + Vector3(side * 0.18, 0.85, bdir * 0.35)
				_add_cylinder_segment(st_posts, stake_ground - Vector3(0.0, 0.9, 0.0), stake_top, 0.14, 0.11, 6)
				var post_anchor := base_p.lerp(top_p, clampf((high_wrap_y - base_p.y) / maxf(0.1, top_p.y - base_p.y), 0.0, 1.0))
				_add_cylinder_segment(st_ropes, post_anchor, stake_top - Vector3(0.0, 0.20, 0.0), 0.075, 0.075, 5)
				_add_cylinder_segment(st_ropes, stake_top - Vector3(0.0, 0.26, 0.0), stake_top - Vector3(0.0, 0.12, 0.0), 0.165, 0.165, 6)

	# 2. Catenary Planks, Twin Lower Load-Bearing Ropes, Upper Handrail Ropes, Knotted Hangers & Frayed Tails
	var plank_count := maxi(8, int(roundf(span_length / plank_spacing)))
	var hanger_step := maxi(3, int(roundf(2.2 / plank_spacing)))

	var prev_low_l := Vector3(-post_x, 0.06, 0.0)
	var prev_low_r := Vector3(post_x, 0.06, 0.0)
	var prev_rail_l := Vector3(-post_x, handrail_height + 0.36, 0.0)
	var prev_rail_r := Vector3(post_x, handrail_height + 0.36, 0.0)

	for i in range(plank_count + 1):
		var t := float(i) / float(plank_count)
		var z := t * span_length
		var y := _deck_y(t)
		var ry := _handrail_y(t)

		# Smoothly transition x from post_x at the ends to rope_x/rail_x along the span
		var end_pinch := clampf(minf(t, 1.0 - t) * 14.0, 0.0, 1.0)
		var cur_lx := lerpf(post_x, rope_x, end_pinch)
		var cur_rx := lerpf(post_x, rail_x, end_pinch)

		var cur_low_l := Vector3(-cur_lx, y - 0.07, z)
		var cur_low_r := Vector3(cur_lx, y - 0.07, z)
		var cur_rail_l := Vector3(-cur_rx, ry, z)
		var cur_rail_r := Vector3(cur_rx, ry, z)

		if i > 0:
			# Twin lower load-bearing ropes & twin upper handrail ropes (chunky PS1/N64 rope gauge!)
			_add_cylinder_segment(st_ropes, prev_low_l, cur_low_l, 0.074, 0.074, 5)
			_add_cylinder_segment(st_ropes, prev_low_r, cur_low_r, 0.074, 0.074, 5)
			_add_cylinder_segment(st_ropes, prev_rail_l, cur_rail_l, 0.082, 0.082, 5)
			_add_cylinder_segment(st_ropes, prev_rail_r, cur_rail_r, 0.082, 0.082, 5)

		if i > 0 and i < plank_count:
			# Determine local pitch tangent so planks follow the catenary slope naturally
			var dt := 0.5 / float(plank_count)
			var dy := _deck_y(minf(1.0, t + dt)) - _deck_y(maxf(0.0, t - dt))
			var dz_tan := span_length * (minf(1.0, t + dt) - maxf(0.0, t - dt))
			var pitch := -atan2(dy, maxf(0.01, dz_tan))

			var skip_plank := (i > 2 and i < plank_count - 2 and rng.randf() < missing_plank_chance)
			if not skip_plank:
				var pw := bridge_width * rng.randf_range(0.92, 1.05)
				var pd := plank_spacing * rng.randf_range(0.64, 0.78)
				var ph := rng.randf_range(0.09, 0.13)
				var jitter_yaw := rng.randf_range(-0.055, 0.055)
				var jitter_roll := rng.randf_range(-0.035, 0.035)
				var jitter_x := rng.randf_range(-0.08, 0.08)
				var p_basis := Basis.from_euler(Vector3(pitch, jitter_yaw, jitter_roll))
				var p_center := Vector3(jitter_x, y, z)
				_add_oriented_box(st_planks, p_center, p_basis, Vector3(pw, ph, pd))

				# Rope lashings binding both left & right plank edges onto the lower load-bearing cables (bridge_ref_05/09!)
				for side: float in [-1.0, 1.0]:
					var lash_pos := p_center + p_basis * Vector3(side * cur_lx, -0.01, 0.0)
					_add_oriented_box(st_ropes, lash_pos, p_basis, Vector3(0.20, ph + 0.07, pd + 0.07))

			# Knotted Vertical Hanger Ropes + Wrapped Top Knot + Loose Dangling Rope Tails (bridge_ref_05/06/08!)
			if i % hanger_step == 0:
				for side: float in [-1.0, 1.0]:
					var top_pt := cur_rail_l if side < 0.0 else cur_rail_r
					var bot_pt := cur_low_l if side < 0.0 else cur_low_r
					_add_cylinder_segment(st_ropes, bot_pt, top_pt, 0.056, 0.056, 5)
					# Wrapped knot collar below handrail junction
					var knot_bot := top_pt.lerp(bot_pt, 0.22)
					_add_cylinder_segment(st_ropes, knot_bot, top_pt + Vector3(0.0, 0.04, 0.0), 0.098, 0.104, 6)
					# Short dangling frayed loose rope tail hanging off the knot
					var tail_end := knot_bot + Vector3(side * rng.randf_range(0.06, 0.16), -rng.randf_range(0.26, 0.52), rng.randf_range(-0.14, 0.14))
					_add_cylinder_segment(st_ropes, knot_bot, tail_end, 0.050, 0.038, 4)
					# Dangling lower knot tail hanging below plank
					var under_tail := bot_pt + Vector3(rng.randf_range(-0.08, 0.08), -rng.randf_range(0.28, 0.55), rng.randf_range(-0.08, 0.08))
					_add_cylinder_segment(st_ropes, bot_pt, under_tail, 0.048, 0.036, 4)

		prev_low_l = cur_low_l
		prev_low_r = cur_low_r
		prev_rail_l = cur_rail_l
		prev_rail_r = cur_rail_r

	# Finalize the 3 batched PSX meshes (using curated dark bark & woven hemp rope textures!)
	var mat_planks := PsxTexturePalette.make_psx_material(Color(1.06, 0.98, 0.84), "psx_medieval_planks", 0.62)
	var mat_posts := PsxTexturePalette.make_psx_material(Color(1.24, 1.16, 1.04), "ds_dark_bark", 0.55)
	var mat_ropes := PsxTexturePalette.make_psx_material(Color(1.08, 0.96, 0.78), "cat_woven_rope", 1.20)

	_commit_surface_mesh(holder, st_planks, mat_planks, "PlanksMesh")
	_commit_surface_mesh(holder, st_posts, mat_posts, "PostsAndStakesMesh")
	_commit_surface_mesh(holder, st_ropes, mat_ropes, "RopesAndKnotsMesh")

	# 3. Smooth Segmented Catenary Walk Collider + Invisible Side Handrail Barriers
	_build_smooth_collision(holder)


func _build_smooth_collision(holder: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "BridgeCollision"
	holder.add_child(body)

	var segs := clampi(int(roundf(span_length / 3.5)), 8, 32)
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var p0 := Vector3(0.0, _deck_y(t0), t0 * span_length)
		var p1 := Vector3(0.0, _deck_y(t1), t1 * span_length)
		# Extend start/end slightly onto solid shore for silky seamless entry/exit
		if i == 0:
			p0.z -= 1.2
		if i == segs - 1:
			p1.z += 1.2
		var seg_vec := p1 - p0
		var seg_len := seg_vec.length()
		var pitch := -atan2(seg_vec.y, maxf(0.01, seg_vec.z))
		var mid := (p0 + p1) * 0.5

		var deck_col := CollisionShape3D.new()
		var dbox := BoxShape3D.new()
		dbox.size = Vector3(bridge_width * 0.96, 0.24, seg_len + 0.16)
		deck_col.shape = dbox
		deck_col.position = mid + Vector3(0.0, -0.10, 0.0)
		deck_col.rotation = Vector3(pitch, 0.0, 0.0)
		body.add_child(deck_col)

		# Invisible handrail guard walls matching the catenary curve
		for side: float in [-1.0, 1.0]:
			var rcol := CollisionShape3D.new()
			var rbox := BoxShape3D.new()
			rbox.size = Vector3(0.18, handrail_height + 0.45, seg_len + 0.14)
			rcol.shape = rbox
			rcol.position = mid + Vector3(side * (bridge_width * 0.54), handrail_height * 0.55, 0.0)
			rcol.rotation = Vector3(pitch, 0.0, 0.0)
			body.add_child(rcol)


func _commit_surface_mesh(parent: Node3D, st: SurfaceTool, mat: Material, node_name: String) -> void:
	st.generate_normals()
	var mesh := st.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func _add_oriented_box(st: SurfaceTool, center: Vector3, basis: Basis, size: Vector3) -> void:
	var h := size * 0.5
	var c := [
		center + basis * Vector3(-h.x, -h.y, -h.z),
		center + basis * Vector3(h.x, -h.y, -h.z),
		center + basis * Vector3(h.x, h.y, -h.z),
		center + basis * Vector3(-h.x, h.y, -h.z),
		center + basis * Vector3(-h.x, -h.y, h.z),
		center + basis * Vector3(h.x, -h.y, h.z),
		center + basis * Vector3(h.x, h.y, h.z),
		center + basis * Vector3(-h.x, h.y, h.z),
	]
	var faces := [
		[4, 5, 6, 7], # +Z
		[1, 0, 3, 2], # -Z
		[5, 1, 2, 6], # +X
		[0, 4, 7, 3], # -X
		[7, 6, 2, 3], # +Y
		[0, 1, 5, 4], # -Y
	]
	for f in faces:
		st.set_uv(Vector2(0, 0)); st.add_vertex(c[f[0]])
		st.set_uv(Vector2(1, 0)); st.add_vertex(c[f[1]])
		st.set_uv(Vector2(1, 1)); st.add_vertex(c[f[2]])
		st.set_uv(Vector2(0, 0)); st.add_vertex(c[f[0]])
		st.set_uv(Vector2(1, 1)); st.add_vertex(c[f[2]])
		st.set_uv(Vector2(0, 1)); st.add_vertex(c[f[3]])


static func _add_cylinder_segment(st: SurfaceTool, a: Vector3, b: Vector3, r_a: float, r_b: float, segs: int = 6) -> void:
	var axis := b - a
	var length := axis.length()
	if length < 0.004:
		return
	var up := axis / length
	var ref := Vector3.RIGHT if absf(up.dot(Vector3.UP)) > 0.92 else Vector3.UP
	var right := up.cross(ref).normalized()
	var fwd := right.cross(up).normalized()

	var ring_a: Array[Vector3] = []
	var ring_b: Array[Vector3] = []
	for s in range(segs):
		var ang := (float(s) / float(segs)) * TAU
		var dir := right * cos(ang) + fwd * sin(ang)
		ring_a.append(a + dir * r_a)
		ring_b.append(b + dir * r_b)

	for s in range(segs):
		var ns := (s + 1) % segs
		var u0 := float(s) / float(segs)
		var u1 := float(s + 1) / float(segs)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ring_a[s])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ring_a[ns])
		st.set_uv(Vector2(u1, length)); st.add_vertex(ring_b[ns])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ring_a[s])
		st.set_uv(Vector2(u1, length)); st.add_vertex(ring_b[ns])
		st.set_uv(Vector2(u0, length)); st.add_vertex(ring_b[s])

	# Top cap for thick anchor posts / stakes
	if r_b >= 0.07:
		for s in range(segs):
			var ns := (s + 1) % segs
			st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(b)
			st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(ring_b[s])
			st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(ring_b[ns])
