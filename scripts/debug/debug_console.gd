extends CanvasLayer

# Global In-Game Debug Mode Autoload (layer = 100, toggled via Backtick ` / Select):
#   1. Unified Debug Mode toggle (`KEY_QUOTELEFT`):
#        - Activates/deactivates FPS Counter, Game Clock, Frame/Physics/Input Latency telemetry,
#          Live Engine + Combat Console Log, AND Enemy Hit Areas / Hitboxes (`HitboxDebug.enabled`).
#        - Non-blocking by default so gameplay, mouse look, dodge, parry, and combat stay 100% live!
#   2. Godot 4.8 Engine Logger hook (`OS.add_logger`):
#        - Thread-safely captures `print()`, `push_warning()`, `push_error()`, and runtime script errors
#          into a ring buffer even while the overlay is hidden, ready immediately when ` is pressed.
#   3. Optional Command Bar (`/` while Debug Mode is active):
#        - Commands: help, clear, hitbox [on|off], fps [cap], timescale <val>, dmg [n], heal,
#          stats, resetclock, psx.

signal debug_mode_changed(active: bool)

const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")
const DeltaSaveManagerRef := preload("res://scripts/systems/delta_save_manager.gd")

const MAX_LOG_ENTRIES: int = 220
const FRAME_HISTORY_SIZE: int = 60
const TELEMETRY_UPDATE_INTERVAL_SEC: float = 0.10


# Thread-safe Godot 4.8 Logger adapter (never calls print/push_error inside callbacks!)
class _EngineLogCapture extends Logger:
	var _mutex: Mutex = Mutex.new()
	var _pending: Array[Dictionary] = []

	func _log_message(message: String, error: bool) -> void:
		var clean := message.strip_edges()
		if clean.is_empty():
			return
		_mutex.lock()
		if _pending.size() < 256:
			_pending.append({
				"tag": "ERR" if error else "OUT",
				"msg": clean,
			})
		_mutex.unlock()

	func _log_error(
		function: String,
		file: String,
		line: int,
		code: String,
		rationale: String,
		_editor_notify: bool,
		error_type: int,
		_script_backtraces: Array[ScriptBacktrace]
	) -> void:
		var is_warn := (error_type == Logger.ERROR_TYPE_WARNING)
		var tag := "WARN" if is_warn else "ERR"
		var detail := rationale if not rationale.is_empty() else code
		var loc := "%s:%d" % [file.get_file(), line] if not file.is_empty() else function
		var txt := "%s (%s)" % [detail, loc] if not loc.is_empty() else detail
		_mutex.lock()
		if _pending.size() < 256:
			_pending.append({
				"tag": tag,
				"msg": txt,
			})
		_mutex.unlock()

	func drain() -> Array[Dictionary]:
		_mutex.lock()
		if _pending.is_empty():
			_mutex.unlock()
			return []
		var copy := _pending.duplicate()
		_pending.clear()
		_mutex.unlock()
		return copy


# Lightweight 60-frame latency sparkline graph (green <= budget, amber <= 1.35x, crimson > 1.35x)
class _FrameGraph extends Control:
	var samples_ms: PackedFloat32Array = PackedFloat32Array()
	var budget_ms: float = 33.333

	func _draw() -> void:
		var sz := size
		if sz.x <= 2.0 or sz.y <= 2.0:
			return
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.04, 0.06, 0.90), true)
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.28, 0.34, 0.42, 0.75), false, 1.0)

		var max_ms := maxf(budget_ms * 2.0, 50.0)
		var target_y := sz.y - clampf(budget_ms / max_ms, 0.0, 1.0) * (sz.y - 2.0) - 1.0
		draw_line(Vector2(1.0, target_y), Vector2(sz.x - 1.0, target_y), Color(0.35, 0.85, 0.55, 0.50), 1.0)

		var n := samples_ms.size()
		if n <= 0:
			return
		var bar_w := maxf(1.0, (sz.x - 2.0) / float(FRAME_HISTORY_SIZE))
		var start_x := sz.x - 1.0 - float(n) * bar_w
		for i in range(n):
			var ms := samples_ms[i]
			var h := clampf(ms / max_ms, 0.04, 1.0) * (sz.y - 2.0)
			var col := Color(0.34, 0.92, 0.52, 0.92)
			if ms > budget_ms * 1.35:
				col = Color(0.98, 0.30, 0.28, 0.95)
			elif ms > budget_ms * 1.08:
				col = Color(0.98, 0.76, 0.26, 0.92)
			var x := start_x + float(i) * bar_w
			draw_rect(Rect2(x, sz.y - 1.0 - h, maxf(1.0, bar_w - 0.5), h), col, true)


