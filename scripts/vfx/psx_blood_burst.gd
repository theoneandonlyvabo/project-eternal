extends Node3D
class_name PsxBloodBurst

# ULTRAKILL-Style Ballistic Dark-Fantasy Blood Physics VFX (30 TPS, GL Compatibility):
#   1. Pooled Single-Draw-Call Ballistic Blood Simulator (_BloodPhysicsSim / MultiMeshInstance3D):
#        - Emits 3 real physical fluid layers per hit:
#            A. High-velocity directional arterial exit jet (arcs across the arena to splatter walls & ground)
#            B. Parabolic fountain / umbrella shower (rains down naturally on heavy hits, ripostes & kills)
#            C. Heavy dark venous clots with 1-bounce ground ricochet for secondary smears
#        - Every flying droplet integrates gravity & air drag, stretches along its real velocity vector
#          as a camera-facing high-res 64x64 liquid ribbon, and sweeps a strict static-world raycast
#          (ignoring CharacterBody3D enemies/player/NPCs, doors, and chests!).
#        - The exact moment a droplet hits a floor, ramp, stair, wall, pillar, or ceiling, it splashes
#          (optional rebound micro-drops) and paints a high-res 128x128 surface-conforming blood stain
#          via PsxBloodDecalPool aligned to its impact velocity!
#   2. Brief, tight 64x64 dark-crimson arterial contact burst (0.16s) + restrained crimson impact light
#      for immediate frame-1 hit-stop punch (no giant floating crossed paper-cutout fans, no neon red!).

const SIM_NODE_NAME := "_PsxBloodPhysicsSim"
const DROPLET_SHADER_PATH := "res://assets/shaders/psx_blood_droplet.gdshader"
const MAX_DROPLETS: int = 240
const BLOOD_GRAVITY: float = 21.5

static var _cached_droplet_tex: ImageTexture = null
static var _cached_contact_tex: ImageTexture = null
static var _droplet_shader: Shader = null

var _life_ticks: int = 0
var _max_life_ticks: int = 6 # 0.20s crisp contact burst; flying droplets live in _PsxBloodPhysicsSim!
var _contact_pivot: Node3D = null
var _contact_mat: StandardMaterial3D = null
var _flash_light: OmniLight3D = null
var _vfx_scale: float = 1.0


# ---------------------------------------------------------------------------
# SCENE-LEVEL POOLED BALLISTIC BLOOD SIMULATOR (1 MultiMeshInstance3D Draw Call)
# ---------------------------------------------------------------------------

