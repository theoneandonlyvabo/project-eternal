@tool
extends Node3D
class_name UniversalItemPickup

# Single Unified @tool ItemPickup Node (inspired by God's Tears ItemPickup, 04:38-05:11).
# Replaces creating bespoke .tscn pickup scenes for every weapon/key/spellbook/relic/consumable:
#   - Pick item_preset (or custom item_id) in the Inspector -> auto-swaps real 3D PSX mesh live in editor!
#   - Automatically computes merged visual AABB and generates/resizes its Area3D interaction volume & prompt height.
#   - Grounded mode rests weapons/books naturally on floors/tables (never stuck vertically in stone!).
#   - Optional WorldStateBank state_key persists collected state across scene reloads.

signal picked_up(item_id: String, item_name: String, actor: Node3D)

const WeaponMeshBuilder := preload("res://scripts/weapons/weapon_mesh_builder.gd")
const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")

const WEAPON_IDS := [
	"starter_stick", "rusted_broadsword", "ancient_steel_sword", "broadsword",
	"dragonslayer", "iron_dagger", "curved_falchion", "duelist_saber",
	"needle_rapier", "knight_longsword", "ashen_katana", "iron_mace",
	"greataxe", "crater_wand", "elder_staff", "shepherd_crook",
]

@export_enum(
	"custom",
	"starter_stick", "rusted_broadsword", "ancient_steel_sword", "broadsword",
	"dragonslayer", "iron_dagger", "curved_falchion", "duelist_saber",
	"needle_rapier", "knight_longsword", "ashen_katana", "iron_mace",
	"greataxe", "crater_wand", "elder_staff", "shepherd_crook",
	"spellbook_conjure_light", "spellbook_wither_lantern", "spellbook_fireball",
	"sanctum_key", "graveyard_key", "golem_heart", "crimson_vial", "arcane_draught", "lucid_shard",
	"iron_relic", "wyrm_talisman", "wither_shard_cluster", "coin_pouch"
) var item_preset: String = "rusted_broadsword":
	set(v):
		item_preset = v
		_rebuild_visual_and_bounds()

@export var custom_item_id: String = "":
	set(v):
		custom_item_id = v
		if item_preset == "custom":
			_rebuild_visual_and_bounds()

@export var display_name_override: String = ""
@export var state_key: String = "" # Optional WorldStateBank key to keep picked-up items gone across reloads
@export var grant_amount: int = 1
@export var grant_withershards: int = 0
@export var grant_coins: int = 0
@export var grant_spell_id: String = "" # Optional spell id learned directly on pickup (e.g. "fireball")
@export var grounded_rest: bool = true:
	set(v):
		grounded_rest = v
		_rebuild_visual_and_bounds()
@export var show_glint_beacon: bool = true:
	set(v):
		show_glint_beacon = v
		_rebuild_visual_and_bounds()
@export var interact_range: float = 2.5

var is_collected: bool = false
var computed_aabb: AABB = AABB(Vector3(-0.3, 0.0, -0.3), Vector3(0.6, 0.6, 0.6))
var _visual_root: Node3D = null
var _area_3d: Area3D = null
var _beacon_mesh: MeshInstance3D = null
var _tick: int = 0


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("interactable")
		add_to_group("minimap_loot")
	_rebuild_visual_and_bounds()
	if not Engine.is_editor_hint() and not state_key.is_empty() and WorldStateBankRef.is_object_activated(state_key):
		is_collected = true
		visible = false


func get_effective_item_id() -> String:
	if item_preset != "custom":
		return item_preset
	return custom_item_id


func get_effective_display_name() -> String:
	if not display_name_override.is_empty():
		return display_name_override
	var eff := get_effective_item_id()
	if eff.is_empty():
		return "Mysterious Item"
	return eff.replace("_", " ").capitalize()