var root_control: Control = null
var _telemetry_panel: PanelContainer = null
var _perf_line_1: Label = null
var _perf_line_2: Label = null
var _perf_line_3: Label = null
var _perf_line_4: Label = null
var _frame_graph: _FrameGraph = null

var _console_panel: PanelContainer = null
var _console_header: Label = null
var _log_view: RichTextLabel = null
var _cmd_row: HBoxContainer = null
var _cmd_prompt: Label = null
var _cmd_input: LineEdit = null
var _footer_hint: Label = null

var _debug_active: bool = false
var _typing_command: bool = false
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
var _logger: _EngineLogCapture = null

# Clock, FPS & latency telemetry state
var _game_clock_sec: float = 0.0
var _sim_ticks: int = 0
var _tps_tick_accum: int = 0
var _tps_window_start_usec: int = 0
var _measured_tps: float = 30.0

var _last_frame_usec: int = 0
var _frame_ms_history: PackedFloat32Array = PackedFloat32Array()
var _frame_ms_cur: float = 33.333
var _frame_ms_min: float = 999.0
var _frame_ms_max: float = 0.0
var _fps_1pct_low: float = 30.0

# Input-to-Physics latency probe (microsecond timestamp on gameplay input -> resolved on next _physics_process)
var _pending_input_usec: int = 0
var _last_input_latency_ms: float = 0.0
var _max_input_latency_ms: float = 0.0

var _ui_refresh_accum: float = 0.0
var _player_cache: Node = null
var _log_entries: Array[Dictionary] = []
var _log_dirty: bool = false
var _cmd_history: Array[String] = []
var _cmd_history_idx: int = -1


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_frame_usec = Time.get_ticks_usec()
	_tps_window_start_usec = _last_frame_usec

	HitboxDebug.register_console(self)
	HitboxDebug.enabled = false
	HitboxDebug.console_active = false
	HitboxDebug.console_typing = false

	_install_engine_logger()
	_build_ui()
	root_control.visible = false

	log_event("SYS", "Debug Console ready — press [`] to toggle Debug Mode & Hit Areas")


func _exit_tree() -> void:
	_remove_engine_logger()
	HitboxDebug.unregister_console(self)


func _install_engine_logger() -> void:
	if _logger != null:
		return
	if OS.has_method(&"add_logger"):
		_logger = _EngineLogCapture.new()
		OS.add_logger(_logger)


func _remove_engine_logger() -> void:
	if _logger != null:
		if OS.has_method(&"remove_logger"):
			OS.remove_logger(_logger)
		_logger = null