class _BloodPhysicsSim extends Node3D:
	var _mmi: MultiMeshInstance3D = null
	var _mm: MultiMesh = null

	var _active := PackedByteArray()
	var _pos := PackedVector3Array()
	var _vel := PackedVector3Array()
	var _age := PackedFloat32Array()
	var _max_life := PackedFloat32Array()
	var _size := PackedFloat32Array()
	var _drag := PackedFloat32Array()
	var _grav_scale := PackedFloat32Array()
	var _bounces := PackedInt32Array()
	var _splat_flags := PackedByteArray() # 0=micro-splash, 1=small/medium stain, 2=primary rich stain
	var _color := PackedColorArray()
	var _cursor: int = 0
	var _active_count: int = 0

	func _init() -> void:
		_active.resize(MAX_DROPLETS)
		_pos.resize(MAX_DROPLETS)
		_vel.resize(MAX_DROPLETS)
		_age.resize(MAX_DROPLETS)
		_max_life.resize(MAX_DROPLETS)
		_size.resize(MAX_DROPLETS)
		_drag.resize(MAX_DROPLETS)
		_grav_scale.resize(MAX_DROPLETS)
		_bounces.resize(MAX_DROPLETS)
		_splat_flags.resize(MAX_DROPLETS)
		_color.resize(MAX_DROPLETS)
		_active.fill(0)

	func _ready() -> void:
		_mmi = MultiMeshInstance3D.new()
		_mmi.name = "BallisticBloodMultiMesh"
		_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Large frustum safety margin so droplets flying across combat rooms never cull prematurely
		_mmi.extra_cull_margin = 48.0

		var qm := QuadMesh.new()
		qm.size = Vector2(1.0, 1.0)
		var mat := ShaderMaterial.new()
		if PsxBloodBurst._droplet_shader == null:
			PsxBloodBurst._droplet_shader = load(DROPLET_SHADER_PATH) as Shader
		mat.shader = PsxBloodBurst._droplet_shader
		mat.set_shader_parameter("droplet_texture", PsxBloodBurst._get_droplet_texture())
		mat.set_shader_parameter("alpha_cutoff", 0.34)
		qm.material = mat

		_mm = MultiMesh.new()
		_mm.transform_format = MultiMesh.TRANSFORM_3D
		_mm.use_colors = true
		_mm.mesh = qm
		_mm.instance_count = MAX_DROPLETS
		_mm.visible_instance_count = 0
		_mmi.multimesh = _mm
		add_child(_mmi)

	func clear_droplets() -> void:
		_active.fill(0)
		_active_count = 0
		if _mm != null:
			_mm.visible_instance_count = 0

	func get_active_count() -> int:
		return _active_count

	func spawn_droplet(
		p: Vector3,
		v: Vector3,
		sz: float,
		max_life_s: float,
		drag_v: float,
		grav_s: float,
		bounce_cnt: int,
		splat_flag: int,
		col: Color
	) -> void:
		var idx := _cursor
		_cursor = (_cursor + 1) % MAX_DROPLETS
		var was_active := _active[idx] != 0
		_active[idx] = 1
		_pos[idx] = p
		_vel[idx] = v
		_age[idx] = 0.0
		_max_life[idx] = max_life_s
		_size[idx] = sz
		_drag[idx] = drag_v
		_grav_scale[idx] = grav_s
		_bounces[idx] = bounce_cnt
		_splat_flags[idx] = splat_flag
		_color[idx] = col
		if not was_active:
			_active_count += 1

	func emit_burst(world_pos: Vector3, hit_dir: Vector3, intensity: float) -> void:
		var dir := hit_dir
		if dir.length_squared() < 0.001:
			dir = Vector3(0.0, 0.25, 1.0)
		dir = dir.normalized()
		var flat := Vector3(dir.x, 0.0, dir.z)
		if flat.length_squared() < 0.001:
			flat = Vector3.FORWARD
		else:
			flat = flat.normalized()
		var side := flat.cross(Vector3.UP).normalized()
		var is_heavy := intensity >= 1.22
		var is_kill_or_riposte := intensity >= 1.42
		var speed_scale := sqrt(clampf(intensity, 0.75, 1.85))

		var total := clampi(int(roundf(18.0 * intensity + (10.0 if is_kill_or_riposte else 0.0))), 16, 44)
		var jet_count := int(roundf(float(total) * 0.45))
		var fountain_count := int(roundf(float(total) * 0.35))
		var clot_count := maxi(3, total - jet_count - fountain_count)

		# A. Directional High-Velocity Arterial Exit Jet (whips out behind target onto walls & distant floor)
		for ji in range(jet_count):
			var spread_h := randf_range(-0.34, 0.34)
			var spread_v := randf_range(-0.08, 0.44)
			var jdir := (flat + side * spread_h + Vector3.UP * spread_v).normalized()
			var spd := randf_range(5.6, 11.2) * speed_scale
			var jitter := Vector3(randf_range(-0.09, 0.09), randf_range(-0.09, 0.11), randf_range(-0.09, 0.09))
			var primary := (ji % 4 == 0)
			var medium := (not primary) and (ji % 3 == 0)
			var sz := randf_range(0.14, 0.20) if primary else (randf_range(0.09, 0.14) if medium else randf_range(0.06, 0.10))
			var col := _pick_droplet_color(0.0 if primary else 0.25)
			spawn_droplet(
				world_pos + jitter,
				jdir * spd,
				sz,
				randf_range(0.55, 1.15),
				randf_range(0.65, 1.25),
				randf_range(0.88, 1.12),
				0,
				2 if primary else (1 if medium else 0),
				col
			)

		# B. Parabolic ULTRAKILL Blood Fountain / Shower (arcs upward & rains down around the fight!)
		for fi in range(fountain_count):
			var fdir: Vector3
			if is_kill_or_riposte and (fi % 2 == 0):
				# Dramatic 360-degree blood shower umbrella on kills / riposte finishers
				var az := randf_range(0.0, TAU)
				var elev := randf_range(0.55, 1.45)
				fdir = Vector3(cos(az), elev, sin(az)).normalized()
			else:
				var spread_h := randf_range(-0.85, 0.85)
				var elev := randf_range(0.45, 1.25)
				fdir = (flat * randf_range(0.35, 1.0) + side * spread_h + Vector3.UP * elev).normalized()
			var spd := randf_range(3.4, 7.6) * speed_scale
			var jitter := Vector3(randf_range(-0.12, 0.12), randf_range(-0.06, 0.16), randf_range(-0.12, 0.12))
			var primary := (fi % 5 == 0)
			var medium := (not primary) and (fi % 2 == 0)
			var sz := randf_range(0.12, 0.18) if primary else randf_range(0.07, 0.12)
			spawn_droplet(
				world_pos + jitter,
				fdir * spd,
				sz,
				randf_range(0.65, 1.35),
				randf_range(1.10, 1.95),
				randf_range(0.92, 1.22),
				0,
				2 if primary else (1 if medium else 0),
				_pick_droplet_color(0.15)
			)

		# C. Heavy Dark Venous Clots / Globules (fall steeply near target; bounce once on heavy/kill hits!)
		for ci in range(clot_count):
			var az := randf_range(0.0, TAU)
			var cdir := (flat * 0.45 + Vector3(cos(az) * 0.65, randf_range(0.20, 0.85), sin(az) * 0.65)).normalized()
			var spd := randf_range(1.5, 4.2) * speed_scale
			var can_bounce := 1 if (is_heavy and ci < (5 if is_kill_or_riposte else 2)) else 0
			var sz := randf_range(0.15, 0.22)
			spawn_droplet(
				world_pos + Vector3(randf_range(-0.08, 0.08), randf_range(-0.08, 0.08), randf_range(-0.08, 0.08)),
				cdir * spd,
				sz,
				randf_range(0.75, 1.45),
				randf_range(0.55, 1.05),
				randf_range(1.12, 1.38),
				can_bounce,
				2 if (ci % 2 == 0) else 1,
				_pick_droplet_color(0.65)
			)

	func _pick_droplet_color(dark_bias: float) -> Color:
		# Desaturated dark-fantasy arterial crimson -> dark venous burgundy (matches HUD #702926, zero neon!)
		var t := clampf(randf_range(0.0, 0.75) + dark_bias * 0.35, 0.0, 1.0)
		return Color(
			lerpf(0.66, 0.38, t),
			lerpf(0.095, 0.052, t),
			lerpf(0.090, 0.054, t),
			1.0
		)

	func _physics_process(delta: float) -> void:
		if _mm == null:
			return
		if _active_count <= 0:
			if _mm.visible_instance_count != 0:
				_mm.visible_instance_count = 0
			return

		var dt := clampf(delta, 0.008, 0.05)
		var world := get_world_3d()
		var space := world.direct_space_state if world != null else null
		var tree := get_tree()
		var cam_pos := Vector3(0.0, 4.0, 8.0)
		var vp := get_viewport()
		if vp != null:
			var cam := vp.get_camera_3d()
			if cam != null:
				cam_pos = cam.global_position

		var visible_idx := 0
		var live_total := 0
		var pending_splashes: Array[Dictionary] = []

		for i in range(MAX_DROPLETS):
			if _active[i] == 0:
				continue
			var age := _age[i] + dt
			if age >= _max_life[i]:
				_active[i] = 0
				continue
			_age[i] = age

			var prev_p := _pos[i]
			var v := _vel[i]
			v.y -= BLOOD_GRAVITY * _grav_scale[i] * dt
			var damp := maxf(0.0, 1.0 - _drag[i] * dt)
			v *= damp
			var next_p := prev_p + v * dt

			# Real swept collision strictly against static world geometry (NEVER enemies/player/NPCs/doors!)
			if space != null:
				var hit := PsxBloodDecalPool.raycast_static_world(space, prev_p, next_p)
				if not hit.is_empty():
					var hit_p: Vector3 = hit["position"]
					var hit_n: Vector3 = hit["normal"]
					var speed := v.length()
					var sflag := _splat_flags[i]

					# Paint persistent conforming blood stain right at the droplet's real landing spot!
					if sflag == 2:
						var splat_sz := clampf(_size[i] * randf_range(3.3, 4.7), 0.40, 0.92)
						PsxBloodDecalPool.spawn_impact_splat(tree, hit_p, hit_n, v, splat_sz, get_parent())
					elif sflag == 1:
						var splat_sz := clampf(_size[i] * randf_range(2.2, 3.2), 0.20, 0.48)
						PsxBloodDecalPool.spawn_impact_splat(tree, hit_p, hit_n, v, splat_sz, get_parent())
					elif randf() < 0.14:
						PsxBloodDecalPool.spawn_impact_splat(tree, hit_p, hit_n, v, randf_range(0.14, 0.24), get_parent())

					# Heavy clot ricochet bounce (ULTRAKILL tactile secondary splatter!)
					if _bounces[i] > 0 and speed > 2.0:
						_bounces[i] -= 1
						var reflected := v.bounce(hit_n) * randf_range(0.24, 0.36)
						reflected += hit_n * randf_range(0.65, 1.35)
						reflected += Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6))
						_pos[i] = hit_p + hit_n * 0.035
						_vel[i] = reflected
						_size[i] *= 0.62
						_splat_flags[i] = 1
					else:
						# Fast liquid impact micro-splash rebound off walls/stone!
						if sflag == 2 and speed > 4.8 and pending_splashes.size() < 12:
							var tang := v - hit_n * v.dot(hit_n)
							var tang_dir := tang.normalized() if tang.length_squared() > 0.04 else Vector3.ZERO
							var splash_n := 2 if speed > 7.2 else 1
							for _sp in range(splash_n):
								var kick := (
									hit_n * randf_range(0.65, 1.15)
									+ tang_dir * randf_range(0.35, 0.85)
									+ Vector3(randf_range(-0.45, 0.45), randf_range(0.10, 0.55), randf_range(-0.45, 0.45))
								).normalized()
								pending_splashes.append({
									"p": hit_p + hit_n * 0.035,
									"v": kick * randf_range(1.6, 3.4),
									"sz": randf_range(0.055, 0.090),
									"col": _color[i],
								})
						_active[i] = 0
						continue
				else:
					_pos[i] = next_p
					_vel[i] = v
			else:
				_pos[i] = next_p
				_vel[i] = v

			# Render as velocity-aligned camera-facing liquid whip ribbon!
			var p_cur := _pos[i]
			var v_cur := _vel[i]
			var spd := v_cur.length()
			var up := (v_cur / spd) if spd > 0.08 else Vector3.DOWN
			var to_cam := cam_pos - p_cur
			if to_cam.length_squared() < 0.0001:
				to_cam = Vector3.BACK
			var right := up.cross(to_cam)
			if right.length_squared() < 0.0001:
				right = up.cross(Vector3.RIGHT) if absf(up.y) < 0.9 else Vector3.RIGHT
			right = right.normalized()
			var fwd := right.cross(up).normalized()

			var life_ratio := clampf(age / maxf(_max_life[i], 0.05), 0.0, 1.0)
			var taper := lerpf(1.0, 0.58, life_ratio)
			var w := clampf(_size[i] * 0.66 * taper, 0.040, 0.155)
			var h := clampf(_size[i] * (1.22 + spd * 0.42) * taper, w * 1.55, 0.84)

			var basis := Basis(right * w, up * h, fwd * w)
			_mm.set_instance_transform(visible_idx, Transform3D(basis, p_cur))
			_mm.set_instance_color(visible_idx, _color[i])
			visible_idx += 1
			live_total += 1

		# Enqueue rebound micro-splashes after loop to keep active counts clean
		for sp in pending_splashes:
			if live_total >= MAX_DROPLETS - 8:
				break
			spawn_droplet(
				sp["p"],
				sp["v"],
				float(sp["sz"]),
				randf_range(0.14, 0.24),
				2.4,
				1.15,
				0,
				0,
				sp["col"]
			)
			live_total += 1

		_active_count = live_total
		_mm.visible_instance_count = visible_idx