func _rebuild_visual_and_bounds() -> void:
	if not is_inside_tree():
		return
	var old := get_node_or_null("_UniversalPickupAssembly")
	if old:
		remove_child(old)
		old.queue_free()

	var assembly := Node3D.new()
	assembly.name = "_UniversalPickupAssembly"
	add_child(assembly)

	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	assembly.add_child(_visual_root)

	var eff_id := get_effective_item_id()
	var item_node := _build_mesh_for_item(eff_id)
	_visual_root.add_child(item_node)

	# Rest naturally on ground/table for grounded items (never stuck vertically in stone!)
	if grounded_rest and eff_id in WEAPON_IDS:
		item_node.rotation_degrees = Vector3(90.0, 22.0, 0.0)
		item_node.position = Vector3(0.0, 0.08, 0.0)
	elif not grounded_rest:
		item_node.position = Vector3(0.0, 0.55, 0.0)

	# Compute exact merged AABB across all child MeshInstance3D nodes
	computed_aabb = _compute_visual_aabb(_visual_root)
	var aabb_size := computed_aabb.size.max(Vector3(0.45, 0.35, 0.45))
	var aabb_center := computed_aabb.get_center()

	# Auto-generated Area3D interaction volume tightly fitted to the item mesh!
	_area_3d = Area3D.new()
	_area_3d.name = "AutoInteractBounds"
	_area_3d.monitoring = false
	_area_3d.monitorable = true
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = aabb_size + Vector3(0.30, 0.25, 0.30)
	col.shape = box
	col.position = aabb_center
	_area_3d.add_child(col)
	assembly.add_child(_area_3d)

	# Grounded contact shadow disc (Coding Quests "Why is this tree floating?" — roots items on bright grass!)
	if grounded_rest:
		var sh_mi := MeshInstance3D.new()
		sh_mi.name = "GroundContactShadow"
		var sh_cyl := CylinderMesh.new()
		var sh_r := clampf(maxf(aabb_size.x, aabb_size.z) * 0.42, 0.22, 0.62)
		sh_cyl.top_radius = sh_r
		sh_cyl.bottom_radius = sh_r * 1.08
		sh_cyl.height = 0.02
		sh_cyl.radial_segments = 6
		sh_cyl.rings = 0
		sh_mi.mesh = sh_cyl
		var sh_mat := StandardMaterial3D.new()
		sh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sh_mat.albedo_color = Color(0.11, 0.13, 0.10)
		sh_mi.material_override = sh_mat
		sh_mi.position = Vector3(aabb_center.x, 0.015, aabb_center.z)
		sh_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		assembly.add_child(sh_mi)

	if show_glint_beacon:
		_beacon_mesh = MeshInstance3D.new()
		_beacon_mesh.name = "PsxGlintBeacon"
		var pm := PrismMesh.new()
		pm.size = Vector3(0.14, 0.22, 0.14)
		_beacon_mesh.mesh = pm
		var gmat := StandardMaterial3D.new()
		var b_col := _get_beacon_color(eff_id)
		gmat.albedo_color = b_col
		gmat.emission_enabled = true
		gmat.emission = b_col
		gmat.emission_energy_multiplier = 2.4
		gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_beacon_mesh.material_override = gmat
		_beacon_mesh.position = Vector3(aabb_center.x, aabb_center.y + aabb_size.y * 0.5 + 0.26, aabb_center.z)
		_beacon_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		assembly.add_child(_beacon_mesh)
	else:
		_beacon_mesh = null


