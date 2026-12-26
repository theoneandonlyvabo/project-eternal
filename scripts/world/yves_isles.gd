@tool
extends Node3D

@export var terrain_size: float = 170.0
@export var cell_size: float = 2.5
@export var tree_count: int = 95
@export var bush_count: int = 165
@export var rock_count: int = 70
@export var grass_count: int = 58000
@export var world_seed: int = 1337

const GENERATED_CONTAINER_NAME := "_GeneratedYvesIsles"

@onready var _world_env: WorldEnvironment = get_node_or_null("WorldEnvironment")
@onready var _moon_light: DirectionalLight3D = get_node_or_null("DirectionalLight3D")

var _storm_rng := RandomNumberGenerator.new()
var _next_flash_timer: float = 6.5
var _flash_elapsed: float = -1.0
var _flash_duration: float = 0.52
var _base_moon_energy: float = 0.64
var _base_moon_color: Color = Color(0.64, 0.85, 0.89, 1.0)


func _ready() -> void:
	_rebuild_world()
	_storm_rng.randomize()
	if _moon_light:
		_base_moon_energy = _moon_light.light_energy
		_base_moon_color = _moon_light.light_color


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_update_distant_storm_lightning(delta)


func _update_distant_storm_lightning(delta: float) -> void:
	var sky_mat: ShaderMaterial = null
	if _world_env and _world_env.environment and _world_env.environment.sky:
		sky_mat = _world_env.environment.sky.sky_material as ShaderMaterial
	if sky_mat == null:
		return

	if _flash_elapsed < 0.0:
		_next_flash_timer -= delta
		if _next_flash_timer <= 0.0:
			_flash_elapsed = 0.0
			_flash_duration = _storm_rng.randf_range(0.42, 0.68)
			_next_flash_timer = _storm_rng.randf_range(8.5, 17.5)
			var az := _storm_rng.randf_range(-2.6, 2.6)
			var el := _storm_rng.randf_range(0.28, 0.62)
			var ldir := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)).normalized()
			sky_mat.set_shader_parameter("lightning_dir", ldir)
		return

	_flash_elapsed += delta
	var t := _flash_elapsed / _flash_duration
	var strength := 0.0
	if t >= 1.0:
		_flash_elapsed = -1.0
	else:
		# Natural distant sheet-lightning double flicker
		var pulse_a := exp(-pow((t - 0.14) / 0.11, 2.0))
		var pulse_b := exp(-pow((t - 0.44) / 0.16, 2.0)) * 0.72
		strength = clampf(pulse_a + pulse_b, 0.0, 1.15)

	sky_mat.set_shader_parameter("lightning_strength", strength)
	if _moon_light:
		_moon_light.light_energy = _base_moon_energy + strength * 0.34
		_moon_light.light_color = _base_moon_color.lerp(Color(0.76, 0.93, 1.0, 1.0), clampf(strength * 0.55, 0.0, 0.6))


static func get_road_x(z: float) -> float:
	# Winding walkable road passing cleanly through spawn (0, 0) heading north (-Z)
	return sin(z * 0.052) * 9.5 + (1.0 - cos(z * 0.032)) * 4.0


static func get_road_distance(x: float, z: float) -> float:
	if z > 22.0 or z < -70.0:
		return 999.0
	return absf(x - get_road_x(z))


static func get_plateau_mask(x: float, z: float) -> float:
	# Elevated ruin terrace west-northwest of spawn
	var d := Vector2((x + 21.0) / 14.0, (z + 20.0) / 14.0).length()
	return 1.0 - smoothstep(0.72, 1.05, d)


static func get_cliff_ridge_height(x: float, z: float) -> float:
	# Steep unwalkable rocky perimeter ridges & east/west crags
	var east_crag := smoothstep(26.0, 44.0, x) * (1.0 - smoothstep(35.0, 62.0, absf(z + 10.0)))
	var west_crag := smoothstep(34.0, 56.0, -x) * (1.0 - smoothstep(28.0, 58.0, absf(z - 12.0)))
	var north_ridge := smoothstep(-44.0, -64.0, z)
	var south_rim := smoothstep(38.0, 64.0, z)
	var jagged := (sin(x * 0.14) * cos(z * 0.12) + 1.0) * 2.2
	return east_crag * (7.5 + jagged) + west_crag * (8.5 + jagged) + north_ridge * (6.0 + jagged * 0.8) + south_rim * (5.5 + jagged * 0.6)


static func is_inside_house_plot(x: float, z: float, pad: float = 0.0) -> bool:
	# DarkFantasyHouse at (-16.0, 0, 3.0) facing +X: house + front garden occupy x=[-20.5,-4.0], z=[-2.6, 8.4]
	return x >= (-20.8 - pad) and x <= (-4.0 + pad) and z >= (-2.8 - pad) and z <= (8.4 + pad)


static func get_house_pad_factor(x: float, z: float) -> float:
	# Smooth 0..1 mask: 1.0 inside flat house/garden pad, 0.0 outside feather ring
	var dx := maxf(maxf(-20.8 - x, x - (-3.8)), 0.0)
	var dz := maxf(maxf(-2.8 - z, z - 8.4), 0.0)
	var d := Vector2(dx, dz).length()
	return 1.0 - smoothstep(0.0, 7.5, d)


