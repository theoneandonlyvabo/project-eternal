shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back;

// ETERNAFALL — Pure PSX 4-Layer Stacked Natural Terrain Splat Shader (GL Compatibility)
// True geological stacking order (Tomb Raider / PS1-PS2 retro fantasy ground blending):
//   Layer 0 (Base) : Bedrock / Cliff Stone (tex_stone — always underneath everything)
//   Layer 1        : Mossy Moorland Grass (tex_grass, COLOR.g) creeping organically over stone
//   Layer 2        : Damp Earth / Clay / Coastal Sand (tex_dirt, COLOR.r) over grass & stone
//   Layer 3        : Wet Cobble Riverbeds (tex_pavement, COLOR.a)
//   Layer 4 (Road) : Crisp Fragment-Precision Pure Dirt Pathway (tex_features.r) — unmistakable & continuous across 8m cells!
//   Baked Depth    : COLOR.b carries per-vertex crevice AO, cliff-foot shadow & wet shoreline darkening!
// Transitions use PSX-snapped organic noise + texture luminance height breakup (zero jagged triangle steps!).

#include "res://assets/shaders/psx_vertex_snap.gdshaderinc"

uniform sampler2D tex_stone : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_grass : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_dirt : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_pavement : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_features : filter_linear, repeat_disable;

uniform float uv_scale = 0.46;
uniform vec3 stone_tint : source_color = vec3(0.84, 0.88, 0.90);
uniform vec3 grass_tint : source_color = vec3(0.84, 0.88, 0.62);
uniform vec3 dirt_tint : source_color = vec3(0.96, 0.86, 0.72);
uniform vec3 pavement_tint : source_color = vec3(1.66, 1.60, 1.44);
uniform vec3 road_dirt_tint : source_color = vec3(1.68, 1.54, 1.28);
uniform float use_feature_road = 0.0;
uniform vec4 feature_world_bounds = vec4(-720.0, -464.0, 1440.0, 928.0);
// Southern Graveyard Zone biome tint (weathered greyish/dead grass & ash-weathered soil!)
uniform float graveyard_biome_enabled = 0.0;
uniform float graveyard_z_start = 104.0;
uniform float graveyard_x_min = -260.0;
uniform float graveyard_x_max = 520.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec4 v_layers;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_layers = COLOR;
	// POSITION must be written unconditionally (Godot leaves it undefined in untaken branches);
	// psx_snap_clip() passes the clip position through untouched when snap is off.
	POSITION = psx_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), psx_vertex_snap, VIEWPORT_SIZE);
}