static func build_prop_mesh_for_id(eff_id: String) -> Node3D:
	if eff_id in WEAPON_IDS:
		return WeaponMeshBuilder.build_weapon_node(eff_id)
	var root := Node3D.new()
	root.name = "ItemProp_" + eff_id
	if eff_id.begins_with("spellbook") or "book" in eff_id or "tome" in eff_id:
		var cover := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.28, 0.07, 0.36)
		cover.mesh = bm
		var cover_col := Color(0.16, 0.34, 0.26) if "light" in eff_id or "lantern" in eff_id else Color(0.46, 0.16, 0.14)
		cover.material_override = PsxTexturePalette.make_psx_material(cover_col, "tunic_cloth", 0.5)
		cover.position.y = 0.035
		root.add_child(cover)
		var pages := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.25, 0.052, 0.33)
		pages.mesh = pm
		pages.material_override = PsxTexturePalette.make_psx_material(Color(0.84, 0.78, 0.64), "clay", 0.4)
		pages.position = Vector3(0.015, 0.036, 0.0)
		root.add_child(pages)
		var sigil := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.10, 0.012, 0.10)
		sigil.mesh = sm
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.albedo_color = Color(0.44, 0.98, 0.72) if "light" in eff_id or "lantern" in eff_id else Color(1.0, 0.52, 0.22)
		sigil.material_override = smat
		sigil.position = Vector3(0.0, 0.074, 0.0)
		root.add_child(sigil)
	elif "key" in eff_id:
		var mat := PsxTexturePalette.make_psx_material(Color(0.76, 0.64, 0.34), "psx_riveted_iron", 0.45)
		var bow := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.075
		bm.bottom_radius = 0.075
		bm.height = 0.028
		bm.radial_segments = 8
		bow.mesh = bm
		bow.material_override = mat
		bow.position = Vector3(0.0, 0.03, -0.10)
		root.add_child(bow)
		var shaft := MeshInstance3D.new()
		var shm := BoxMesh.new()
		shm.size = Vector3(0.032, 0.025, 0.24)
		shaft.mesh = shm
		shaft.material_override = mat
		shaft.position = Vector3(0.0, 0.03, 0.06)
		root.add_child(shaft)
		var bit := MeshInstance3D.new()
		var btm := BoxMesh.new()
		btm.size = Vector3(0.075, 0.025, 0.055)
		bit.mesh = btm
		bit.material_override = mat
		bit.position = Vector3(0.04, 0.03, 0.14)
		root.add_child(bit)
	elif "lantern" in eff_id:
		var iron := PsxTexturePalette.make_psx_material(Color(0.24, 0.26, 0.28), "psx_riveted_iron", 0.50)
		var body := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.09
		bm.bottom_radius = 0.10
		bm.height = 0.24
		bm.radial_segments = 6
		body.mesh = bm
		body.material_override = iron
		body.position.y = 0.14
		root.add_child(body)
		var core := MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = 0.065
		cm.height = 0.13
		cm.radial_segments = 6
		cm.rings = 3
		core.mesh = cm
		var cmat := StandardMaterial3D.new()
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmat.albedo_color = Color(0.36, 0.98, 0.64)
		core.material_override = cmat
		core.position.y = 0.14
		root.add_child(core)
	elif "vial" in eff_id or "draught" in eff_id:
		var bottle := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.045
		cm.bottom_radius = 0.075
		cm.height = 0.19
		cm.radial_segments = 8
		bottle.mesh = cm
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.albedo_color = Color(0.84, 0.14, 0.18) if "crimson" in eff_id else Color(0.24, 0.46, 0.94)
		bottle.material_override = fmat
		bottle.position.y = 0.095
		root.add_child(bottle)
	elif "coin" in eff_id:
		var pouch := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.18
		sm.radial_segments = 7
		sm.rings = 4
		pouch.mesh = sm
		pouch.material_override = PsxTexturePalette.make_psx_material(Color(0.58, 0.44, 0.24), "tunic_cloth", 0.5)
		pouch.position.y = 0.09
		root.add_child(pouch)
	else:
		# Glowing Withershard / Golem Heart / Relic crystal prism
		var crys := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.24, 0.34, 0.24)
		crys.mesh = pm
		var cmat := StandardMaterial3D.new()
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmat.albedo_color = Color(0.34, 0.96, 0.66) if ("shard" in eff_id or "heart" in eff_id) else Color(0.92, 0.78, 0.36)
		crys.material_override = cmat
		crys.position.y = 0.17
		root.add_child(crys)
	return root


