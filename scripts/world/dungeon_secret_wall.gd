class_name DungeonSecretWall
extends StaticBody3D

# Hidden wall pull-chain sliding open a secret masonry slab (Spellzog Ref 2 'S' Secret Door
# + Dungeons - Revisited hidden reliquary alcoves). Placed subtly behind a pillar/corner.

signal secret_opened(actor: Node3D)

@export var interact_range: float = 2.6
@export var slide_offset: Vector3 = Vector3(0.0, 0.0, -4.4)
@export var reveal_banner: String = "A HIDDEN MASONRY PASSAGE GRINDS OPEN"

var is_open: bool = false
var linked_wall: Node3D = null
var _wall_closed_pos: Vector3 = Vector3.ZERO
var _chain_mesh: MeshInstance3D = null


func build_switch_visuals(iron_mat: Material) -> void:
	var plate := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.32, 0.42, 0.18)
	plate.mesh = pm
	plate.material_override = iron_mat
	plate.position = Vector3(0.0, 1.55, 0.0)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plate)

	var chain := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.10, 0.95, 0.10)
	chain.mesh = cm
	chain.material_override = iron_mat
	chain.position = Vector3(0.0, 1.05, 0.08)
	chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(chain)
	_chain_mesh = chain

	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(0.45, 1.5, 0.45)
	col.shape = cs
	col.position = Vector3(0.0, 1.1, 0.0)
	add_child(col)


func link_wall(wall_node: Node3D) -> void:
	linked_wall = wall_node
	if linked_wall != null:
		_wall_closed_pos = linked_wall.position


func _ready() -> void:
	add_to_group("interactable")


func can_interact(_actor: Node3D) -> bool:
	return not is_open


func get_interact_prompt() -> String:
	return "Pull Hidden Iron Chain" if not is_open else ""


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.25, 0.0)


func interact(actor: Node3D) -> void:
	if is_open:
		return
	is_open = true
	if _chain_mesh != null:
		_chain_mesh.position.y -= 0.28
	if actor != null and actor.has_signal("banner_requested"):
		actor.banner_requested.emit(reveal_banner, Color(0.84, 0.94, 0.62), 95)
	secret_opened.emit(actor)


func _physics_process(delta: float) -> void:
	if is_open and linked_wall != null and is_instance_valid(linked_wall):
		var target := _wall_closed_pos + slide_offset
		linked_wall.position = linked_wall.position.move_toward(target, 2.2 * delta)
