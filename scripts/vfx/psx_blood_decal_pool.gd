extends RefCounted
class_name PsxBloodDecalPool

# Persistent High-Res Dark-Fantasy Surface-Conforming Blood Stain Pool (GL Compatibility)
# Features:
#   - Strict static-world surface filter (NEVER sticks to CharacterBody3D enemies/player/NPCs,
#     swung doors, gates, chests, or floating hitboxes!)
#   - Footprint support validation + auto-shrink (NEVER overhangs thin fence posts, benches, or edges)
#   - Subdivided 3x3 conforming projection mesh (hugs slopes, hills, stairs, and corners snugly)
#   - 8 procedural 128x128 organic splatter variants (radial bursts, directional smears, wall drips)
#   - World-lit Gouraud dark-fantasy arterial crimson that slaps wet, drips on walls, and dries to oxblood
#   - FIFO ring buffer (MAX_SPLATS = 160), wiped cleanly on Soul Shrine rest / Death respawn.

const CONTAINER_NAME := "_PsxBloodDecalPool"
const DECAL_SHADER_PATH := "res://assets/shaders/psx_blood_decal.gdshader"
const MAX_SPLATS: int = 180
const TEX_SIZE: int = 128

const SPLAT_KIND_RADIAL := 0
const SPLAT_KIND_SMEAR := 1
const SPLAT_KIND_WALL_DRIP := 2

static var _radial_textures: Array[ImageTexture] = []
static var _smear_textures: Array[ImageTexture] = []
static var _wall_textures: Array[ImageTexture] = []
static var _decal_shader: Shader = null
static var _ring_cursor: int = 0


# Lightweight scene-level animator that updates only fresh/drying decals (zero cost for dried stains).
class _BloodDecalContainer extends Node3D:
	var animating: Array[Dictionary] = []

	func _physics_process(_delta: float) -> void:
		if animating.is_empty():
			return
		var i := animating.size() - 1
		while i >= 0:
			var item: Dictionary = animating[i]
			var raw_mat: Variant = item["mat"]
			var raw_node: Variant = item["node"]
			if not is_instance_valid(raw_mat) or not is_instance_valid(raw_node):
				animating.remove_at(i)
				i -= 1
				continue
			var mat := raw_mat as ShaderMaterial
			if mat == null:
				animating.remove_at(i)
				i -= 1
				continue
			var age: int = int(item["age"]) + 1
			item["age"] = age
			# Wet impact slap pop-in (ticks 1..3)
			if age <= 3:
				var pop_t := float(age) / 3.0
				mat.set_shader_parameter("pop_scale", lerpf(0.42, 1.0, sqrt(pop_t)))
			# Subtle downward gravity sag on vertical walls (ticks 1..42)
			if bool(item["is_wall"]) and age <= 42:
				var drip_t := clampf(float(age) / 42.0, 0.0, 1.0)
				var ease_drip := 1.0 - pow(1.0 - drip_t, 2.2)
				mat.set_shader_parameter("drip_slide", float(item["drip_max"]) * ease_drip)
			# Wet arterial -> moody dried oxblood transition (ticks 5..68)
			if age >= 5:
				var dry_t := clampf(float(age - 5) / 63.0, 0.0, 1.0)
				mat.set_shader_parameter("dry_amount", dry_t)
			if age >= 68:
				animating.remove_at(i)
			i -= 1


static func _ensure_container(tree: SceneTree, fallback_parent: Node = null) -> _BloodDecalContainer:
	var host: Node = tree.current_scene if (tree != null and tree.current_scene != null) else fallback_parent
	if host == null:
		return null
	var existing := host.get_node_or_null(CONTAINER_NAME) as _BloodDecalContainer
	if existing != null and is_instance_valid(existing):
		return existing
	var cont := _BloodDecalContainer.new()
	cont.name = CONTAINER_NAME
	host.add_child(cont)
	return cont


# ---------------------------------------------------------------------------
# STRICT STATIC-WORLD FILTER & RAYCAST HELPER (Shared with PsxBloodBurst!)
# ---------------------------------------------------------------------------

static func is_valid_blood_surface(collider: Object) -> bool:
	if collider == null or not is_instance_valid(collider):
		return false
	# Strictly static world geometry ONLY — NEVER enemies, player, NPCs, bosses, rigidbodies, or dogs!
	if not (collider is StaticBody3D or collider is CSGShape3D):
		return false
	var cur := collider as Node
	for _depth in range(3):
		if cur == null:
			break
		if (
			cur.is_in_group("damageable")
			or cur.is_in_group("enemies")
			or cur.is_in_group("player")
			or cur.is_in_group("npc")
			or cur.is_in_group("interactable")
			or cur.is_in_group("pickup")
			or cur.is_in_group("minimap_loot")
		):
			return false
		var n_str: String = cur.name
		if (
			n_str == "DoorPanelBody"
			or n_str == "BarredGateLeaf"
			or n_str.contains("DoorPivot")
			or n_str.contains("GateLeaf")
		):
			return false
		cur = cur.get_parent()
	return true


