extends CanvasLayer

# Global Pure-PSX Lighting Enforcer & Optional Retro Downscale Pipeline Autoload (layer = 1)
#
# Philosophy (authentic PS1 / ULTRAKILL):
#   1. DITCH ALL MODERN LIGHTING globally across every loaded scene & spawned node:
#        - No real-time shadow maps (shadow_enabled = false on all Light3D; replaced by PsxBlobShadow)
#        - No PBR specular/metallic/normal/clearcoat/rim (forces Gouraud SHADING_MODE_PER_VERTEX + SPECULAR_DISABLED + NEAREST)
#        - No HDR bloom/glow, no SSAO/SSIL/SSR/SDFGI, no Sky IBL ambient, no Filmic/ACES tonemap (forces TONE_MAPPER_LINEAR)
#        - No MSAA / Screen-Space AA
#   2. DEFAULT = AUTHENTIC PS1 CRISP 360p (640x360, 15-bit RGB555 + 4x4 Bayer dither, subtle GTE vertex snap)
#      Refs: pwnisher "100% Accurate PS1 Graphics", Jaybee "Overview of PS1 Aesthetics", Punga Godot 4 PS1/VHS.
#   3. F6 / Pause Menu cycles the screen-space pass strictly beneath UI layers (>= 8):
#        PS1 CRISP 360p (default) -> PS1 CLASSIC 270p -> PS1 RAW 240p -> NATIVE (OFF)
#   4. Vertex snap is a project shader global (`psx_vertex_snap`, see psx_vertex_snap.gdshaderinc)
#      so every PSX shader (world shapes, terrain splat, grass, surface) updates live per preset.

signal preset_changed(preset_id: String, preset_label: String)
signal graphics_preset_changed(preset_id: String, preset: Dictionary)

const PSX_POST_SHADER_PATH := "res://assets/shaders/psx_post_process.gdshader"
const PSX_WORLD_SHAPE_SHADER_PATH := "res://assets/shaders/psx_world_shape.gdshader"
const HitboxDebug := preload("res://scripts/debug/hitbox_debug.gd")
const EDGE_SHADOW_STRENGTH := 0.38
const EDGE_SHADOW_WIDTH := 0.44

const VERTEX_SNAP_GLOBAL := &"psx_vertex_snap"

const PRESETS: Array[Dictionary] = [
	{
		"id": "ps1_crisp_360p",
		"label": "PS1 CRISP 360p · 15-BIT",
		"enabled": true,
		"virtual_height": 360.0,
		"color_levels": 32.0, # RGB555 = 32 levels per channel
		"dither_strength": 0.56,
		"contrast": 1.04,
		"saturation": 1.05,
		"shadow_crush": 0.010,
		"vertex_snap": 320.0,
	},
	{
		"id": "ps1_classic_270p",
		"label": "PS1 CLASSIC 270p",
		"enabled": true,
		"virtual_height": 270.0,
		"color_levels": 24.0,
		"dither_strength": 0.70,
		"contrast": 1.08,
		"saturation": 1.06,
		"shadow_crush": 0.026,
		"vertex_snap": 220.0,
	},
	{
		"id": "ps1_raw_240p",
		"label": "PS1 RAW 240p",
		"enabled": true,
		"virtual_height": 240.0,
		"color_levels": 16.0,
		"dither_strength": 0.85,
		"contrast": 1.10,
		"saturation": 1.08,
		"shadow_crush": 0.032,
		"vertex_snap": 160.0,
	},
	{
		"id": "native",
		"label": "NATIVE · NO FILTER",
		"enabled": false,
		"virtual_height": 0.0,
		"color_levels": 256.0,
		"dither_strength": 0.0,
		"contrast": 1.0,
		"saturation": 1.0,
		"shadow_crush": 0.0,
		"vertex_snap": 0.0,
	},
]

const DEFAULT_PRESET_INDEX := 3 # Native (PSX screen shader & vertex snap OFF by default; toggleable via F6 / Pause Menu!)

