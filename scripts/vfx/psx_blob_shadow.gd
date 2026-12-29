extends Node3D
class_name PsxBlobShadow

# Classic PS1 / PSX Ground Blob Drop Shadow (replaces modern real-time shadow maps!)
# Raycasts straight down to ground/ramp every physics tick (30 TPS), aligns cleanly to
# floor slope normal, and scales softly with jump height so characters always feel grounded.

const NODE_NAME := "PsxBlobShadow"

static var _cached_disc_tex: ImageTexture = null

var base_radius: float = 0.56
var max_ray_height: float = 5.5
var _mesh_node: MeshInstance3D = null
var _mat: StandardMaterial3D = null
var _culled: bool = false


func set_shadow_culled(culled: bool) -> void:
	_culled = culled
	if culled and _mesh_node != null and is_instance_valid(_mesh_node):
		_mesh_node.visible = false


static func attach_to(host: Node3D, radius: float = 0.56) -> PsxBlobShadow:
	if host == null:
		return null
	var existing := host.get_node_or_null(NODE_NAME) as PsxBlobShadow
	if existing != null:
		existing.base_radius = radius
		return existing
	var shadow := PsxBlobShadow.new()
	shadow.name = NODE_NAME
	shadow.base_radius = radius
	host.add_child(shadow)
	return shadow


func _ready() -> void:
	_mesh_node = MeshInstance3D.new()
	_mesh_node.name = "Disc"
	var qm := QuadMesh.new()
	qm.size = Vector2(base_radius * 2.0, base_radius * 2.0)
	_mesh_node.mesh = qm

	_mat = StandardMaterial3D.new()
	_mat.albedo_texture = _get_disc_texture()
	_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = Color(0.02, 0.025, 0.035, 0.62)
	_mesh_node.material_override = _mat
	_mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh_node.top_level = true
	add_child(_mesh_node)


func _physics_process(_delta: float) -> void:
	if _culled or _mesh_node == null or not is_instance_valid(_mesh_node):
		return
	var host := get_parent() as Node3D
	if host == null or not host.is_visible_in_tree():
		_mesh_node.visible = false
		return

	var world := get_world_3d()
	if world == null:
		_mesh_node.visible = false
		return
	var space := world.direct_space_state
	if space == null:
		_mesh_node.visible = false
		return

	var origin := host.global_position + Vector3(0.0, 0.45, 0.0)
	var target := host.global_position + Vector3(0.0, -max_ray_height, 0.0)
	var q := PhysicsRayQueryParameters3D.create(origin, target, 1)
	if host is CollisionObject3D:
		q.exclude = [(host as CollisionObject3D).get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		_mesh_node.visible = false
		return

	var hit_p: Vector3 = hit["position"]
	var n: Vector3 = (hit["normal"] as Vector3).normalized()
	if n.y < 0.35:
		_mesh_node.visible = false
		return

	var h_above := maxf(0.0, host.global_position.y - hit_p.y)
	var t := clampf(h_above / maxf(0.5, max_ray_height), 0.0, 1.0)
	var sc := lerpf(1.0, 0.42, t)
	if _mat:
		_mat.albedo_color.a = lerpf(0.62, 0.16, t)

	# Orthonormal basis with QuadMesh local +Z pointing along floor normal n!
	var ref_up := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.92 else Vector3.FORWARD
	var right_x := ref_up.cross(n).normalized()
	var up_y := n.cross(right_x).normalized()
	var basis := Basis(right_x * sc, up_y * sc, n)

	_mesh_node.visible = true
	_mesh_node.global_transform = Transform3D(basis, hit_p + n * 0.022)


static func _get_disc_texture() -> ImageTexture:
	if _cached_disc_tex != null:
		return _cached_disc_tex
	# Crisp 16x16 Nearest clean stepped PS1 blob shadow disc (solid core + smooth stepped outer rim, zero dither!)
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		for x in range(16):
			var dx := (float(x) - 7.5) / 7.5
			var dy := (float(y) - 7.5) / 7.5
			var r := sqrt(dx * dx + dy * dy)
			if r <= 0.62:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 1.0))
			elif r <= 0.96:
				var falloff := 1.0 - ((r - 0.62) / 0.34)
				var a := clampf(floor(falloff * 4.0 + 0.5) / 4.0, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * 0.85))
			else:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	_cached_disc_tex = ImageTexture.create_from_image(img)
	return _cached_disc_tex