func _build_ui() -> void:
	root_control = Control.new()
	root_control.name = "Root"
	root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	root_control.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	add_child(root_control)

	var mono_font := ThemeDB.fallback_font
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.05, 0.075, 0.84)
	panel_style.border_color = Color(0.46, 0.56, 0.68, 0.72)
	panel_style.set_border_width_all(1)
	panel_style.set_content_margin_all(7)

	# --- 1. TOP-CENTER: FPS, Latency, Game Clock & Combat State Telemetry Strip ---
	_telemetry_panel = PanelContainer.new()
	_telemetry_panel.name = "TelemetryPanel"
	_telemetry_panel.anchor_left = 0.5
	_telemetry_panel.anchor_right = 0.5
	_telemetry_panel.anchor_top = 0.0
	_telemetry_panel.anchor_bottom = 0.0
	_telemetry_panel.offset_left = -266.0
	_telemetry_panel.offset_right = 266.0
	_telemetry_panel.offset_top = 8.0
	_telemetry_panel.offset_bottom = 104.0
	_telemetry_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_telemetry_panel.add_theme_stylebox_override("panel", panel_style)
	root_control.add_child(_telemetry_panel)

	var tel_hbox := HBoxContainer.new()
	tel_hbox.add_theme_constant_override("separation", 8)
	tel_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_telemetry_panel.add_child(tel_hbox)

	var tel_vbox := VBoxContainer.new()
	tel_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tel_vbox.add_theme_constant_override("separation", 2)
	tel_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_hbox.add_child(tel_vbox)

	_perf_line_1 = _make_debug_label(mono_font, 10, Color(0.72, 0.96, 0.78))
	_perf_line_2 = _make_debug_label(mono_font, 10, Color(0.78, 0.88, 0.98))
	_perf_line_3 = _make_debug_label(mono_font, 10, Color(0.95, 0.88, 0.62))
	_perf_line_4 = _make_debug_label(mono_font, 10, Color(0.66, 0.86, 0.92))
	tel_vbox.add_child(_perf_line_1)
	tel_vbox.add_child(_perf_line_2)
	tel_vbox.add_child(_perf_line_3)
	tel_vbox.add_child(_perf_line_4)

	_frame_graph = _FrameGraph.new()
	_frame_graph.name = "FrameGraph"
	_frame_graph.custom_minimum_size = Vector2(78.0, 52.0)
	_frame_graph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_frame_graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_hbox.add_child(_frame_graph)

	# --- 2. MID-LEFT: Live Console Log & Optional Command Bar (clear of 4 HUD corners!) ---
	_console_panel = PanelContainer.new()
	_console_panel.name = "ConsolePanel"
	_console_panel.anchor_left = 0.0
	_console_panel.anchor_right = 0.0
	_console_panel.anchor_top = 0.0
	_console_panel.anchor_bottom = 0.0
	_console_panel.offset_left = 14.0
	_console_panel.offset_right = 456.0
	_console_panel.offset_top = 122.0
	_console_panel.offset_bottom = 420.0
	_console_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_console_panel.add_theme_stylebox_override("panel", panel_style.duplicate())
	root_control.add_child(_console_panel)

	var con_vbox := VBoxContainer.new()
	con_vbox.add_theme_constant_override("separation", 4)
	con_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_console_panel.add_child(con_vbox)

	_console_header = _make_debug_label(mono_font, 11, Color(0.96, 0.84, 0.46))
	_console_header.text = "CONSOLE LOG  [DEBUG MODE: ON  ·  HIT AREAS: ON]"
	con_vbox.add_child(_console_header)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0.0, 1.0)
	sep.color = Color(0.38, 0.48, 0.60, 0.65)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	con_vbox.add_child(sep)

	_log_view = RichTextLabel.new()
	_log_view.name = "LogView"
	_log_view.bbcode_enabled = true
	_log_view.scroll_following = true
	_log_view.selection_enabled = false
	_log_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_view.add_theme_font_override("normal_font", mono_font)
	_log_view.add_theme_font_size_override("normal_font_size", 11)
	_log_view.add_theme_color_override("default_color", Color(0.88, 0.91, 0.94))
	con_vbox.add_child(_log_view)

	_cmd_row = HBoxContainer.new()
	_cmd_row.add_theme_constant_override("separation", 4)
	_cmd_row.visible = false
	_cmd_row.mouse_filter = Control.MOUSE_FILTER_STOP
	con_vbox.add_child(_cmd_row)

	_cmd_prompt = _make_debug_label(mono_font, 11, Color(0.45, 0.95, 0.65))
	_cmd_prompt.text = ">"
	_cmd_row.add_child(_cmd_prompt)

	_cmd_input = LineEdit.new()
	_cmd_input.name = "CommandInput"
	_cmd_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_input.placeholder_text = "help | hitbox | fps 60 | timescale 0.5 | clear"
	_cmd_input.add_theme_font_override("font", mono_font)
	_cmd_input.add_theme_font_size_override("font_size", 11)
	var input_sb := StyleBoxFlat.new()
	input_sb.bg_color = Color(0.08, 0.10, 0.14, 0.95)
	input_sb.border_color = Color(0.45, 0.85, 0.60, 0.85)
	input_sb.set_border_width_all(1)
	input_sb.set_content_margin_all(3)
	_cmd_input.add_theme_stylebox_override("normal", input_sb)
	_cmd_input.add_theme_stylebox_override("focus", input_sb)
	_cmd_input.text_submitted.connect(_on_command_submitted)
	_cmd_row.add_child(_cmd_input)

	_footer_hint = _make_debug_label(mono_font, 10, Color(0.64, 0.72, 0.80))
	_footer_hint.text = "[`] Toggle  ·  [/] Cmd  ·  [F4] -40HP  ·  [F5] Clear  ·  [F7] Hitbox"
	con_vbox.add_child(_footer_hint)


func _make_debug_label(f: Font, sz: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.clip_text = true
	lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.90))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	return lbl


# ---------------------------------------------------------------------------
# PUBLIC API
# ---------------------------------------------------------------------------

func is_debug_mode() -> bool:
	return _debug_active


func is_typing_command() -> bool:
	return _debug_active and _typing_command


func toggle_debug_mode() -> bool:
	set_debug_mode(not _debug_active)
	return _debug_active


func set_debug_mode(active: bool) -> void:
	if _debug_active == active:
		return
	_debug_active = active
	HitboxDebug.console_active = active
	HitboxDebug.enabled = active
	if not active:
		_set_command_focus(false)
	if root_control:
		root_control.visible = active
	if active:
		_drain_engine_logger()
		_refresh_header()
		_refresh_telemetry_labels()
		_flush_log_view(true)
		_sync_console_panel_menu_clearance()
	log_event("SYS", "Debug Mode %s (Hit Areas %s)" % [
		"ON" if active else "OFF",
		"ON" if HitboxDebug.enabled else "OFF",
	])
	debug_mode_changed.emit(active)