static func get_terrain_height(x: float, z: float) -> float:
	var dist_spawn := Vector2(x, z).length()
	var spawn_blend := smoothstep(5.5, 16.0, dist_spawn)

	# Rolling mystical plains base
	var wave1 := sin(x * 0.042) * cos(z * 0.038) * 1.9
	var wave2 := sin(x * 0.088 + 1.1) * sin(z * 0.076 - 0.5) * 0.85
	var wave3 := cos((x * 0.65 + z) * 0.025) * 2.1
	var rolling := (wave1 + wave2 + wave3) * spawn_blend

	# Elevated western ruin plateau (+3.6m terrace)
	var plateau := get_plateau_mask(x, z) * 3.6

	# Steep unwalkable crags/ridges
	var cliffs := get_cliff_ridge_height(x, z)

	var h := rolling + plateau + cliffs

	# Flatten road gently so the walkable path stays super readable & navigable
	var road_d := get_road_distance(x, z)
	var road_t := 1.0 - smoothstep(2.4, 6.2, road_d)
	var road_target := clampf((wave1 * 0.45 + wave3 * 0.35) * spawn_blend, -0.8, 2.2)
	h = lerpf(h, road_target, road_t * 0.85)

	# Flatten house & front garden pad cleanly to y = 0.0 so floorboards and garden never clip terrain
	var pad_t := get_house_pad_factor(x, z)
	h = lerpf(h, 0.0, pad_t)

	return h


static func get_terrain_slope_y(x: float, z: float) -> float:
	var eps := 1.0
	var hx := get_terrain_height(x + eps, z) - get_terrain_height(x - eps, z)
	var hz := get_terrain_height(x, z + eps) - get_terrain_height(x, z - eps)
	var n := Vector3(-hx, 2.0 * eps, -hz).normalized()
	return n.y


func _rebuild_world() -> void:
	var existing := get_node_or_null(GENERATED_CONTAINER_NAME)
	if existing:
		remove_child(existing)
		existing.queue_free()

	var container := Node3D.new()
	container.name = GENERATED_CONTAINER_NAME
	add_child(container)

	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed

	_build_terrain(container)
	_build_road_flagstones(container, rng)
	_build_ruins_and_landmarks(container, rng)
	_build_trees(container, rng)
	_build_bushes(container, rng)
	_build_rocks_and_slabs(container, rng)
	_build_wooden_props(container, rng)
	_build_grass(container, rng)


# ---------------------------------------------------------------------------
# TERRAIN (Walkable Grass / Clear Dirt Road / Steep Dark Slate Cliffs)
# ---------------------------------------------------------------------------

func _build_terrain(parent: Node3D) -> void:
	var half := terrain_size * 0.5
	var cols := int(terrain_size / cell_size)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for gz in range(cols):
		for gx in range(cols):
			var x0 := -half + gx * cell_size
			var z0 := -half + gz * cell_size
			var x1 := x0 + cell_size
			var z1 := z0 + cell_size

			var p00 := Vector3(x0, get_terrain_height(x0, z0), z0)
			var p10 := Vector3(x1, get_terrain_height(x1, z0), z0)
			var p01 := Vector3(x0, get_terrain_height(x0, z1), z1)
			var p11 := Vector3(x1, get_terrain_height(x1, z1), z1)

			_add_flat_triangle(st, p00, p10, p11)
			_add_flat_triangle(st, p00, p11, p01)

	var mesh := st.commit()
	# Yves Isles curated 32x32 PSX terrain splat: deep island moss, coastal sandstone dirt, fractured cliff rock
	mesh.surface_set_material(0, PsxTexturePalette.make_terrain_splat_material(
		"psx_moss_ground",
		"psx_sandstone_dirt",
		"psx_cliff_rock",
		Color(2.15, 2.25, 1.85),
		Color(1.05, 1.00, 0.94),
		Color(1.38, 1.44, 1.54)
	))

	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	parent.add_child(body)

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "TerrainMesh"
	mesh_inst.mesh = mesh
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mesh_inst)

	var col_shape := CollisionShape3D.new()
	col_shape.name = "TerrainCollision"
	col_shape.shape = mesh.create_trimesh_shape()
	body.add_child(col_shape)


func _add_flat_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	var center := (a + b + c) / 3.0
	var color := _sample_terrain_color(center, normal)

	for p in [a, b, c]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(p)


func _sample_terrain_color(pos: Vector3, normal: Vector3) -> Color:
	# Encodes vertex splat weights for psx_terrain_splat.gdshader:
	#   R = worn dirt road & spawn earth (psx_dirt)
	#   G = mossy Limgrave meadow grass (psx_grass)
	#   B = steep dark slate cliff stone (psx_cobblestone)
	var dist_spawn := Vector2(pos.x, pos.z).length()
	var road_t := 1.0 - smoothstep(1.8, 4.4, get_road_distance(pos.x, pos.z))
	var spawn_t := 1.0 - smoothstep(3.2, 7.2, dist_spawn)
	var dirt_w := clampf(maxf(road_t, spawn_t * 0.72), 0.0, 1.0)
	var cliff_w := clampf(smoothstep(0.08, 0.28, 1.0 - normal.y) * 0.95, 0.0, 1.0)
	var grass_w := clampf(1.0 - maxf(dirt_w, cliff_w), 0.05, 1.0)
	return Color(dirt_w, grass_w, cliff_w, 1.0)


# ---------------------------------------------------------------------------
# WALKABLE ROAD FLAGSTONES
# ---------------------------------------------------------------------------

