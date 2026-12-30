extends RefCounted
class_name PlayerArmorSculptor

# Conformal Body-Sampling, Smooth 23-Bone Skinning & Baked Anatomical Shading Sculptor
# for ETERNAFALL's PSX Clothing & Armor Pipeline (~250-500 tris per piece, ZERO boxy primitives).
#
# Core design:
#   1. Reads PlayerEternaMesh's actual T-pose triangles once from GeneralSkeleton and caches
#      per-region spatial buckets (torso, head, arm_L, arm_R, leg_L, leg_R).
#   2. Ray-samples real body cross-sections (Möller–Trumbore) + tangential smoothing + minimum
#      clearance clamping so every garment follows Eterna's lean human anatomy with ZERO clipping.
#   3. Computes smooth 4-bone linear-blend skinning weights matching rig_player_man_glb.py's
#      23-bone GeneralSkeleton hierarchy, so clothing deforms in lockstep during all animations.
#   4. Bakes rich anatomical & fold shading into every vertex's COLOR:
#        COLOR.r = anatomical AO (ketiak/armpits, dada/chest, pinggang/waist, selangkangan/groin,
#                  neck/collar, elbow crooks, knee creases, ankle/instep/sole contact, hood cavity)
#        COLOR.g = geometric fold/pleat ridge-valley & hem relief
#        COLOR.b = vertical ambient gradient & downward-normal bounce shadow

const REGION_TORSO := "torso"
const REGION_HEAD := "head"
const REGION_ARM_L := "arm_L"
const REGION_ARM_R := "arm_R"
const REGION_LEG_L := "leg_L"
const REGION_LEG_R := "leg_R"
const REGION_DRAPE := "drape"

# Canonical T-pose landmarks matching tools/rig_player_man_glb.py (1.78m height, +Z forward)
const SHOULDER_X := 0.175
const ARM_Y := 1.402
const ARM_Z := -0.048
const ELBOW_X := 0.451
const WRIST_X := 0.760
const HIP_X := 0.104
const KNEE_Y := 0.499
const ANKLE_Y := 0.095


class BodySurfaceRef extends RefCounted:
	# Region -> Array of [Vector3 a, Vector3 b, Vector3 c]
	var buckets: Dictionary = {}
	var valid: bool = false

	static func extract_from_skeleton(skeleton: Skeleton3D) -> BodySurfaceRef:
		var bref := BodySurfaceRef.new()
		for r in [REGION_TORSO, REGION_HEAD, REGION_ARM_L, REGION_ARM_R, REGION_LEG_L, REGION_LEG_R]:
			bref.buckets[r] = []
		var body_mi := PlayerArmorSculptor.find_body_mesh(skeleton)
		if body_mi == null or body_mi.mesh == null or body_mi.mesh.get_surface_count() == 0:
			return bref
		var arr := body_mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idxs: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var tri_count := (idxs.size() / 3) if idxs.size() >= 3 else (verts.size() / 3)
		for t in range(tri_count):
			var i0 := idxs[t * 3] if idxs.size() >= 3 else (t * 3)
			var i1 := idxs[t * 3 + 1] if idxs.size() >= 3 else (t * 3 + 1)
			var i2 := idxs[t * 3 + 2] if idxs.size() >= 3 else (t * 3 + 2)
			var a := verts[i0]
			var b := verts[i1]
			var c := verts[i2]
			var cen := (a + b + c) / 3.0
			var tri := [a, b, c]
			if cen.y >= 1.505 and absf(cen.x) < 0.14:
				(bref.buckets[REGION_HEAD] as Array).append(tri)
			if cen.y >= 0.78 and absf(cen.x) < 0.24:
				(bref.buckets[REGION_TORSO] as Array).append(tri)
			if cen.x >= 0.145 and cen.y >= 1.24 and cen.y <= 1.55:
				(bref.buckets[REGION_ARM_L] as Array).append(tri)
			if cen.x <= -0.145 and cen.y >= 1.24 and cen.y <= 1.55:
				(bref.buckets[REGION_ARM_R] as Array).append(tri)
			if cen.x >= -0.01 and cen.y <= 0.94:
				(bref.buckets[REGION_LEG_L] as Array).append(tri)
			if cen.x <= 0.01 and cen.y <= 0.94:
				(bref.buckets[REGION_LEG_R] as Array).append(tri)
		bref.valid = tri_count > 0
		return bref

	func sample_ray_outer(region: String, origin: Vector3, dir: Vector3, max_dist: float, fallback_r: float) -> float:
		if not valid or not buckets.has(region):
			return fallback_r
		var tris: Array = buckets[region]
		var best := -1.0
		for tri_v in tris:
			var tri: Array = tri_v
			var t := _ray_tri_dist(origin, dir, tri[0], tri[1], tri[2])
			if t > 0.002 and t <= max_dist and t > best:
				best = t
		if best > 0.0:
			return best
		return fallback_r

	static func _ray_tri_dist(orig: Vector3, dir: Vector3, v0: Vector3, v1: Vector3, v2: Vector3) -> float:
		var e1 := v1 - v0
		var e2 := v2 - v0
		var h := dir.cross(e2)
		var a := e1.dot(h)
		if absf(a) < 1e-6:
			return -1.0
		var f := 1.0 / a
		var s := orig - v0
		var u := f * s.dot(h)
		if u < -0.002 or u > 1.002:
			return -1.0
		var q := s.cross(e1)
		var v := f * dir.dot(q)
		if v < -0.002 or u + v > 1.002:
			return -1.0
		var t := f * e2.dot(q)
		return t if t > 0.0005 else -1.0