static func raycast_static_world(
	space: PhysicsDirectSpaceState3D,
	from_pos: Vector3,
	to_pos: Vector3,
	initial_exclude: Array[RID] = []
) -> Dictionary:
	if space == null:
		return {}
	if from_pos.distance_squared_to(to_pos) < 0.000001:
		return {}
	var exclude_rids: Array[RID] = []
	if not initial_exclude.is_empty():
		exclude_rids.assign(initial_exclude)
	for _attempt in range(5):
		var q := PhysicsRayQueryParameters3D.create(from_pos, to_pos, 1)
		q.collide_with_areas = false
		q.collide_with_bodies = true
		q.hit_from_inside = false
		if not exclude_rids.is_empty():
			q.exclude = exclude_rids
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return {}
		var col: Object = hit.get("collider", null)
		if is_valid_blood_surface(col):
			return hit
		var rid: RID = hit.get("rid", RID())
		if rid.is_valid():
			exclude_rids.append(rid)
		else:
			return {}
	return {}


# ---------------------------------------------------------------------------
# PUBLIC SPLAT SPAWNERS
# ---------------------------------------------------------------------------

# Backwards-compatible entry point (radial or wall drip at exact surface point).
static func spawn_surface_splat(
	tree: SceneTree,
	world_pos: Vector3,
	surface_normal: Vector3,
	size_m: float,
	is_wall: bool = false,
	fallback_parent: Node = null
) -> MeshInstance3D:
	var approx_vel := -surface_normal.normalized() * 6.0
	if is_wall:
		approx_vel += Vector3(0.0, -1.6, 0.0)
	return spawn_impact_splat(tree, world_pos, surface_normal, approx_vel, size_m, fallback_parent)


# Physics-driven ULTRAKILL impact splatter: aligns directional smears along grazing impact velocity,
# validates physical surface footprint, and conforms mesh vertices onto slopes/stairs/walls!
static func spawn_impact_splat(
	tree: SceneTree,
	world_pos: Vector3,
	surface_normal: Vector3,
	impact_velocity: Vector3,
	size_m: float,
	fallback_parent: Node = null
) -> MeshInstance3D:
	var cont := _ensure_container(tree, fallback_parent)
	if cont == null:
		return null

	var n := surface_normal.normalized()
	if n.length_squared() < 0.001:
		n = Vector3.UP
	var is_wall := absf(n.y) < 0.55

	# Resolve tangent velocity to determine smear alignment & elongation
	var normal_speed := absf(impact_velocity.dot(n))
	var tangent_vel := impact_velocity - n * impact_velocity.dot(n)
	var tangent_speed := tangent_vel.length()
	var graze_ratio := tangent_speed / maxf(normal_speed, 1.2)
	var is_smear := (not is_wall and graze_ratio > 0.72 and tangent_speed > 2.2) or (is_wall and graze_ratio > 1.25 and tangent_speed > 3.6)

	# Build tangent frame (right_x, up_y, n):
	#   - Walls (non-smear): +up_y points UP along the wall so gravity drips run downward (+V)!
	#   - Grazing smears: +up_y points along tangent_vel so blood streaks forward along flight path!
	#   - Radial floors/ceilings: random spin in tangent plane.
	var up_y: Vector3
	var right_x: Vector3
	if is_wall and not is_smear:
		var wall_up := Vector3.UP - n * Vector3.UP.dot(n)
		if wall_up.length_squared() < 0.001:
			wall_up = Vector3.FORWARD
		up_y = wall_up.normalized()
		right_x = up_y.cross(n).normalized()
		var slight_tilt := randf_range(-0.16, 0.16)
		var tilt_basis := Basis(n, slight_tilt)
		up_y = (tilt_basis * up_y).normalized()
		right_x = up_y.cross(n).normalized()
	elif is_smear and tangent_speed > 0.05:
		up_y = tangent_vel.normalized()
		right_x = up_y.cross(n).normalized()
	else:
		var ref_up := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.92 else Vector3.FORWARD
		right_x = ref_up.cross(n).normalized()
		up_y = n.cross(right_x).normalized()
		var spin := randf_range(0.0, TAU)
		var spin_basis := Basis(n, spin)
		right_x = (spin_basis * right_x).normalized()
		up_y = (spin_basis * up_y).normalized()

	# Base dimensions scaled realistically (crisp dark-fantasy proportions, never giant 1.5m stickers!)
	var base_w := clampf(size_m, 0.12, 0.96)
	var base_h := base_w
	var kind := SPLAT_KIND_RADIAL
	if is_wall and not is_smear:
		kind = SPLAT_KIND_WALL_DRIP
		base_h = base_w * randf_range(1.18, 1.52)
	elif is_smear:
		kind = SPLAT_KIND_SMEAR
		var stretch := clampf(1.18 + graze_ratio * 0.28, 1.22, 1.85)
		base_w *= randf_range(0.74, 0.90)
		base_h = base_w * stretch
	else:
		base_h = base_w * randf_range(0.92, 1.12)

	# Validate physical surface footprint so blood NEVER hangs off thin fence posts, benches, or edges!
	var space: PhysicsDirectSpaceState3D = null
	if cont.is_inside_tree() and cont.get_world_3d() != null:
		space = cont.get_world_3d().direct_space_state
	if space != null:
		var fit := _fit_splat_footprint(space, world_pos, n, right_x, up_y, base_w, base_h)
		if fit.is_empty():
			return null
		base_w = float(fit["w"])
		base_h = float(fit["h"])

	# Enforce strict FIFO ring-buffer cap
	while cont.get_child_count() >= MAX_SPLATS:
		var oldest := cont.get_child(0)
		cont.remove_child(oldest)
		oldest.queue_free()

	var slot_bias := float(_ring_cursor % 24) * 0.00048
	_ring_cursor += 1
	var lift := 0.013 + slot_bias

	var splat := MeshInstance3D.new()
	splat.name = "BloodWall_%d" % _ring_cursor if is_wall else "BloodFloor_%d" % _ring_cursor
	splat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Conforming 3x3 projected mesh for medium/large splats (hugs hills/stairs/walls cleanly);
	# lean 2x2 quad for tiny micro-droplets.
	var mesh: ArrayMesh
	if space != null and maxf(base_w, base_h) >= 0.26:
		mesh = _build_conforming_grid_mesh(space, world_pos, n, right_x, up_y, base_w * 0.5, base_h * 0.5, lift)
	else:
		mesh = _build_flat_quad_mesh(n, right_x, up_y, base_w * 0.5, base_h * 0.5, lift)
	splat.mesh = mesh

	var mat := _make_splat_material(kind)
	splat.material_override = mat

	cont.add_child(splat)
	splat.global_transform = Transform3D(Basis.IDENTITY, world_pos)

	cont.animating.append({
		"node": splat,
		"mat": mat,
		"age": 0,
		"is_wall": is_wall and kind != SPLAT_KIND_SMEAR,
		"drip_max": randf_range(0.08, 0.19) if is_wall else 0.0,
	})
	return splat


