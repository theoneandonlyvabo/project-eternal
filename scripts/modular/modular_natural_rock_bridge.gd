@tool
extends Node3D
class_name ModularNaturalRockBridge

# Reusable PS1/N64 Natural Karst Rock Land-Bridge / Hollowed Canyon Causeway prefab.
# Spans along +Z from (0, 0, 0) to (0, end_height_offset, span_length).
# Top surface reads as continuous walkable landscape (world-triplanar bedrock rim, mossy grass
# shoulders & packed-dirt center footpath) while the underside is hollowed into a dramatic
# vaulted stone canyon arch for a river or chasm to flow beneath, guarded by rustic wooden fences.

@export var span_length: float = 48.0:
	set(v):
		span_length = maxf(14.0, v)
		_rebuild()
@export var deck_width: float = 12.2:
	set(v):
		deck_width = clampf(v, 5.5, 24.0)
		_rebuild()
@export var end_height_offset: float = 0.0:
	set(v):
		end_height_offset = v
		_rebuild()
@export var arch_clear_height: float = 10.5:
	set(v):
		arch_clear_height = clampf(v, 3.0, 26.0)
		_rebuild()
@export var crown_thickness: float = 3.2:
	set(v):
		crown_thickness = clampf(v, 1.8, 8.0)
		_rebuild()
@export var arch_span_ratio: float = 0.74:
	set(v):
		arch_span_ratio = clampf(v, 0.34, 0.86)
		_rebuild()
@export var pier_depth: float = 22.0:
	set(v):
		pier_depth = clampf(v, 8.0, 50.0)
		_rebuild()
@export var include_fences: bool = true:
	set(v):
		include_fences = v
		_rebuild()
@export var bridge_seed: int = 407:
	set(v):
		bridge_seed = v
		_rebuild()

const HOLDER_NAME := "_NaturalRockBridgeVisuals"


func _ready() -> void:
	_rebuild()