# Graphics / Fog & Render-Radius Presets (Pause Menu -> Settings -> Fog & View Distance)
# Every preset pairs PS1 depth fog with DOOM-style Y-billboard 2D foliage placed in the sweet spot
# (close enough to cut GPU load drastically, far enough from the fog wall to read clearly as 2D sprites
# before smoothly disappearing into the mist).
const GRAPHICS_PRESETS: Array[Dictionary] = [
	{
		"id": "potato",
		"label": "Low · Close Fog",
		"fog_enabled": true,
		"fog_begin": 55.0,
		"fog_end": 185.0,
		"fog_curve": 0.90,
		"camera_far": 212.0,
		"render_radius": 195.0,
		"building_radius": 195.0,
		"prop_radius": 105.0,
		"tree_3d_end": 48.0,
		"tree_2d_end": 192.0,
		"bush_3d_end": 32.0,
		"bush_2d_end": 122.0,
		"fern_3d_end": 22.0,
		"fern_2d_end": 74.0,
		"small_flora_end": 46.0,
		"rock_end": 192.0,
		"grass_inner_radius": 22.0,
		"grass_inner_step": 1.45,
		"grass_inner_blades": 6,
		"grass_outer_radius": 52.0,
		"grass_outer_step": 4.2,
		"grass_outer_blades": 2,
		"entity_wake_radius": 85.0,
		"entity_sleep_radius": 102.0,
		"light_radius": 52.0,
		"collider_radius": 115.0,
		"sky_quality": 0,
	},
	{
		"id": "balanced",
		"label": "Medium · Fog",
		"fog_enabled": true,
		"fog_begin": 90.0,
		"fog_end": 280.0,
		"fog_curve": 0.88,
		"camera_far": 315.0,
		"render_radius": 295.0,
		"building_radius": 295.0,
		"prop_radius": 145.0,
		"tree_3d_end": 70.0,
		"tree_2d_end": 292.0,
		"bush_3d_end": 46.0,
		"bush_2d_end": 170.0,
		"fern_3d_end": 30.0,
		"fern_2d_end": 102.0,
		"small_flora_end": 66.0,
		"rock_end": 292.0,
		"grass_inner_radius": 27.0,
		"grass_inner_step": 1.40,
		"grass_inner_blades": 7,
		"grass_outer_radius": 70.0,
		"grass_outer_step": 4.0,
		"grass_outer_blades": 3,
		"entity_wake_radius": 115.0,
		"entity_sleep_radius": 132.0,
		"light_radius": 72.0,
		"collider_radius": 140.0,
		"sky_quality": 1,
	},
	{
		"id": "far",
		"label": "High · Far Fog",
		"fog_enabled": true,
		"fog_begin": 165.0,
		"fog_end": 480.0,
		"fog_curve": 0.84,
		"camera_far": 540.0,
		"render_radius": 500.0,
		"building_radius": 500.0,
		"prop_radius": 210.0,
		"tree_3d_end": 105.0,
		"tree_2d_end": 495.0,
		"bush_3d_end": 64.0,
		"bush_2d_end": 245.0,
		"fern_3d_end": 40.0,
		"fern_2d_end": 138.0,
		"small_flora_end": 94.0,
		"rock_end": 495.0,
		"grass_inner_radius": 32.0,
		"grass_inner_step": 1.38,
		"grass_inner_blades": 8,
		"grass_outer_radius": 90.0,
		"grass_outer_step": 3.8,
		"grass_outer_blades": 3,
		"entity_wake_radius": 150.0,
		"entity_sleep_radius": 170.0,
		"light_radius": 95.0,
		"collider_radius": 175.0,
		"sky_quality": 2,
	},
	{
		"id": "clear",
		"label": "Off · Clear Vista",
		"fog_enabled": false,
		"fog_begin": 220.0,
		"fog_end": 820.0,
		"fog_curve": 0.82,
		"camera_far": 980.0,
		"render_radius": 920.0,
		"building_radius": 920.0,
		"prop_radius": 280.0,
		"tree_3d_end": 135.0,
		"tree_2d_end": 920.0,
		"bush_3d_end": 80.0,
		"bush_2d_end": 340.0,
		"fern_3d_end": 50.0,
		"fern_2d_end": 180.0,
		"small_flora_end": 120.0,
		"rock_end": 920.0,
		"grass_inner_radius": 34.0,
		"grass_inner_step": 1.35,
		"grass_inner_blades": 9,
		"grass_outer_radius": 104.0,
		"grass_outer_step": 3.8,
		"grass_outer_blades": 4,
		"entity_wake_radius": 175.0,
		"entity_sleep_radius": 195.0,
		"light_radius": 125.0,
		"collider_radius": 210.0,
		"sky_quality": 2,
	},
]

