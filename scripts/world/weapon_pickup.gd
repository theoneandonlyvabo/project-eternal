@tool
extends Node3D

signal weapon_picked_up(weapon_id: String, actor: Node3D)

const WEAPON_MESH_BUILDER := preload("res://scripts/weapons/weapon_mesh_builder.gd")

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

	var is_colossal := weapon_id == "dragonslayer"
	var is_stick := weapon_id == "starter_stick"
	var is_ancient := weapon_id == "ancient_steel_sword"
	var mound_scale := 1.0 if is_colossal else 0.68

	# Starter stick lies naturally flat on the earth beside fallen wood (NEVER jammed upright in a stone!)
	if not is_stick:
		var rubble_mat := StandardMaterial3D.new()
		rubble_mat.albedo_color = Color(0.30, 0.32, 0.34)
		rubble_mat.roughness = 0.94
		var stones := [
			{"p": Vector3(0.24, 0.08, 0.14) * mound_scale, "s": Vector3(0.32, 0.16, 0.26) * mound_scale, "r": Vector3(0.18, 0.4, -0.22)},
			{"p": Vector3(-0.26, 0.09, 0.10) * mound_scale, "s": Vector3(0.34, 0.18, 0.24) * mound_scale, "r": Vector3(-0.15, 1.1, 0.25)},
			{"p": Vector3(0.06, 0.07, -0.24) * mound_scale, "s": Vector3(0.36, 0.15, 0.22) * mound_scale, "r": Vector3(0.22, -0.6, 0.12)},
			{"p": Vector3(-0.14, 0.06, -0.20) * mound_scale, "s": Vector3(0.24, 0.12, 0.22) * mound_scale, "r": Vector3(-0.20, 0.8, -0.14)},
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

	_sword_holder = Node3D.new()
	_sword_holder.name = "SwordHolder"
	if is_stick:
		# Lying flat & obvious on the dirt path right outside the Awakening Shrine doorway!
		_sword_holder.position = Vector3(-0.34, 0.07, 0.08)
		_sword_holder.rotation = Vector3(0.06, 0.45, -PI * 0.48)
		_sword_holder.scale = Vector3(1.18, 1.18, 1.18)
	elif is_colossal:
		_sword_holder.position = Vector3(0.0, 1.70, 0.0)
		_sword_holder.rotation = Vector3(PI + 0.16, 0.35, 0.07)
	else:
		_sword_holder.position = Vector3(0.0, 0.84 if is_ancient else 0.78, 0.0)
		_sword_holder.rotation = Vector3(PI + 0.12, -0.28, -0.05)
	root.add_child(_sword_holder)
	_sword_holder.add_child(WEAPON_MESH_BUILDER.build_weapon_node(weapon_id))

	# Subtle glint light so pickup stands out cleanly on the ground
	_glint_light = OmniLight3D.new()
	_glint_light.position = Vector3(0.0, 0.48 if is_stick else (0.85 if is_colossal else 0.58), 0.18)
	_glint_light.light_color = Color(0.96, 0.90, 0.62) if is_stick else (Color(0.76, 0.96, 1.0) if is_ancient else (Color(0.82, 0.90, 1.0) if is_colossal else Color(0.92, 0.88, 0.72)))
	_glint_light.light_energy = 1.45 if is_stick else (1.15 if is_ancient else (0.85 if is_colossal else 0.72))
	_glint_light.omni_range = 4.2 if (is_ancient or is_stick) else (3.8 if is_colossal else 3.2)
	_glint_light.shadow_enabled = false
	root.add_child(_glint_light)

	_collider = StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var col_h := 0.22 if is_stick else (1.80 if is_colossal else 1.05)
	box.size = Vector3(0.95 if is_stick else (0.45 if is_colossal else 0.32), col_h, 0.38 if is_stick else (0.45 if is_colossal else 0.32))
	col.shape = box
	col.position.y = col_h * 0.5
	_collider.add_child(col)
	root.add_child(_collider)


func can_interact(_actor: Node3D) -> bool:
	return not _collected


func get_interact_prompt() -> String:
	return "Pick Up " + weapon_display_name


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.85 if weapon_id == "broadsword" else 1.0, 0.0)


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