func _build_mesh_for_item(eff_id: String) -> Node3D:
	return build_prop_mesh_for_id(eff_id)


func _get_beacon_color(eff_id: String) -> Color:
	if "spellbook" in eff_id or "fireball" in eff_id:
		return Color(1.0, 0.58, 0.24) if "fireball" in eff_id else Color(0.42, 0.98, 0.72)
	if "key" in eff_id or "coin" in eff_id or "relic" in eff_id or "talisman" in eff_id:
		return Color(0.96, 0.82, 0.36)
	if eff_id in WEAPON_IDS:
		return Color(0.82, 0.90, 1.0)
	return Color(0.38, 0.98, 0.72)


func _compute_visual_aabb(root: Node3D) -> AABB:
	var has_any := false
	var merged := AABB()
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var local_aabb := mi.mesh.get_aabb()
		# Transform 8 corners into root local space
		var xform := _relative_transform(mi, root)
		for cx in [local_aabb.position.x, local_aabb.end.x]:
			for cy in [local_aabb.position.y, local_aabb.end.y]:
				for cz in [local_aabb.position.z, local_aabb.end.z]:
					var p := xform * Vector3(cx, cy, cz)
					if not has_any:
						merged = AABB(p, Vector3.ZERO)
						has_any = true
					else:
						merged = merged.expand(p)
	if not has_any:
		return AABB(Vector3(-0.25, 0.0, -0.25), Vector3(0.5, 0.5, 0.5))
	return merged


func _relative_transform(node: Node3D, ancestor: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


func can_interact(_actor: Node3D) -> bool:
	return not is_collected


func get_interact_prompt() -> String:
	return "Pick Up " + get_effective_display_name()


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return to_global(computed_aabb.get_center() + Vector3(0.0, 0.25, 0.0))


func interact(actor: Node3D) -> void:
	if is_collected:
		return
	is_collected = true
	visible = false
	if not state_key.is_empty():
		WorldStateBankRef.set_object_state(state_key, true)

	var eff_id := get_effective_item_id()
	var eff_name := get_effective_display_name()
	if actor != null:
		if not grant_spell_id.is_empty():
			var inv: Variant = actor.get("inventory")
			if inv != null and inv.has_method("learn_spell"):
				inv.learn_spell(grant_spell_id)
		elif not eff_id.is_empty() and eff_id != "wither_shard_cluster" and eff_id != "coin_pouch":
			if actor.has_method("grant_item"):
				actor.grant_item(eff_id, grant_amount, true)
		if (grant_withershards > 0 or grant_coins > 0) and actor.has_method("grant_currency"):
			var msg := "+%d WITHERSHARDS" % grant_withershards if grant_coins <= 0 else (
				"+%d COINS" % grant_coins if grant_withershards <= 0 else "+%d WITHERSHARDS  ·  +%d COINS" % [grant_withershards, grant_coins]
			)
			actor.grant_currency(grant_withershards, grant_coins, msg)
	picked_up.emit(eff_id, eff_name, actor)


func set_stream_culled(culled: bool) -> void:
	if is_collected:
		return
	if _visual_root != null and is_instance_valid(_visual_root):
		_visual_root.visible = not culled
	if _beacon_mesh != null and is_instance_valid(_beacon_mesh):
		_beacon_mesh.visible = (not culled) and show_glint_beacon


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or is_collected:
		return
	_tick += 1
	var t := float(_tick) / 30.0
	if not grounded_rest and _visual_root != null:
		_visual_root.position.y = sin(t * 2.8) * 0.08
		_visual_root.rotation.y = fmod(t * 1.4, TAU)
	if _beacon_mesh != null:
		_beacon_mesh.rotation.y = fmod(t * 2.4, TAU)
		_beacon_mesh.scale = Vector3.ONE * (0.90 + 0.14 * sin(t * 5.0))