static func clear_all(tree: SceneTree) -> void:
	if tree == null or tree.current_scene == null:
		return
	var cont := tree.current_scene.get_node_or_null(CONTAINER_NAME)
	if cont != null and is_instance_valid(cont):
		if cont is _BloodDecalContainer:
			(cont as _BloodDecalContainer).animating.clear()
		for c in cont.get_children():
			cont.remove_child(c)
			c.queue_free()
	# Also clear any active ballistic blood droplets in flight
	var sim := tree.current_scene.get_node_or_null("_PsxBloodPhysicsSim")
	if sim != null and is_instance_valid(sim) and sim.has_method("clear_droplets"):
		sim.call("clear_droplets")


static func get_active_splat_count(tree: SceneTree) -> int:
	if tree == null or tree.current_scene == null:
		return 0
	var cont := tree.current_scene.get_node_or_null(CONTAINER_NAME)
	if cont == null or not is_instance_valid(cont):
		return 0
	return cont.get_child_count()


static func get_wall_splat_count(tree: SceneTree) -> int:
	if tree == null or tree.current_scene == null:
		return 0
	var cont := tree.current_scene.get_node_or_null(CONTAINER_NAME)
	if cont == null or not is_instance_valid(cont):
		return 0
	var count := 0
	for c in cont.get_children():
		if c.name.begins_with("BloodWall_"):
			count += 1
	return count


# ---------------------------------------------------------------------------
# SURFACE FOOTPRINT VALIDATION & 3x3 CONFORMING PROJECTION MESH
# ---------------------------------------------------------------------------

static func _fit_splat_footprint(
	space: PhysicsDirectSpaceState3D,
	center: Vector3,
	n: Vector3,
	right_x: Vector3,
	up_y: Vector3,
	w: float,
	h: float
) -> Dictionary:
	var cur_w := w
	var cur_h := h
	for attempt in range(3):
		var hw := cur_w * 0.42
		var hh := cur_h * 0.42
		var supported := 0
		var offsets: Array[Vector2] = [
			Vector2(-hw, 0.0), Vector2(hw, 0.0),
			Vector2(0.0, -hh), Vector2(0.0, hh),
		]
		for off in offsets:
			var p := center + right_x * off.x + up_y * off.y
			var hit := raycast_static_world(space, p + n * 0.22, p - n * 0.26)
			if hit.is_empty():
				continue
			var hn: Vector3 = hit["normal"]
			if hn.dot(n) < 0.48:
				continue
			var depth := absf((Vector3(hit["position"]) - p).dot(n))
			if depth <= 0.20:
				supported += 1
		if supported >= 3:
			return {"w": cur_w, "h": cur_h}
		if attempt == 0:
			cur_w *= 0.56
			cur_h *= 0.56
		elif attempt == 1:
			cur_w = minf(cur_w * 0.58, 0.20)
			cur_h = minf(cur_h * 0.58, 0.22)
		else:
			if supported >= 2 and maxf(cur_w, cur_h) <= 0.24:
				return {"w": cur_w, "h": cur_h}
	return {}