func _build_road_flagstones(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.name = "RoadFlagstones"
	parent.add_child(root)

	var cobble_mat := PsxTexturePalette.make_psx_material(Color(1.65, 1.60, 1.48), "psx_mossy_cobble", 0.55)
	var flag_mat := PsxTexturePalette.make_psx_material(Color(1.22, 1.28, 1.20), "psx_mossy_flagstone", 0.52)
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(1.4, 0.14, 1.1)

	var z := 14.0
	var slab_idx := 0
	while z > -64.0:
		var rx := get_road_x(z) + rng.randf_range(-1.1, 1.1)
		var ry := get_terrain_height(rx, z)
		var slab := MeshInstance3D.new()
		slab.mesh = slab_mesh
		slab.material_override = cobble_mat if (slab_idx % 2 == 0) else flag_mat
		slab_idx += 1
		slab.position = Vector3(rx, ry - 0.02, z)
		slab.rotation = Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(0.0, TAU), rng.randf_range(-0.06, 0.06))
		slab.scale = Vector3(rng.randf_range(0.7, 1.35), 1.0, rng.randf_range(0.7, 1.35))
		root.add_child(slab)
		z -= rng.randf_range(1.5, 2.7)


# ---------------------------------------------------------------------------
# RUINS, BROKEN AQUEDUCT, LEANING TOWERS, STAIRWAY & COURTYARD
# ---------------------------------------------------------------------------