static func create_between(
	parent: Node3D,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float = 12.2,
	clear_height: float = 10.5,
	with_fences: bool = true,
	seed_val: int = 407,
	node_name: String = "ModularNaturalRockBridge"
) -> ModularNaturalRockBridge:
	var br := ModularNaturalRockBridge.new()
	br.name = node_name
	var dx := end_pos.x - start_pos.x
	var dz := end_pos.z - start_pos.z
	var horiz := maxf(14.0, sqrt(dx * dx + dz * dz))
	br.position = start_pos
	br.rotation = Vector3(0.0, atan2(dx, dz), 0.0)
	br.span_length = horiz
	br.deck_width = width
	br.end_height_offset = end_pos.y - start_pos.y
	br.arch_clear_height = clear_height
	br.include_fences = with_fences
	br.bridge_seed = seed_val
	parent.add_child(br)
	return br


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
	rng.seed = bridge_seed

	# Materials matching Wakeshore's exact world-triplanar landscape textures & sunlit road_dirt_tint!
	var mat_rock := PsxTexturePalette.make_psx_material(Color.WHITE, "bedrock", 0.28, true)
	mat_rock.vertex_color_use_as_albedo = true
	var mat_grass := PsxTexturePalette.make_psx_material(Color(0.86, 0.94, 0.54), "grass", 0.28, true)
	var mat_dirt := PsxTexturePalette.make_psx_material(Color(1.42, 1.24, 0.88), "dirt", 0.28, true)

	# Build longitudinal station samples from -7.5m (embedded inside start bank) to span_length + 7.5m (embedded inside end bank)
	var z_list: Array[float] = [-7.5, -2.5]
	var inner_segs := 12
	for s in range(inner_segs + 1):
		z_list.append((float(s) / float(inner_segs)) * span_length)
	z_list.append(span_length + 2.5)
	z_list.append(span_length + 7.5)

	var t_arch_l := 0.5 - arch_span_ratio * 0.5
	var t_arch_r := 0.5 + arch_span_ratio * 0.5
	var hw_base := deck_width * 0.5

	var stations: Array[Dictionary] = []
	for i in range(z_list.size()):
		var z := z_list[i]
		var t_raw := z / span_length
		var t := clampf(t_raw, 0.0, 1.0)
		var y_base := lerpf(0.0, end_height_offset, t)
		# Gentle natural geological dome (+0.32m at crown) while tucking burial ends -0.75m into terrain
		var end_tuck := 0.0
		if z < 0.0:
			end_tuck = (z / 7.5) * 0.78
		elif z > span_length:
			end_tuck = -((z - span_length) / 7.5) * 0.78
		var y_top := y_base + sin(t * PI) * 0.30 + end_tuck

		# Organic width profile: broad plateau across middle, flaring smoothly into both canyon walls!
		var end_factor := absf(t * 2.0 - 1.0)
		var flare := 1.0 + 0.46 * pow(end_factor, 2.2)
		var mid_mask := sin(t * PI)
		var jitter_l := rng.randf_range(-0.55, 0.72) * (0.35 + 0.65 * mid_mask)
		var jitter_r := rng.randf_range(-0.55, 0.72) * (0.35 + 0.65 * mid_mask)
		var cx := sin(t * PI * 1.0) * 0.45 + sin(t * PI * 2.0) * 0.25
		var hw_l := hw_base * flare + jitter_l
		var hw_r := hw_base * flare + jitter_r

		# Hollow canyon arch underside curve (continuous smooth organic karst vault from deep cliff abutments
		# with ZERO boxy step notches, rising high over the river channel with rugged natural rock jitter!):
		var y_bot_abut := y_base - pier_depth
		var y_under_side := y_bot_abut
		var y_under_mid := y_bot_abut
		var in_arch := 0.0
		var bot_flare := 1.42
		if t_raw > t_arch_l and t_raw < t_arch_r:
			var u := (t_raw - t_arch_l) / maxf(0.001, t_arch_r - t_arch_l)
			# Smooth continuous karst cave vault curving cleanly out of both canyon walls!
			var arch_s := sin(u * PI)
			var vault := pow(arch_s, 0.64)
			in_arch = vault
			var y_crown_side := y_top - crown_thickness - 0.55
			var y_crown_mid := y_top - crown_thickness + 0.45
			var crag_jit := rng.randf_range(-0.42, 0.36) * vault
			y_under_side = lerpf(y_bot_abut, y_crown_side, vault) + crag_jit
			y_under_mid = lerpf(y_bot_abut + 0.8, y_crown_mid, vault) + crag_jit * 0.7
			bot_flare = lerpf(1.36, 0.88, vault)

		stations.append({
			"z": z,
			"t": t,
			"t_raw": t_raw,
			"cx": cx,
			"y_top": y_top,
			"hw_l": hw_l,
			"hw_r": hw_r,
			"y_under_side": y_under_side,
			"y_under_mid": y_under_mid,
			"in_arch": in_arch,
			"bot_flare": bot_flare,
			"sh_w_l": hw_l * rng.randf_range(1.06, 1.16),
			"sh_w_r": hw_r * rng.randf_range(1.06, 1.16),
			"sh_drop": rng.randf_range(1.45, 2.05),
		})

	# 1. WATER-TIGHT FACETED BEDROCK CANYON ARCH BODY (Hollow beneath over river, deep abutments!)
	var st_rock := SurfaceTool.new()
	st_rock.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Build closed 7-vertex cross-section rings per station:
	#   0: top-left rim         1: top-right rim
	#   2: upper-right shoulder 3: lower-right wall/arch corner
	#   4: center-bottom arch vault ceiling
	#   5: lower-left wall/arch corner
	#   6: upper-left shoulder
	var rings: Array[Array] = []
	var ring_cols: Array[Array] = []
	var c_rim := Color(0.76, 0.82, 0.80)
	var c_cliff := Color(0.64, 0.71, 0.70)
	var c_low := Color(0.48, 0.55, 0.55)
	var c_cave := Color(0.26, 0.32, 0.33) # PS1 vertex-AO shadow darkening inside hollowed canyon tunnel!

	for st_d: Dictionary in stations:
		var z: float = st_d["z"]
		var cx: float = st_d["cx"]
		var yt: float = st_d["y_top"]
		var hwl: float = st_d["hw_l"]
		var hwr: float = st_d["hw_r"]
		var shl: float = st_d["sh_w_l"]
		var shr: float = st_d["sh_w_r"]
		var shd: float = st_d["sh_drop"]
		var yus: float = st_d["y_under_side"]
		var yum: float = st_d["y_under_mid"]
		var bf: float = st_d["bot_flare"]
		var ia: float = st_d["in_arch"]

		var y_sh := maxf(yus + 0.55, yt - shd)
		var ring: Array[Vector3] = [
			Vector3(cx - hwl, yt, z),
			Vector3(cx + hwr, yt, z),
			Vector3(cx + shr, y_sh, z),
			Vector3(cx + hwr * bf, yus, z),
			Vector3(cx, yum, z),
			Vector3(cx - hwl * bf, yus, z),
			Vector3(cx - shl, y_sh, z),
		]
		var c_under_edge := c_low.lerp(Color(0.36, 0.42, 0.42), ia)
		var c_under_mid := c_low.lerp(c_cave, clampf(ia * 1.15, 0.0, 1.0))
		var cols: Array[Color] = [
			c_rim,
			c_rim,
			c_cliff,
			c_under_edge,
			c_under_mid,
			c_under_edge,
			c_cliff,
		]
		rings.append(ring)
		ring_cols.append(cols)

	# Connect rings along Z (outward-facing CCW normals -> crisp PS1 faceted rock planes!)
	for i in range(rings.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var c0: Array = ring_cols[i]
		var c1: Array = ring_cols[i + 1]
		for k in range(7):
			var nk := (k + 1) % 7
			# Outward-facing clockwise quad between ring i and ring i+1 (Godot CW front face!)
			_add_colored_quad(st_rock, r0[k], r0[nk], r1[nk], r1[k], c0[k], c0[nk], c1[nk], c1[k])

	# Cap start (i=0, facing -Z) & end (i=last, facing +Z) buried abutment faces so mesh is watertight
	_cap_ring(st_rock, rings[0], ring_cols[0], false)
	_cap_ring(st_rock, rings[rings.size() - 1], ring_cols[ring_cols.size() - 1], true)

	# Add 6 flanking bedrock canyon buttress spurs fusing the arch mouths cleanly into both gorge walls!
	var abut_z_l := t_arch_l * span_length
	var abut_z_r := t_arch_r * span_length
	for b_spec: Array in [
		[Vector3(-hw_base * 1.08, -pier_depth, abut_z_l - 3.0), pier_depth - 1.2, 4.6, 3.2, bridge_seed + 11],
		[Vector3( hw_base * 1.08, -pier_depth, abut_z_l - 2.6), pier_depth - 1.5, 4.4, 3.0, bridge_seed + 23],
		[Vector3(-hw_base * 1.06, -pier_depth, abut_z_r + 2.8), pier_depth - 1.3 + end_height_offset, 4.5, 3.1, bridge_seed + 37],
		[Vector3( hw_base * 1.06, -pier_depth, abut_z_r + 3.0), pier_depth - 1.1 + end_height_offset, 4.6, 3.2, bridge_seed + 53],
		[Vector3(-hw_base * 1.25, -pier_depth, -1.5), pier_depth - 1.8, 5.0, 3.6, bridge_seed + 71],
		[Vector3( hw_base * 1.25, -pier_depth, span_length + 1.5), pier_depth - 1.8 + end_height_offset, 5.0, 3.6, bridge_seed + 89],
	]:
		_append_rock_buttress(st_rock, b_spec[0], float(b_spec[1]), float(b_spec[2]), float(b_spec[3]), int(b_spec[4]), c_cliff, c_low)

	st_rock.generate_normals()
	var rock_mesh := st_rock.commit()
	rock_mesh.surface_set_material(0, mat_rock)

	# 2. WALKABLE LANDSCAPE-BLENDED GRASS TURF SHOULDERS (matches Wakeshore plateau grass!)
	var st_grass := SurfaceTool.new()
	st_grass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(stations.size() - 1):
		var s0: Dictionary = stations[i]
		var s1: Dictionary = stations[i + 1]
		var margin := 0.85
		var g0_l := Vector3(float(s0["cx"]) - maxf(2.0, float(s0["hw_l"]) - margin), float(s0["y_top"]) + 0.035, float(s0["z"]))
		var g0_r := Vector3(float(s0["cx"]) + maxf(2.0, float(s0["hw_r"]) - margin), float(s0["y_top"]) + 0.035, float(s0["z"]))
		var g1_l := Vector3(float(s1["cx"]) - maxf(2.0, float(s1["hw_l"]) - margin), float(s1["y_top"]) + 0.035, float(s1["z"]))
		var g1_r := Vector3(float(s1["cx"]) + maxf(2.0, float(s1["hw_r"]) - margin), float(s1["y_top"]) + 0.035, float(s1["z"]))
		_add_flat_quad_up(st_grass, g0_l, g1_l, g1_r, g0_r)
	st_grass.generate_normals()
	var grass_mesh := st_grass.commit()
	grass_mesh.surface_set_material(0, mat_grass)

	# 3. CONTINUOUS PACKED-DIRT FOOTPATH STRIP ACROSS THE NATURAL ROCK PLATFORM
	var st_dirt := SurfaceTool.new()
	st_dirt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path_half := minf(2.45, deck_width * 0.24)
	for i in range(stations.size() - 1):
		var s0: Dictionary = stations[i]
		var s1: Dictionary = stations[i + 1]
		var w0 := path_half * (1.0 + 0.14 * sin(float(s0["t"]) * PI * 3.0))
		var w1 := path_half * (1.0 + 0.14 * sin(float(s1["t"]) * PI * 3.0))
		var d0_l := Vector3(float(s0["cx"]) - w0, float(s0["y_top"]) + 0.068, float(s0["z"]))
		var d0_r := Vector3(float(s0["cx"]) + w0, float(s0["y_top"]) + 0.068, float(s0["z"]))
		var d1_l := Vector3(float(s1["cx"]) - w1, float(s1["y_top"]) + 0.068, float(s1["z"]))
		var d1_r := Vector3(float(s1["cx"]) + w1, float(s1["y_top"]) + 0.068, float(s1["z"]))
		_add_flat_quad_up(st_dirt, d0_l, d1_l, d1_r, d0_r)
	st_dirt.generate_normals()
	var dirt_mesh := st_dirt.commit()
	dirt_mesh.surface_set_material(0, mat_dirt)

	# StaticBody3D with exact trimesh collision on rock arch shell (100% walkable top + 100% hollow beneath!)
	var body := StaticBody3D.new()
	body.name = "NaturalRockBridgeBody"
	holder.add_child(body)

	# Note: "Terrain" substring keeps PsxRenderPipeline world-triplanar + vertex AO shading intact!
	var mi_rock := MeshInstance3D.new()
	mi_rock.name = "TerrainRockArchMesh"
	mi_rock.mesh = rock_mesh
	mi_rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi_rock)

	var mi_grass := MeshInstance3D.new()
	mi_grass.name = "TerrainRockArchGrassCap"
	mi_grass.mesh = grass_mesh
	mi_grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi_grass)

	var mi_dirt := MeshInstance3D.new()
	mi_dirt.name = "TerrainRockArchDirtPath"
	mi_dirt.mesh = dirt_mesh
	mi_dirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi_dirt)

	var col_shape := CollisionShape3D.new()
	col_shape.name = "NaturalRockBridgeCollision"
	col_shape.shape = rock_mesh.create_trimesh_shape()
	body.add_child(col_shape)

	# 4. RUSTIC WOODEN SAFETY FENCES ALONG BOTH CANYON DROP-OFF EDGES!
	if include_fences:
		_build_edge_safety_fences(holder, stations)