class GarmentMeshBuilder extends RefCounted:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	var _bone_map: Dictionary = {}
	var _shade_cfg: Dictionary = {}

	func _init(bone_map: Dictionary, shade_cfg: Dictionary = {}) -> void:
		_bone_map = bone_map
		_shade_cfg = shade_cfg

	func add_vertex(pos: Vector3, uv: Vector2, region: String, fold_val: float = 0.0, extra_ao: float = 1.0, hint_nrm: Vector3 = Vector3.UP) -> int:
		var idx := verts.size()
		verts.append(pos)
		uvs.append(uv)
		var col := PlayerArmorSculptor.eval_baked_shading(pos, hint_nrm, fold_val, extra_ao, _shade_cfg)
		colors.append(col)
		var bw := PlayerArmorSculptor.compute_weights(pos, region, _bone_map)
		for k in range(4):
			bones.append(int(bw[k * 2]))
			weights.append(float(bw[k * 2 + 1]))
		return idx

	func add_tri(a: int, b: int, c: int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	func add_quad(a: int, b: int, c: int, d: int, hint_outward: Vector3 = Vector3.ZERO) -> void:
		# Godot front face (a, b, c) has outward normal (c - a).cross(b - a)
		if hint_outward.length_squared() > 1e-6:
			var n := (verts[c] - verts[a]).cross(verts[b] - verts[a])
			if n.dot(hint_outward) < 0.0:
				indices.append(a); indices.append(c); indices.append(b)
				indices.append(a); indices.append(d); indices.append(c)
				return
		indices.append(a); indices.append(b); indices.append(c)
		indices.append(a); indices.append(c); indices.append(d)

	func add_ring_strip(ring_a: PackedInt32Array, ring_b: PackedInt32Array, closed: bool, outward_center: Vector3 = Vector3.ZERO, is_arm_axis: bool = false) -> void:
		var n := ring_a.size()
		if n < 2 or ring_b.size() != n:
			return
		var segs := n if closed else (n - 1)
		for i in range(segs):
			var j := (i + 1) % n
			var a := ring_a[i]
			var b := ring_a[j]
			var c := ring_b[j]
			var d := ring_b[i]
			var mid := (verts[a] + verts[b] + verts[c] + verts[d]) * 0.25
			var out_v: Vector3
			if is_arm_axis:
				out_v = Vector3(0.0, mid.y - outward_center.y, mid.z - outward_center.z)
			else:
				out_v = Vector3(mid.x - outward_center.x, 0.0, mid.z - outward_center.z)
			add_quad(a, d, c, b, out_v)

	func get_triangle_count() -> int:
		return indices.size() / 3

	func commit() -> ArrayMesh:
		var vcount := verts.size()
		if vcount == 0 or indices.size() < 3:
			return ArrayMesh.new()
		# Compute smooth area-weighted vertex normals across continuous cloth/armor shells
		var nrms := PackedVector3Array()
		nrms.resize(vcount)
		for i in range(vcount):
			nrms[i] = Vector3.ZERO
		var tcount := indices.size() / 3
		for t in range(tcount):
			var ia := indices[t * 3]
			var ib := indices[t * 3 + 1]
			var ic := indices[t * 3 + 2]
			var fn := (verts[ic] - verts[ia]).cross(verts[ib] - verts[ia])
			nrms[ia] += fn
			nrms[ib] += fn
			nrms[ic] += fn
		for i in range(vcount):
			var nv := nrms[i]
			if nv.length_squared() > 1e-10:
				nv = nv.normalized()
			else:
				nv = Vector3.UP
			nrms[i] = nv
			# Refine b_vert_grad using final smooth vertex normal (downward bounce shadow + top sky fill)
			var c := colors[i]
			var nrm_mod := clampf(0.90 + nv.y * 0.14, 0.74, 1.06)
			colors[i] = Color(c.r, c.g, clampf(c.b * nrm_mod, 0.56, 1.12), 1.0)

		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = nrms
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		arrays[Mesh.ARRAY_INDEX] = indices
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return am


static func find_body_mesh(skeleton: Skeleton3D) -> MeshInstance3D:
	if skeleton == null or not is_instance_valid(skeleton):
		return null
	for ch in skeleton.get_children():
		if ch is MeshInstance3D:
			var mi := ch as MeshInstance3D
			if mi.skin != null and mi.mesh != null and not mi.name.begins_with("EquippedArmor_"):
				return mi
	return null


static func build_bone_map(skeleton: Skeleton3D) -> Dictionary:
	var m := {}
	if skeleton == null:
		return m
	for bi in range(skeleton.get_bone_count()):
		m[skeleton.get_bone_name(bi)] = bi
	return m


static func torso_center_z(y: float) -> float:
	if y < 0.96:
		return 0.004
	elif y < 1.16:
		return lerpf(0.004, 0.022, (y - 0.96) / 0.20)
	elif y < 1.36:
		return lerpf(0.022, -0.004, (y - 1.16) / 0.20)
	elif y < 1.50:
		return lerpf(-0.004, -0.016, (y - 1.36) / 0.14)
	return 0.002


static func leg_center_xz(y: float, side_sign: float) -> Vector2:
	# Follows actual leg centerline from hip (0.104, +0.012) -> knee (0.104, -0.014) -> calf (0.106, -0.030) -> ankle (0.106, -0.018)
	var cx := side_sign * lerpf(0.106, 0.103, clampf((y - 0.10) / 0.78, 0.0, 1.0))
	var cz := 0.0
	if y >= 0.50:
		cz = lerpf(-0.012, 0.012, clampf((y - 0.50) / 0.36, 0.0, 1.0))
	elif y >= 0.24:
		cz = lerpf(-0.030, -0.012, clampf((y - 0.24) / 0.26, 0.0, 1.0))
	else:
		cz = lerpf(-0.018, -0.030, clampf((y - 0.09) / 0.15, 0.0, 1.0))
	return Vector2(cx, cz)


static func smooth_radii(raw: PackedFloat32Array, min_r: PackedFloat32Array, closed: bool, passes: int = 2) -> PackedFloat32Array:
	var n := raw.size()
	var cur := raw.duplicate()
	for _p in range(passes):
		var nxt := PackedFloat32Array()
		nxt.resize(n)
		for i in range(n):
			if not closed and (i == 0 or i == n - 1):
				nxt[i] = maxf(cur[i], min_r[i])
				continue
			var im := (i - 1 + n) % n
			var ip := (i + 1) % n
			var v := cur[im] * 0.22 + cur[i] * 0.56 + cur[ip] * 0.22
			nxt[i] = maxf(v, min_r[i])
		cur = nxt
	return cur


# =============================================================================
# UNIVERSAL BAKED-IN ANATOMICAL & CREASE SHADING EVALUATOR
# Shades armpits (ketiak), chest (dada), waist (pinggang), groin/inner-thigh
# (selangkangan), elbows, knees, neck/collar, ankles, hood cavity & 3D folds
# on EVERY clothing & armor piece in the game.
# =============================================================================
static func _gauss3(p: Vector3, c: Vector3, s: Vector3) -> float:
	var dx := (p.x - c.x) / maxf(s.x, 0.001)
	var dy := (p.y - c.y) / maxf(s.y, 0.001)
	var dz := (p.z - c.z) / maxf(s.z, 0.001)
	return exp(-(dx * dx + dy * dy + dz * dz))


static func eval_baked_shading(p: Vector3, hint_nrm: Vector3, fold_val: float, extra_ao: float, cfg: Dictionary) -> Color:
	var ax := absf(p.x)
	var y := p.y
	var z := p.z
	var mirror_p := Vector3(ax, y, z)
	var ao := 1.0

	# 1. KETIAK (Armpits & under-deltoid / lateral ribcage occlusion)
	var armpit_core := _gauss3(mirror_p, Vector3(0.168, 1.335, -0.028), Vector3(0.068, 0.078, 0.088))
	var underarm_seam := _gauss3(mirror_p, Vector3(0.245, 1.352, -0.048), Vector3(0.095, 0.044, 0.062))
	var lat_crease := _gauss3(mirror_p, Vector3(0.148, 1.245, -0.022), Vector3(0.048, 0.095, 0.076))
	ao -= clampf(armpit_core * 0.56 + underarm_seam * 0.34 + lat_crease * 0.18, 0.0, 0.62)

	# 2. DADA (Chest: sternum valley, under-pectoral shadow, clavicle hollows, upper-back scapula furrow)
	var sternum := _gauss3(mirror_p, Vector3(0.000, 1.325, 0.092), Vector3(0.038, 0.095, 0.058))
	var under_pec := _gauss3(mirror_p, Vector3(0.068, 1.242, 0.094), Vector3(0.058, 0.038, 0.054))
	var clavicle := _gauss3(mirror_p, Vector3(0.065, 1.448, 0.036), Vector3(0.056, 0.034, 0.055))
	var throat_hollow := _gauss3(mirror_p, Vector3(0.000, 1.462, 0.042), Vector3(0.044, 0.038, 0.055))
	var back_spine := _gauss3(mirror_p, Vector3(0.000, 1.315, -0.105), Vector3(0.042, 0.135, 0.062))
	ao -= clampf(sternum * 0.24 + under_pec * 0.26 + clavicle * 0.24 + throat_hollow * 0.24 + back_spine * 0.22, 0.0, 0.42)
	# Subtle upper-pectoral & deltoid crown catch-light so chest has crisp sculpted volume
	var pec_crest := _gauss3(mirror_p, Vector3(0.066, 1.335, 0.108), Vector3(0.054, 0.048, 0.052))
	ao += pec_crest * 0.07

	# 3. PINGGANG (Waist cinch, belt tuck crease, oblique hollows, lumbar lower-back curve)
	var waist_band := exp(-pow((y - 1.005) / 0.052, 2.0)) * clampf(1.0 - maxf(0.0, ax - 0.16) * 8.0, 0.0, 1.0)
	var oblique := _gauss3(mirror_p, Vector3(0.118, 1.055, 0.015), Vector3(0.048, 0.082, 0.078))
	var lumbar := _gauss3(mirror_p, Vector3(0.000, 1.035, -0.072), Vector3(0.062, 0.075, 0.058))
	var belt_shadow := float(cfg.get("belt_crease_mult", 1.0))
	ao -= clampf((waist_band * 0.24 + oblique * 0.18 + lumbar * 0.24) * belt_shadow, 0.0, 0.44)

	# 4. SELANGKANGAN (Groin / crotch saddle, inguinal V-fold, inner thighs & gluteal under-fold)
	var crotch_core := _gauss3(mirror_p, Vector3(0.000, 0.810, 0.004), Vector3(0.078, 0.068, 0.098))
	# Diagonal inguinal V-fold rising from crotch up toward outer hip crest
	var v_target_y := 0.810 + clampf(ax / 0.115, 0.0, 1.0) * 0.105
	var inguinal_v := exp(-pow((y - v_target_y) / 0.032, 2.0)) * exp(-pow((z - 0.072) / 0.058, 2.0)) * clampf(1.0 - maxf(0.0, ax - 0.135) * 10.0, 0.0, 1.0)
	# Inner thigh rubbing shadow
	var inner_thigh := exp(-pow(ax / 0.058, 2.0)) * smoothstep(0.45, 0.62, y) * (1.0 - smoothstep(0.80, 0.89, y))
	# Under-glute fold behind hips
	var glute_fold := _gauss3(mirror_p, Vector3(0.072, 0.805, -0.076), Vector3(0.062, 0.044, 0.058))
	ao -= clampf(crotch_core * 0.50 + inguinal_v * 0.24 + inner_thigh * 0.34 + glute_fold * 0.32, 0.0, 0.64)

	# 5. LEKUKAN SENDI (Elbows, Knees, Neck/Jawline, Ankles/Instep/Sole)
	# Inner elbow crook
	var elbow_crook := _gauss3(mirror_p, Vector3(0.455, 1.398, -0.010), Vector3(0.058, 0.046, 0.046))
	# Back of knee (popliteal fossa) & under-patella crease
	var knee_back := _gauss3(mirror_p, Vector3(0.104, 0.495, -0.052), Vector3(0.058, 0.056, 0.054))
	var knee_under := _gauss3(mirror_p, Vector3(0.104, 0.455, 0.038), Vector3(0.052, 0.036, 0.048))
	var knee_cap := _gauss3(mirror_p, Vector3(0.104, 0.515, 0.048), Vector3(0.044, 0.038, 0.042))
	# Neck / jaw shadow & collar hollow
	var neck_shadow := _gauss3(mirror_p, Vector3(0.000, 1.515, 0.008), Vector3(0.078, 0.048, 0.088))
	# Ankle flex crease & foot ground contact AO
	var ankle_instep := _gauss3(mirror_p, Vector3(0.106, 0.095, 0.038), Vector3(0.058, 0.042, 0.056))
	var ground_ao := (1.0 - smoothstep(0.004, 0.048, y)) * 0.34
	ao -= clampf(elbow_crook * 0.28 + knee_back * 0.32 + knee_under * 0.18 + neck_shadow * 0.26 + ankle_instep * 0.28 + ground_ao, 0.0, 0.48)
	ao += knee_cap * 0.06

	# Apply extra garment-specific occlusion (e.g. under collar, inside hood cavity, under plate overlap, under belt)
	ao = clampf(ao * extra_ao, 0.20, 1.12)

	# Geometric 3D fold / pleat relief encoded in G channel
	var fold_amp := float(cfg.get("fold_shade_amp", 0.22))
	var g_fold := clampf(0.90 + fold_val * fold_amp, 0.50, 1.15)

	# Macro vertical ambient gradient encoded in B channel (head/shoulders slightly brighter, hem/feet softly grounded)
	var b_grad := clampf(lerpf(0.84, 1.04, clampf(y / 1.75, 0.0, 1.0)), 0.78, 1.06)
	if hint_nrm.length_squared() > 0.01:
		b_grad *= clampf(0.96 + hint_nrm.normalized().y * 0.06, 0.88, 1.04)

	return Color(ao, g_fold, b_grad, 1.0)


# =============================================================================
# EXACT 23-BONE ANALYTICAL SKINNING WEIGHTS (Matches PlayerEternaMesh 1:1!)
# =============================================================================
static func _bidx(bm: Dictionary, name: String) -> int:
	return int(bm.get(name, 1))


static func compute_weights(p: Vector3, region: String, bm: Dictionary) -> Array:
	var x := p.x
	var y := p.y
	var z := p.z
	var ax := absf(x)
	var raw: Array = []

	if region == REGION_HEAD:
		var b_uc := _bidx(bm, "UpperChest")
		var b_neck := _bidx(bm, "Neck")
		var b_head := _bidx(bm, "Head")
		if y >= 1.565:
			raw = [[b_head, 1.0]]
		elif y >= 1.515:
			var t := smoothstep(1.515, 1.565, y)
			raw = [[b_neck, 1.0 - t], [b_head, t]]
		elif y >= 1.445:
			var t := smoothstep(1.445, 1.515, y)
			raw = [[b_uc, 1.0 - t], [b_neck, t]]
		else:
			if ax > 0.095:
				var sh := _bidx(bm, "LeftShoulder" if x > 0.0 else "RightShoulder")
				var ts := smoothstep(0.095, 0.175, ax) * 0.35
				raw = [[b_uc, 1.0 - ts], [sh, ts]]
			else:
				raw = [[b_uc, 1.0]]

	elif region == REGION_ARM_L or region == REGION_ARM_R:
		var prefix := "Left" if region == REGION_ARM_L else "Right"
		var b_uc := _bidx(bm, "UpperChest")
		var b_sh := _bidx(bm, prefix + "Shoulder")
		var b_up := _bidx(bm, prefix + "UpperArm")
		var b_lo := _bidx(bm, prefix + "LowerArm")
		var b_hd := _bidx(bm, prefix + "Hand")
		if ax < 0.175:
			var t := smoothstep(0.115, 0.175, ax)
			raw = [[b_uc, 0.62 * (1.0 - t) + 0.18 * t], [b_sh, 0.38 * (1.0 - t) + 0.42 * t], [b_up, 0.40 * t]]
		elif ax < 0.245:
			var t := smoothstep(0.175, 0.245, ax)
			raw = [[b_uc, 0.18 * (1.0 - t)], [b_sh, 0.42 * (1.0 - t)], [b_up, 0.40 + 0.60 * t]]
		elif ax < 0.390:
			raw = [[b_up, 1.0]]
		elif ax < 0.505:
			var t := smoothstep(0.390, 0.505, ax)
			raw = [[b_up, 1.0 - t], [b_lo, t]]
		elif ax < 0.715:
			raw = [[b_lo, 1.0]]
		else:
			var t := smoothstep(0.715, 0.785, ax)
			raw = [[b_lo, 1.0 - t], [b_hd, t]]

	elif region == REGION_LEG_L or region == REGION_LEG_R:
		var prefix := "Left" if region == REGION_LEG_L else "Right"
		var b_hips := _bidx(bm, "Hips")
		var b_th := _bidx(bm, prefix + "UpperLeg")
		var b_sh := _bidx(bm, prefix + "LowerLeg")
		var b_ft := _bidx(bm, prefix + "Foot")
		var b_to := _bidx(bm, prefix + "Toes")
		if y > 0.855:
			var t := smoothstep(0.855, 0.945, y)
			raw = [[b_th, 1.0 - t * 0.72], [b_hips, t * 0.72]]
		elif y > 0.785:
			var t := smoothstep(0.785, 0.855, y)
			raw = [[b_th, 1.0 - t * 0.28], [b_hips, t * 0.28]]
		elif y > 0.555:
			raw = [[b_th, 1.0]]
		elif y >= 0.440:
			var t := smoothstep(0.540, 0.455, y)
			raw = [[b_th, 1.0 - t], [b_sh, t]]
		elif y > 0.125:
			raw = [[b_sh, 1.0]]
		elif y >= 0.068:
			var t := smoothstep(0.120, 0.075, y)
			raw = [[b_sh, 1.0 - t], [b_ft, t]]
		else:
			var t_toe := smoothstep(0.025, 0.105, z)
			raw = [[b_ft, 1.0 - 0.70 * t_toe], [b_to, 0.70 * t_toe]]

	elif region == REGION_DRAPE:
		# Softly weighted hanging cloth panels (spawn cloth aprons, coat tails, capes below hips)
		var b_hips := _bidx(bm, "Hips")
		var b_sp := _bidx(bm, "Spine")
		var b_lul := _bidx(bm, "LeftUpperLeg")
		var b_rul := _bidx(bm, "RightUpperLeg")
		if y >= 0.935:
			var ts := smoothstep(0.935, 1.02, y) * 0.22
			raw = [[b_hips, 1.0 - ts], [b_sp, ts]]
		else:
			# Below hip line, gradually share movement with corresponding thigh so cloth never lags through legs during strides!
			var drop := clampf((0.915 - y) / 0.36, 0.0, 1.0)
			if ax > 0.032:
				var leg_b := b_lul if x > 0.0 else b_rul
				var leg_w := drop * (0.28 + 0.42 * smoothstep(0.032, 0.115, ax))
				raw = [[b_hips, 1.0 - leg_w], [leg_b, leg_w]]
			else:
				# Center flap shares symmetrically with both thighs slightly so it lifts smoothly when striding
				var sym_w := drop * 0.22
				raw = [[b_hips, 1.0 - sym_w * 2.0], [b_lul, sym_w], [b_rul, sym_w]]

	else:
		# REGION_TORSO (Hips -> Spine -> Chest -> UpperChest -> Neck + shoulder cap blend)
		var b_hips := _bidx(bm, "Hips")
		var b_sp := _bidx(bm, "Spine")
		var b_ch := _bidx(bm, "Chest")
		var b_uc := _bidx(bm, "UpperChest")
		var b_neck := _bidx(bm, "Neck")
		var b_head := _bidx(bm, "Head")

		if y >= 1.315 and ax >= 0.132:
			var prefix := "Left" if x > 0.0 else "Right"
			var b_sh := _bidx(bm, prefix + "Shoulder")
			var b_up := _bidx(bm, prefix + "UpperArm")
			var arm_t := smoothstep(0.132, 0.215, ax)
			raw = [[b_uc, lerpf(0.76, 0.36, arm_t)], [b_sh, lerpf(0.18, 0.42, arm_t)], [b_up, lerpf(0.06, 0.22, arm_t)]]
		elif y < 0.875:
			var leg_b := _bidx(bm, "LeftUpperLeg" if x > 0.0 else "RightUpperLeg")
			var lw := smoothstep(0.035, 0.11, ax) * smoothstep(0.875, 0.77, y) * 0.55
			raw = [[b_hips, 1.0 - lw], [leg_b, lw]]
		elif y < 0.995:
			if ax > 0.095:
				var leg_b := _bidx(bm, "LeftUpperLeg" if x > 0.0 else "RightUpperLeg")
				var lw := smoothstep(0.995, 0.875, y) * 0.18
				raw = [[b_hips, 1.0 - lw], [leg_b, lw]]
			else:
				var ts := smoothstep(0.94, 0.995, y) * 0.12
				raw = [[b_hips, 1.0 - ts], [b_sp, ts]]
		elif y < 1.125:
			var t := smoothstep(0.995, 1.120, y)
			raw = [[b_hips, 1.0 - t], [b_sp, t]]
		elif y < 1.240:
			var t := smoothstep(1.125, 1.225, y)
			raw = [[b_sp, 1.0 - t], [b_ch, t]]
		elif y < 1.460:
			var t := smoothstep(1.240, 1.370, y)
			raw = [[b_ch, 1.0 - t], [b_uc, t]]
		elif y < 1.525:
			if ax > 0.075:
				var b_sh := _bidx(bm, "LeftShoulder" if x > 0.0 else "RightShoulder")
				var t_sh := smoothstep(0.075, 0.135, ax)
				raw = [[b_uc, 1.0 - 0.34 * t_sh], [b_sh, 0.34 * t_sh]]
			else:
				var t := smoothstep(1.460, 1.520, y)
				raw = [[b_uc, 1.0 - t], [b_neck, t]]
		else:
			var t := smoothstep(1.520, 1.560, y)
			raw = [[b_neck, 1.0 - t], [b_head, t]]

	# Sort top 4 & normalize
	raw.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
	var out: Array = []
	var total := 0.0
	for k in range(mini(4, raw.size())):
		var w := float(raw[k][1])
		if w > 1e-5:
			out.append(int(raw[k][0]))
			out.append(w)
			total += w
	if total <= 1e-6:
		return [_bidx(bm, "Hips"), 1.0, 0, 0.0, 0, 0.0, 0, 0.0]
	for k in range(0, out.size(), 2):
		out[k + 1] = float(out[k + 1]) / total
	while out.size() < 8:
		out.append(0)
		out.append(0.0)
	return out


# =============================================================================
# CONFORMAL RING & PANEL SCULPTING HELPERS (Organic, Non-Boxy, Zero-Clip!)
# =============================================================================

static func build_conformal_torso_shell(
	g: GarmentMeshBuilder,
	bref: BodySurfaceRef,
	y_levels: PackedFloat32Array,
	segs: int,
	clearance_fn: Callable, # func(y: float, theta: float, v_norm: float) -> Vector3(clearance, extra_flare, fold_val)
	extra_ao_fn: Callable,  # func(y: float, theta: float, v_norm: float) -> float
	uv_repeat: Vector2 = Vector2(2.0, 1.6),
	open_armholes: bool = false,
	scoop_neck_front: float = 0.0,
	region_override: String = ""
) -> void:
	var rings: Array[PackedInt32Array] = []
	var num_r := y_levels.size()
	var y_min := y_levels[0]
	var y_max := y_levels[num_r - 1]
	var y_span := maxf(0.01, y_max - y_min)

	for ri in range(num_r):
		var y_base := y_levels[ri]
		var vn := clampf((y_base - y_min) / y_span, 0.0, 1.0)
		var cz := torso_center_z(y_base)
		var raw_r := PackedFloat32Array()
		var min_r := PackedFloat32Array()
		var fold_arr := PackedFloat32Array()
		var y_arr := PackedFloat32Array()
		raw_r.resize(segs)
		min_r.resize(segs)
		fold_arr.resize(segs)
		y_arr.resize(segs)

		for si in range(segs):
			var u := float(si) / float(segs)
			var theta := u * TAU
			var dir := Vector3(sin(theta), 0.0, cos(theta))
			# Scoop neckline dip cleanly at front throat (theta near 0) on top rings!
			var y_here := y_base
			if scoop_neck_front > 0.001 and vn > 0.72:
				var front_w := pow(maxf(0.0, cos(theta)), 2.2)
				var top_w := smoothstep(0.72, 1.0, vn)
				y_here -= scoop_neck_front * front_w * top_w
			y_arr[si] = y_here

			var fb_rx := 0.142 if y_here < 1.02 else (0.122 if y_here < 1.18 else (0.156 if y_here < 1.34 else 0.172))
			var fb_rz := 0.095 if y_here < 1.02 else (0.088 if y_here < 1.18 else (0.106 if y_here < 1.38 else 0.085))
			var fb_r := sqrt(pow(fb_rx * sin(theta), 2.0) + pow(fb_rz * cos(theta), 2.0))
			var orig := Vector3(0.0, y_here, cz)
			var body_r := bref.sample_ray_outer(REGION_TORSO, orig, dir, 0.255, fb_r)
			var cf: Vector3 = clearance_fn.call(y_here, theta, vn)
			var clr := cf.x
			var flare := cf.y
			var fold_v := cf.z
			min_r[si] = body_r + clr
			raw_r[si] = body_r + clr + flare
			fold_arr[si] = fold_v

		var sm_r := smooth_radii(raw_r, min_r, true, 2)
		var ring_ids := PackedInt32Array()
		ring_ids.resize(segs + 1)
		for si in range(segs + 1):
			var idx_s := si % segs
			var u := float(si) / float(segs)
			var theta := u * TAU
			var dir := Vector3(sin(theta), 0.0, cos(theta))
			var y_here := y_arr[idx_s]
			var r_val := sm_r[idx_s]
			var pos := Vector3(dir.x * r_val, y_here, cz + dir.z * r_val)
			var eao := float(extra_ao_fn.call(y_here, theta, vn))
			var reg := region_override if not region_override.is_empty() else (REGION_DRAPE if y_here < 0.87 else REGION_TORSO)
			var uv := Vector2(u * uv_repeat.x, (1.0 - vn) * uv_repeat.y)
			ring_ids[si] = g.add_vertex(pos, uv, reg, fold_arr[idx_s], eao, dir)
		rings.append(ring_ids)

	for ri in range(num_r - 1):
		var ra := rings[ri]
		var rb := rings[ri + 1]
		var y_mid := (y_levels[ri] + y_levels[ri + 1]) * 0.5
		var cz_mid := torso_center_z(y_mid)
		for si in range(segs):
			var a := ra[si]
			var b := ra[si + 1]
			var c := rb[si + 1]
			var d := rb[si]
			var mid := (g.verts[a] + g.verts[b] + g.verts[c] + g.verts[d]) * 0.25
			# Optionally open clean rounded armhole openings at the upper lateral shoulder junctions!
			if open_armholes and mid.y >= 1.325 and mid.y <= 1.455 and absf(mid.x) > 0.125 and absf(mid.z - ARM_Z) < 0.072:
				continue
			var out_v := Vector3(mid.x, 0.0, mid.z - cz_mid)
			g.add_quad(a, d, c, b, out_v)


static func build_conformal_leg_tube(
	g: GarmentMeshBuilder,
	bref: BodySurfaceRef,
	side_sign: float,
	y_levels: PackedFloat32Array,
	segs: int,
	clearance_fn: Callable,
	extra_ao_fn: Callable,
	uv_repeat: Vector2 = Vector2(1.4, 2.0)
) -> void:
	var reg := REGION_LEG_L if side_sign > 0.0 else REGION_LEG_R
	var rings: Array[PackedInt32Array] = []
	var num_r := y_levels.size()
	var y_min := y_levels[0]
	var y_max := y_levels[num_r - 1]
	var y_span := maxf(0.01, y_max - y_min)

	for ri in range(num_r):
		var y := y_levels[ri]
		var vn := clampf((y - y_min) / y_span, 0.0, 1.0)
		var c2 := leg_center_xz(y, side_sign)
		var raw_r := PackedFloat32Array()
		var min_r := PackedFloat32Array()
		var fold_arr := PackedFloat32Array()
		raw_r.resize(segs)
		min_r.resize(segs)
		fold_arr.resize(segs)

		for si in range(segs):
			var u := float(si) / float(segs)
			var theta := u * TAU
			var dir := Vector3(sin(theta), 0.0, cos(theta))
			var fb_r := lerpf(0.044, 0.084, clampf((y - 0.10) / 0.72, 0.0, 1.0))
			var orig := Vector3(c2.x, y, c2.y)
			var body_r := bref.sample_ray_outer(reg, orig, dir, 0.145, fb_r)
			# Prevent left & right trouser legs from overlapping through the centerline x=0!
			var max_medial := 0.16
			if side_sign * dir.x < -0.15:
				max_medial = maxf(0.036, (absf(c2.x) - 0.005) / maxf(0.15, absf(dir.x)))
			var cf: Vector3 = clearance_fn.call(y, theta, vn)
			var r_min := minf(body_r + cf.x, max_medial)
			var r_tgt := minf(body_r + cf.x + cf.y, max_medial)
			min_r[si] = r_min
			raw_r[si] = r_tgt
			fold_arr[si] = cf.z

		var sm_r := smooth_radii(raw_r, min_r, true, 2)
		var ring_ids := PackedInt32Array()
		ring_ids.resize(segs + 1)
		for si in range(segs + 1):
			var idx_s := si % segs
			var u := float(si) / float(segs)
			var theta := u * TAU
			var dir := Vector3(sin(theta), 0.0, cos(theta))
			var r_val := sm_r[idx_s]
			var pos := Vector3(c2.x + dir.x * r_val, y, c2.y + dir.z * r_val)
			var eao := float(extra_ao_fn.call(y, theta, vn))
			var uv := Vector2(u * uv_repeat.x, (1.0 - vn) * uv_repeat.y)
			ring_ids[si] = g.add_vertex(pos, uv, reg, fold_arr[idx_s], eao, dir)
		rings.append(ring_ids)

	for ri in range(num_r - 1):
		var y_mid := (y_levels[ri] + y_levels[ri + 1]) * 0.5
		var c2 := leg_center_xz(y_mid, side_sign)
		var ra := rings[ri]
		var rb := rings[ri + 1]
		for si in range(segs):
			var a := ra[si]
			var b := ra[si + 1]
			var c := rb[si + 1]
			var d := rb[si]
			var mid := (g.verts[a] + g.verts[b] + g.verts[c] + g.verts[d]) * 0.25
			var out_v := Vector3(mid.x - c2.x, 0.0, mid.z - c2.y)
			g.add_quad(a, d, c, b, out_v)


static func build_conformal_arm_sleeve(
	g: GarmentMeshBuilder,
	bref: BodySurfaceRef,
	side_sign: float,
	x_abs_levels: PackedFloat32Array,
	segs: int,
	clearance_fn: Callable, # func(x_abs: float, theta: float, v_norm: float) -> Vector3(clr, flare, fold)
	extra_ao_fn: Callable,
	uv_repeat: Vector2 = Vector2(1.2, 1.4)
) -> void:
	var reg := REGION_ARM_L if side_sign > 0.0 else REGION_ARM_R
	var rings: Array[PackedInt32Array] = []
	var num_r := x_abs_levels.size()
	var x_min := x_abs_levels[0]
	var x_max := x_abs_levels[num_r - 1]
	var x_span := maxf(0.01, x_max - x_min)

	for ri in range(num_r):
		var xa := x_abs_levels[ri]
		var vn := clampf((xa - x_min) / x_span, 0.0, 1.0)
		var x_pos := side_sign * xa
		# Slight shoulder arch lifting cleanly at deltoid root (xa < 0.22)
		var cy := ARM_Y + smoothstep(0.24, 0.14, xa) * 0.012
		var cz := ARM_Z
		var raw_r := PackedFloat32Array()
		var min_r := PackedFloat32Array()
		var fold_arr := PackedFloat32Array()
		raw_r.resize(segs)
		min_r.resize(segs)
		fold_arr.resize(segs)

		for si in range(segs):
			var u := float(si) / float(segs)
			var theta := u * TAU
			# Radial direction perpendicular to X axis: theta=0 -> +Z (front), PI/2 -> +Y (top), PI -> -Z (back), 3PI/2 -> -Y (underarm)
			var dir := Vector3(0.0, sin(theta), cos(theta))
			var fb_r := lerpf(0.068, 0.044, clampf((xa - 0.17) / 0.56, 0.0, 1.0))
			if xa < 0.21:
				fb_r = lerpf(0.088, 0.068, (xa - 0.13) / 0.08)
			var orig := Vector3(x_pos, cy, cz)
			var body_r := bref.sample_ray_outer(reg, orig, dir, 0.125, fb_r)
			# At the deltoid root (xa < 0.22), also test torso shoulder so cap never clips trapezius/deltoid
			if xa < 0.22:
				var tr := bref.sample_ray_outer(REGION_TORSO, orig, dir, 0.125, fb_r)
				body_r = maxf(body_r, minf(tr, 0.095))
			var cf: Vector3 = clearance_fn.call(xa, theta, vn)
			min_r[si] = body_r + cf.x
			raw_r[si] = body_r + cf.x + cf.y
			fold_arr[si] = cf.z

		var sm_r := smooth_radii(raw_r, min_r, true, 2)
		var ring_ids := PackedInt32Array()
		ring_ids.resize(segs + 1)
		for si in range(segs + 1):
			var idx_s := si % segs
			var u := float(si) / float(segs)
			var theta := u * TAU
			var dir := Vector3(0.0, sin(theta), cos(theta))
			var r_val := sm_r[idx_s]
			# Subtle diagonal sleeve-cap taper at shoulder root so top covers deltoid while armpit tucks cleanly
			var x_here := x_pos
			if ri == 0:
				x_here = side_sign * (xa - maxf(0.0, sin(theta)) * 0.022 + maxf(0.0, -sin(theta)) * 0.016)
			var pos := Vector3(x_here, cy + dir.y * r_val, cz + dir.z * r_val)
			var eao := float(extra_ao_fn.call(xa, theta, vn))
			var uv := Vector2(u * uv_repeat.x, vn * uv_repeat.y)
			ring_ids[si] = g.add_vertex(pos, uv, reg, fold_arr[idx_s], eao, dir)
		rings.append(ring_ids)

	for ri in range(num_r - 1):
		var ra := rings[ri]
		var rb := rings[ri + 1]
		for si in range(segs):
			var a := ra[si]
			var b := ra[si + 1]
			var c := rb[si + 1]
			var d := rb[si]
			var mid := (g.verts[a] + g.verts[b] + g.verts[c] + g.verts[d]) * 0.25
			var out_v := Vector3(0.0, mid.y - ARM_Y, mid.z - ARM_Z)
			g.add_quad(a, d, c, b, out_v)


static func build_crotch_gusset(
	g: GarmentMeshBuilder,
	half_w: float = 0.070,
	y_front: float = 0.875,
	y_bottom: float = 0.785,
	y_back: float = 0.870,
	z_front: float = 0.098,
	z_back: float = -0.092,
	cols: int = 4,
	rows: int = 5,
	extra_ao: float = 0.74
) -> void:
	# Smooth sculpted saddle connecting front pelvis -> under-groin -> rear pelvis (deep baked selangkangan shading!)
	var grid: Array[PackedInt32Array] = []
	for r in range(rows + 1):
		var v := float(r) / float(rows) # 0 = front pelvis, 0.5 = crotch bottom, 1 = rear pelvis
		var arch := sin(v * PI) # 1 at bottom center, 0 at front/back join
		var z := lerpf(z_front, z_back, v)
		var y_base := lerpf(y_front, y_back, v) - arch * (lerpf(y_front, y_back, v) - y_bottom)
		var w_here := half_w * lerpf(1.08, 0.68, arch)
		var row_ids := PackedInt32Array()
		row_ids.resize(cols + 1)
		for c in range(cols + 1):
			var u := float(c) / float(cols)
			var sx := (u - 0.5) * 2.0
			var x := sx * w_here
			# Slight upward curl at outer edges to tuck cleanly into thigh tops
			var y := y_base + sx * sx * 0.020
			var fold_v := -0.45 * arch - 0.18 * (1.0 - absf(sx))
			var nrm := Vector3(sx * 0.25, -arch * 0.9, cos(v * PI) * 0.7).normalized()
			var eao := extra_ao * lerpf(0.92, 0.68, arch)
			row_ids[c] = g.add_vertex(Vector3(x, y, z), Vector2(u * 0.8, v * 0.9), REGION_TORSO, fold_v, eao, nrm)
		grid.append(row_ids)
	for r in range(rows):
		for c in range(cols):
			var a := grid[r][c]
			var b := grid[r][c + 1]
			var cc := grid[r + 1][c + 1]
			var d := grid[r + 1][c]
			var v_mid := (float(r) + 0.5) / float(rows)
			var out_v := Vector3(0.0, -sin(v_mid * PI), cos(v_mid * PI))
			g.add_quad(a, d, cc, b, out_v)


static func build_draped_cloth_flap(
	g: GarmentMeshBuilder,
	is_front: bool,
	y_top: float,
	y_bot: float,
	top_half_w: float,
	bot_half_w: float,
	z_top: float,
	z_bot: float,
	cols: int,
	rows: int,
	fold_amp: float = 0.011,
	fray_amp: float = 0.022,
	uv_offset: Vector2 = Vector2.ZERO,
	uv_scale: Vector2 = Vector2(1.0, 1.0)
) -> void:
	# Pure 1-layer organically draped cloth panel with subtle vertical folds, curved cross-section & frayed irregular hem!
	var z_sign := 1.0 if is_front else -1.0
	var grid: Array[PackedInt32Array] = []
	for r in range(rows + 1):
		var v := float(r) / float(rows) # 0 = top waist join, 1 = bottom hanging hem
		var hw := lerpf(top_half_w, bot_half_w, pow(v, 0.85))
		var row_ids := PackedInt32Array()
		row_ids.resize(cols + 1)
		for c in range(cols + 1):
			var u := float(c) / float(cols)
			var su := (u - 0.5) * 2.0 # -1 .. +1
			var x := su * hw
			# Natural organic curved wrap around pelvis/thighs + sculpted 3D drapery ripples
			var wrap_curve := (1.0 - su * su * 0.42)
			var fold_wave := sin(u * PI * 3.0 + v * 1.4 + (0.0 if is_front else 1.2))
			var z_curve := lerpf(z_top, z_bot, pow(v, 0.88)) * wrap_curve + fold_wave * fold_amp * (0.35 + 0.65 * v)
			var z := z_sign * z_curve
			# Organic subtle frayed/asymmetric hem silhouette at the bottom edge (never a straight ruler line!)
			var hem_dip := fray_amp * (0.45 * cos(su * PI * 1.5) + 0.35 * sin(su * PI * 3.2 + (0.4 if is_front else -0.7)) - 0.18 * su) * pow(v, 1.6)
			var y := lerpf(y_top, y_bot, v) - hem_dip
			var eao := lerpf(0.84, 0.96, smoothstep(0.0, 0.32, v)) * lerpf(1.0, 0.82, smoothstep(0.75, 1.0, v))
			var nrm := Vector3(su * 0.30, -0.08, z_sign * 0.94).normalized()
			var uv := uv_offset + Vector2(u * uv_scale.x, v * uv_scale.y)
			row_ids[c] = g.add_vertex(Vector3(x, y, z), uv, REGION_DRAPE, fold_wave * (0.45 + 0.55 * v), eao, nrm)
		grid.append(row_ids)
	for r in range(rows):
		for c in range(cols):
			var a := grid[r][c]
			var b := grid[r][c + 1]
			var cc := grid[r + 1][c + 1]
			var d := grid[r + 1][c]
			var out_v := Vector3(0.0, 0.0, z_sign)
			g.add_quad(a, d, cc, b, out_v)


static func build_anatomical_boot(
	g: GarmentMeshBuilder,
	bref: BodySurfaceRef,
	side_sign: float,
	shaft_top_y: float,
	cuff_flare: float,
	toe_point: float,
	is_armored: bool,
	uv_repeat: Vector2 = Vector2(1.4, 1.5)
) -> void:
	# High-detail sculpted medieval boot (ZERO BoxMesh!):
	#   1. Contoured calf/ankle shaft with folded/flared top cuff (10 segs x 5 rings)
	#   2. Anatomical curved foot vamp from ankle -> arched instep -> rounded/peaked toe cap -> flat ground sole
	var reg := REGION_LEG_L if side_sign > 0.0 else REGION_LEG_R
	var segs := 10

	# Part A: Sculpted ankle/shin shaft with turned-down cuff lip at top
	var shaft_ys := PackedFloat32Array([
		0.092,
		lerpf(0.092, shaft_top_y, 0.32),
		lerpf(0.092, shaft_top_y, 0.66),
		shaft_top_y - 0.022,
		shaft_top_y,
	])
	build_conformal_leg_tube(
		g, bref, side_sign, shaft_ys, segs,
		func(y: float, theta: float, vn: float) -> Vector3:
			var clr := 0.015 if is_armored else 0.013
			var flare := 0.0
			var fold := 0.0
			if vn > 0.72:
				# Turned-down flared medieval cuff collar!
				var t := smoothstep(0.72, 1.0, vn)
				flare = cuff_flare * t + 0.005 * cos(theta) * t
				fold = 0.45 * t
			elif vn < 0.35:
				# Ankle flex crease
				fold = -0.35 * sin(vn * PI / 0.35) * maxf(0.0, cos(theta))
			else:
				fold = 0.20 * sin(theta * 2.0 + y * 14.0)
			if is_armored:
				# Subtle sculpted shin ridge down front (+Z)
				flare += 0.008 * pow(maxf(0.0, cos(theta)), 3.0)
				fold += 0.38 * pow(maxf(0.0, cos(theta)), 3.0)
			return Vector3(clr, flare, fold),
		func(_y: float, theta: float, vn: float) -> float:
			var c_ao := 0.80 if (vn > 0.65 and vn < 0.84) else 1.0
			var front_instep := 0.84 if (vn < 0.22 and cos(theta) > 0.3) else 1.0
			return c_ao * front_instep,
		uv_repeat
	)

	# Part B: Sculpted anatomical foot shell (5 cross-section rings along Z from heel to rounded toe cap!)
	var c_foot := leg_center_xz(0.06, side_sign)
	var fx := c_foot.x
	# Profile stations: [z_pos, half_w, top_y, bot_y, fold_val, extra_ao]
	var z_tip := 0.198 + toe_point
	var stations := [
		[-0.086, 0.036, 0.072, 0.008, -0.20, 0.78],  # Curved heel back
		[-0.048, 0.056, 0.106, 0.002,  0.10, 0.88],  # Heel/ankle base
		[ 0.025, 0.060, 0.102, 0.003, -0.28, 0.82],  # Instep arch flex
		[ 0.105, 0.062, 0.074, 0.003,  0.22, 0.94],  # Ball of foot / forefoot
		[ 0.165, 0.052, 0.056, 0.005,  0.34, 0.96],  # Toe dome curve
		[ z_tip, 0.022, 0.034, 0.012,  0.18, 0.88],  # Rounded/peaked toe tip
	]
	var f_segs := 10
	var f_rings: Array[PackedInt32Array] = []
	for si in range(stations.size()):
		var st: Array = stations[si]
		var zp := float(st[0])
		var hw := float(st[1]) + (0.005 if is_armored else 0.002)
		var ty := float(st[2]) + (0.005 if is_armored else 0.0)
		var by := float(st[3])
		var fval := float(st[4])
		var eao := float(st[5])
		var vn := float(si) / float(stations.size() - 1)
		var cy := (ty + by) * 0.5
		var ry := maxf(0.010, (ty - by) * 0.5)
		var ring_ids := PackedInt32Array()
		ring_ids.resize(f_segs + 1)
		for k in range(f_segs + 1):
			var u := float(k) / float(f_segs)
			var ang := u * TAU # 0 = +X, PI/2 = +Y (top), PI = -X, 3PI/2 = -Y (sole)
			var ca := cos(ang)
			var sa := sin(ang)
			# Flatten sole cleanly underneath (sa < -0.25) while rounding top vamp smoothly!
			var y_off := sa * ry
			if sa < -0.15:
				y_off = lerpf(sa * ry, -ry, 0.62)
			var x_off := ca * hw
			if sa > 0.2:
				# Gently taper upper vamp ridge toward top center (never boxy!)
				x_off *= lerpf(1.0, 0.78, sa)
			# Subtle lame ribs across armored sabaton top
			var lame_f := fval
			if is_armored and sa > 0.15 and si >= 2 and si <= 4:
				lame_f += 0.35 if (si % 2 == 0) else -0.25
			var pos := Vector3(fx + x_off, maxf(0.001, cy + y_off), zp)
			var sole_ao := eao * (0.72 if sa < -0.35 else 1.0)
			var nrm := Vector3(ca, sa, (vn - 0.45) * 0.3).normalized()
			ring_ids[k] = g.add_vertex(pos, Vector2(u * 1.3, vn * 1.6), reg, lame_f, sole_ao, nrm)
		f_rings.append(ring_ids)

	for si in range(f_rings.size() - 1):
		var ra := f_rings[si]
		var rb := f_rings[si + 1]
		var z_mid := (float(stations[si][0]) + float(stations[si + 1][0])) * 0.5
		var y_mid := (float(stations[si][2]) + float(stations[si][3])) * 0.5
		for k in range(f_segs):
			var a := ra[k]
			var b := ra[k + 1]
			var c := rb[k + 1]
			var d := rb[k]
			var mid := (g.verts[a] + g.verts[b] + g.verts[c] + g.verts[d]) * 0.25
			var out_v := Vector3(mid.x - fx, mid.y - y_mid, (mid.z - z_mid) * 0.2)
			g.add_quad(a, b, c, d, out_v)

	# Cap toe tip & heel back cleanly so foot is watertight
	var tip_c := g.add_vertex(Vector3(fx, 0.024, z_tip + 0.012), Vector2(0.5, 1.0), reg, 0.22, 0.90, Vector3(0.0, 0.15, 1.0))
	var last_r := f_rings[f_rings.size() - 1]
	for k in range(f_segs):
		var a := last_r[k]
		var b := last_r[k + 1]
		var n := (g.verts[tip_c] - g.verts[a]).cross(g.verts[b] - g.verts[a])
		if n.z >= 0.0:
			g.add_tri(a, b, tip_c)
		else:
			g.add_tri(a, tip_c, b)

	var heel_c := g.add_vertex(Vector3(fx, 0.042, -0.094), Vector2(0.5, 0.0), reg, -0.18, 0.76, Vector3(0.0, 0.0, -1.0))
	var first_r := f_rings[0]
	for k in range(f_segs):
		var a := first_r[k]
		var b := first_r[k + 1]
		var n := (g.verts[heel_c] - g.verts[a]).cross(g.verts[b] - g.verts[a])
		if n.z <= 0.0:
			g.add_tri(a, b, heel_c)
		else:
			g.add_tri(a, heel_c, b)