static func _build_flat_quad_mesh(
	n: Vector3,
	right_x: Vector3,
	up_y: Vector3,
	hw: float,
	hh: float,
	lift: float
) -> ArrayMesh:
	var base := n * lift
	var v0 := base - right_x * hw + up_y * hh # TL (u=0, v=0)
	var v1 := base + right_x * hw + up_y * hh # TR (u=1, v=0)
	var v2 := base - right_x * hw - up_y * hh # BL (u=0, v=1)
	var v3 := base + right_x * hw - up_y * hh # BR (u=1, v=1)

	var verts := PackedVector3Array([v0, v1, v2, v1, v3, v2])
	var norms := PackedVector3Array([n, n, n, n, n, n])
	var uvs := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0),
		Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
	])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


static func _build_conforming_grid_mesh(
	space: PhysicsDirectSpaceState3D,
	origin: Vector3,
	n: Vector3,
	right_x: Vector3,
	up_y: Vector3,
	hw: float,
	hh: float,
	lift: float
) -> ArrayMesh:
	# 3x3 vertex grid (9 vertices, 8 triangles): each vertex raycasts onto static geometry;
	# any corner slipping past a cliff/ledge/wall edge pulls back cleanly onto the edge with matched UVs!
	var grid_pos: Array[Vector3] = []
	var grid_norm: Array[Vector3] = []
	var grid_uv: Array[Vector2] = []
	grid_pos.resize(9)
	grid_norm.resize(9)
	grid_uv.resize(9)

	for iy in range(3):
		var fy := 1.0 - float(iy) # +1 (top, v=0), 0 (mid, v=0.5), -1 (bot, v=1)
		var v_coord := float(iy) * 0.5
		for ix in range(3):
			var fx := -1.0 + float(ix) # -1 (left, u=0), 0 (mid, u=0.5), +1 (right, u=1)
			var u_coord := float(ix) * 0.5
			var idx := iy * 3 + ix
			if ix == 1 and iy == 1:
				grid_pos[idx] = n * lift
				grid_norm[idx] = n
				grid_uv[idx] = Vector2(0.5, 0.5)
				continue

			var placed := false
			for t_step: float in [1.0, 0.60, 0.28]:
				var sample_p := origin + right_x * (fx * hw * t_step) + up_y * (fy * hh * t_step)
				var hit := raycast_static_world(space, sample_p + n * 0.24, sample_p - n * 0.30)
				if hit.is_empty():
					continue
				var hn: Vector3 = hit["normal"]
				if hn.dot(n) < 0.42:
					continue
				var hp: Vector3 = hit["position"]
				if absf((hp - sample_p).dot(n)) > 0.26:
					continue
				grid_pos[idx] = (hp - origin) + hn * lift
				grid_norm[idx] = hn
				grid_uv[idx] = Vector2(lerpf(0.5, u_coord, t_step), lerpf(0.5, v_coord, t_step))
				placed = true
				break

			if not placed:
				# Snug fallback tightly near center so zero overhang ever pokes into air
				grid_pos[idx] = right_x * (fx * hw * 0.14) + up_y * (fy * hh * 0.14) + n * lift
				grid_norm[idx] = n
				grid_uv[idx] = Vector2(lerpf(0.5, u_coord, 0.14), lerpf(0.5, v_coord, 0.14))

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	verts.resize(24)
	norms.resize(24)
	uvs.resize(24)
	var wi := 0
	for cy in range(2):
		for cx in range(2):
			var i00 := cy * 3 + cx
			var i10 := cy * 3 + (cx + 1)
			var i01 := (cy + 1) * 3 + cx
			var i11 := (cy + 1) * 3 + (cx + 1)
			var tri_indices: Array[int]
			if (cx + cy) % 2 == 0:
				tri_indices = [i00, i10, i01, i10, i11, i01]
			else:
				tri_indices = [i00, i10, i11, i00, i11, i01]
			for ti in tri_indices:
				verts[wi] = grid_pos[ti]
				norms[wi] = grid_norm[ti]
				uvs[wi] = grid_uv[ti]
				wi += 1

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