void fragment() {
	vec2 wuv = v_world_pos.xz * uv_scale;

	// Dominant-axis cliff projection for Layer 0 rock (crisp chunky PS1 pixel blocks, zero vertical stretch!)
	vec3 wn = abs(normalize(v_world_normal));
	vec2 side_uv = (wn.x >= wn.z) ? v_world_pos.zy : v_world_pos.xy;
	vec3 stone_side = texture(tex_stone, side_uv * (uv_scale * 0.80)).rgb;
	vec3 stone_top  = texture(tex_stone, wuv * 0.86).rgb;
	float cliff_side_w = step(0.18, 1.0 - wn.y);
	vec3 stone_col = mix(stone_top, stone_side, cliff_side_w) * stone_tint;

	vec3 grass_col = texture(tex_grass, wuv * 1.00).rgb * grass_tint;
	vec3 dirt_col  = texture(tex_dirt,  wuv * 1.05).rgb * dirt_tint;
	vec3 pave_col  = texture(tex_pavement, wuv * 1.12).rgb * pavement_tint;

	// Texture-derived micro-height (luminance) for chunky retro PS1 edge breakup
	float stone_h = dot(stone_col, vec3(0.3, 0.5, 0.2));
	float grass_h = dot(grass_col, vec3(0.3, 0.5, 0.2));
	float dirt_h  = dot(dirt_col,  vec3(0.3, 0.5, 0.2));
	float pave_h  = dot(pave_col,  vec3(0.3, 0.5, 0.2));

	// Coarse PS1 texel-stepped organic breakup (crisp retro pixel blocks instead of smooth modern blur!)
	vec2 px_pos = floor(v_world_pos.xz * 2.2) / 2.2;
	float n_macro = vnoise(px_pos * 0.055 + vec2(3.1, 8.7));
	float n_fine  = vnoise(px_pos * 0.42  + vec2(7.3, 4.1));
	float n_patch = vnoise(px_pos * 0.092 + vec2(23.7, 14.2));
	float organic = (n_macro * 0.55 + n_fine * 0.45) * 0.54 - 0.27;

	// Per-vertex interpolated layer weights:
	//   G = Grass | R = Dirt/Sand/Clay | A = Cobble Pavement | B = Baked AO/Wetness
	float w_grass = clamp(v_layers.g, 0.0, 1.0);
	float w_dirt  = clamp(v_layers.r, 0.0, 1.0);
	float w_pave  = clamp(v_layers.a, 0.0, 1.0);
	float ao      = clamp(v_layers.b, 0.24, 1.08);

	// 1. Base Layer 0: Chunky Fractured Bedrock / Cliff Rock
	vec3 col = stone_col;

	// 2. Layer 1: Crisp Stepped PS1 Grass over Stone (tighter threshold -> bold low-poly plateau edge!)
	float rock_poke = smoothstep(0.72, 0.84, n_patch) * 0.30 * smoothstep(0.78, 0.92, wn.y);
	float m_grass = smoothstep(0.32, 0.56, w_grass + organic - rock_poke + (grass_h - stone_h) * 0.28);
	col = mix(col, grass_col, m_grass);

	// 3. Layer 2: Shore & Riverbank Damp Earth (no random meadow blotches competing with the main pathway!)
	float m_dirt = smoothstep(0.36, 0.58, w_dirt - organic * 0.55 + (dirt_h - 0.42) * 0.22);
	col = mix(col, dirt_col, m_dirt);

	// 4. Layer 3: Wet Riverbed Cobbles
	float m_pave = smoothstep(0.38, 0.62, w_pave + (pave_h - 0.36) * 0.38 + organic * 0.55);
	col = mix(col, pave_col, m_pave);

	// 5. Layer 4 (Top): Organic Asymmetric Domain-Warped Wilderness Footpath (fast 2-noise PS1 warp!)
	if (use_feature_road > 0.5) {
		vec2 road_pos = floor(v_world_pos.xz * 2.5) / 2.5;
		float wn_a = vnoise(road_pos * 0.040 + vec2(3.7, 11.2)) - 0.5;
		float wn_b = vnoise(road_pos * 0.145 + vec2(14.9, 9.7)) - 0.5;
		vec2 warped_pos = road_pos + vec2(wn_a * 4.8 + wn_b * 2.6, (n_patch - 0.5) * 4.6 - wn_b * 2.4);
		vec2 ft_sz = vec2(textureSize(tex_features, 0));
		vec2 ft_uv_raw = clamp((warped_pos - feature_world_bounds.xy) / feature_world_bounds.zw, vec2(0.0), vec2(1.0));
		vec2 ft_uv = (ft_uv_raw * (ft_sz - 1.0) + 0.5) / ft_sz;
		vec4 ft = texture(tex_features, ft_uv);
		float on_land = smoothstep(0.28, 0.62, ft.a);
		float on_walkable = smoothstep(0.52, 0.72, wn.y);
		float ford_dip = 1.0 - smoothstep(0.45, 0.85, ft.g) * 0.65;
		float road_raw = ft.r * on_land * on_walkable * ford_dip;

		float width_asym = wn_a * 0.24;
		float tuft_reclaim = smoothstep(0.52, 0.84, wn_b + 0.5) * 0.34;
		float road_jitter = (n_fine - 0.5) * 0.22 + (n_macro - 0.5) * 0.14 + width_asym;
		float road_edge = road_raw + road_jitter - tuft_reclaim * (1.0 - road_raw * 0.42);

		float m_shoulder = smoothstep(0.14, 0.40, road_edge);
		float m_road = smoothstep(0.32, 0.58, road_edge);
		vec3 road_tex = texture(tex_dirt, wuv * 1.18).rgb * road_dirt_tint;
		float center_wear = smoothstep(0.52, 0.90, road_raw);
		road_tex *= mix(0.88, 1.06, center_wear);
		vec3 loam_edge = mix(grass_col, road_tex, 0.48) * 0.86;
		col = mix(col, loam_edge, m_shoulder * 0.78);
		col = mix(col, road_tex, m_road);
	}

	// Quantized PS1 facet-preserving ambient shade with cool storm-slate shadows (#192324/#313F3F)!
	float macro_step = floor(n_macro * 4.0) / 4.0;
	float macro = 0.90 + 0.14 * macro_step;
	vec3 shadow_tint = mix(vec3(0.76, 0.86, 0.88), vec3(1.0), clamp((ao - 0.45) / 0.55, 0.0, 1.0));
	vec3 final_col = col * macro * ao * shadow_tint;

	// Desaturated, weathered, half-dead greyish ash-olive grass & dusty grey soil inside Southern Graveyard Zone!
	if (graveyard_biome_enabled > 0.5) {
		float gy_noise = (n_macro - 0.5) * 28.0 + (n_patch - 0.5) * 16.0;
		float gy_z = smoothstep(graveyard_z_start - 18.0, graveyard_z_start + 34.0, v_world_pos.z + gy_noise);
		float gy_x = smoothstep(graveyard_x_min - 24.0, graveyard_x_min + 28.0, v_world_pos.x)
		           * (1.0 - smoothstep(graveyard_x_max - 28.0, graveyard_x_max + 24.0, v_world_pos.x));
		float gy_w = clamp(gy_z * gy_x, 0.0, 1.0);
		if (gy_w > 0.005) {
			float lum = dot(final_col, vec3(0.299, 0.587, 0.114));
			vec3 dead_ash = vec3(lum * 0.90, lum * 0.93, lum * 0.92) * vec3(0.78, 0.80, 0.80);
			final_col = mix(final_col, mix(final_col, dead_ash, 0.85), gy_w);
		}
	}

	ALBEDO = final_col;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