func _build_edge_safety_fences(holder: Node3D, stations: Array[Dictionary]) -> void:
	# Place alternating weathered 2-rail wooden fences (fence_1 / fence_2) cleanly along both
	# edges of the natural rock platform so players cannot fall off into the river canyon!
	var fence_body := StaticBody3D.new()
	fence_body.name = "BridgeEdgeFences"
	holder.add_child(fence_body)

	var m_f1 := PsxCampLibrary.build_mesh("fence_1")
	var m_f2 := PsxCampLibrary.build_mesh("fence_2")
	var xforms_1: Array[Transform3D] = []
	var xforms_2: Array[Transform3D] = []
	var seg_step := 2.12

	# Trace left (-1) and right (+1) deck contours along stations[1 .. stations.size() - 2]
	var i_start := 1
	var i_end := stations.size() - 2
	for side: float in [-1.0, 1.0]:
		var pts: Array[Vector3] = []
		for i in range(i_start, i_end + 1):
			var st_d: Dictionary = stations[i]
			var hw: float = float(st_d["hw_l"]) if side < 0.0 else float(st_d["hw_r"])
			var x := float(st_d["cx"]) + side * maxf(2.6, hw - 1.15)
			var y := float(st_d["y_top"]) + 0.01
			pts.append(Vector3(x, y, float(st_d["z"])))

		# Resample polyline into even ~2.12m fence segments following exact rock contour & pitch
		var seg_idx := 0
		var cur_dist := 0.0
		var total_len := 0.0
		for j in range(pts.size() - 1):
			total_len += pts[j].distance_to(pts[j + 1])

		while cur_dist + seg_step * 0.65 <= total_len:
			var p_a := _sample_polyline(pts, cur_dist)
			var p_b := _sample_polyline(pts, minf(total_len, cur_dist + seg_step))
			var mid := (p_a + p_b) * 0.5
			var dir := p_b - p_a
			var horiz := Vector2(dir.x, dir.z).length()
			if horiz > 0.4:
				# fence_1 / fence_2 span along local +X (2.25m wide) -> align local +X to dir!
				var x_axis := dir.normalized()
				var up_approx := Vector3.UP
				var z_axis := x_axis.cross(up_approx).normalized()
				var y_axis := z_axis.cross(x_axis).normalized()
				if side < 0.0:
					z_axis = -z_axis
					x_axis = -x_axis
				var basis := Basis(x_axis, y_axis, z_axis).orthonormalized()
				var xf := Transform3D(basis, mid + Vector3(0.0, -0.06, 0.0))
				if (seg_idx + (0 if side < 0.0 else 1)) % 2 == 0:
					xforms_1.append(xf)
				else:
					xforms_2.append(xf)

				# Solid waist-high box collider per fence segment (prevents walking or dodge-rolling off!)
				var col := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = Vector3(seg_step + 0.16, 1.18, 0.34)
				col.shape = bs
				col.transform = Transform3D(basis, mid + Vector3(0.0, 0.54, 0.0))
				fence_body.add_child(col)
			cur_dist += seg_step
			seg_idx += 1

	if not xforms_1.is_empty() and m_f1 != null:
		ModularNatureKit.create_multimesh_layer(fence_body, m_f1, xforms_1, [], "RockBridgeFences_A")
	if not xforms_2.is_empty() and m_f2 != null:
		ModularNatureKit.create_multimesh_layer(fence_body, m_f2, xforms_2, [], "RockBridgeFences_B")


