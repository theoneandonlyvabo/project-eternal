@tool
extends Node3D
class_name ModularStairs

# Reusable PS1/N64-style sloped staircase prefab ascending along -X by default (rotate node for any direction).
# ALWAYS built as a single smooth sloped prism (NEVER literal step boxes) with explicit slope-aligned
# stair-tread UVs on Surface 0 (dark risers facing bottom climber, bright treads facing up) and clean
# stone masonry sides on Surface 1, plus a single smooth trimesh collision ramp.

@export var step_count: int = 8:
	set(v):
		step_count = maxi(1, v)
		_rebuild()
@export var stair_width: float = 3.2:
	set(v):
		stair_width = maxf(0.4, v)
		_rebuild()
@export var step_height: float = 0.30:
	set(v):
		step_height = maxf(0.05, v)
		_rebuild()
@export var step_depth: float = 0.55:
	set(v):
		step_depth = maxf(0.15, v)
		_rebuild()
@export var base_height: float = 0.0:
	set(v):
		base_height = maxf(0.0, v)
		_rebuild()
@export var albedo_color: Color = Color(0.86, 0.88, 0.84):
	set(v):
		albedo_color = v
		_rebuild()
@export var stair_pattern: String = "psx_stair_stone":
	set(v):
		stair_pattern = v
		_rebuild()
@export var steps_per_tile: float = 8.0:
	set(v):
		steps_per_tile = maxf(1.0, v)
		_rebuild()
@export var u_tiles: float = 1.0:
	set(v):
		u_tiles = maxf(0.25, v)
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var old := get_node_or_null("_Steps")
	if old:
		remove_child(old)
		old.queue_free()

	var holder := Node3D.new()
	holder.name = "_Steps"
	add_child(holder)

	var tread_mat := PsxTexturePalette.make_psx_stair_material(albedo_color, stair_pattern)
	var side_mat := PsxTexturePalette.make_psx_material(albedo_color.darkened(0.12), "psx_cracked_ashlar", 0.45)

	# Match original ModularStairs local span: climbs along -X from +step_depth/2 (y=base_height)
	# to -(step_count - 0.5)*step_depth (y=base_height + step_count*step_height), plinth grounded to y=0.
	var x_low := step_depth * 0.5
	var x_high := -(float(step_count) - 0.5) * step_depth
	var y_low := base_height
	var y_high := base_height + float(step_count) * step_height
	var drop := maxf(0.45, base_height)

	build_sloped_stair_between(
		holder,
		Vector3(x_low, y_low, 0.0),
		Vector3(x_high, y_high, 0.0),
		stair_width,
		step_count,
		tread_mat,
		side_mat,
		drop,
		steps_per_tile,
		u_tiles,
		"SlopedStairBody"
	)


static func build_sloped_stair_between(
	parent: Node3D,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float,
	visual_steps: int,
	tread_mat: Material,
	side_mat: Material = null,
	base_drop: float = 0.75,
	p_steps_per_tile: float = 8.0,
	p_u_tiles: float = 1.0,
	node_name: String = "SlopedStairs"
) -> StaticBody3D:
	# Guarantees low_pos -> high_pos ascent so dark stair risers ALWAYS face the bottom climber
	# and bright treads face upward, regardless of whether caller passed ascending or descending points.
	var low_pos := start_pos
	var high_pos := end_pos
	if start_pos.y > end_pos.y:
		low_pos = end_pos
		high_pos = start_pos

	var delta_xz := Vector3(high_pos.x - low_pos.x, 0.0, high_pos.z - low_pos.z)
	var horiz_len := maxf(0.25, delta_xz.length())
	var rise := maxf(0.05, high_pos.y - low_pos.y)
	var dir := (delta_xz / horiz_len) if delta_xz.length_squared() > 0.0001 else Vector3.FORWARD
	var yaw := atan2(-dir.x, -dir.z)

	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.position = low_pos
	sb.rotation = Vector3(0.0, yaw, 0.0)
	parent.add_child(sb)

	var mesh := _build_sloped_stair_mesh(
		width,
		horiz_len,
		rise,
		maxf(0.20, base_drop),
		maxi(1, visual_steps),
		maxf(1.0, p_steps_per_tile),
		maxf(0.25, p_u_tiles),
		tread_mat,
		side_mat if side_mat != null else tread_mat
	)

	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sb.add_child(mi)

	var col := CollisionShape3D.new()
	col.name = "Collision"
	col.shape = mesh.create_trimesh_shape()
	sb.add_child(col)
	return sb