const DEFAULT_GRAPHICS_PRESET_INDEX := 0 # Default: Low · Close Fog (tuned for low-spec / potato laptops!)

var _overlay: ColorRect = null
var _mat: ShaderMaterial = null
var _world_shape_shader: Shader = null
var _edge_shader_cache: Dictionary = {}
var _preset_index: int = DEFAULT_PRESET_INDEX
var _graphics_preset_index: int = DEFAULT_GRAPHICS_PRESET_INDEX
var _last_enabled_preset_index: int = 0
var _converted_nodes: int = 0


func _ready() -> void:
	layer = 1
	_world_shape_shader = load(PSX_WORLD_SHAPE_SHADER_PATH) as Shader
	_enforce_crisp_viewport_aa()
	_build_overlay()
	apply_preset_index(DEFAULT_PRESET_INDEX, false) # Default: OFF (Native) — press F6 or use Pause Menu -> Settings to toggle ON/OFF!

	# Enforce Pure PSX lighting globally on all existing & dynamically spawned nodes!
	var tree := get_tree()
	if tree != null:
		if not tree.node_added.is_connected(_on_node_added):
			tree.node_added.connect(_on_node_added)
		enforce_pure_psx_on_subtree.call_deferred(tree.root)


func _enforce_crisp_viewport_aa() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED


