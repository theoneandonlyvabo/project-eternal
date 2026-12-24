@tool
extends Node3D

@export var terrain_size: float = 150.0
@export var cell_size: float = 2.5
@export var tree_count: int = 85
@export var rock_count: int = 40
@export var grass_count: int = 2400
@export var world_seed: int = 1337

const GENERATED_CONTAINER_NAME := "_GeneratedPlains"


func _ready() -> void:
	_rebuild_plains()


static func get_terrain_height(x: float, z: float) -> float:
	var dist := Vector2(x, z).length()
	var spawn_blend := smoothstep(6.0, 18.0, dist)

	var wave1 := sin(x * 0.042) * cos(z * 0.038) * 2.1
	var wave2 := sin(x * 0.085 + 1.2) * sin(z * 0.075 - 0.6) * 0.95
	var wave3 := cos((x * 0.7 + z) * 0.026) * 2.6

	var hill_mask := smoothstep(26.0, 68.0, dist)
	var hills := (sin(x * 0.032 - 0.4) * cos(z * 0.034 + 0.9) + 0.55) * 4.8 * hill_mask

	return (wave1 + wave2 + wave3 + hills) * spawn_blend


func _rebuild_plains() -> void:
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
	_build_trees(container, rng)
	_build_rocks(container, rng)
	_build_grass(container, rng)


func _build_terrain(parent: Node3D) -> void:
	var half := terrain_size * 0.5
	var cols := int(terrain_size / cell_size)
	var rows := cols

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for gz in range(rows):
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

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.92
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mesh.surface_set_material(0, mat)

	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	parent.add_child(body)

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "TerrainMesh"
	mesh_inst.mesh = mesh
	body.add_child(mesh_inst)

	var col_shape := CollisionShape3D.new()
	col_shape.name = "TerrainCollision"
	col_shape.shape = mesh.create_trimesh_shape()
	body.add_child(col_shape)


func _add_flat_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	var center := (a + b + c) / 3.0
	var color := _sample_terrain_color(center, normal)

	st.set_normal(normal)
	st.set_color(color)
	st.add_vertex(a)

	st.set_normal(normal)
	st.set_color(color)
	st.add_vertex(b)

	st.set_normal(normal)
	st.set_color(color)
	st.add_vertex(c)


func _sample_terrain_color(pos: Vector3, normal: Vector3) -> Color:
	var dist := Vector2(pos.x, pos.z).length()
	var base_grass := Color(0.39, 0.49, 0.25) # Hearthshore olive-green
	var bright_grass := Color(0.47, 0.56, 0.29)
	var highland_grass := Color(0.46, 0.47, 0.27)
	var dirt_clearing := Color(0.45, 0.40, 0.30)
	var slope_earth := Color(0.40, 0.36, 0.28)

	var patch := (sin(pos.x * 0.11) * cos(pos.z * 0.13) + 1.0) * 0.5
	var col := base_grass.lerp(bright_grass, patch)

	# Blend warmer highland tone on higher waves/hills
	var height_t := clampf((pos.y - 1.5) / 6.0, 0.0, 1.0)
	col = col.lerp(highland_grass, height_t * 0.6)

	# Subtle earthy tint on steeper slopes
	var slope_t := clampf((1.0 - normal.y) * 5.0, 0.0, 1.0)
	col = col.lerp(slope_earth, slope_t * 0.55)

	# Subtle worn dirt path/clearing around the spawn bench & lamp post
	var clearing_t := 1.0 - smoothstep(3.5, 8.5, dist)
	col = col.lerp(dirt_clearing, clearing_t * 0.45)

	return col


func _build_trees(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var trees_root := Node3D.new()
	trees_root.name = "Trees"
	parent.add_child(trees_root)

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.34, 0.23, 0.15)
	trunk_mat.roughness = 0.92

	var pine_mat_a := StandardMaterial3D.new()
	pine_mat_a.albedo_color = Color(0.20, 0.34, 0.18)
	pine_mat_a.roughness = 0.88

	var pine_mat_b := StandardMaterial3D.new()
	pine_mat_b.albedo_color = Color(0.26, 0.41, 0.21)
	pine_mat_b.roughness = 0.88

	var oak_mat := StandardMaterial3D.new()
	oak_mat.albedo_color = Color(0.32, 0.46, 0.20)
	oak_mat.roughness = 0.88

	var half_limit := terrain_size * 0.46
	var placed := 0
	var attempts := 0

	while placed < tree_count and attempts < tree_count * 6:
		attempts += 1
		var x := rng.randf_range(-half_limit, half_limit)
		var z := rng.randf_range(-half_limit, half_limit)

		# Keep spawn clearing open so bench, lamp post, and view stay unobstructed
		if Vector2(x, z).length() < 11.5:
			continue

		var y := get_terrain_height(x, z)
		var scale_f := rng.randf_range(0.85, 1.45)

		var tree_body := StaticBody3D.new()
		tree_body.position = Vector3(x, y - 0.15, z)
		tree_body.rotation.y = rng.randf_range(0.0, TAU)
		tree_body.scale = Vector3.ONE * scale_f
		trees_root.add_child(tree_body)

		var trunk_col := CollisionShape3D.new()
		var col_cyl := CylinderShape3D.new()
		col_cyl.radius = 0.32
		col_cyl.height = 3.0
		trunk_col.shape = col_cyl
		trunk_col.position.y = 1.5
		tree_body.add_child(trunk_col)

		if rng.randf() < 0.65:
			_populate_pine_tree(tree_body, trunk_mat, pine_mat_a if rng.randf() < 0.5 else pine_mat_b)
		else:
			_populate_broadleaf_tree(tree_body, trunk_mat, oak_mat)

		placed += 1