func log_event(tag: String, message: String) -> void:
	var clean := message.strip_edges()
	if clean.is_empty():
		return
	var entry := {
		"clock": format_clock(_game_clock_sec),
		"tick": _sim_ticks,
		"tag": tag.to_upper(),
		"msg": clean,
	}
	_log_entries.append(entry)
	while _log_entries.size() > MAX_LOG_ENTRIES:
		_log_entries.pop_front()
	_log_dirty = true


func clear_log() -> void:
	_log_entries.clear()
	_log_dirty = true
	if _log_view:
		_log_view.clear()


func _drain_engine_logger() -> void:
	if _logger == null:
		return
	var drained := _logger.drain()
	for item in drained:
		log_event(str(item.get("tag", "OUT")), str(item.get("msg", "")))


func get_log_count() -> int:
	_drain_engine_logger()
	return _log_entries.size()


func get_game_clock_seconds() -> float:
	return _game_clock_sec


func get_sim_ticks() -> int:
	return _sim_ticks


func get_telemetry_snapshot() -> Dictionary:
	return {
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"fps_1pct_low": _fps_1pct_low,
		"frame_ms": _frame_ms_cur,
		"frame_ms_min": _frame_ms_min if _frame_ms_min < 900.0 else _frame_ms_cur,
		"frame_ms_max": _frame_ms_max,
		"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"physics_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		"input_latency_ms": _last_input_latency_ms,
		"input_latency_max_ms": _max_input_latency_ms,
		"game_clock_sec": _game_clock_sec,
		"sim_ticks": _sim_ticks,
		"measured_tps": _measured_tps,
		"time_scale": Engine.time_scale,
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"mem_static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
	}


static func format_clock(sec: float) -> String:
	var total_ms := maxi(0, int(roundf(sec * 1000.0)))
	var mins := total_ms / 60000
	var rem_s := (total_ms % 60000) / 1000
	var rem_ms := total_ms % 1000
	return "%02d:%02d.%03d" % [mins, rem_s, rem_ms]


# ---------------------------------------------------------------------------
# INPUT HANDLING (` backtick toggle, / command bar, latency probe)
# ---------------------------------------------------------------------------

func _is_backtick_event(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var k := event as InputEventKey
	return k.keycode == KEY_QUOTELEFT or k.physical_keycode == KEY_QUOTELEFT or k.unicode == 96


func _input(event: InputEvent) -> void:
	# 1. Backtick (`) ALWAYS toggles Debug Mode immediately (even while typing or in menus!)
	if _is_backtick_event(event):
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			toggle_debug_mode()
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()
		return

	# 2. Measure real Input-to-Physics latency on any pressed key/mouse/gamepad button!
	if _is_gameplay_button_press(event) and not _typing_command:
		_pending_input_usec = Time.get_ticks_usec()

	if not _debug_active:
		return

	# 3. Command input focus controls while Debug Mode is ON
	if event is InputEventKey and (event as InputEventKey).pressed:
		var k := event as InputEventKey
		if _typing_command:
			if k.keycode == KEY_ESCAPE:
				_set_command_focus(false)
				var vp := get_viewport()
				if vp:
					vp.set_input_as_handled()
				return
			elif k.keycode == KEY_UP and not _cmd_history.is_empty():
				_cmd_history_idx = clampi(_cmd_history_idx - 1, 0, _cmd_history.size() - 1)
				if _cmd_input:
					_cmd_input.text = _cmd_history[_cmd_history_idx]
					_cmd_input.caret_column = _cmd_input.text.length()
				var vp := get_viewport()
				if vp:
					vp.set_input_as_handled()
				return
			elif k.keycode == KEY_DOWN and not _cmd_history.is_empty():
				if _cmd_history_idx < _cmd_history.size() - 1:
					_cmd_history_idx += 1
					if _cmd_input:
						_cmd_input.text = _cmd_history[_cmd_history_idx]
						_cmd_input.caret_column = _cmd_input.text.length()
				else:
					_cmd_history_idx = _cmd_history.size()
					if _cmd_input:
						_cmd_input.text = ""
				var vp := get_viewport()
				if vp:
					vp.set_input_as_handled()
				return
			return

		if not k.echo:
			if k.keycode == KEY_SLASH:
				_set_command_focus(true)
				var vp := get_viewport()
				if vp:
					vp.set_input_as_handled()
				return
			elif k.keycode == KEY_F5:
				clear_log()
				log_event("SYS", "Console log cleared")
				var vp := get_viewport()
				if vp:
					vp.set_input_as_handled()
				return
			elif k.keycode == KEY_F7:
				HitboxDebug.enabled = not HitboxDebug.enabled
				_refresh_header()
				log_event("SYS", "Hit Areas / Hitboxes: %s" % ("ON" if HitboxDebug.enabled else "OFF"))
				var vp := get_viewport()
				if vp:
					vp.set_input_as_handled()
				return


func _is_gameplay_button_press(event: InputEvent) -> bool:
	if event is InputEventKey:
		var k := event as InputEventKey
		return k.pressed and not k.echo
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).pressed
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).pressed
	return false


