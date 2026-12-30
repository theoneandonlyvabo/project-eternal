class_name PsxInteractOutline
extends RefCounted

# Applies or removes a glowing breathing PSX outline (via material_overlay) on all MeshInstance3Ds
# of an interactable prop (pickups, lore notes/books, keys, treasure chests — NOT doors or NPCs!).

const OUTLINE_SHADER: Shader = preload("res://assets/shaders/psx_interact_outline.gdshader")
static var _mat_cache: Dictionary = {}


static func get_outline_material(col: Color, width: float = 0.022, speed: float = 2.4) -> ShaderMaterial:
	var key := "%d_%d_%d_%d_%d" % [
		int(round(col.r * 100.0)),
		int(round(col.g * 100.0)),
		int(round(col.b * 100.0)),
		int(round(width * 1000.0)),
		int(round(speed * 10.0)),
	]
	if _mat_cache.has(key):
		return _mat_cache[key] as ShaderMaterial
	var sm := ShaderMaterial.new()
	sm.shader = OUTLINE_SHADER
	sm.set_shader_parameter("outline_color", col)
	sm.set_shader_parameter("outline_width", width)
	sm.set_shader_parameter("breath_speed", speed)
	_mat_cache[key] = sm
	return sm


static func apply_to_tree(root_node: Node, col: Color = Color(1.0, 0.90, 0.56, 1.0), width: float = 0.022, speed: float = 2.4) -> void:
	if root_node == null:
		return
	var mat := get_outline_material(col, width, speed)
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if not mi.name.contains("Shadow") and not mi.name.contains("LightShaft") and not mi.name.contains("Mist"):
				mi.material_overlay = mat
		for ch in cur.get_children():
			stack.append(ch)


static func clear_from_tree(root_node: Node) -> void:
	if root_node == null:
		return
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			(cur as MeshInstance3D).material_overlay = null
		for ch in cur.get_children():
			stack.append(ch)
