class_name LoreNotePickup
extends StaticBody3D

# Readable PSX lore device (parchment sheet, open leather-bound book, journal, or clasp ledger)
# placed on tables, workbenches, bedsides, altars, and abandoned quarry crates.
# Interacting opens the clean AreaTitleOverlay lore reader modal and logs the entry into QuestSystem's Codex.

signal note_read(note_id: String, actor: Node3D)

const WorldStateBankRef := preload("res://scripts/systems/world_state_bank.gd")

@export var note_id: String = "wakeshore_note"
@export var note_title: String = "Torn Ledger Page"
@export var author_subtitle: String = ""
@export_multiline var note_body: String = "Placeholder note."
@export_enum("parchment", "book", "journal", "ledger") var visual_style: String = "parchment"
@export var book_color: Color = Color(0.46, 0.22, 0.16)
@export var enable_glint_light: bool = true
@export var show_glint_beacon: bool = true
@export var interact_range: float = 2.6

var has_been_read: bool = false
var _unread_beacon: MeshInstance3D = null
var _glint_light: OmniLight3D = null


func build_visuals() -> void:
	var old_vis := get_node_or_null("_NoteVisual")
	if old_vis != null:
		remove_child(old_vis)
		old_vis.queue_free()
	var old_col := get_node_or_null("NoteCollision")
	if old_col != null:
		remove_child(old_col)
		old_col.queue_free()

	var vis := Node3D.new()
	vis.name = "_NoteVisual"
	add_child(vis)

	var paper_mat := PsxTexturePalette.make_psx_material(Color(0.95, 0.90, 0.74), "clay", 0.55)
	paper_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var cover_mat := PsxTexturePalette.make_psx_material(book_color, "tunic_cloth", 0.65)
	var spine_mat := PsxTexturePalette.make_psx_material(book_color.darkened(0.32), "psx_dark_planks", 0.70)
	var brass_mat := PsxTexturePalette.make_psx_material(Color(0.82, 0.68, 0.30), "psx_riveted_iron", 0.65)
	var ribbon_mat := PsxTexturePalette.make_psx_material(Color(0.74, 0.20, 0.18), "tunic_cloth", 0.55)
	ribbon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var beacon_y := 0.32
	match visual_style:
		"book", "journal":
			# Open weathered leather-bound book resting flat on a table or shelf (left + right splayed pages)
			_add_box(vis, Vector3(0.0, 0.014, 0.0), Vector3(0.055, 0.026, 0.34), spine_mat, Vector3.ZERO)
			_add_box(vis, Vector3(-0.135, 0.024, 0.0), Vector3(0.24, 0.022, 0.34), cover_mat, Vector3(0.0, 0.0, -0.14))
			_add_box(vis, Vector3( 0.135, 0.024, 0.0), Vector3(0.24, 0.022, 0.34), cover_mat, Vector3(0.0, 0.0,  0.14))
			_add_box(vis, Vector3(-0.125, 0.044, 0.0), Vector3(0.21, 0.026, 0.30), paper_mat, Vector3(0.0, 0.0, -0.14))
			_add_box(vis, Vector3( 0.125, 0.044, 0.0), Vector3(0.21, 0.026, 0.30), paper_mat, Vector3(0.0, 0.0,  0.14))
			# Bookmark ribbon trailing off the front edge
			_add_box(vis, Vector3(0.03, 0.052, 0.155), Vector3(0.026, 0.008, 0.14), ribbon_mat, Vector3(0.18, 0.08, 0.0))
			beacon_y = 0.34
		"ledger":
			# Thick clasp-bound village / harbor / garrison tally ledger + tucked paper slip
			_add_box(vis, Vector3(0.0, 0.042, 0.0), Vector3(0.32, 0.082, 0.40), cover_mat, Vector3(0.0, 0.18, 0.0))
			_add_box(vis, Vector3(0.018, 0.044, 0.0), Vector3(0.285, 0.062, 0.365), paper_mat, Vector3(0.0, 0.18, 0.0))
			_add_box(vis, Vector3(-0.145, 0.044, 0.025), Vector3(0.042, 0.086, 0.405), spine_mat, Vector3(0.0, 0.18, 0.0))
			_add_box(vis, Vector3(0.145, 0.044, -0.025), Vector3(0.045, 0.032, 0.065), brass_mat, Vector3(0.0, 0.18, 0.0))
			_add_box(vis, Vector3(0.04, 0.088, 0.04), Vector3(0.22, 0.010, 0.28), paper_mat, Vector3(0.0, -0.22, 0.0))
			beacon_y = 0.38
		_:
			# Folded parchment notice sheet
			_add_box(vis, Vector3(0.0, 0.02, 0.0), Vector3(0.42, 0.03, 0.56), paper_mat, Vector3(0.0, 0.24, 0.0))
			beacon_y = 0.30

	# Zero-light PSX unread glint diamond (eye-catching in dim abandoned rooms, hides once read!)
	_unread_beacon = null
	if show_glint_beacon:
		var b_mi := MeshInstance3D.new()
		b_mi.name = "UnreadLoreBeacon"
		var pm := PrismMesh.new()
		pm.size = Vector3(0.11, 0.18, 0.11)
		b_mi.mesh = pm
		var b_mat := PsxTexturePalette.make_psx_material(Color(0.98, 0.88, 0.52), "clay", 0.5)
		b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b_mi.material_override = b_mat
		b_mi.position = Vector3(0.0, beacon_y, 0.0)
		b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vis.add_child(b_mi)
		_unread_beacon = b_mi

	_glint_light = null
	if enable_glint_light:
		var glint := OmniLight3D.new()
		glint.name = "NoteGlintLight"
		glint.position = Vector3(0.0, 0.35, 0.0)
		glint.light_color = Color(0.98, 0.88, 0.58)
		glint.light_energy = 0.85
		glint.omni_range = 2.6
		glint.shadow_enabled = false
		vis.add_child(glint)
		_glint_light = glint

	var col := CollisionShape3D.new()
	col.name = "NoteCollision"
	var cs := BoxShape3D.new()
	cs.size = Vector3(0.55, 0.35, 0.65)
	col.shape = cs
	col.position.y = 0.18
	add_child(col)

	_sync_read_visual()