func _set_command_focus(typing: bool) -> void:
	if _typing_command == typing:
		return
	_typing_command = typing
	HitboxDebug.console_typing = typing
	if root_control:
		root_control.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if typing else Control.MOUSE_BEHAVIOR_DISABLED
		root_control.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if typing else Control.FOCUS_BEHAVIOR_DISABLED
	if _cmd_row:
		_cmd_row.visible = typing
	if _console_panel:
		_console_panel.mouse_filter = Control.MOUSE_FILTER_STOP if typing else Control.MOUSE_FILTER_IGNORE
		if typing:
			_console_panel.visible = true
	if _log_view:
		_log_view.selection_enabled = typing
		_log_view.mouse_filter = Control.MOUSE_FILTER_PASS if typing else Control.MOUSE_FILTER_IGNORE
	if typing:
		_prev_mouse_mode = Input.get_mouse_mode()
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		if _cmd_input:
			_cmd_input.text = ""
			_cmd_input.grab_focus()
		if _footer_hint:
			_footer_hint.text = "[Enter] Run  ·  [Up/Down] History  ·  [Esc] Return to Game  ·  [`] Close"
	else:
		if _cmd_input and _cmd_input.has_focus():
			_cmd_input.release_focus()
		if _prev_mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		if _footer_hint:
			_footer_hint.text = "[`] Toggle  ·  [/] Cmd  ·  [F4] -40HP  ·  [F5] Clear  ·  [F7] Hitbox"


# ---------------------------------------------------------------------------
# FRAME & PHYSICS CLOCK / TELEMETRY SAMPLING
# ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_sim_ticks += 1
	_game_clock_sec += delta
	_tps_tick_accum += 1

	var now_usec := Time.get_ticks_usec()
	if _pending_input_usec > 0:
		var lat_ms := float(maxi(0, now_usec - _pending_input_usec)) / 1000.0
		_pending_input_usec = 0
		# Ignore idle delays (> 250ms e.g. window unfocused)
		if lat_ms <= 250.0:
			_last_input_latency_ms = lat_ms
			_max_input_latency_ms = maxf(_max_input_latency_ms, lat_ms)

	var elapsed_tps_usec := now_usec - _tps_window_start_usec
	if elapsed_tps_usec >= 500000:
		_measured_tps = float(_tps_tick_accum) / (float(elapsed_tps_usec) / 1000000.0)
		_tps_tick_accum = 0
		_tps_window_start_usec = now_usec


func _process(delta: float) -> void:
	# 1. Measure wall-clock frame delta latency (real render-to-render frame time!)
	var now_usec := Time.get_ticks_usec()
	var frame_ms := float(maxi(1, now_usec - _last_frame_usec)) / 1000.0
	_last_frame_usec = now_usec
	_frame_ms_cur = frame_ms

	# Clamp startup spike before updating min/max
	if _sim_ticks > 3 and frame_ms < 500.0:
		_frame_ms_min = minf(_frame_ms_min, frame_ms)
		_frame_ms_max = maxf(_frame_ms_max, frame_ms)

	_frame_ms_history.append(frame_ms)
	if _frame_ms_history.size() > FRAME_HISTORY_SIZE:
		_frame_ms_history.remove_at(0)

	# 2. Drain Godot engine Logger messages cleanly on the main thread
	_drain_engine_logger()

	if not _debug_active:
		return

	_sync_console_panel_menu_clearance()

	if _log_dirty:
		_flush_log_view(false)

	_ui_refresh_accum += delta
	if _ui_refresh_accum >= TELEMETRY_UPDATE_INTERVAL_SEC:
		_ui_refresh_accum = 0.0
		_recompute_1pct_low()
		_refresh_telemetry_labels()
		_refresh_header()
		if _frame_graph:
			var target_fps := float(Engine.max_fps) if Engine.max_fps > 0 else float(Engine.physics_ticks_per_second)
			_frame_graph.budget_ms = 1000.0 / maxf(1.0, target_fps)
			_frame_graph.samples_ms = _frame_ms_history
			_frame_graph.queue_redraw()


func _recompute_1pct_low() -> void:
	if _frame_ms_history.is_empty():
		_fps_1pct_low = Performance.get_monitor(Performance.TIME_FPS)
		return
	var worst_ms := 0.0
	for ms in _frame_ms_history:
		if ms > worst_ms:
			worst_ms = ms
	_fps_1pct_low = 1000.0 / maxf(0.1, worst_ms)


func _find_player() -> Node:
	if _player_cache != null and is_instance_valid(_player_cache) and _player_cache.is_inside_tree():
		return _player_cache
	var tree := get_tree()
	if tree == null or tree.root == null:
		return null
	_player_cache = tree.root.find_child("Player", true, false)
	return _player_cache