static func _add_tri_uv(st: SurfaceTool, a: Vector3, ua: Vector2, b: Vector3, ub: Vector2, c: Vector3, uc: Vector2) -> void:
	var n := (c - a).cross(b - a).normalized()
	st.set_normal(n)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_normal(n)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_normal(n)
	st.set_uv(uc)
	st.add_vertex(c)


static func _build_sloped_stair_mesh(
	width: float,
	horiz_len: float,
	rise: float,
	base_drop: float,
	visual_steps: int,
	p_steps_per_tile: float,
	p_u_tiles: float,
	tread_mat: Material,
	side_mat: Material
) -> ArrayMesh:
	var hw := width * 0.5
	var y_bot := -base_drop

	# Solid wedge/prism in local space: climbs along -Z from (z=0, y=0) up to (z=-horiz_len, y=rise)
	var fl_b := Vector3(-hw, y_bot, 0.0)
	var fr_b := Vector3(hw, y_bot, 0.0)
	var bl_b := Vector3(-hw, y_bot, -horiz_len)
	var br_b := Vector3(hw, y_bot, -horiz_len)
	var fl_t := Vector3(-hw, 0.0, 0.0)
	var fr_t := Vector3(hw, 0.0, 0.0)
	var tl := Vector3(-hw, rise, -horiz_len)
	var tr := Vector3(hw, rise, -horiz_len)

	var tiles_v := float(visual_steps) / p_steps_per_tile
	var mesh := ArrayMesh.new()

	# Surface 0: Walkable sloped face with crisp UV-aligned PS1/N64 stair treads
	#   Top edge (tl, tr) -> V = 0.0 (bright top tread)
	#   Bottom edge (fl_t, fr_t) -> V = tiles_v (dark vertical riser facing climber)
	var st_top := SurfaceTool.new()
	st_top.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_tri_uv(st_top, fl_t, Vector2(0.0, tiles_v), tl, Vector2(0.0, 0.0), tr, Vector2(p_u_tiles, 0.0))
	_add_tri_uv(st_top, fl_t, Vector2(0.0, tiles_v), tr, Vector2(p_u_tiles, 0.0), fr_t, Vector2(p_u_tiles, tiles_v))
	st_top.commit(mesh)
	mesh.surface_set_material(0, tread_mat)

	# Surface 1: Solid masonry sides, front toe wall, back wall & bottom cap
	var st_side := SurfaceTool.new()
	st_side.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_l := horiz_len * 0.5
	var uv_h := (rise + base_drop) * 0.5
	var uv_w := width * 0.5
	var uv_d := base_drop * 0.5

	# Front toe (+Z)
	_add_tri_uv(st_side, fl_b, Vector2(0.0, uv_d), fl_t, Vector2(0.0, 0.0), fr_t, Vector2(uv_w, 0.0))
	_add_tri_uv(st_side, fl_b, Vector2(0.0, uv_d), fr_t, Vector2(uv_w, 0.0), fr_b, Vector2(uv_w, uv_d))
	# Back wall (-Z)
	_add_tri_uv(st_side, br_b, Vector2(0.0, uv_h), tr, Vector2(0.0, 0.0), tl, Vector2(uv_w, 0.0))
	_add_tri_uv(st_side, br_b, Vector2(0.0, uv_h), tl, Vector2(uv_w, 0.0), bl_b, Vector2(uv_w, uv_h))
	# Left side (-X)
	_add_tri_uv(st_side, bl_b, Vector2(0.0, uv_h), tl, Vector2(0.0, 0.0), fl_t, Vector2(uv_l, uv_h - uv_d))
	_add_tri_uv(st_side, bl_b, Vector2(0.0, uv_h), fl_t, Vector2(uv_l, uv_h - uv_d), fl_b, Vector2(uv_l, uv_h))
	# Right side (+X)
	_add_tri_uv(st_side, fr_b, Vector2(0.0, uv_h), fr_t, Vector2(0.0, uv_h - uv_d), tr, Vector2(uv_l, 0.0))
	_add_tri_uv(st_side, fr_b, Vector2(0.0, uv_h), tr, Vector2(uv_l, 0.0), br_b, Vector2(uv_l, uv_h))
	# Bottom cap (-Y)
	_add_tri_uv(st_side, bl_b, Vector2(0.0, 0.0), fl_b, Vector2(0.0, uv_l), fr_b, Vector2(uv_w, uv_l))
	_add_tri_uv(st_side, bl_b, Vector2(0.0, 0.0), fr_b, Vector2(uv_w, uv_l), br_b, Vector2(uv_w, 0.0))

	st_side.commit(mesh)
	mesh.surface_set_material(1, side_mat)
	return mesh
