@tool
extends Node3D
class_name ModularPickupPedestal

# Reusable glowing floating crystal pickup on a stone pedestal (items, gear, Withershards, Coins).

const PICKUP_SCRIPT: Script = preload("res://scripts/world/pickup_item.gd")

@export var item_name: String = "Wither Shard (+50)"
@export var item_id: String = ""
@export var grant_amount: int = 1
@export var grant_withershards: int = 50
@export var grant_coins: int = 0
@export var respawn_ticks: int = 180
@export var glow_color: Color = Color(0.35, 0.95, 0.82):
	set(v):
		glow_color = v
		_rebuild()
@export var show_pedestal: bool = true:
	set(v):
		show_pedestal = v
		_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	var old := get_node_or_null("_PickupAssembly")
	if old:
		remove_child(old)
		old.queue_free()

	var root := Node3D.new()
	root.name = "_PickupAssembly"
	add_child(root)

	var base_y := 0.0
	if show_pedestal:
		base_y = 0.28
		var ped := StaticBody3D.new()
		ped.position = Vector3(0.0, 0.14, 0.0)
		root.add_child(ped)
		var pmi := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		pbm.size = Vector3(0.75, 0.28, 0.75)
		pmi.mesh = pbm
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.24, 0.27, 0.29)
		pmat.roughness = 0.92
		pmi.material_override = pmat
		ped.add_child(pmi)
		var pcol := CollisionShape3D.new()
		var pbs := BoxShape3D.new()
		pbs.size = pbm.size
		pcol.shape = pbs
		ped.add_child(pcol)

	var item := Node3D.new()
	item.name = "PickupInteractable"
	item.position = Vector3(0.0, base_y, 0.0)
	if not Engine.is_editor_hint():
		item.set_script(PICKUP_SCRIPT)
		item.set("item_name", item_name)
		item.set("item_id", item_id)
		item.set("grant_amount", grant_amount)
		item.set("grant_withershards", grant_withershards)
		item.set("grant_coins", grant_coins)
		item.set("respawn_ticks", respawn_ticks)
	root.add_child(item)

	var vis := Node3D.new()
	vis.name = "Visual"
	vis.position.y = 0.55
	item.add_child(vis)

	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.26, 0.36, 0.26)
	mi.mesh = pm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = glow_color
	gmat.emission_enabled = true
	gmat.emission = glow_color * 0.88
	gmat.emission_energy_multiplier = 2.2
	gmat.roughness = 0.30
	mi.material_override = gmat
	vis.add_child(mi)