func _sync_console_panel_menu_clearance() -> void:
	if _console_panel == null:
		return
	if _typing_command:
		_console_panel.visible = true
		return
	var p := _find_player()
	var modal_open := false
	if p != null and is_instance_valid(p):
		for flag_name: String in ["_in_pause_menu", "_in_inventory", "_in_shrine_menu", "_in_service_menu", "_in_loot_menu"]:
			if flag_name in p and bool(p.get(flag_name)):
				modal_open = true
				break
	_console_panel.visible = not modal_open


func _refresh_header() -> void:
	if _console_header == null:
		return
	_console_header.text = "CONSOLE LOG (%d)  ·  HIT AREAS: %s" % [
		_log_entries.size(),
		"ON" if HitboxDebug.enabled else "OFF",
	]


func _refresh_telemetry_labels() -> void:
	if _perf_line_1 == null:
		return
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var cap_str := str(Engine.max_fps) if Engine.max_fps > 0 else "INF"
	var proc_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var phys_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var min_ms := _frame_ms_min if _frame_ms_min < 900.0 else _frame_ms_cur

	# Color-code line 1 against frame budget
	var target_fps := float(Engine.max_fps) if Engine.max_fps > 0 else float(Engine.physics_ticks_per_second)
	var budget_ms := 1000.0 / maxf(1.0, target_fps)
	if _frame_ms_cur > budget_ms * 1.35 or fps < target_fps * 0.78:
		_perf_line_1.add_theme_color_override("font_color", Color(1.0, 0.42, 0.38))
	elif _frame_ms_cur > budget_ms * 1.08 or fps < target_fps * 0.92:
		_perf_line_1.add_theme_color_override("font_color", Color(1.0, 0.82, 0.34))
	else:
		_perf_line_1.add_theme_color_override("font_color", Color(0.68, 0.96, 0.74))

	_perf_line_1.text = "FPS %.0f/%s (1%%:%.0f) | FRM %.1fms [%.1f..%.1f] | CPU %.2f PH %.2f INP %.1fms" % [
		fps, cap_str, _fps_1pct_low, _frame_ms_cur, min_ms, _frame_ms_max, proc_ms, phys_ms, _last_input_latency_ms
	]

	var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var tris := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0
	var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_perf_line_2.text = "CLK %s | T:%d (%.1f TPS %.2fx) | DC:%d TRI:%.1fk MEM:%.1fMB N:%d" % [
		format_clock(_game_clock_sec), _sim_ticks, _measured_tps, Engine.time_scale, dc, tris, mem_mb, nodes
	]

	var p := _find_player()
	if p != null and p.has_method("get_debug_combat_summary"):
		var s: Dictionary = p.call("get_debug_combat_summary")
		var pos: Vector3 = s.get("pos", Vector3.ZERO)
		_perf_line_3.text = "POS(%.1f,%.1f,%.1f) | %s | STA %.0f/%.0f · ACU %.0f%%%s · %.1fkg" % [
			pos.x, pos.y, pos.z,
			str(s.get("state", "IDLE")),
			float(s.get("stamina", s.get("guard", 0.0))), float(s.get("max_stamina", s.get("max_guard", 120.0))),
			float(s.get("acuity", 0.0)),
			("!" if bool(s.get("acuity_active", false)) else ""),
			float(s.get("weight", 0.0)),
		]
	else:
		_perf_line_3.text = "SCENE: %s  |  HIT AREAS: %s" % [
			get_tree().current_scene.name if (get_tree() and get_tree().current_scene) else "NONE",
			"ON" if HitboxDebug.enabled else "OFF",
		]

	if _perf_line_4 != null:
		var opt := _find_stream_optimizer()
		var shelter_tag := ""
		if p != null and p.has_method("is_sheltered_indoors") and bool(p.call("is_sheltered_indoors")):
			shelter_tag = " [INDOORS]"
		if opt != null and opt.has_method("get_stats_summary"):
			var st: Dictionary = opt.call("get_stats_summary")
			_perf_line_4.text = "STRM [%s·%s]%s | T:%d F:%d N:%d POI:%d | ENT %dA/%dS | LGT:%d COL:%d" % [
				str(st.get("preset", "?")).to_upper(),
				str(st.get("zone", "ow")).to_upper(),
				shelter_tag,
				int(st.get("terrain_chunks", 0)),
				int(st.get("forest_chunks", 0)),
				int(st.get("nature_chunks", 0)),
				int(st.get("pois", 0)),
				int(st.get("awake_entities", 0)),
				int(st.get("sleeping_entities", 0)),
				int(st.get("active_lights", 0)),
				int(st.get("collider_cells", 0)),
			]
		else:
			_perf_line_4.text = "STRM: N/A%s  |  HIT AREAS: %s" % [shelter_tag, "ON" if HitboxDebug.enabled else "OFF"]