static func _ensure_sim(tree: SceneTree, fallback_parent: Node = null) -> _BloodPhysicsSim:
	var host: Node = tree.current_scene if (tree != null and tree.current_scene != null) else fallback_parent
	if host == null:
		return null
	var existing := host.get_node_or_null(SIM_NODE_NAME) as _BloodPhysicsSim
	if existing != null and is_instance_valid(existing):
		return existing
	var sim := _BloodPhysicsSim.new()
	sim.name = SIM_NODE_NAME
	host.add_child(sim)
	return sim


static func get_active_droplet_count(tree: SceneTree) -> int:
	if tree == null or tree.current_scene == null:
		return 0
	var sim := tree.current_scene.get_node_or_null(SIM_NODE_NAME) as _BloodPhysicsSim
	if sim == null or not is_instance_valid(sim):
		return 0
	return sim.get_active_count()


# ---------------------------------------------------------------------------
# PUBLIC SPAWN ENTRY POINT (Backwards-Compatible Across All Callers)
# ---------------------------------------------------------------------------

static func spawn_at(parent: Node, world_pos: Vector3, hit_dir: Vector3, intensity: float = 1.0) -> PsxBloodBurst:
	if parent == null:
		return null
	var clamped_int := clampf(intensity, 0.75, 1.80)
	var vfx := PsxBloodBurst.new()
	parent.add_child(vfx)
	vfx.global_position = world_pos
	vfx._build_burst(hit_dir, clamped_int)
	return vfx


