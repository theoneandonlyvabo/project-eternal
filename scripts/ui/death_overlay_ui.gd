extends CanvasLayer

signal respawn_requested
signal sequence_finished

const ETERNA_DEATH_LINES := [
	"\"Now is not the time to die, arise.\"",
	"\"The thread is not yet severed. Open your eyes, and rise again.\"",
	"\"Witherfeld still waits for its reckoning. Return to the green flame.\"",
]

# Deterministic 30 TPS timeline milestones
const TICK_COLLAPSE_END: int = 38        # 1.27s: watch player collapse (MeleeLib/Die1)
const TICK_FADE_BLACK_END: int = 72      # +1.13s: screen reaches deep black
const TICK_YOU_DIED_HOLD_END: int = 136  # +2.13s: "YOU DIED" holds clearly
const TICK_YOU_DIED_FADE_END: int = 172  # +1.20s: "YOU DIED" fades out completely
const TICK_CAPTION_SHOW_START: int = 180 # brief beat of silence on pure black
const TICK_CAPTION_SKIP_READY: int = 230
const TICK_CAPTION_FADE_START: int = 285
const TICK_RESPAWN_TRIGGER: int = 308    # teleport + reset world behind solid black
const TICK_SEQUENCE_END: int = 353       # 1.50s fade-in at Soul Shrine

@onready var root_control: Control = $Root
@onready var black_veil: ColorRect = $Root/BlackVeil
@onready var died_band: ColorRect = $Root/DiedBand
@onready var died_label: Label = $Root/DiedBand/DiedLabel
@onready var caption_box: VBoxContainer = $Root/CaptionAnchor/CaptionBox
@onready var speaker_label: Label = $Root/CaptionAnchor/CaptionBox/SpeakerLabel
@onready var caption_label: Label = $Root/CaptionAnchor/CaptionBox/CaptionLabel

var is_active: bool = false
var _tick: int = 0
var _death_count: int = 0
var _respawn_emitted: bool = false
var _current_line: String = ""


func _ready() -> void:
	if root_control:
		root_control.visible = false
	if died_label:
		died_label.offset_transform_enabled = true
	_reset_visuals()


func _reset_visuals() -> void:
	if black_veil:
		black_veil.color = Color(0.0, 0.0, 0.0, 0.0)
	if died_band:
		died_band.modulate.a = 0.0
	if died_label:
		died_label.offset_transform_scale = Vector2(0.96, 0.96)
	if caption_box:
		caption_box.modulate.a = 0.0
	if caption_label:
		caption_label.visible_characters = 0


func start_death_sequence() -> void:
	if is_active:
		return
	is_active = true
	_tick = 0
	_respawn_emitted = false
	_current_line = ETERNA_DEATH_LINES[_death_count % ETERNA_DEATH_LINES.size()]
	_death_count += 1

	_reset_visuals()
	if speaker_label:
		speaker_label.text = "— ETERNA —"
	if caption_label:
		caption_label.text = _current_line
		caption_label.visible_characters = 0
	if root_control:
		root_control.visible = true


func _input(event: InputEvent) -> void:
	if not is_active:
		return
	if _tick >= TICK_CAPTION_SKIP_READY and _tick < TICK_CAPTION_FADE_START:
		if event.is_action_pressed("interact") or event.is_action_pressed("jump") or (event is InputEventMouseButton and event.pressed):
			_tick = TICK_CAPTION_FADE_START
			get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	if not is_active:
		return
	_tick += 1

	# 1. Collapse beat -> Fade to black + "YOU DIED"
	if _tick <= TICK_COLLAPSE_END:
		var t := float(_tick) / float(TICK_COLLAPSE_END)
		if black_veil:
			black_veil.color.a = lerpf(0.0, 0.28, t * t)
		return

	if _tick <= TICK_YOU_DIED_HOLD_END:
		var veil_t := clampf(float(_tick - TICK_COLLAPSE_END) / float(TICK_FADE_BLACK_END - TICK_COLLAPSE_END), 0.0, 1.0)
		if black_veil:
			black_veil.color.a = lerpf(0.28, 0.96, veil_t)
		var text_t := clampf(float(_tick - TICK_COLLAPSE_END - 6) / 26.0, 0.0, 1.0)
		if died_band:
			died_band.modulate.a = text_t
		if died_label:
			var expand := lerpf(0.95, 1.04, clampf(float(_tick - TICK_COLLAPSE_END) / float(TICK_YOU_DIED_HOLD_END - TICK_COLLAPSE_END), 0.0, 1.0))
			died_label.offset_transform_scale = Vector2(expand, expand)
		return

	# 2. "YOU DIED" fades out completely onto pure black
	if _tick <= TICK_YOU_DIED_FADE_END:
		if black_veil:
			black_veil.color.a = 1.0
		var out_t := clampf(float(_tick - TICK_YOU_DIED_HOLD_END) / float(TICK_YOU_DIED_FADE_END - TICK_YOU_DIED_HOLD_END), 0.0, 1.0)
		if died_band:
			died_band.modulate.a = 1.0 - out_t
		return

	# 3. Older Eterna dialogue caption appears after "YOU DIED" has faded out
	if _tick < TICK_RESPAWN_TRIGGER:
		if black_veil:
			black_veil.color.a = 1.0
		if died_band:
			died_band.modulate.a = 0.0
		if _tick >= TICK_CAPTION_SHOW_START:
			if _tick < TICK_CAPTION_FADE_START:
				var in_t := clampf(float(_tick - TICK_CAPTION_SHOW_START) / 20.0, 0.0, 1.0)
				if caption_box:
					caption_box.modulate.a = in_t
				if caption_label:
					var chars := int(float(_tick - TICK_CAPTION_SHOW_START) * 1.45)
					caption_label.visible_characters = mini(_current_line.length(), chars)
			else:
				var fade_t := clampf(float(_tick - TICK_CAPTION_FADE_START) / float(TICK_RESPAWN_TRIGGER - TICK_CAPTION_FADE_START), 0.0, 1.0)
				if caption_box:
					caption_box.modulate.a = 1.0 - fade_t
				if caption_label:
					caption_label.visible_characters = -1
		return

	# 4. Trigger respawn behind solid black curtain, then fade smoothly back into world
	if not _respawn_emitted:
		_respawn_emitted = true
		if caption_box:
			caption_box.modulate.a = 0.0
		respawn_requested.emit()

	var wake_t := clampf(float(_tick - TICK_RESPAWN_TRIGGER) / float(TICK_SEQUENCE_END - TICK_RESPAWN_TRIGGER), 0.0, 1.0)
	if black_veil:
		black_veil.color.a = 1.0 - smoothstep(0.0, 1.0, wake_t)

	if _tick >= TICK_SEQUENCE_END:
		is_active = false
		if root_control:
			root_control.visible = false
		sequence_finished.emit()