func _on_node_added(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	# Fast type filter avoids queuing 10,000+ useless deferred calls for colliders/UI/Node3Ds during scene load!
	if not (node is MeshInstance3D or node is Light3D or node is WorldEnvironment or node is CSGPrimitive3D):
		return
	# Defer 1 frame so procedural scripts (@tool / _ready) finish assigning materials first!
	_enforce_node_deferred.call_deferred(node)


func _enforce_node_deferred(node: Node) -> void:
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		return
	enforce_pure_psx_on_node(node)


func enforce_pure_psx_on_subtree(root_node: Node) -> void:
	if root_node == null or not is_instance_valid(root_node):
		return
	enforce_pure_psx_on_node(root_node)
	for child in root_node.get_children():
		enforce_pure_psx_on_subtree(child)


func enforce_pure_psx_on_node(node: Node) -> void:
	if node is Light3D:
		var l := node as Light3D
		l.shadow_enabled = false
		_converted_nodes += 1
	elif node is WorldEnvironment:
		var we := node as WorldEnvironment
		if we.environment != null:
			_enforce_psx_environment(we.environment)
			_converted_nodes += 1
	elif node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var apply_edge := _should_apply_edge_shadow(mi)
		if mi.material_override is StandardMaterial3D:
			var smat := mi.material_override as StandardMaterial3D
			_enforce_psx_material(smat)
			if apply_edge and _can_convert_to_edge_shader(smat):
				mi.material_override = _make_edge_shadow_material(smat, mi)
		elif mi.mesh != null:
			var sc := mi.mesh.get_surface_count()
			for i in range(sc):
				var ov := mi.get_surface_override_material(i)
				if ov is StandardMaterial3D:
					_enforce_psx_material(ov as StandardMaterial3D)
					if apply_edge and _can_convert_to_edge_shader(ov as StandardMaterial3D):
						mi.set_surface_override_material(i, _make_edge_shadow_material(ov as StandardMaterial3D, mi))
				else:
					var sm := mi.mesh.surface_get_material(i)
					if sm is StandardMaterial3D:
						_enforce_psx_material(sm as StandardMaterial3D)
						if apply_edge and _can_convert_to_edge_shader(sm as StandardMaterial3D):
							mi.set_surface_override_material(i, _make_edge_shadow_material(sm as StandardMaterial3D, mi))
		_converted_nodes += 1
	elif node is CSGPrimitive3D:
		var csg := node as CSGPrimitive3D
		csg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if csg.material is StandardMaterial3D:
			_enforce_psx_material(csg.material as StandardMaterial3D)
		_converted_nodes += 1


func _enforce_psx_environment(env: Environment) -> void:
	# Strip ALL modern post-processing & PBR environment lighting!
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = false
	env.ssao_enabled = false
	env.ssil_enabled = false
	env.ssr_enabled = false
	env.sdfgi_enabled = false
	env.volumetric_fog_enabled = false
	# Flat constant PSX ambient color (zero sky-cubemap PBR IBL reflections!)
	if env.ambient_light_source != Environment.AMBIENT_SOURCE_COLOR and env.ambient_light_source != Environment.AMBIENT_SOURCE_DISABLED:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Strip modern aerial perspective & sun scatter from fog so fog stays crisp PS1 depth-cueing
	env.fog_sun_scatter = 0.0
	env.fog_aerial_perspective = 0.0
	if env.sky != null and env.sky.sky_material is ShaderMaterial:
		var sm := env.sky.sky_material as ShaderMaterial
		sm.set_shader_parameter("sky_quality", int(GRAPHICS_PRESETS[_graphics_preset_index].get("sky_quality", 0)))


func _enforce_psx_material(mat: StandardMaterial3D) -> void:
	if mat == null:
		return
	# Keep unshaded combat/VFX/telegraph/emissive materials strictly unshaded (ULTRAKILL rule!)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	# Convert all lit surfaces to authentic PS1 Gouraud per-vertex shading (zero PBR specular/gloss/normal maps!)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.metallic = 0.0
	mat.roughness = 1.0
	mat.normal_enabled = false
	mat.clearcoat_enabled = false
	mat.rim_enabled = false


func _should_apply_edge_shadow(mi: MeshInstance3D) -> bool:
	if _world_shape_shader == null or mi == null or mi.mesh == null:
		return false
	# Skip skinned characters/enemies/NPCs (keep clean Gouraud skinning)
	if mi.skin != null or mi.get_parent() is Skeleton3D:
		return false
	# Skip terrain, flat decal grids/swatches, organic tree/rock formations, and debug hitbox/hurtbox overlays
	var n: String = mi.name
	if n == "TerrainMesh" or n == "FloorGrid" or n == "ShrineMeadowBase" or n.begins_with("Swatch_") or n.begins_with("Foliage_") or n.begins_with("Bark_"):
		return false
	if n == "SeaArchRockMesh" or n == "SeaArchMossCap" or n == "RockCrownMesh" or n == "HeroTrunk" or n == "HeroCanopy":
		return false
	if n.contains("Terrain") or n.contains("Hitbox") or n.contains("Hurtbox") or n.contains("VisionCone"):
		return false
	# Skip flat plane/quad meshes (decals, blob shadows, mist ribbons, UI bars)
	if mi.mesh is PlaneMesh or mi.mesh is QuadMesh:
		return false
	var aabb := mi.mesh.get_aabb()
	if aabb.size.x < 0.01 or aabb.size.y < 0.01 or aabb.size.z < 0.01:
		return false
	return true


func _can_convert_to_edge_shader(mat: StandardMaterial3D) -> bool:
	if mat == null:
		return false
	if mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return false
	if mat.emission_enabled or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return false
	if mat.cull_mode != BaseMaterial3D.CULL_BACK:
		return false
	return true


func _make_edge_shadow_material(src: StandardMaterial3D, mi: MeshInstance3D) -> ShaderMaterial:
	var aabb := mi.mesh.get_aabb()
	var gs := mi.global_basis.get_scale().abs() if mi.is_inside_tree() else mi.scale.abs()
	var ms := Vector3(maxf(gs.x, 0.01), maxf(gs.y, 0.01), maxf(gs.z, 0.01))
	var tex_id: int = src.albedo_texture.get_instance_id() if src.albedo_texture != null else 0
	var q_pos := Vector3(snappedf(aabb.position.x, 0.05), snappedf(aabb.position.y, 0.05), snappedf(aabb.position.z, 0.05))
	var q_sz := Vector3(snappedf(aabb.size.x, 0.05), snappedf(aabb.size.y, 0.05), snappedf(aabb.size.z, 0.05))
	var q_ms := Vector3(snappedf(ms.x, 0.05), snappedf(ms.y, 0.05), snappedf(ms.z, 0.05))
	var col := src.albedo_color
	var key := "%d|%d_%d_%d|%d|%d_%d|%d_%d_%d|%d_%d_%d|%d_%d_%d" % [
		tex_id,
		int(roundf(col.r * 50.0)), int(roundf(col.g * 50.0)), int(roundf(col.b * 50.0)),
		1 if src.uv1_triplanar else 0,
		int(roundf(src.uv1_scale.x * 20.0)), int(roundf(src.uv1_scale.y * 20.0)),
		int(roundf(q_pos.x * 20.0)), int(roundf(q_pos.y * 20.0)), int(roundf(q_pos.z * 20.0)),
		int(roundf(q_sz.x * 20.0)), int(roundf(q_sz.y * 20.0)), int(roundf(q_sz.z * 20.0)),
		int(roundf(q_ms.x * 20.0)), int(roundf(q_ms.y * 20.0)), int(roundf(q_ms.z * 20.0)),
	]
	if _edge_shader_cache.has(key):
		return _edge_shader_cache[key] as ShaderMaterial

	var sm := ShaderMaterial.new()
	sm.shader = _world_shape_shader
	sm.set_shader_parameter("albedo_color", src.albedo_color)
	if src.albedo_texture != null:
		sm.set_shader_parameter("use_texture", true)
		sm.set_shader_parameter("albedo_texture", src.albedo_texture)
		sm.set_shader_parameter("use_triplanar", src.uv1_triplanar)
		sm.set_shader_parameter("uv_scale", src.uv1_scale)
	else:
		sm.set_shader_parameter("use_texture", false)
	sm.set_shader_parameter("aabb_min", q_pos)
	sm.set_shader_parameter("aabb_size", q_sz)
	sm.set_shader_parameter("mesh_scale", q_ms)
	sm.set_shader_parameter("edge_shadow_strength", EDGE_SHADOW_STRENGTH)
	sm.set_shader_parameter("edge_shadow_width", EDGE_SHADOW_WIDTH)
	_edge_shader_cache[key] = sm
	return sm


func has_edge_shadow_shader(mi: MeshInstance3D) -> bool:
	if mi == null:
		return false
	if mi.material_override is ShaderMaterial:
		var sm := mi.material_override as ShaderMaterial
		if sm.shader == _world_shape_shader:
			return true
	if mi.mesh != null:
		for i in range(mi.mesh.get_surface_count()):
			var ov := mi.get_surface_override_material(i)
			if ov is ShaderMaterial and (ov as ShaderMaterial).shader == _world_shape_shader:
				return true
	return false


func _build_overlay() -> void:
	_overlay = ColorRect.new()
	_overlay.name = "PsxPostOverlay"
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.focus_mode = Control.FOCUS_NONE
	_overlay.color = Color.WHITE

	var sh := load(PSX_POST_SHADER_PATH) as Shader
	if sh != null:
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_overlay.material = _mat
	add_child(_overlay)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_F6:
			if kev.shift_pressed:
				cycle_preset()
			else:
				toggle_psx_pass()
			var vp := get_viewport()
			if vp:
				vp.set_input_as_handled()


func toggle_psx_pass(emit_signal_flag: bool = true) -> bool:
	set_psx_pass_enabled(not is_psx_pass_enabled(), emit_signal_flag)
	return is_psx_pass_enabled()


func set_psx_pass_enabled(on: bool, emit_signal_flag: bool = true) -> void:
	if on:
		var target := _last_enabled_preset_index if (_last_enabled_preset_index >= 0 and _last_enabled_preset_index < PRESETS.size() and bool(PRESETS[_last_enabled_preset_index]["enabled"])) else 0
		apply_preset_index(target, emit_signal_flag)
	else:
		apply_preset_index(DEFAULT_PRESET_INDEX, emit_signal_flag)


func cycle_preset() -> String:
	var next_idx := (_preset_index + 1) % PRESETS.size()
	apply_preset_index(next_idx, true)
	return get_preset_id()


func set_preset(preset_id: String, emit_signal_flag: bool = true) -> bool:
	for i in range(PRESETS.size()):
		if str(PRESETS[i]["id"]) == preset_id:
			apply_preset_index(i, emit_signal_flag)
			return true
	return false


func apply_preset_index(idx: int, emit_signal_flag: bool = true) -> void:
	_preset_index = clampi(idx, 0, PRESETS.size() - 1)
	var p: Dictionary = PRESETS[_preset_index]
	var is_on := bool(p["enabled"])
	if is_on:
		_last_enabled_preset_index = _preset_index
	if _overlay != null:
		_overlay.visible = is_on
	if _mat != null:
		_mat.set_shader_parameter("enabled", is_on)
		_mat.set_shader_parameter("virtual_height", float(p["virtual_height"]))
		_mat.set_shader_parameter("color_levels", float(p["color_levels"]))
		_mat.set_shader_parameter("dither_strength", float(p["dither_strength"]))
		_mat.set_shader_parameter("contrast", float(p["contrast"]))
		_mat.set_shader_parameter("saturation", float(p["saturation"]))
		_mat.set_shader_parameter("shadow_crush", float(p["shadow_crush"]))
	RenderingServer.global_shader_parameter_set(VERTEX_SNAP_GLOBAL, float(p["vertex_snap"]))
	if emit_signal_flag:
		HitboxDebug.log("GFX", "PSX preset -> %s (snap %.0f)" % [str(p["label"]), float(p["vertex_snap"])])
		preset_changed.emit(str(p["id"]), str(p["label"]))


func get_preset_id() -> String:
	return str(PRESETS[_preset_index]["id"])


func get_preset_label() -> String:
	return str(PRESETS[_preset_index]["label"])


func is_psx_pass_enabled() -> bool:
	return bool(PRESETS[_preset_index]["enabled"])


func get_vertex_snap() -> float:
	return float(PRESETS[_preset_index]["vertex_snap"])


func get_shader_param(param_name: String) -> Variant:
	if _mat == null:
		return null
	return _mat.get_shader_parameter(param_name)


# ---------------------------------------------------------------------------
# GRAPHICS / FOG & RENDER-RADIUS PRESETS (Live-Swappable via Pause Menu)
# ---------------------------------------------------------------------------

func get_graphics_preset() -> Dictionary:
	return GRAPHICS_PRESETS[_graphics_preset_index]


func get_graphics_preset_id() -> String:
	return str(GRAPHICS_PRESETS[_graphics_preset_index]["id"])


func get_graphics_preset_label() -> String:
	return str(GRAPHICS_PRESETS[_graphics_preset_index]["label"])


func cycle_graphics_preset(step: int = 1) -> String:
	var next_idx := wrapi(_graphics_preset_index + step, 0, GRAPHICS_PRESETS.size())
	apply_graphics_preset_index(next_idx, true)
	return get_graphics_preset_id()


func set_graphics_preset(preset_id: String, emit_signal_flag: bool = true) -> bool:
	for i in range(GRAPHICS_PRESETS.size()):
		if str(GRAPHICS_PRESETS[i]["id"]) == preset_id:
			apply_graphics_preset_index(i, emit_signal_flag)
			return true
	return false


func apply_graphics_preset_index(idx: int, emit_signal_flag: bool = true) -> void:
	_graphics_preset_index = clampi(idx, 0, GRAPHICS_PRESETS.size() - 1)
	var p: Dictionary = GRAPHICS_PRESETS[_graphics_preset_index]
	# Immediately update sky_quality on current scene's WorldEnvironment if present
	var tree := get_tree()
	if tree != null and tree.current_scene != null:
		var we := tree.current_scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null and we.environment != null and we.environment.sky != null and we.environment.sky.sky_material is ShaderMaterial:
			(we.environment.sky.sky_material as ShaderMaterial).set_shader_parameter("sky_quality", int(p.get("sky_quality", 0)))
	if emit_signal_flag:
		HitboxDebug.log("GFX", "Fog / Render preset -> %s (fog %.0f..%.0fm, far %.0fm)" % [
			str(p["label"]), float(p["fog_begin"]), float(p["fog_end"]), float(p["camera_far"])
		])
		graphics_preset_changed.emit(str(p["id"]), p)


func get_edge_shader_cache_size() -> int:
	return _edge_shader_cache.size()
