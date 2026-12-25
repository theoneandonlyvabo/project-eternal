@tool
extends Node3D

signal weapon_picked_up(weapon_id: String, actor: Node3D)

const SWORD_BUILDER := preload("res://scripts/weapons/dragonslayer_builder.gd")

@export var weapon_id: String = "dragonslayer"
@export var weapon_display_name: String = "Dragonslayer Greatsword"
@export var interact_range: float = 2.8

var _collected: bool = false
var _sword_holder: Node3D = null
var _glint_light: OmniLight3D = null
var _collider: StaticBody3D = null


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		add_to_group("minimap_loot")
	_build_planted_sword()


func _build_planted_sword() -> void:
	var old := get_node_or_null("_PlantedVisual")
	if old:
		remove_child(old)
		old.queue_free()

	var root := Node3D.new()
	root.name = "_PlantedVisual"
	add_child(root)

	# Cracked impact stone mound around the blade embedded in the earth
	var rubble_mat := StandardMaterial3D.new()
	rubble_mat.albedo_color = Color(0.30, 0.32, 0.34)
	rubble_mat.roughness = 0.94
	var stones := [
		{"p": Vector3(0.24, 0.08, 0.14), "s": Vector3(0.32, 0.16, 0.26), "r": Vector3(0.18, 0.4, -0.22)},
		{"p": Vector3(-0.26, 0.09, 0.10), "s": Vector3(0.34, 0.18, 0.24), "r": Vector3(-0.15, 1.1, 0.25)},
		{"p": Vector3(0.06, 0.07, -0.24), "s": Vector3(0.36, 0.15, 0.22), "r": Vector3(0.22, -0.6, 0.12)},
		{"p": Vector3(-0.14, 0.06, -0.20), "s": Vector3(0.24, 0.12, 0.22), "r": Vector3(-0.20, 0.8, -0.14)},
	]
	for st in stones:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = st["s"]
		mi.mesh = bm
		mi.material_override = rubble_mat
		mi.position = st["p"]
		mi.rotation = st["r"]
		root.add_child(mi)

	# Planted Dragonslayer Greatsword: tip buried ~0.34m into the ground, dramatic 10-deg lean!
	_sword_holder = Node3D.new()
	_sword_holder.name = "SwordHolder"
	# Sword tip is at local +2.04, handle grip at 0.0, pommel at -0.44 -> flipping PI puts tip at y = -0.34!
	_sword_holder.position = Vector3(0.0, 1.70, 0.0)
	_sword_holder.rotation = Vector3(PI + 0.16, 0.35, 0.07)
	root.add_child(_sword_holder)
	_sword_holder.add_child(SWORD_BUILDER.build_sword_node())

	# Subtle steel-blue/amber glint light so the planted blade stands out cleanly
	_glint_light = OmniLight3D.new()
	_glint_light.position = Vector3(0.0, 0.85, 0.25)
	_glint_light.light_color = Color(0.82, 0.90, 1.0)
	_glint_light.light_energy = 0.85
	_glint_light.omni_range = 3.8
	root.add_child(_glint_light)

	_collider = StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.45, 1.8, 0.45)
	col.shape = box
	col.position.y = 0.9
	_collider.add_child(col)
	root.add_child(_collider)


func can_interact(_actor: Node3D) -> bool:
	return not _collected


func get_interact_prompt() -> String:
	return "Pick Up " + weapon_display_name


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 1.0, 0.0)


func interact(actor: Node3D) -> void:
	if _collected:
		return
	_collected = true
	if _sword_holder:
		_sword_holder.visible = false
	if _glint_light:
		_glint_light.visible = false
	if _collider:
		_collider.set_collision_layer_value(1, false)
	if actor and actor.has_method("grant_weapon"):
		actor.grant_weapon(weapon_id, weapon_display_name)
	elif actor and actor.has_method("equip_weapon"):
		actor.equip_weapon(weapon_id)
	weapon_picked_up.emit(weapon_id, actor)