func _find_stream_optimizer() -> Node:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return null
	return tree.current_scene.find_child("WorldStreamOptimizer", true, false)


func _flush_log_view(force_rebuild: bool) -> void:
	if _log_view == null:
		return
	if not _log_dirty and not force_rebuild:
		return
	_log_dirty = false
	var lines := PackedStringArray()
	lines.resize(_log_entries.size())
	for i in range(_log_entries.size()):
		var e: Dictionary = _log_entries[i]
		var tag := str(e.get("tag", "LOG"))
		var col_hex := _tag_color_hex(tag)
		var escaped_msg := _escape_bbcode(str(e.get("msg", "")))
		lines[i] = "[color=#7c8a99]%s[/color] [color=%s][%s][/color] %s" % [
			str(e.get("clock", "00:00.000")), col_hex, tag, escaped_msg
		]
	_log_view.text = "\n".join(lines)


static func _tag_color_hex(tag: String) -> String:
	match tag:
		"ERR": return "#ff5e57"
		"WARN": return "#ffd166"
		"COMBAT": return "#ff9f43"
		"BOSS": return "#ff6b81"
		"GFX": return "#70d6ff"
		"CMD": return "#7bed9f"
		"SYS": return "#a29bfe"
		_: return "#cfd8dc"


static func _escape_bbcode(s: String) -> String:
	return s.replace("[", "[lb]")


# ---------------------------------------------------------------------------
# BUILT-IN CONSOLE COMMANDS
# ---------------------------------------------------------------------------

func _on_command_submitted(raw_text: String) -> void:
	var cmd_line := raw_text.strip_edges()
	if _cmd_input:
		_cmd_input.text = ""
	if not cmd_line.is_empty():
		_cmd_history.append(cmd_line)
		if _cmd_history.size() > 32:
			_cmd_history.pop_front()
		_cmd_history_idx = _cmd_history.size()
		execute_command(cmd_line)
	_set_command_focus(false)