func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _sync_read_visual() -> void:
	if _unread_beacon != null and is_instance_valid(_unread_beacon):
		_unread_beacon.visible = not has_been_read


func _ready() -> void:
	add_to_group("interactable")
	if not note_id.is_empty() and WorldStateBankRef.is_object_activated("lore_read_" + note_id):
		has_been_read = true
	_sync_read_visual()


func can_interact(_actor: Node3D) -> bool:
	return true


func get_interact_prompt() -> String:
	var verb := "Read"
	match visual_style:
		"book":
			verb = "Read Book"
		"journal":
			verb = "Read Journal"
		"ledger":
			verb = "Read Ledger"
	var suffix := " (Read)" if has_been_read else ""
	return "%s: %s%s" % [verb, note_title, suffix]


func get_interact_range() -> float:
	return interact_range


func get_interact_position() -> Vector3:
	return global_position + Vector3(0.0, 0.28, 0.0)


func interact(actor: Node3D) -> void:
	has_been_read = true
	if not note_id.is_empty():
		WorldStateBankRef.set_object_state("lore_read_" + note_id, true)
	_sync_read_visual()

	var overlay := get_tree().root.find_child("AreaTitleOverlay", true, false) as AreaTitleOverlay
	if overlay != null:
		overlay.show_lore_note(note_title, note_body, author_subtitle)
	elif actor and actor.has_signal("banner_requested"):
		actor.banner_requested.emit("%s: %s" % [note_title, note_body], Color(0.94, 0.88, 0.66), 140)

	# Register in QuestSystem Lore Codex directly so ANY scene/house book is re-readable in Journal!
	if actor != null and "quests" in actor and actor.get("quests") != null:
		var qs: Node = actor.get("quests") as Node
		if qs != null and qs.has_method("record_lore_entry"):
			qs.call("record_lore_entry", note_id, note_title, author_subtitle, note_body, visual_style)

	note_read.emit(note_id, actor)