static func _sample_polyline(pts: Array[Vector3], dist: float) -> Vector3:
	var accum := 0.0
	for i in range(pts.size() - 1):
		var seg := pts[i].distance_to(pts[i + 1])
		if accum + seg >= dist or i == pts.size() - 2:
			var t := clampf((dist - accum) / maxf(0.001, seg), 0.0, 1.0)
			return pts[i].lerp(pts[i + 1], t)
		accum += seg
	return pts[pts.size() - 1]


static func _add_colored_quad(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	c0: Color, c1: Color, c2: Color, c3: Color
) -> void:
	st.set_color(c0); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
	st.set_color(c1); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p1)
	st.set_color(c2); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p2)
	st.set_color(c0); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
	st.set_color(c2); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p2)
	st.set_color(c3); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p3)


static func _add_flat_quad_up(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
	# p0=near-left, p1=far-left, p2=far-right, p3=near-right -> CW viewed from +Y is p0 -> p3 -> p2 -> p1!
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p3)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p2)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p2)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p1)


static func _cap_ring(st: SurfaceTool, ring: Array, cols: Array, flip: bool) -> void:
	var center := Vector3.ZERO
	for v: Vector3 in ring:
		center += v
	center /= float(ring.size())
	var cc: Color = cols[2]
	for k in range(ring.size()):
		var nk := (k + 1) % ring.size()
		if flip:
			st.set_color(cc); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center)
			st.set_color(cols[k]); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(ring[k])
			st.set_color(cols[nk]); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ring[nk])
		else:
			st.set_color(cc); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center)
			st.set_color(cols[nk]); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ring[nk])
			st.set_color(cols[k]); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(ring[k])


