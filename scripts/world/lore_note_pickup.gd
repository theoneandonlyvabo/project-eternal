class_name LoreNotePickup
extends StaticBody3D

# Readable parchment lore note placed on tables, altars, and abandoned quarry crates.
# Interacting opens the clean AreaTitleOverlay note reader modal.

signal note_read(note_id: String, actor: Node3D)

@export var note_id: String = "wakeshore_note"
@export var note_title: String = "Torn Ledger Page"
@export_multiline var note_body: String = "Placeholder note."
@export var interact_range: float = 2.6

var has_been_read: bool = false


func build_visuals() -> void:
	var paper_mat := StandardMaterial3D.new()
	paper_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper_mat.albedo_color = Color(0.92, 0.86, 0.68)

	var sheet := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.42, 0.03, 0.56)
	sheet.mesh = sm
	sheet.material_override = paper_mat
	sheet.position = Vector3(0.0, 0.02, 0.0)
	sheet.rotation.y = 0.24
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)

	var glint := OmniLight3D.new()
	glint.position = Vector3(0.0, 0.35, 0.0)
	glint.light_color = Color(0.98, 0.88, 0.58)
	glint.light_energy = 0.85
	glint.omni_range = 2.6
	glint.shadow_enabled = false
	add_child(glint)

	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = Vector3(0.55, 0.35, 0.65)
	col.shape = cs
	col.position.y = 0.18
	add_child(col)


func _ready() -> void:
	add_to_group("interactable")


func can_interact(_actor: Node3D) -> bool:
	return true


func get_interact_prompt() -> String:
	return "Read: %s" % note_title


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.45, 0.0)


func interact(actor: Node3D) -> void:
	has_been_read = true
	var overlay := get_tree().root.find_child("AreaTitleOverlay", true, false) as AreaTitleOverlay
	if overlay != null:
		overlay.show_lore_note(note_title, note_body)
	elif actor and actor.has_signal("banner_requested"):
		actor.banner_requested.emit("%s: %s" % [note_title, note_body], Color(0.94, 0.88, 0.66), 140)
	note_read.emit(note_id, actor)
