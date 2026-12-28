shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back;

// ETERNAFALL — Pure PSX 4-Layer Stacked Natural Terrain Splat Shader (GL Compatibility)
// True geological stacking order (Tomb Raider / PS1-PS2 retro fantasy ground blending):
//   Layer 0 (Base) : Bedrock / Cliff Stone (tex_stone — always underneath everything)
//   Layer 1        : Mossy Moorland Grass (tex_grass, COLOR.g) creeping organically over stone
//   Layer 2        : Damp Earth / Clay / Coastal Sand (tex_dirt, COLOR.r) over grass & stone
//   Layer 3 (Top)  : Weathered Cobble / Flagstone Pavement (tex_pavement, COLOR.a) embedded in dirt/moss
//   Baked Depth    : COLOR.b carries per-vertex crevice AO, cliff-foot shadow & wet shoreline darkening!
// Transitions use PSX-snapped organic noise + texture luminance height breakup (zero jagged triangle steps!).

#include "res://assets/shaders/psx_vertex_snap.gdshaderinc"

uniform sampler2D tex_stone : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_grass : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_dirt : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_pavement : source_color, filter_nearest, repeat_enable;

uniform float uv_scale = 0.46;
uniform vec3 stone_tint : source_color = vec3(0.84, 0.88, 0.90);
uniform vec3 grass_tint : source_color = vec3(0.84, 0.88, 0.62);
uniform vec3 dirt_tint : source_color = vec3(0.96, 0.86, 0.72);
uniform vec3 pavement_tint : source_color = vec3(1.66, 1.60, 1.44);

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

	// Clean dominant-axis cliff-wall projection for Layer 0 rock (ZERO vertical stretch & ZERO 50/50 ghosting!):
	// Any cliff steeper than ~28 deg (wn.y < 0.88) uses crisp single-axis vertical wall UVs (ZY or XY).
	vec3 wn = abs(normalize(v_world_normal));
	vec2 side_uv = (wn.x >= wn.z) ? v_world_pos.zy : v_world_pos.xy;
	vec3 stone_side = texture(tex_stone, side_uv * (uv_scale * 0.65)).rgb;
	vec3 stone_top  = texture(tex_stone, wuv * 0.72).rgb;
	float cliff_side_w = 1.0 - smoothstep(0.78, 0.90, wn.y);
	vec3 stone_col = mix(stone_top, stone_side, cliff_side_w) * stone_tint;

	vec3 grass_col = texture(tex_grass, wuv * 1.00).rgb * grass_tint;
	vec3 dirt_col  = texture(tex_dirt,  wuv * 1.05).rgb * dirt_tint;
	vec3 pave_col  = texture(tex_pavement, wuv * 1.15).rgb * pavement_tint;

	// Texture-derived micro-height (luminance) so raised stones/grass tufts break seams naturally
	float stone_h = dot(stone_col, vec3(0.3, 0.5, 0.2));
	float grass_h = dot(grass_col, vec3(0.3, 0.5, 0.2));
	float dirt_h  = dot(dirt_col,  vec3(0.3, 0.5, 0.2));
	float pave_h  = dot(pave_col,  vec3(0.3, 0.5, 0.2));

	// Untamed 3-scale organic breakup (macro wild patches + medium turf clumps + PSX stepped micro border!)
	// Makes abandoned footpaths, meadow edges & cliff lips look neglected and overgrown — never ruler-neat!
	vec2 px_pos = floor(v_world_pos.xz * 6.0) / 6.0;
	float n_macro = vnoise(px_pos * 0.052 + vec2(3.1, 8.7));
	float n_med   = vnoise(px_pos * 0.19  + vec2(11.4, 2.9));
	float n_fine  = vnoise(px_pos * 0.78  + vec2(7.3, 4.1));
	float n_patch = vnoise(px_pos * 0.088 + vec2(23.7, 14.2));
	float organic = (n_macro * 0.44 + n_med * 0.36 + n_fine * 0.20) * 0.70 - 0.35;

	// Per-vertex interpolated layer weights:
	//   G = Grass | R = Dirt/Sand/Clay | A = Cobble Pavement | B = Baked AO/Wetness
	float w_grass = clamp(v_layers.g, 0.0, 1.0);
	float w_dirt  = clamp(v_layers.r, 0.0, 1.0);
	float w_pave  = clamp(v_layers.a, 0.0, 1.0);
	// Lower floor (0.24) enables Legend 64 vertex-paint shadow/fog darkening inside Sea Cave cove & cliff recesses!
	float ao      = clamp(v_layers.b, 0.24, 1.08);

	// 1. Start from Layer 0: Base Stone / Bedrock
	vec3 col = stone_col;

	// 2. Stack Layer 1: Wild Overgrown Grass over Base Stone
	// Ragged mossy turf fingers spill unevenly over cliff rims, while occasional bare rock pokes through wild flats!
	float rock_poke = smoothstep(0.70, 0.86, n_patch) * 0.34 * smoothstep(0.78, 0.94, wn.y);
	float m_grass = smoothstep(0.18, 0.74, w_grass + organic - rock_poke + (grass_h - stone_h) * 0.26);
	float grass_rim = m_grass * (1.0 - m_grass) * 4.0;
	col = mix(col, grass_col, m_grass);
	col *= (1.0 - grass_rim * 0.14);

	// 3. Stack Layer 2: Neglected Earth / Overgrown Footpaths / Wild Meadow Soil Patches
	// Grass reclaims irregular chunks of abandoned trails (macro/med breakup), while natural worn earth pokes through meadows!
	float trail_overgrowth = smoothstep(0.52, 0.82, n_macro * 0.6 + n_med * 0.4) * 0.36 * w_grass;
	float wild_meadow_soil = smoothstep(0.68, 0.86, n_macro * 0.55 + (1.0 - n_patch) * 0.45) * 0.42 * smoothstep(0.84, 0.94, wn.y) * w_grass;
	float eff_dirt = max(w_dirt - trail_overgrowth, wild_meadow_soil);
	float m_dirt = smoothstep(0.22, 0.74, eff_dirt - organic * 0.78 + (dirt_h - 0.42) * 0.24);
	float dirt_rim = m_dirt * (1.0 - m_dirt) * 4.0;
	col = mix(col, dirt_col, m_dirt);
	col *= (1.0 - dirt_rim * 0.11);

	// 4. Stack Layer 3: Sparse Broken Flagstones poking irregularly through abandoned road mud & riverbeds
	float m_pave = smoothstep(0.32, 0.76, w_pave + (pave_h - 0.36) * 0.40 + organic * 0.65);
	col = mix(col, pave_col, m_pave);

	// True organic macro weathering (replaces periodic sine waves so wide plateaus feel naturally wind-swept!)
	float macro_w = vnoise(v_world_pos.xz * 0.024 + vec2(5.2, 1.9)) * 0.65 + n_macro * 0.35;
	float macro = 0.84 + 0.24 * macro_w;
	vec3 shadow_tint = mix(vec3(0.84, 0.90, 0.96), vec3(1.0), clamp((ao - 0.45) / 0.55, 0.0, 1.0));
	ALBEDO = col * macro * ao * shadow_tint;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