# ---------------------------------------------------------------------------
# DARK-FANTASY MATERIAL & HIGH-RES 128x128 PROCEDURAL SPLAT LIBRARY
# ---------------------------------------------------------------------------

static func _make_splat_material(kind: int) -> ShaderMaterial:
	_ensure_textures_loaded()
	if _decal_shader == null:
		_decal_shader = load(DECAL_SHADER_PATH) as Shader

	var tex: ImageTexture
	match kind:
		SPLAT_KIND_SMEAR:
			tex = _smear_textures[randi() % _smear_textures.size()]
		SPLAT_KIND_WALL_DRIP:
			tex = _wall_textures[randi() % _wall_textures.size()]
		_:
			tex = _radial_textures[randi() % _radial_textures.size()]

	var mat := ShaderMaterial.new()
	mat.shader = _decal_shader
	mat.set_shader_parameter("splat_texture", tex)
	# Moody dark-fantasy arterial crimson -> dried oxblood (harmonized with Limgrave/Souls & HUD #702926!)
	var tone := randf_range(0.0, 1.0)
	var fresh_col := Color(
		lerpf(0.54, 0.66, tone),
		lerpf(0.082, 0.112, tone),
		lerpf(0.078, 0.104, tone),
		1.0
	)
	var dried_col := Color(
		lerpf(0.39, 0.49, tone),
		lerpf(0.064, 0.088, tone),
		lerpf(0.062, 0.084, tone),
		1.0
	)
	mat.set_shader_parameter("fresh_color", fresh_col)
	mat.set_shader_parameter("dried_color", dried_col)
	mat.set_shader_parameter("dry_amount", 0.0)
	mat.set_shader_parameter("pop_scale", 0.42)
	mat.set_shader_parameter("drip_slide", 0.0)
	mat.set_shader_parameter("alpha_cutoff", 0.42)
	return mat


static func _ensure_textures_loaded() -> void:
	if not _radial_textures.is_empty():
		return
	# 3 high-res 128x128 radial burst splatters (floors & direct wall hits)
	for seed_i: int in [101, 237, 419]:
		_radial_textures.append(_generate_radial_splat_128(seed_i))
	# 3 high-res 128x128 directional grazing smears (+Y = forward travel direction, UV.y=0 is forward tip)
	for seed_i: int in [509, 641, 773]:
		_smear_textures.append(_generate_smear_splat_128(seed_i))
	# 2 high-res 128x128 vertical wall splash + gravity drips (UV.y=0 top, UV.y=1 bottom)
	for seed_i: int in [881, 997]:
		_wall_textures.append(_generate_wall_drip_splat_128(seed_i))


static func _stamp_blob(
	field: PackedFloat32Array,
	cx: float,
	cy: float,
	rx: float,
	ry: float,
	strength: float
) -> void:
	var min_x := maxi(0, int(floorf(cx - rx - 1.0)))
	var max_x := mini(TEX_SIZE - 1, int(ceilf(cx + rx + 1.0)))
	var min_y := maxi(0, int(floorf(cy - ry - 1.0)))
	var max_y := mini(TEX_SIZE - 1, int(ceilf(cy + ry + 1.0)))
	var inv_rx := 1.0 / maxf(rx, 0.5)
	var inv_ry := 1.0 / maxf(ry, 0.5)
	for y in range(min_y, max_y + 1):
		var dy := (float(y) - cy) * inv_ry
		var dy2 := dy * dy
		if dy2 >= 1.0:
			continue
		var row_off := y * TEX_SIZE
		for x in range(min_x, max_x + 1):
			var dx := (float(x) - cx) * inv_rx
			var d2 := dx * dx + dy2
			if d2 < 1.0:
				var falloff := 1.0 - d2
				field[row_off + x] += falloff * falloff * strength


static func _stamp_tapered_streak(
	field: PackedFloat32Array,
	x0: float,
	y0: float,
	x1: float,
	y1: float,
	r_start: float,
	r_end: float,
	curve_amp: float,
	strength: float
) -> void:
	var dx := x1 - x0
	var dy := y1 - y0
	var dist := sqrt(dx * dx + dy * dy)
	if dist < 0.5:
		return
	var px := -dy / dist
	var py := dx / dist
	var steps := maxi(6, int(ceilf(dist / maxf(minf(r_start, r_end) * 0.55, 0.9))))
	for s in range(steps + 1):
		var t := float(s) / float(steps)
		var bend := sin(t * PI) * curve_amp
		var sx := lerpf(x0, x1, t) + px * bend
		var sy := lerpf(y0, y1, t) + py * bend
		var rad := lerpf(r_start, r_end, t)
		_stamp_blob(field, sx, sy, rad, rad, strength * lerpf(1.0, 0.78, t))