func execute_command(raw_line: String) -> String:
	var line := raw_line.strip_edges()
	if line.is_empty():
		return ""
	log_event("CMD", "> " + line)
	var parts := line.split(" ", false)
	var cmd := parts[0].to_lower()
	var result := ""

	match cmd:
		"help", "?":
			result = "Commands: help | clear | hitbox [on|off] | fps [cap] | timescale <val> | dmg [n] | heal | stats | perf | save | load | resetclock | psx | fog [potato|balanced|far|clear|cycle]"
		"clear", "cls":
			clear_log()
			return "cleared"
		"hitbox", "hitboxes", "hitarea":
			if parts.size() >= 2:
				var arg := parts[1].to_lower()
				HitboxDebug.enabled = (arg == "on" or arg == "1" or arg == "true")
			else:
				HitboxDebug.enabled = not HitboxDebug.enabled
			_refresh_header()
			result = "Hit Areas / Hitboxes -> %s" % ("ON" if HitboxDebug.enabled else "OFF")
		"fps":
			if parts.size() >= 2 and parts[1].is_valid_int():
				var cap := clampi(int(parts[1]), 0, 240)
				Engine.max_fps = cap
				result = "Engine.max_fps -> %s" % ("UNCAPPED" if cap == 0 else str(cap))
			else:
				result = "Current FPS: %.1f (cap: %s, 1%% low: %.1f, frame: %.2fms)" % [
					Performance.get_monitor(Performance.TIME_FPS),
					"UNCAPPED" if Engine.max_fps == 0 else str(Engine.max_fps),
					_fps_1pct_low, _frame_ms_cur
				]
		"timescale", "ts", "speed":
			if parts.size() >= 2 and parts[1].is_valid_float():
				Engine.time_scale = clampf(float(parts[1]), 0.05, 4.0)
				result = "Engine.time_scale -> %.2fx" % Engine.time_scale
			else:
				result = "Current time_scale: %.2fx" % Engine.time_scale
		"resetclock", "reset":
			_game_clock_sec = 0.0
			_sim_ticks = 0
			_frame_ms_min = 999.0
			_frame_ms_max = 0.0
			_last_input_latency_ms = 0.0
			_max_input_latency_ms = 0.0
			_frame_ms_history.clear()
			result = "Game clock & latency spike counters reset"
		"dmg", "damage":
			var amt := float(parts[1]) if (parts.size() >= 2 and parts[1].is_valid_float()) else 40.0
			var p := _find_player()
			if p != null and p.has_method("take_hit"):
				var out := str(p.call("take_hit", amt, null))
				result = "Dealt %.0f test damage to Player (%s)" % [amt, out]
			else:
				result = "Player not found"
		"heal":
			var p := _find_player()
			if p != null and "hp" in p and "max_hp" in p:
				var mhp := float(p.get("max_hp"))
				p.set("hp", mhp)
				if p.has_signal("health_changed"):
					p.emit_signal("health_changed", mhp, mhp, mhp)
				if "arcane" in p and "max_arcane" in p:
					var ma := float(p.get("max_arcane"))
					p.set("arcane", ma)
					if p.has_signal("arcane_changed"):
						p.emit_signal("arcane_changed", ma, ma, false)
				result = "Restored Player HP & Arcane to full"
			else:
				result = "Player not found"
		"psx":
			var pipe := get_node_or_null("/root/PsxRenderPipeline")
			if pipe != null:
				var arg := parts[1].to_lower() if parts.size() > 1 else "toggle"
				if arg == "on" and pipe.has_method("set_psx_pass_enabled"):
					pipe.call("set_psx_pass_enabled", true)
				elif arg == "off" and pipe.has_method("set_psx_pass_enabled"):
					pipe.call("set_psx_pass_enabled", false)
				elif arg == "cycle" and pipe.has_method("cycle_preset"):
					pipe.call("cycle_preset")
				elif pipe.has_method("toggle_psx_pass"):
					pipe.call("toggle_psx_pass")
				result = "PSX Shader -> %s" % str(pipe.call("get_preset_label"))
			else:
				result = "PsxRenderPipeline unavailable"
		"fog", "gfx", "graphics":
			var pipe := get_node_or_null("/root/PsxRenderPipeline")
			if pipe != null and pipe.has_method("cycle_graphics_preset"):
				var arg := parts[1].to_lower() if parts.size() > 1 else "cycle"
				if arg == "cycle":
					pipe.call("cycle_graphics_preset", 1)
				elif pipe.has_method("set_graphics_preset"):
					var ok := bool(pipe.call("set_graphics_preset", arg, true))
					if not ok:
						result = "Unknown fog preset '%s' (use: potato | balanced | far | clear | cycle)" % arg
				if result.is_empty():
					result = "Fog / Render Preset -> %s" % str(pipe.call("get_graphics_preset_label"))
			else:
				result = "PsxRenderPipeline unavailable"
		"perf", "stream":
			var opt := _find_stream_optimizer()
			if opt != null and opt.has_method("get_stats_summary"):
				var st: Dictionary = opt.call("get_stats_summary")
				result = "Stream [%s/%s]: Terr=%d Forest=%d Nature=%d POIs=%d Ent=%dA/%dS Lights=%d ColCells=%d | DC=%d Tri=%.1fk" % [
					str(st.get("preset", "?")), str(st.get("zone", "?")),
					int(st.get("terrain_chunks", 0)), int(st.get("forest_chunks", 0)),
					int(st.get("nature_chunks", 0)), int(st.get("pois", 0)),
					int(st.get("awake_entities", 0)), int(st.get("sleeping_entities", 0)),
					int(st.get("active_lights", 0)), int(st.get("collider_cells", 0)),
					int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
					Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0,
				]
			else:
				result = "WorldStreamOptimizer not active in current scene"
		"save":
			var p := _find_player() as Node3D
			var sc := get_tree().current_scene if get_tree() else null
			var sv := DeltaSaveManagerRef.save_to_file(sc, p)
			result = "Delta save written (%d bytes) -> %s" % [int(sv.get("bytes", 0)), str(sv.get("path", ""))] if bool(sv.get("ok", false)) else str(sv.get("error", "Save failed"))
		"load":
			var p := _find_player() as Node3D
			var sc := get_tree().current_scene if get_tree() else null
			var ld := DeltaSaveManagerRef.load_from_file(sc, p)
			result = "Delta save loaded (%d bytes) <- %s" % [int(ld.get("bytes", 0)), str(ld.get("path", ""))] if bool(ld.get("ok", false)) else str(ld.get("error", "Load failed"))
		"stats":
			var snap := get_telemetry_snapshot()
			var p := _find_player()
			var pos_s := ""
			if p is Node3D:
				var pos := (p as Node3D).global_position
				pos_s = " | Pos(%.1f, %.1f, %.1f)" % [pos.x, pos.y, pos.z]
			var enemies := get_tree().get_nodes_in_group("enemies").size() if get_tree() else 0
			result = "FPS:%.1f FRM:%.1fms INP:%.1fms(max %.1fms) CLK:%s T:%d Enemies:%d%s" % [
				float(snap["fps"]), float(snap["frame_ms"]), float(snap["input_latency_ms"]),
				float(snap["input_latency_max_ms"]), format_clock(_game_clock_sec), _sim_ticks, enemies, pos_s
			]
		_:
			result = "Unknown command '%s' (type 'help')" % cmd

	if not result.is_empty():
		log_event("SYS", result)
	return result
