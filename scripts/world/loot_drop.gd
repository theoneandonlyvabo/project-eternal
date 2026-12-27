extends Node3D
class_name LootDrop

# Physical 3D PSX world loot drop spawned when mobs, enemies, bosses, or NPCs die.
# Pops outward in a deterministic 30 TPS arc, grounds flush on terrain/floors, displays a
# crisp nearby floating label ("Hound Meat ×3"), shows on MinimapWidget, and collects via [E / Y].

signal picked_up(item_id: String, amount: int, actor: Node3D)

const MAX_ACTIVE_DROPS: int = 80

@export var item_id: String = ""
@export var item_name: String = "Loot"
@export var amount: int = 1
@export var grant_withershards: int = 0
@export var grant_coins: int = 0
@export var drop_visual_kind: String = "material" # meat, leather, essence, bone, iron, cloth, coin, consumable, gear, scroll
@export var glow_color: Color = Color(0.92, 0.80, 0.42)
@export var interact_range: float = 2.75
@export var auto_equip_gear: bool = false

var _collected: bool = false
var _tick: int = 0
var _visual: Node3D = null
var _label: Label3D = null
var _player_ref: Node3D = null

# Spawn pop arc (30 TPS)
var _arc_active: bool = false
var _arc_tick: int = 0
var _arc_total_ticks: int = 12
var _arc_start: Vector3 = Vector3.ZERO
var _arc_end: Vector3 = Vector3.ZERO
var _arc_peak_h: float = 0.72


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("minimap_loot")
	add_to_group("world_loot_drops")
	_enforce_global_drop_cap()
	_build_visual()


func _enforce_global_drop_cap() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var drops := tree.get_nodes_in_group("world_loot_drops")
	if drops.size() <= MAX_ACTIVE_DROPS:
		return
	var excess := drops.size() - MAX_ACTIVE_DROPS
	for i in range(excess):
		var old := drops[i]
		if old != self and is_instance_valid(old):
			old.queue_free()


func setup_arc(start_pos: Vector3, land_pos: Vector3, peak_height: float = 0.72, arc_ticks: int = 12) -> void:
	_arc_start = start_pos
	_arc_end = land_pos
	_arc_peak_h = peak_height
	_arc_total_ticks = maxi(1, arc_ticks)
	_arc_tick = 0
	_arc_active = true
	global_position = start_pos


func get_display_label() -> String:
	if not item_id.is_empty():
		return "%s ×%d" % [item_name, amount] if amount > 1 else item_name
	if grant_withershards > 0 and grant_coins > 0:
		return "%d Shards · %d Coins" % [grant_withershards, grant_coins]
	if grant_withershards > 0:
		return "%d Withershards" % grant_withershards
	if grant_coins > 0:
		return "%d Coins" % grant_coins
	return item_name


func can_interact(_actor: Node3D) -> bool:
	return not _collected


func get_interact_prompt() -> String:
	return "Pick Up " + get_display_label()


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.42, 0.0)


func interact(actor: Node3D) -> void:
	if _collected:
		return
	_collected = true
	remove_from_group("interactable")
	remove_from_group("minimap_loot")
	remove_from_group("world_loot_drops")
	if _visual:
		_visual.visible = false
	if _label:
		_label.visible = false

	if actor:
		if not item_id.is_empty() and actor.has_method("grant_item"):
			actor.grant_item(item_id, amount, auto_equip_gear)
		if (grant_withershards > 0 or grant_coins > 0) and actor.has_method("grant_currency"):
			var msg := ""
			if grant_withershards > 0 and grant_coins > 0:
				msg = "+%d WITHERSHARDS  ·  +%d COINS" % [grant_withershards, grant_coins]
			elif grant_withershards > 0:
				msg = "+%d WITHERSHARDS" % grant_withershards
			else:
				msg = "+%d COINS" % grant_coins
			actor.grant_currency(grant_withershards, grant_coins, msg)

	picked_up.emit(item_id, amount, actor)
	queue_free()