static func _stamp_broken_jet(
	field: PackedFloat32Array,
	rng: RandomNumberGenerator,
	x0: float,
	y0: float,
	ang: float,
	total_len: float,
	r_start: float,
	curve_amp: float
) -> void:
	# Organic liquid splash jet: thick rounded base tapering rapidly, then breaking into
	# detached elongated flying droplets (authentic fluid breakup instead of rigid spikes!).
	var connected_len := total_len * rng.randf_range(0.36, 0.62)
	var x1 := clampf(x0 + cos(ang) * connected_len, 4.0, float(TEX_SIZE - 5))
	var y1 := clampf(y0 + sin(ang) * connected_len, 4.0, float(TEX_SIZE - 5))
	_stamp_tapered_streak(field, x0, y0, x1, y1, r_start, maxf(1.4, r_start * 0.34), curve_amp, 0.78)
	_stamp_blob(field, x1, y1, maxf(2.0, r_start * 0.45), maxf(2.0, r_start * 0.45), 0.90)

	# Detached teardrop droplet chain continuing along the ejection arc
	var cur_d := connected_len + rng.randf_range(4.5, 9.0)
	var drop_r := maxf(1.8, r_start * 0.52)
	while cur_d < total_len and drop_r >= 1.25:
		var jitter_a := ang + rng.randf_range(-0.07, 0.07)
		var dx := x0 + cos(jitter_a) * cur_d
		var dy := y0 + sin(jitter_a) * cur_d
		if dx < 4.0 or dx > float(TEX_SIZE - 5) or dy < 4.0 or dy > float(TEX_SIZE - 5):
			break
		# Elongated droplet oriented along flight angle via 2 close overlapping beads
		var ex := cos(jitter_a) * drop_r * 0.75
		var ey := sin(jitter_a) * drop_r * 0.75
		_stamp_blob(field, dx, dy, drop_r, drop_r, 0.95)
		_stamp_blob(field, dx - ex, dy - ey, drop_r * 0.72, drop_r * 0.72, 0.78)
		cur_d += rng.randf_range(5.5, 11.5)
		drop_r *= rng.randf_range(0.68, 0.84)


static func _hash_unit(x: int, y: int, seed_val: int) -> float:
	var h: int = (x * 374761393) ^ (y * 668265263) ^ (seed_val * 1442695041)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 1023) / 1023.0


static func _build_coarse_noise(seed_val: int) -> PackedFloat32Array:
	# 17x17 coarse grid bilinearly sampled to warp liquid borders naturally (zero stripes, blazing fast!)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val * 31 + 17
	var grid := PackedFloat32Array()
	grid.resize(17 * 17)
	for i in range(grid.size()):
		grid[i] = rng.randf_range(-1.0, 1.0)
	return grid


static func _sample_coarse_noise(grid: PackedFloat32Array, x: int, y: int) -> float:
	var fx := float(x) * (16.0 / float(TEX_SIZE))
	var fy := float(y) * (16.0 / float(TEX_SIZE))
	var x0 := int(floorf(fx))
	var y0 := int(floorf(fy))
	var tx := fx - float(x0)
	var ty := fy - float(y0)
	var r0 := y0 * 17
	var r1 := (y0 + 1) * 17
	var a := lerpf(grid[r0 + x0], grid[r0 + x0 + 1], tx)
	var b := lerpf(grid[r1 + x0], grid[r1 + x0 + 1], tx)
	return lerpf(a, b, ty)


static func _bake_field_to_texture(field: PackedFloat32Array, seed_val: int) -> ImageTexture:
	var coarse := _build_coarse_noise(seed_val)
	var img := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	for y in range(TEX_SIZE):
		var row_off := y * TEX_SIZE
		for x in range(TEX_SIZE):
			var d := field[row_off + x]
			if d < 0.28:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			# Smooth liquid-tension edge warp + fine isotropic micro-grain (zero diagonal stripes!)
			var warp := _sample_coarse_noise(coarse, x, y) * 0.14
			var grain := (_hash_unit(x, y, seed_val) - 0.5) * 0.06
			var edge_d := d + warp + grain
			if edge_d < 0.44:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			# Authentic dark-fantasy blood pooling:
			#   - Outer coagulated meniscus ring (0.44..0.64): darker dried border
			#   - Mid arterial ring (0.64..1.35): richer arterial crimson
			#   - Thick deep pool center (>1.35): deep dark viscous core with wet highlight mask in G
			var shade: float
			var wet: float
			if edge_d < 0.64:
				var et := (edge_d - 0.44) / 0.20
				shade = lerpf(0.54, 0.95, et)
				wet = lerpf(0.04, 0.34, et)
			elif edge_d < 1.38:
				var mt := (edge_d - 0.64) / 0.74
				shade = lerpf(0.97, 0.80, mt)
				wet = lerpf(0.38, 0.84, mt)
			else:
				var ct := clampf((edge_d - 1.38) / 1.45, 0.0, 1.0)
				shade = lerpf(0.80, 0.60, ct)
				wet = lerpf(0.84, 1.0, ct)
			shade = clampf(shade + warp * 0.22 + grain * 0.70, 0.44, 1.0)
			img.set_pixel(x, y, Color(shade, wet, shade, 1.0))
	return ImageTexture.create_from_image(img)