static func _append_rock_buttress(
	st: SurfaceTool,
	base_pos: Vector3,
	height: float,
	r_bot: float,
	r_top: float,
	seed_val: int,
	c_top: Color,
	c_bot: Color
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var segs := 6
	var ring_b: Array[Vector3] = []
	var ring_m: Array[Vector3] = []
	var ring_t: Array[Vector3] = []
	var y_mid := height * 0.56
	for s in range(segs):
		var ang := (float(s) / float(segs)) * TAU + rng.randf_range(-0.16, 0.16)
		var ca := cos(ang); var sa := sin(ang)
		var jb := rng.randf_range(0.84, 1.18)
		var jm := jb * rng.randf_range(0.82, 1.06)
		var jt := rng.randf_range(0.76, 1.12)
		ring_b.append(base_pos + Vector3(ca * r_bot * jb, 0.0, sa * r_bot * jb))
		ring_m.append(base_pos + Vector3(ca * lerpf(r_bot, r_top, 0.45) * jm, y_mid, sa * lerpf(r_bot, r_top, 0.45) * jm))
		ring_t.append(base_pos + Vector3(ca * r_top * jt, height, sa * r_top * jt))
	var top_c := base_pos + Vector3(0.0, height + 0.35, 0.0)
	var c_mid := c_bot.lerp(c_top, 0.55)
	for s in range(segs):
		var ns := (s + 1) % segs
		_add_colored_quad(st, ring_b[s], ring_b[ns], ring_m[ns], ring_m[s], c_bot, c_bot, c_mid, c_mid)
		_add_colored_quad(st, ring_m[s], ring_m[ns], ring_t[ns], ring_t[s], c_mid, c_mid, c_top, c_top)
		st.set_color(c_top); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(top_c)
		st.set_color(c_top); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(ring_t[s])
		st.set_color(c_top); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ring_t[ns])