func _build_ruins_and_landmarks(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var ruins := Node3D.new()
	ruins.name = "Ruins"
	parent.add_child(ruins)

	# Curated 32x32 repeating masonry & 64x64 focal gothic reliefs (calibrated for moonlit twilight)
	var stone_light := PsxTexturePalette.make_psx_material(Color(1.78, 1.74, 1.66), "psx_cracked_ashlar", 0.36)
	var stone_dark := PsxTexturePalette.make_psx_material(Color(1.38, 1.44, 1.54), "psx_slate_bricks", 0.36)
	var stone_moss := PsxTexturePalette.make_psx_material(Color(1.48, 1.56, 1.50), "psx_mossy_teal_bricks", 0.38)
	var stone_parapet := PsxTexturePalette.make_psx_material(Color(1.56, 1.55, 1.40), "psx_mossy_ashlar", 0.38)
	var stair_step_mat := PsxTexturePalette.make_psx_material(Color(0.76, 0.78, 0.76), "psx_stair_stone", 0.45)
	var gothic_frieze_mat := PsxTexturePalette.make_psx_material(Color(2.35, 2.30, 2.18), "psx_gothic_frieze", 0.42)
	var crypt_skull_mat := PsxTexturePalette.make_psx_prop_material(Color(1.95, 1.90, 1.78), "psx_crypt_skull")
	var ember_mat := StandardMaterial3D.new()
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.albedo_color = Color(1.0, 0.62, 0.22)

	# 1. Monumental Broken Aqueduct Arches looming across the northern mist (Images #2 & #3)
	var aq_z := -54.0
	var arch_xs := [-32.0, -20.0, -8.0, 10.0, 22.0]
	for idx in range(arch_xs.size()):
		var ax: float = arch_xs[idx]
		var base_y := get_terrain_height(ax, aq_z)
		var arch_root := Node3D.new()
		arch_root.position = Vector3(ax, base_y - 1.5, aq_z)
		ruins.add_child(arch_root)

		var pillar_h := 13.5 if idx != 2 else 11.5
		_add_static_box(arch_root, Vector3(-4.2, pillar_h * 0.5, 0.0), Vector3(2.4, pillar_h, 2.8), stone_dark)
		_add_static_box(arch_root, Vector3(4.2, pillar_h * 0.5, 0.0), Vector3(2.4, pillar_h, 2.8), stone_dark)
		# Pointed gothic-style lintel span & crumbling parapet with 64x64 gothic arch frieze cap
		_add_static_box(arch_root, Vector3(0.0, pillar_h + 1.0, 0.0), Vector3(11.4, 2.4, 3.0), stone_light)
		_add_mesh_box(arch_root, Vector3(0.0, pillar_h + 1.0, 1.56), Vector3(10.6, 1.6, 0.14), gothic_frieze_mat)
		_add_static_box(arch_root, Vector3(-2.6, pillar_h - 1.3, 0.0), Vector3(2.2, 2.2, 2.6), stone_dark, Vector3(0.0, 0.0, -0.55))
		_add_static_box(arch_root, Vector3(2.6, pillar_h - 1.3, 0.0), Vector3(2.2, 2.2, 2.6), stone_dark, Vector3(0.0, 0.0, 0.55))
		if idx % 2 == 0:
			_add_static_box(arch_root, Vector3(-3.0, pillar_h + 2.7, 0.0), Vector3(3.4, 1.3, 2.4), stone_moss)
			_add_static_box(arch_root, Vector3(2.2, pillar_h + 2.5, 0.0), Vector3(2.6, 1.0, 2.4), stone_moss)
			# Moonlit fake light shaft pouring diagonally through monumental northern arches (Legend 64 + Elden Ring!)
			var arch_beam := PsxLightShaft.new()
			arch_beam.name = "AqueductMoonShaft_%d" % idx
			arch_beam.shaft_shape = "frustum"
			arch_beam.light_color = Color(0.62, 0.86, 0.92, 1.0)
			arch_beam.beam_alpha = 0.13
			arch_beam.length = 16.0
			arch_beam.top_size = Vector2(4.2, 2.2)
			arch_beam.bottom_size = Vector2(7.8, 4.4)
			arch_beam.spawn_dust_motes = false
			arch_beam.position = Vector3(0.0, pillar_h - 0.6, 0.4)
			arch_beam.rotation = Vector3(-0.32, 0.0, 0.18)
			arch_root.add_child(arch_beam)

		# Layered drifting twilight mist cards hugging the monumental aqueduct base!
		var aq_mist := PsxMistCard.new()
		aq_mist.name = "AqueductMist_%d" % idx
		aq_mist.mist_color = Color(0.42, 0.66, 0.72, 1.0)
		aq_mist.mist_alpha = 0.22
		aq_mist.card_size = Vector2(16.0, 5.2)
		aq_mist.layer_count = 2
		aq_mist.drift_speed = 0.012
		aq_mist.position = Vector3(0.0, 0.8, 1.5)
		arch_root.add_child(aq_mist)

	# 2. Leaning & Crumbling Watchtowers in the misty hills (Image #1)
	var towers := [
		{"pos": Vector2(36.0, -38.0), "r": 3.4, "h": 17.0, "tilt": Vector3(0.06, 0.0, -0.15), "spire": false},
		{"pos": Vector2(46.0, -45.0), "r": 3.8, "h": 14.5, "tilt": Vector3(-0.02, 0.3, 0.03), "spire": false},
		{"pos": Vector2(-36.0, -42.0), "r": 2.6, "h": 14.0, "tilt": Vector3(0.05, 0.0, 0.14), "spire": true},
		{"pos": Vector2(-24.0, -34.0), "r": 3.2, "h": 12.5, "tilt": Vector3(0.0, 0.2, 0.0), "spire": false},
	]
	for t in towers:
		var tp: Vector2 = t["pos"]
		var ty := get_terrain_height(tp.x, tp.y)
		var tower := StaticBody3D.new()
		tower.position = Vector3(tp.x, ty - 1.5, tp.y)
		tower.rotation = t["tilt"]
		ruins.add_child(tower)

		var cyl := CylinderMesh.new()
		cyl.top_radius = float(t["r"]) * 0.9
		cyl.bottom_radius = float(t["r"])
		cyl.height = float(t["h"])
		cyl.radial_segments = 8
		cyl.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = cyl
		mi.material_override = stone_dark
		mi.position.y = float(t["h"]) * 0.5
		tower.add_child(mi)

		var col := CollisionShape3D.new()
		var cshape := CylinderShape3D.new()
		cshape.radius = float(t["r"])
		cshape.height = float(t["h"])
		col.shape = cshape
		col.position.y = float(t["h"]) * 0.5
		tower.add_child(col)

		if bool(t["spire"]):
			var cone := CylinderMesh.new()
			cone.top_radius = 0.08
			cone.bottom_radius = float(t["r"]) * 1.1
			cone.height = 4.6
			cone.radial_segments = 8
			var smi := MeshInstance3D.new()
			smi.mesh = cone
			smi.material_override = stone_moss
			smi.position.y = float(t["h"]) + 2.2
			tower.add_child(smi)
		else:
			# Crenellations / broken battlements
			for bi in range(6):
				var a := (TAU / 6.0) * bi
				if bi == 2:
					continue
				_add_mesh_box(tower, Vector3(cos(a) * float(t["r"]) * 0.82, float(t["h"]) + 0.6, sin(a) * float(t["r"]) * 0.82), Vector3(1.2, 1.3, 1.0), stone_light, Vector3(0.0, -a, 0.0))

	# 3. Elevated Stone Stairway + Flanking Braziers ascending to Western Ruin Plateau (Image #1)
	var stair_start := Vector3(-6.2, get_terrain_height(-6.2, -14.5), -14.5)
	var stair_dir := Vector3(-0.92, 0.0, -0.39).normalized()
	var stair_yaw := atan2(stair_dir.x, stair_dir.z)
	var stair_root := Node3D.new()
	stair_root.position = stair_start
	stair_root.rotation.y = stair_yaw
	ruins.add_child(stair_root)

	var step_count := 12
	for si in range(step_count):
		var sy := si * 0.30
		var sz := si * 0.72
		_add_static_box(stair_root, Vector3(0.0, sy, sz), Vector3(3.8, 0.34, 0.82), stair_step_mat)

	# Low crumbling stone parapet walls flanking the stairs
	_add_static_box(stair_root, Vector3(-2.15, 1.8, 4.0), Vector3(0.55, 3.8, 9.2), stone_parapet, Vector3(-0.38, 0.0, 0.0))
	_add_static_box(stair_root, Vector3(2.15, 1.8, 4.0), Vector3(0.55, 3.8, 9.2), stone_parapet, Vector3(-0.38, 0.0, 0.0))

	# Warm glowing stone braziers at the foot of the stairs
	for side_x in [-2.2, 2.2]:
		var brazier_pos := Vector3(side_x, 0.55, -0.7)
		_add_static_box(stair_root, brazier_pos, Vector3(0.65, 1.1, 0.65), stone_dark)
		_add_mesh_box(stair_root, brazier_pos + Vector3(0.0, 0.65, 0.0), Vector3(0.5, 0.22, 0.5), ember_mat)
		var light := OmniLight3D.new()
		light.position = brazier_pos + Vector3(0.0, 0.95, 0.0)
		light.light_color = Color(1.0, 0.65, 0.28)
		light.light_energy = 1.9
		light.omni_range = 8.5
		stair_root.add_child(light)

	# 4. Circular Ruined Colosseum-style Ring of Broken Pillars on the Western Plateau
	var ring_center := Vector2(-21.0, -21.0)
	var ring_y := get_terrain_height(ring_center.x, ring_center.y)
	var ring_root := Node3D.new()
	ring_root.position = Vector3(ring_center.x, ring_y, ring_center.y)
	ruins.add_child(ring_root)

	# Ethereal twilight mist & pale moonbeam crowning the ancient circular plateau courtyard
	var ring_mist := PsxMistCard.new()
	ring_mist.name = "PlateauCourtyardMist"
	ring_mist.mist_color = Color(0.48, 0.72, 0.78, 1.0)
	ring_mist.mist_alpha = 0.20
	ring_mist.card_size = Vector2(14.5, 3.6)
	ring_mist.layer_count = 3
	ring_mist.drift_speed = 0.014
	ring_root.add_child(ring_mist)

	var ring_beam := PsxLightShaft.new()
	ring_beam.name = "PlateauMoonBeam"
	ring_beam.shaft_shape = "cone"
	ring_beam.light_color = Color(0.72, 0.92, 0.94, 1.0)
	ring_beam.beam_alpha = 0.14
	ring_beam.length = 14.5
	ring_beam.top_size = Vector2(2.6, 2.6)
	ring_beam.bottom_size = Vector2(6.8, 6.8)
	ring_beam.radial_segments = 6
	ring_beam.mote_count = 12
	ring_beam.position = Vector3(-1.2, 13.0, -0.8)
	ring_beam.rotation = Vector3(-0.24, 0.0, -0.18)
	ring_root.add_child(ring_beam)

	# Central carved crypt stele on the ruined plateau using 64x64 focal skull relief
	_add_static_box(ring_root, Vector3(0.0, 0.85, -1.6), Vector3(1.5, 1.7, 0.85), stone_dark)
	_add_mesh_box(ring_root, Vector3(0.0, 0.92, -1.14), Vector3(1.15, 1.25, 0.08), crypt_skull_mat)

	var pillar_count := 9
	var ring_r := 7.6
	for pi in range(pillar_count):
		var ang := (TAU / pillar_count) * pi
		# Leave entrance open facing the stairs (east/southeast)
		if pi == 0 or pi == 1:
			continue
		var px := cos(ang) * ring_r
		var pz := sin(ang) * ring_r
		var ph := rng.randf_range(2.6, 6.2)
		_add_static_box(ring_root, Vector3(px, ph * 0.5 - 0.3, pz), Vector3(1.15, ph, 1.15), stone_light, Vector3(0.0, -ang, 0.0))
		if pi % 2 == 0 and ph > 4.2:
			# Broken stone arch segment between adjacent columns
			var ang_next := (TAU / pillar_count) * (pi + 1)
			var mid := Vector3((px + cos(ang_next) * ring_r) * 0.5, ph - 0.5, (pz + sin(ang_next) * ring_r) * 0.5)
			_add_static_box(ring_root, mid, Vector3(1.0, 0.9, 5.2), stone_moss, Vector3(0.0, -(ang + ang_next) * 0.5, 0.0))

	# 5. Roadside Low Crumbling Stone Walls framing the spawn/path (Image #1)
	var wall_spots := [
		{"pos": Vector2(4.2, -5.5), "len": 6.5, "h": 1.1, "rot": 0.22},
		{"pos": Vector2(6.2, 5.5), "len": 5.2, "h": 1.0, "rot": -0.35},
		{"pos": Vector2(10.5, -22.0), "len": 7.5, "h": 1.3, "rot": 0.65},
		{"pos": Vector2(-2.0, -34.0), "len": 6.0, "h": 1.2, "rot": -0.20},
	]
	for ws in wall_spots:
		var wp: Vector2 = ws["pos"]
		var wy := get_terrain_height(wp.x, wp.y)
		_add_static_box(
			ruins,
			Vector3(wp.x, wy + float(ws["h"]) * 0.4, wp.y),
			Vector3(float(ws["len"]), float(ws["h"]), 0.72),
			stone_moss,
			Vector3(0.0, float(ws["rot"]), 0.0)
		)


# ---------------------------------------------------------------------------
# TREES (Mystical Golden-Amber Autumn + Dark Olive Broadleaf & Gnarled Pines)
# ---------------------------------------------------------------------------

func _build_trees(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var trees_root := Node3D.new()
	trees_root.name = "Trees"
	parent.add_child(trees_root)

	var trunk_mat := PsxTexturePalette.make_psx_material(Color(0.95, 0.90, 0.82), "psx_mossy_wood", 0.72)
	# Warm Limgrave / Altus golden-amber autumn canopies + deep Stormveil mossy pine canopies!
	var gold_a := PsxTexturePalette.make_psx_material(Color(1.08, 0.78, 0.34), "leaves", 0.55)
	var gold_b := PsxTexturePalette.make_psx_material(Color(0.96, 0.66, 0.28), "leaves", 0.55)
	var olive_a := PsxTexturePalette.make_psx_material(Color(0.68, 0.84, 0.74), "leaves", 0.55)
	var olive_b := PsxTexturePalette.make_psx_material(Color(0.82, 0.92, 0.76), "leaves", 0.55)

	var half_limit := terrain_size * 0.45
	var placed := 0
	var attempts := 0

	while placed < tree_count and attempts < tree_count * 8:
		attempts += 1
		var x := rng.randf_range(-half_limit, half_limit)
		var z := rng.randf_range(-half_limit, half_limit)

		# Keep spawn clearing, road, house/garden plot, stairway, and plateau courtyard uncluttered
		if Vector2(x, z).length() < 9.5:
			continue
		if get_road_distance(x, z) < 5.2 or is_inside_house_plot(x, z, 2.2):
			continue
		if Vector2(x + 21.0, z + 21.0).length() < 10.0:
			continue
		if get_terrain_slope_y(x, z) < 0.80:
			continue

		var y := get_terrain_height(x, z)
		var scale_f := rng.randf_range(0.85, 1.55)

		var tree_body := StaticBody3D.new()
		tree_body.position = Vector3(x, y - 0.18, z)
		tree_body.rotation.y = rng.randf_range(0.0, TAU)
		tree_body.scale = Vector3.ONE * scale_f
		trees_root.add_child(tree_body)

		var trunk_col := CollisionShape3D.new()
		var col_cyl := CylinderShape3D.new()
		col_cyl.radius = 0.32
		col_cyl.height = 3.2
		trunk_col.shape = col_cyl
		trunk_col.position.y = 1.6
		tree_body.add_child(trunk_col)

		var is_golden := rng.randf() < 0.42
		if is_golden:
			_populate_canopy_tree(tree_body, trunk_mat, gold_a if rng.randf() < 0.55 else gold_b)
		elif rng.randf() < 0.45:
			_populate_pine_tree(tree_body, trunk_mat, olive_a)
		else:
			_populate_canopy_tree(tree_body, trunk_mat, olive_b)

		placed += 1


func _populate_pine_tree(tree: Node3D, trunk_mat: Material, leaf_mat: Material) -> void:
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.13
	tm.bottom_radius = 0.27
	tm.height = 2.5
	tm.radial_segments = 6
	tm.rings = 1
	trunk.mesh = tm
	trunk.material_override = trunk_mat
	trunk.position.y = 1.25
	tree.add_child(trunk)

	for tier in [{"y": 2.9, "r": 1.65, "h": 2.4}, {"y": 4.3, "r": 1.25, "h": 2.1}, {"y": 5.5, "r": 0.78, "h": 1.7}]:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = float(tier["r"])
		cm.height = float(tier["h"])
		cm.radial_segments = 6
		cm.rings = 1
		cone.mesh = cm
		cone.material_override = leaf_mat
		cone.position.y = float(tier["y"])
		tree.add_child(cone)


func _populate_canopy_tree(tree: Node3D, trunk_mat: Material, leaf_mat: Material) -> void:
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.18
	tm.bottom_radius = 0.34
	tm.height = 3.1
	tm.radial_segments = 6
	tm.rings = 1
	trunk.mesh = tm
	trunk.material_override = trunk_mat
	trunk.position.y = 1.55
	trunk.rotation.z = 0.08
	tree.add_child(trunk)

	var puffs := [
		{"pos": Vector3(0.15, 3.85, 0.0), "r": 1.65},
		{"pos": Vector3(1.15, 3.35, 0.55), "r": 1.15},
		{"pos": Vector3(-0.85, 3.55, -0.55), "r": 1.20},
		{"pos": Vector3(-0.25, 4.45, 0.45), "r": 1.05},
	]
	for puff in puffs:
		var crown := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = float(puff["r"])
		sphere.height = float(puff["r"]) * 1.55
		sphere.radial_segments = 6
		sphere.rings = 3
		crown.mesh = sphere
		crown.material_override = leaf_mat
		crown.position = puff["pos"]
		tree.add_child(crown)


# ---------------------------------------------------------------------------
# LOW-POLY BUSHES & SHRUBS (Hugging roadsides, rocks & ruins)
# ---------------------------------------------------------------------------

func _build_bushes(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.name = "Bushes"
	parent.add_child(root)

	var bush_dark := PsxTexturePalette.make_psx_material(Color(0.62, 0.78, 0.68), "leaves", 0.75)
	var bush_mid := PsxTexturePalette.make_psx_material(Color(0.80, 0.90, 0.72), "leaves", 0.75)
	var bush_gold := PsxTexturePalette.make_psx_material(Color(1.02, 0.76, 0.34), "leaves", 0.75)

	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.65
	puff_mesh.height = 0.95
	puff_mesh.radial_segments = 6
	puff_mesh.rings = 2

	var half_limit := terrain_size * 0.44
	var placed := 0
	var attempts := 0
	while placed < bush_count and attempts < bush_count * 6:
		attempts += 1
		var x := rng.randf_range(-half_limit, half_limit)
		var z := rng.randf_range(-half_limit, half_limit)
		if Vector2(x, z).length() < 4.8:
			continue
		if get_road_distance(x, z) < 3.0 or is_inside_house_plot(x, z, 0.8):
			continue
		if get_terrain_slope_y(x, z) < 0.72:
			continue

		var y := get_terrain_height(x, z)
		var bush := Node3D.new()
		bush.position = Vector3(x, y + 0.18, z)
		bush.rotation.y = rng.randf_range(0.0, TAU)
		var s := rng.randf_range(0.65, 1.45)
		bush.scale = Vector3(s, s * rng.randf_range(0.75, 1.05), s)
		root.add_child(bush)

		var mat := bush_gold if rng.randf() < 0.22 else (bush_dark if rng.randf() < 0.55 else bush_mid)
		for off in [Vector3.ZERO, Vector3(0.45, -0.08, 0.2), Vector3(-0.38, -0.1, -0.25)]:
			var m := MeshInstance3D.new()
			m.mesh = puff_mesh
			m.material_override = mat
			m.position = off
			m.scale = Vector3.ONE * rng.randf_range(0.65, 1.0)
			bush.add_child(m)

		placed += 1


# ---------------------------------------------------------------------------
# LAYERED ROCK OUTCROPS, LEDGES & BOULDERS (With Collision!)
# ---------------------------------------------------------------------------

func _build_rocks_and_slabs(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.name = "Rocks"
	parent.add_child(root)

	var rock_dark := PsxTexturePalette.make_psx_material(Color(1.36, 1.42, 1.52), "psx_cliff_rock", 0.44)
	var rock_moss := PsxTexturePalette.make_psx_material(Color(1.42, 1.48, 1.36), "psx_mossy_ashlar", 0.40)

	var boulder_mesh := SphereMesh.new()
	boulder_mesh.radius = 1.0
	boulder_mesh.height = 1.35
	boulder_mesh.radial_segments = 5
	boulder_mesh.rings = 2

	var half_limit := terrain_size * 0.45
	for i in range(rock_count):
		var x := rng.randf_range(-half_limit, half_limit)
		var z := rng.randf_range(-half_limit, half_limit)
		if Vector2(x, z).length() < 7.5 or get_road_distance(x, z) < 4.2 or is_inside_house_plot(x, z, 1.5):
			continue

		var y := get_terrain_height(x, z)
		var sx := rng.randf_range(0.9, 3.2)
		var sy := rng.randf_range(0.55, 1.8)
		var sz := rng.randf_range(0.9, 2.8)

		var body := StaticBody3D.new()
		body.position = Vector3(x, y + sy * 0.15, z)
		body.rotation = Vector3(rng.randf_range(-0.22, 0.22), rng.randf_range(0.0, TAU), rng.randf_range(-0.22, 0.22))
		root.add_child(body)

		var mi := MeshInstance3D.new()
		mi.mesh = boulder_mesh
		mi.material_override = rock_moss if rng.randf() < 0.4 else rock_dark
		mi.scale = Vector3(sx, sy, sz)
		body.add_child(mi)

		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(sx * 1.4, sy * 1.1, sz * 1.4)
		col.shape = box
		body.add_child(col)


# ---------------------------------------------------------------------------
# WOODEN PROPS: FALLEN LOGS, FENCES, CRATES, BARRELS & WAYMARKERS
# ---------------------------------------------------------------------------

func _build_wooden_props(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.name = "WoodenProps"
	parent.add_child(root)

	var wood_dark := PsxTexturePalette.make_psx_material(Color(0.92, 0.86, 0.78), "psx_mossy_wood", 0.66)
	var wood_weathered := PsxTexturePalette.make_psx_material(Color(0.96, 0.92, 0.86), "psx_old_planks", 0.62)
	var iron_band := PsxTexturePalette.make_psx_material(Color(1.45, 1.48, 1.55), "psx_riveted_iron", 0.85)

	# 1. Fallen mossy logs across the plains
	var log_spots := [
		Vector2(8.5, 4.5), Vector2(-11.0, 12.5), Vector2(14.0, -14.0),
		Vector2(-19.5, 13.5), Vector2(18.0, 6.0), Vector2(-8.0, -32.0),
		Vector2(6.5, -38.0), Vector2(-28.0, 4.0),
	]
	for lp in log_spots:
		var ly := get_terrain_height(lp.x, lp.y)
		var log_body := StaticBody3D.new()
		log_body.position = Vector3(lp.x, ly + 0.22, lp.y)
		log_body.rotation = Vector3(0.0, rng.randf_range(0.0, TAU), PI * 0.5)
		root.add_child(log_body)

		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 0.28
		cm.height = rng.randf_range(2.6, 4.2)
		cm.radial_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = wood_dark
		log_body.add_child(mi)

		var col := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.26
		cs.height = cm.height
		col.shape = cs
		log_body.add_child(col)

	# 2. Broken crates (64x64 framed Z-brace) & barrels (64x64 iron-hooped staves) beside roadside wall & stairs
	var crate_mat := PsxTexturePalette.make_psx_prop_material(Color.WHITE, "crate_medieval")
	var barrel_mat := PsxTexturePalette.make_psx_prop_material(Color.WHITE, "barrel_medieval")
	var crate_spots := [
		Vector3(3.4, 0.0, -4.4),
		Vector3(4.6, 0.0, -4.1),
		Vector3(-4.2, 0.0, -13.2),
		Vector3(-3.2, 0.0, -12.6),
	]
	for idx in range(crate_spots.size()):
		var cp: Vector3 = crate_spots[idx]
		var cy := get_terrain_height(cp.x, cp.z)
		if idx % 2 == 0:
			_add_static_box(root, Vector3(cp.x, cy + 0.42, cp.z), Vector3(0.86, 0.84, 0.86), crate_mat, Vector3(0.0, rng.randf_range(0.0, 1.2), 0.0))
		else:
			var barrel := StaticBody3D.new()
			barrel.position = Vector3(cp.x, cy + 0.48, cp.z)
			root.add_child(barrel)
			var bm := CylinderMesh.new()
			bm.top_radius = 0.30
			bm.bottom_radius = 0.32
			bm.height = 0.96
			bm.radial_segments = 7
			var bmi := MeshInstance3D.new()
			bmi.mesh = bm
			bmi.material_override = barrel_mat
			barrel.add_child(bmi)
			var band := MeshInstance3D.new()
			var band_m := CylinderMesh.new()
			band_m.top_radius = 0.33
			band_m.bottom_radius = 0.33
			band_m.height = 0.12
			band_m.radial_segments = 7
			band.mesh = band_m
			band.material_override = iron_band
			barrel.add_child(band)
			var bcol := CollisionShape3D.new()
			var bcs := CylinderShape3D.new()
			bcs.radius = 0.33
			bcs.height = 0.96
			bcol.shape = bcs
			barrel.add_child(bcol)

	# 3. Weathered wooden fences & eerie dark-fantasy roadside posts (Images #3 & #4)
	var z_post := -8.0
	var side_flip := 1.0
	while z_post > -50.0:
		var px := get_road_x(z_post) + side_flip * rng.randf_range(4.2, 6.0)
		var py := get_terrain_height(px, z_post)
		var post_root := Node3D.new()
		post_root.position = Vector3(px, py, z_post)
		post_root.rotation.y = rng.randf_range(-0.4, 0.4)
		root.add_child(post_root)

		_add_static_box(post_root, Vector3(0.0, 1.45, 0.0), Vector3(0.16, 3.0, 0.16), wood_dark)
		_add_mesh_box(post_root, Vector3(0.0, 2.65, 0.0), Vector3(1.2, 0.12, 0.12), wood_weathered, Vector3(0.0, 0.0, 0.12))
		side_flip *= -1.0
		z_post -= rng.randf_range(7.5, 11.5)


# ---------------------------------------------------------------------------
# DENSE SWAYING 1-TRIANGLE KNEE-HIGH GRASS FIELD (Sampled PSX Flake, Single Draw Call)
# ---------------------------------------------------------------------------

func _build_grass(parent: Node3D, rng: RandomNumberGenerator) -> void:
	# Strictly 1 vertical triangle flake per blade mapped to psx_grass_flake.png,
	# animated at 30 TPS via psx_grass_flake.gdshader, height strictly <= player knee (0.48m),
	# with organic tuft clumping, independent width/height/curl variation, and subtle natural tone shifts!
	var blade_mesh := PsxTexturePalette.build_single_triangle_grass_mesh(1.0, 1.0, 0.10)
	blade_mesh.surface_set_material(0, PsxTexturePalette.make_grass_flake_material(0.14, 2.1))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade_mesh
	mm.instance_count = grass_count

	var half_limit := terrain_size * 0.46
	var placed := 0
	var attempts := 0
	var max_attempts := grass_count * 4
	var clump_center := Vector2.ZERO
	var clump_left := 0
	var actual_min_h := 99.0
	var actual_max_h := 0.0

	while placed < grass_count and attempts < max_attempts:
		attempts += 1
		var x := 0.0
		var z := 0.0
		if clump_left > 0:
			var ang := rng.randf_range(0.0, TAU)
			var r := rng.randf_range(0.04, 0.34)
			x = clump_center.x + cos(ang) * r
			z = clump_center.y + sin(ang) * r
			clump_left -= 1
		else:
			x = rng.randf_range(-half_limit, half_limit)
			z = rng.randf_range(-half_limit, half_limit)
			if rng.randf() < 0.65:
				clump_center = Vector2(x, z)
				clump_left = rng.randi_range(2, 4)

		if absf(x) > half_limit or absf(z) > half_limit:
			continue
		# Active Playspace Clarity Rule: keep spawn clearing, main road, cottage plot, and ruined
		# plateau combat courtyard completely uncluttered; dress non-primary verges/wilderness densely!
		if Vector2(x, z).length() < 5.5 or get_road_distance(x, z) < 3.4 or is_inside_house_plot(x, z, 1.0):
			continue
		if Vector2(x + 21.0, z + 21.0).length() < 7.2:
			continue
		if get_terrain_slope_y(x, z) < 0.78:
			continue

		var y := get_terrain_height(x, z)
		var yaw := rng.randf_range(0.0, TAU)
		var lean_x := rng.randf_range(-0.22, 0.24)
		var roll_z := rng.randf_range(-0.14, 0.14)
		var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean_x) * Basis(Vector3.FORWARD, roll_z)

		# Taller wild Elden Ring jabrik straw variation (0.34m .. 0.76m) in LOCAL blade axes!
		var h_m := rng.randf_range(PsxTexturePalette.MIN_GRASS_HEIGHT, PsxTexturePalette.MAX_GRASS_HEIGHT)
		var w_m := rng.randf_range(0.52, 1.12) * lerpf(0.78, 1.18, (h_m - PsxTexturePalette.MIN_GRASS_HEIGHT) / maxf(0.05, PsxTexturePalette.MAX_GRASS_HEIGHT - PsxTexturePalette.MIN_GRASS_HEIGHT))
		var d_m := rng.randf_range(0.60, 1.50)
		actual_min_h = minf(actual_min_h, h_m)
		actual_max_h = maxf(actual_max_h, h_m)
		mm.set_instance_transform(
			placed,
			Transform3D(rot.scaled_local(Vector3(w_m, h_m, d_m)), Vector3(x, y - 0.03, z))
		)
		mm.set_instance_color(placed, PsxTexturePalette.sample_natural_grass_tone(rng))
		placed += 1

	mm.visible_instance_count = placed
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GrassField"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("min_blade_height", actual_min_h)
	mmi.set_meta("max_blade_height", actual_max_h)
	parent.add_child(mmi)


# ---------------------------------------------------------------------------
# HELPERS
# ---------------------------------------------------------------------------

func _make_mat(col: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _add_mesh_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)


func _add_static_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation = rot
	parent.add_child(sb)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	sb.add_child(mi)

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	sb.add_child(col)