static func _generate_radial_splat_128(seed_val: int) -> ImageTexture:
	# Asymmetric organic blood pool + clustered liquid jets breaking into satellite droplets (zero sea-urchin symmetry!)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var field := PackedFloat32Array()
	field.resize(TEX_SIZE * TEX_SIZE)
	var cx := float(TEX_SIZE) * 0.5 + rng.randf_range(-5.0, 5.0)
	var cy := float(TEX_SIZE) * 0.5 + rng.randf_range(-5.0, 5.0)

	# Asymmetric irregular main pool formed from offset overlapping liquid puddles
	_stamp_blob(field, cx, cy, rng.randf_range(19.0, 24.0), rng.randf_range(16.0, 22.0), 1.38)
	var primary_ang := rng.randf_range(0.0, TAU)
	for lobe_i in range(8):
		var ang := primary_ang + rng.randf_range(-1.9, 1.9) if lobe_i < 4 else rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(7.0, 20.0)
		var rx := rng.randf_range(8.5, 16.5)
		var ry := rng.randf_range(7.5, 15.0)
		_stamp_blob(field, cx + cos(ang) * dist, cy + sin(ang) * dist, rx, ry, rng.randf_range(0.62, 0.96))

	# 2..3 secondary nearby puddle blotches connected by thin splashes or separated cleanly
	for _p in range(rng.randi_range(2, 3)):
		var pang := rng.randf_range(0.0, TAU)
		var pdist := rng.randf_range(22.0, 34.0)
		var px := clampf(cx + cos(pang) * pdist, 12.0, 115.0)
		var py := clampf(cy + sin(pang) * pdist, 12.0, 115.0)
		var pr := rng.randf_range(5.0, 9.5)
		_stamp_blob(field, px, py, pr, pr * rng.randf_range(0.75, 1.25), 1.05)

	# 6..9 asymmetric broken splash jets (uneven angles & lengths, breaking into flying beads!)
	var jet_count := rng.randi_range(6, 9)
	for ji in range(jet_count):
		var ang := primary_ang + rng.randf_range(-1.6, 1.6) if ji < 5 else rng.randf_range(0.0, TAU)
		var start_r := rng.randf_range(10.0, 16.0)
		var total_len := rng.randf_range(22.0, 46.0)
		_stamp_broken_jet(
			field,
			rng,
			cx + cos(ang) * start_r,
			cy + sin(ang) * start_r,
			ang,
			total_len,
			rng.randf_range(3.4, 6.2),
			rng.randf_range(-3.2, 3.2)
		)

	# Rich peppering of organic micro-droplets around the splash perimeter
	for _dot in range(38):
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(20.0, 58.0)
		var sr := rng.randf_range(1.2, 3.4)
		var sx := clampf(cx + cos(ang) * dist, 4.0, 123.0)
		var sy := clampf(cy + sin(ang) * dist, 4.0, 123.0)
		_stamp_blob(field, sx, sy, sr, sr * rng.randf_range(0.8, 1.35), 0.94)

	return _bake_field_to_texture(field, seed_val)