func _populate_pine_tree(tree: Node3D, trunk_mat: Material, leaf_mat: Material) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.28
	trunk_mesh.height = 2.2
	trunk_mesh.radial_segments = 6
	trunk_mesh.rings = 1
	trunk.mesh = trunk_mesh
	trunk.material_override = trunk_mat
	trunk.position.y = 1.1
	tree.add_child(trunk)

	var tiers := [
		{"y": 2.6, "r": 1.65, "h": 2.3},
		{"y": 4.0, "r": 1.25, "h": 2.0},
		{"y": 5.2, "r": 0.82, "h": 1.6},
	]
	for tier in tiers:
		var cone := MeshInstance3D.new()
		var cone_mesh := CylinderMesh.new()
		cone_mesh.top_radius = 0.02
		cone_mesh.bottom_radius = tier["r"]
		cone_mesh.height = tier["h"]
		cone_mesh.radial_segments = 6
		cone_mesh.rings = 1
		cone.mesh = cone_mesh
		cone.material_override = leaf_mat
		cone.position.y = tier["y"]
		tree.add_child(cone)


func _populate_broadleaf_tree(tree: Node3D, trunk_mat: Material, leaf_mat: Material) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.2
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 2.8
	trunk_mesh.radial_segments = 6
	trunk_mesh.rings = 1
	trunk.mesh = trunk_mesh
	trunk.material_override = trunk_mat
	trunk.position.y = 1.4
	tree.add_child(trunk)

	var puffs := [
		{"pos": Vector3(0.0, 3.6, 0.0), "r": 1.55},
		{"pos": Vector3(0.85, 3.2, 0.45), "r": 1.05},
		{"pos": Vector3(-0.75, 3.3, -0.5), "r": 1.1},
	]
	for puff in puffs:
		var crown := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = puff["r"]
		sphere.height = puff["r"] * 1.65
		sphere.radial_segments = 6
		sphere.rings = 3
		crown.mesh = sphere
		crown.material_override = leaf_mat
		crown.position = puff["pos"]
		tree.add_child(crown)


func _build_rocks(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var rocks_root := Node3D.new()
	rocks_root.name = "Rocks"
	parent.add_child(rocks_root)

	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.44, 0.45, 0.44)
	rock_mat.roughness = 0.9

	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.8
	rock_mesh.height = 1.2
	rock_mesh.radial_segments = 5
	rock_mesh.rings = 2

	var half_limit := terrain_size * 0.46
	for i in range(rock_count):
		var x := rng.randf_range(-half_limit, half_limit)
		var z := rng.randf_range(-half_limit, half_limit)
		if Vector2(x, z).length() < 9.0:
			continue

		var y := get_terrain_height(x, z)
		var rock := MeshInstance3D.new()
		rock.mesh = rock_mesh
		rock.material_override = rock_mat
		rock.position = Vector3(x, y + 0.15, z)
		rock.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, TAU), rng.randf_range(-0.3, 0.3))
		rock.scale = Vector3(
			rng.randf_range(0.6, 1.8),
			rng.randf_range(0.45, 1.1),
			rng.randf_range(0.6, 1.6)
		)
		rocks_root.add_child(rock)


func _build_grass(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 3 crossed low-poly grass blades forming a single tuft
	var blades := [
		{"angle": 0.0, "h": 0.48, "w": 0.12, "lean": 0.08},
		{"angle": 2.1, "h": 0.42, "w": 0.11, "lean": 0.10},
		{"angle": 4.2, "h": 0.52, "w": 0.12, "lean": 0.07},
	]
	for b in blades:
		var angle: float = b["angle"]
		var h: float = b["h"]
		var w: float = b["w"]
		var lean: float = b["lean"]

		var dir := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-dir.z, 0.0, dir.x) * w
		var tip := Vector3(dir.x * lean, h, dir.z * lean)

		var base_l := -side
		var base_r := side
		var n := (tip - base_l).cross(base_r - base_l).normalized()

		st.set_normal(n)
		st.add_vertex(base_l)
		st.set_normal(n)
		st.add_vertex(base_r)
		st.set_normal(n)
		st.add_vertex(tip)

	var tuft_mesh := st.commit()
	var grass_mat := StandardMaterial3D.new()
	grass_mat.albedo_color = Color(0.45, 0.57, 0.26)
	grass_mat.vertex_color_use_as_albedo = true
	grass_mat.roughness = 0.85
	grass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tuft_mesh.surface_set_material(0, grass_mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tuft_mesh
	mm.instance_count = grass_count

	var half_limit := terrain_size * 0.47
	for i in range(grass_count):
		var x := rng.randf_range(-half_limit, half_limit)
		var z := rng.randf_range(-half_limit, half_limit)
		if Vector2(x, z).length() < 4.5:
			# Push out of immediate bench/lamp footstep area
			x += 6.0 if x >= 0.0 else -6.0

		var y := get_terrain_height(x, z)
		var rot := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
		var s := rng.randf_range(0.75, 1.55)
		var xform := Transform3D(rot.scaled(Vector3(s, s, s)), Vector3(x, y - 0.04, z))
		mm.set_instance_transform(i, xform)

		var tint := Color(
			rng.randf_range(0.85, 1.12),
			rng.randf_range(0.90, 1.12),
			rng.randf_range(0.80, 1.02)
		)
		mm.set_instance_color(i, tint)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GrassField"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