func _build_burst(hit_dir: Vector3, intensity: float) -> void:
	_vfx_scale = intensity
	var spray_dir := hit_dir
	if spray_dir.length_squared() < 0.001:
		spray_dir = Vector3(0.0, 0.25, 1.0)
	spray_dir = spray_dir.normalized()

	# 1. Emit real ULTRAKILL ballistic droplets into the pooled scene simulator!
	var sim := _ensure_sim(get_tree(), get_parent())
	if sim != null:
		sim.emit_burst(global_position, spray_dir, intensity)

	# 2. Tight, brief 64x64 dark-crimson arterial contact splash (4..5 ticks only — instant frame-1 punch!)
	var ref_up := Vector3.UP if absf(spray_dir.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var side_x := ref_up.cross(spray_dir).normalized()
	var up_z := spray_dir.cross(side_x).normalized()
	var burst_basis := Basis(side_x, spray_dir, up_z)

	_contact_pivot = Node3D.new()
	_contact_pivot.name = "BloodContactSplash"
	_contact_pivot.basis = burst_basis
	_contact_pivot.scale = Vector3.ONE * 0.48 * intensity
	add_child(_contact_pivot)

	_contact_mat = StandardMaterial3D.new()
	_contact_mat.albedo_texture = _get_contact_burst_texture()
	_contact_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_contact_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_contact_mat.alpha_scissor_threshold = 0.22
	_contact_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_contact_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Deep dark-fantasy arterial crimson (NOT blinding neon red or cartoon orange!)
	_contact_mat.albedo_color = Color(0.62, 0.092, 0.088, 1.0)

	var splash_sz := 0.46 * clampf(intensity, 0.80, 1.45)
	for angle_deg: float in [0.0, 72.0]:
		var quad_inst := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(splash_sz, splash_sz * 1.15)
		quad_inst.mesh = qm
		quad_inst.material_override = _contact_mat
		quad_inst.position = Vector3(0.0, splash_sz * 0.18, 0.0)
		quad_inst.rotation = Vector3(0.0, deg_to_rad(float(angle_deg)), randf_range(-0.35, 0.35))
		quad_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_contact_pivot.add_child(quad_inst)

	# Restrained dark-crimson impact light pulse (subtly tints immediate strike area, vanishes in 4 ticks)
	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(0.62, 0.08, 0.06)
	_flash_light.light_energy = 0.95 * clampf(intensity, 0.80, 1.45)
	_flash_light.omni_range = 2.2
	add_child(_flash_light)


func _physics_process(_delta: float) -> void:
	_life_ticks += 1

	if _contact_pivot != null and is_instance_valid(_contact_pivot) and _contact_mat != null:
		if _life_ticks <= 2:
			var t := float(_life_ticks) / 2.0
			var sc := lerpf(0.55, 1.12, t) * _vfx_scale
			_contact_pivot.scale = Vector3(sc, sc * 1.15, sc)
			_contact_mat.alpha_scissor_threshold = lerpf(0.20, 0.36, t)
		elif _life_ticks <= 5:
			var t := float(_life_ticks - 2) / 3.0
			var sc := lerpf(1.12, 1.32, t) * _vfx_scale
			_contact_pivot.scale = Vector3(sc, sc * 1.20, sc)
			_contact_mat.alpha_scissor_threshold = lerpf(0.36, 0.94, t)
			_contact_mat.albedo_color = Color(0.54, 0.048, 0.054).lerp(Color(0.22, 0.018, 0.024), t)
		else:
			_contact_pivot.queue_free()
			_contact_pivot = null

	if _flash_light != null and is_instance_valid(_flash_light):
		if _life_ticks <= 4:
			_flash_light.light_energy = lerpf(0.95 * _vfx_scale, 0.0, float(_life_ticks) / 4.0)
		else:
			_flash_light.queue_free()
			_flash_light = null

	if _life_ticks >= _max_life_ticks:
		queue_free()


# ---------------------------------------------------------------------------
# HIGH-RES 64x64 PROCEDURAL LIQUID DROPLET & CONTACT SPLASH TEXTURES
# ---------------------------------------------------------------------------

static func _get_droplet_texture() -> ImageTexture:
	if _cached_droplet_tex != null:
		return _cached_droplet_tex
	# Crisp 64x64 fluid teardrop / arterial whip ribbon (+Y / top UV.y=0 is leading head, bottom is tapering tail)
	const SZ := 64
	var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
	var cx := float(SZ - 1) * 0.5
	for y in range(SZ):
		var v := float(y) / float(SZ - 1) # 0.0 = leading tip, 1.0 = trailing tail
		for x in range(SZ):
			var nx := (float(x) - cx) / (float(SZ) * 0.5)
			var abs_x := absf(nx)
			# Sculpted liquid profile: bulbous leading head (v ~ 0.14), pinch neck, long slender whip tail
			var half_w := 0.0
			if v >= 0.04 and v <= 0.80:
				var u := (v - 0.04) / 0.76
				var head_bulge := sin(clampf(u / 0.30, 0.0, 1.0) * PI * 0.5) * exp(-maxf(0.0, u - 0.16) * 2.9)
				var tail_ribbon := (1.0 - u) * (1.0 - u) * 0.34
				half_w = clampf(head_bulge * 0.44 + tail_ribbon * 0.38, 0.0, 0.48)
				# Slight organic fluid neck ripple
				half_w *= (1.0 + 0.08 * sin(u * 14.0))
			# Detached tiny trailing micro-bead near v ~ 0.90
			var bead_dx := nx / 0.14
			var bead_dy := (v - 0.90) / 0.055
			var in_bead := (bead_dx * bead_dx + bead_dy * bead_dy) <= 1.0

			if (half_w > 0.025 and abs_x <= half_w) or in_bead:
				var edge_t := 0.5
				if not in_bead:
					edge_t = clampf(1.0 - (abs_x / maxf(half_w, 0.01)), 0.0, 1.0)
				# Darker outer edge, richer fluid core near leading head
				var shade := lerpf(0.62, 1.0, sqrt(edge_t)) * lerpf(1.0, 0.74, v)
				img.set_pixel(x, y, Color(shade, shade, shade, 1.0))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	_cached_droplet_tex = ImageTexture.create_from_image(img)
	return _cached_droplet_tex


static func _get_contact_burst_texture() -> ImageTexture:
	if _cached_contact_tex != null:
		return _cached_contact_tex
	# Crisp 64x64 multi-needle arterial splash core (graduated alpha for fast alpha-scissor erosion)
	const SZ := 64
	var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
	var c := float(SZ - 1) * 0.5
	for y in range(SZ):
		for x in range(SZ):
			var dx := (float(x) - c) / c
			var dy := (float(y) - c) / c
			var r := sqrt(dx * dx + dy * dy)
			if r >= 0.98:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var ang := atan2(dy, dx)
			# Asymmetric jagged arterial splash spikes (7 + 13 harmonic superposition)
			var spikes := 0.50 + 0.30 * cos(ang * 7.0 + 0.4) + 0.20 * sin(ang * 13.0 - 0.9)
			var reach := lerpf(0.32, 0.94, spikes)
			if r <= reach:
				var core := clampf(1.0 - (r / maxf(reach, 0.05)), 0.0, 1.0)
				var alpha := clampf(pow(core, 0.55) * 1.15, 0.18, 1.0)
				var shade := lerpf(0.60, 1.0, core)
				img.set_pixel(x, y, Color(shade, shade, shade, alpha))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	_cached_contact_tex = ImageTexture.create_from_image(img)
	return _cached_contact_tex