static func _generate_smear_splat_128(seed_val: int) -> ImageTexture:
	# Grazing impact arterial smear: ragged impact smudge at bottom (y ~ 0.76),
	# skidding forward toward top (y ~ 0.08) and shattering into droplet trails (zero pitchfork bars!)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var field := PackedFloat32Array()
	field.resize(TEX_SIZE * TEX_SIZE)
	var cx := float(TEX_SIZE) * 0.5 + rng.randf_range(-4.0, 4.0)
	var cy := float(TEX_SIZE) * 0.75

	# Ragged asymmetrical entry smudge
	_stamp_blob(field, cx, cy, rng.randf_range(14.0, 18.0), rng.randf_range(17.0, 22.0), 1.42)
	for _lobe in range(6):
		_stamp_blob(
			field,
			cx + rng.randf_range(-13.0, 13.0),
			cy + rng.randf_range(-16.0, 8.0),
			rng.randf_range(6.5, 12.5),
			rng.randf_range(8.5, 16.0),
			rng.randf_range(0.65, 0.92)
		)

	# 1..2 thick ragged central skid smears + 5..7 broken forward liquid jets shattering into beads
	for _skid in range(2):
		var sx0 := cx + rng.randf_range(-8.0, 8.0)
		var sy0 := cy - rng.randf_range(6.0, 12.0)
		var sx1 := clampf(sx0 + rng.randf_range(-14.0, 14.0), 14.0, 113.0)
		var sy1 := clampf(sy0 - rng.randf_range(24.0, 44.0), 14.0, cy - 12.0)
		_stamp_tapered_streak(field, sx0, sy0, sx1, sy1, rng.randf_range(6.5, 9.5), rng.randf_range(2.2, 4.0), rng.randf_range(-4.5, 4.5), 0.85)

	var jet_count := rng.randi_range(6, 9)
	for ji in range(jet_count):
		var fan := rng.randf_range(-1.0, 1.0)
		var ang := -PI * 0.5 + fan * 0.42
		var x0 := cx + fan * rng.randf_range(5.0, 14.0)
		var y0 := cy - rng.randf_range(4.0, 14.0)
		var total_len := rng.randf_range(36.0, 82.0) * (1.0 - absf(fan) * 0.22)
		_stamp_broken_jet(field, rng, x0, y0, ang, total_len, rng.randf_range(3.2, 5.8), rng.randf_range(-3.0, 3.0))

	# Wide forward spray of elongated micro-droplets skidding past the smear
	for _dot in range(44):
		var t_fwd := rng.randf()
		var spread_x := rng.randf_range(-1.0, 1.0) * lerpf(16.0, 44.0, t_fwd)
		var pos_y := lerpf(cy - 6.0, 7.0, t_fwd)
		var sr := rng.randf_range(1.2, 3.2) * lerpf(1.1, 0.7, t_fwd)
		_stamp_blob(field, clampf(cx + spread_x, 4.0, 123.0), clampf(pos_y, 4.0, 123.0), sr * 0.75, sr * 1.55, 0.94)

	return _bake_field_to_texture(field, seed_val)


static func _generate_wall_drip_splat_128(seed_val: int) -> ImageTexture:
	# Chunky asymmetric vertical wall splash at upper-mid (y ~ 0.30) + varied meandering gravity rivulets!
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var field := PackedFloat32Array()
	field.resize(TEX_SIZE * TEX_SIZE)
	var cx := float(TEX_SIZE) * 0.5 + rng.randf_range(-4.0, 4.0)
	var cy := float(TEX_SIZE) * 0.29

	# Asymmetric organic upper splash blotch (chunky rounded fluid pools, NOT spiky hedgehog!)
	_stamp_blob(field, cx, cy, rng.randf_range(18.0, 23.0), rng.randf_range(15.0, 20.0), 1.42)
	for _lobe in range(7):
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(6.0, 19.0)
		_stamp_blob(
			field,
			cx + cos(ang) * dist,
			cy + sin(ang) * dist,
			rng.randf_range(7.0, 14.0),
			rng.randf_range(6.5, 13.0),
			rng.randf_range(0.65, 0.95)
		)

	# 4..5 short broken upper/side splash jets
	for _ji in range(rng.randi_range(4, 5)):
		var ang := rng.randf_range(-PI * 0.92, -0.08)
		_stamp_broken_jet(
			field,
			rng,
			cx + cos(ang) * 12.0,
			cy + sin(ang) * 10.0,
			ang,
			rng.randf_range(16.0, 30.0),
			rng.randf_range(2.8, 4.6),
			rng.randf_range(-2.2, 2.2)
		)

	# 4..6 varied vertical gravity drips running downward (+Y in image) with pinched necks & bulbous tips
	var drip_count := rng.randi_range(4, 6)
	for di in range(drip_count):
		var frac := (float(di) / float(maxi(1, drip_count - 1)) - 0.5) * 2.0
		var dx := cx + frac * rng.randf_range(16.0, 24.0) + rng.randf_range(-4.0, 4.0)
		var y_start := cy + rng.randf_range(4.0, 16.0)
		var y_end := clampf(rng.randf_range(64.0, 118.0) * (1.0 - absf(frac) * 0.14), 56.0, 119.0)
		var r0 := rng.randf_range(3.2, 5.4)
		var r1 := rng.randf_range(1.4, 2.2)
		var drift_x := rng.randf_range(-2.6, 2.6)
		_stamp_tapered_streak(field, dx, y_start, dx + drift_x, y_end, r0, r1, rng.randf_range(-2.4, 2.4), 0.76)
		# Heavy glistening gravity teardrop bead at the tip of the rivulet
		_stamp_blob(field, dx + drift_x, y_end + 1.5, r1 * 1.50, r1 * 2.0, 1.08)

	# Scattered wall impact speckles & flanking micro-drops
	for _dot in range(30):
		var sx := cx + rng.randf_range(-48.0, 48.0)
		var sy := cy + rng.randf_range(-26.0, 56.0)
		var sr := rng.randf_range(1.2, 3.2)
		_stamp_blob(field, clampf(sx, 4.0, 123.0), clampf(sy, 4.0, 123.0), sr, sr * 1.30, 0.92)

	return _bake_field_to_texture(field, seed_val)