func _build_visual() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	_visual.position = Vector3(0.0, 0.34, 0.0)
	add_child(_visual)

	var main_mat := StandardMaterial3D.new()
	main_mat.albedo_color = glow_color
	main_mat.roughness = 0.65
	main_mat.emission_enabled = true
	main_mat.emission = glow_color * 0.72
	main_mat.emission_energy_multiplier = 1.65 if (drop_visual_kind == "essence" or drop_visual_kind == "gear" or drop_visual_kind == "scroll") else 0.78

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = glow_color.lightened(0.28)
	accent_mat.roughness = 0.55

	match drop_visual_kind:
		"meat":
			# Chunky carved cut of meat with pale marrow bone sticking through
			var slab := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.30, 0.14, 0.22)
			slab.mesh = bm
			slab.material_override = main_mat
			_visual.add_child(slab)
			var bone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.035
			cm.bottom_radius = 0.035
			cm.height = 0.34
			cm.radial_segments = 6
			bone.mesh = cm
			bone.rotation.z = PI * 0.5
			var bmat := StandardMaterial3D.new()
			bmat.albedo_color = Color(0.90, 0.86, 0.78)
			bone.material_override = bmat
			_visual.add_child(bone)
		"leather", "cloth":
			# Rolled hide / cloth bundle bound with strap
			var roll := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.11
			cm.bottom_radius = 0.11
			cm.height = 0.34
			cm.radial_segments = 7
			roll.mesh = cm
			roll.rotation.z = PI * 0.5
			roll.material_override = main_mat
			_visual.add_child(roll)
		"essence":
			# Luminous faceted Withershard / spectral essence crystal + vertical glint
			var spire := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.24, 0.40, 0.24)
			spire.mesh = pm
			main_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			spire.material_override = main_mat
			_visual.add_child(spire)
			var light := OmniLight3D.new()
			light.light_color = glow_color
			light.light_energy = 1.4
			light.omni_range = 3.2
			light.shadow_enabled = false
			_visual.add_child(light)
		"bone":
			var shaft := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.045
			cm.bottom_radius = 0.055
			cm.height = 0.38
			cm.radial_segments = 6
			shaft.mesh = cm
			shaft.rotation = Vector3(0.3, 0.0, 0.85)
			shaft.material_override = main_mat
			_visual.add_child(shaft)
		"iron":
			# Forged ingot / tempered steel plate shard
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.32, 0.12, 0.18)
			bar.mesh = bm
			bar.material_override = main_mat
			_visual.add_child(bar)
		"coin":
			# Stitched leather & gold coin pouch
			var pouch := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.15
			sm.height = 0.26
			sm.radial_segments = 7
			sm.rings = 4
			pouch.mesh = sm
			pouch.material_override = main_mat
			_visual.add_child(pouch)
		"consumable":
			# Compact alchemical vial / ration parcel
			var flask := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.06
			cm.bottom_radius = 0.12
			cm.height = 0.28
			cm.radial_segments = 7
			flask.mesh = cm
			flask.material_override = main_mat
			_visual.add_child(flask)
		"scroll":
			# Glowing arcane parchment scroll
			var scr := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.075
			cm.bottom_radius = 0.075
			cm.height = 0.36
			cm.radial_segments = 7
			scr.mesh = cm
			scr.rotation = Vector3(0.25, 0.0, 0.6)
			scr.material_override = main_mat
			_visual.add_child(scr)
		_:
			# Default faceted glowing loot prism (gear / relics / rare drops)
			var prism := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.26, 0.36, 0.26)
			prism.mesh = pm
			prism.material_override = main_mat
			_visual.add_child(prism)

	# Subtle ground glint ring so drops are immediately readable on grass/stone under PSX shading
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.20
	tm.outer_radius = 0.25
	tm.rings = 10
	tm.ring_segments = 4
	ring.mesh = tm
	ring.position = Vector3(0.0, 0.05, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(glow_color.r, glow_color.g, glow_color.b, 0.58)
	ring.material_override = rmat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

	# Crisp floating world-space loot tag visible when player is nearby
	_label = Label3D.new()
	_label.position = Vector3(0.0, 0.84, 0.0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 22
	_label.outline_size = 7
	_label.modulate = glow_color.lightened(0.45)
	_label.text = get_display_label()
	_label.visible = true
	add_child(_label)


func _physics_process(_delta: float) -> void:
	if _collected:
		return
	_tick += 1

	if _arc_active:
		_arc_tick += 1
		var u := clampf(float(_arc_tick) / float(_arc_total_ticks), 0.0, 1.0)
		var pos := _arc_start.lerp(_arc_end, u)
		pos.y = lerpf(_arc_start.y, _arc_end.y, u) + sin(u * PI) * _arc_peak_h
		global_position = pos
		if _arc_tick >= _arc_total_ticks:
			global_position = _arc_end
			_arc_active = false

	if _visual:
		var t := float(_tick) / 30.0
		_visual.position.y = 0.34 + sin(t * 3.1) * 0.065
		_visual.rotation.y = fmod(t * 1.65, TAU)

	if _label:
		if _player_ref == null or not is_instance_valid(_player_ref):
			_player_ref = get_tree().root.find_child("Player", true, false) as Node3D
		if _player_ref != null:
			var d := global_position.distance_to(_player_ref.global_position)
			_label.visible = d <= 8.5
