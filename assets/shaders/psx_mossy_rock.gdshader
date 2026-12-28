shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back;

// ETERNAFALL — Pure PSX Organic Mossy Rock Triplanar Shader (GL Compatibility)
// Uses continuous per-boulder normalized height (UV2.y) + PS1 pixel-snapped 3D organic noise
// + rock-crevice luminance height breakup so moss drapes organically OVER flat-faceted boulder
// rims onto upper flanks while bare grey bedrock pokes naturally through the flat top —
// completely eliminating the hard 90-deg "Minecraft grass block" polygon cutoff!

#include "res://assets/shaders/psx_vertex_snap.gdshaderinc"

uniform sampler2D tex_rock : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_moss : source_color, filter_nearest, repeat_enable;

uniform float rock_uv_scale = 0.30;
uniform float moss_uv_scale = 0.36;
uniform vec3 rock_tint : source_color = vec3(0.76, 0.82, 0.80);
uniform vec3 moss_tint : source_color = vec3(1.04, 1.12, 0.68);
uniform float moss_coverage : hint_range(0.0, 1.0) = 0.44;
uniform float pixel_grid : hint_range(1.0, 8.0) = 3.2;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying float v_rock_h;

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

vec3 sample_triplanar(sampler2D tex, vec3 wp, vec3 an, float scale) {
	// Crisp dominant-axis PS1 triplanar (no blurry blend wash, zero triangle UV stretch!)
	if (an.y >= an.x && an.y >= an.z) {
		return texture(tex, wp.xz * scale).rgb;
	} else if (an.x >= an.z) {
		return texture(tex, wp.zy * scale).rgb;
	}
	return texture(tex, wp.xy * scale).rgb;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_rock_h = UV2.y;
	POSITION = psx_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), psx_vertex_snap, VIEWPORT_SIZE);
}

void fragment() {
	vec3 n = normalize(v_world_normal);
	vec3 an = abs(n);
	float up_n = clamp(n.y, 0.0, 1.0);

	vec3 rock_col = sample_triplanar(tex_rock, v_world_pos, an, rock_uv_scale) * rock_tint;
	vec3 moss_col = sample_triplanar(tex_moss, v_world_pos, an, moss_uv_scale) * moss_tint;

	// Luminance-based crevice height: moss settles into darker stone fissures while bright ridges stay bare rock!
	float rock_h = dot(rock_col, vec3(0.30, 0.50, 0.20));
	float moss_h = dot(moss_col, vec3(0.30, 0.50, 0.20));

	// PS1 pixel-snapped blocky organic noise in world space
	vec3 px_p = floor(v_world_pos * pixel_grid) / pixel_grid;
	// Bold macro patches across rock tops so fractured bedrock pokes cleanly through moss!
	float n_macro = vnoise(px_p.xz * 0.26 + vec2(px_p.y * 0.16 + 4.3, -px_p.y * 0.14 + 9.1));
	// Vertical creeping moss tongues draping smoothly over upper rims onto side walls
	float n_drip = vnoise(vec2(px_p.x * 0.62 + px_p.z * 0.62 + 13.7, px_p.x * 0.44 - px_p.z * 0.44 + 2.9));
	// Chunky PS1 texel breakup along every stone/moss border
	float n_fine = vnoise(px_p.xz * 1.25 + vec2(px_p.y * 0.90, -px_p.y * 0.72));

	// Continuous height across top-to-side rims (v_rock_h has ZERO jump across flat-faceted ridges!)
	// + bold macro rock-poke patches across flat tops so grey stone shows cleanly through the moss!
	float h_drape = smoothstep(0.40, 0.84, v_rock_h + (n_drip - 0.50) * 0.36);
	float up_bonus = smoothstep(0.25, 0.88, up_n) * 0.14;
	float score = h_drape * 0.66
		+ up_bonus
		+ (n_macro - 0.50) * 1.24
		+ (n_fine - 0.50) * 0.38
		+ (0.48 - rock_h) * 0.52
		+ (moss_h - 0.36) * 0.16
		+ (moss_coverage - 0.50) * 0.72;

	// Never grow moss on true underside overhangs (n.y < -0.15) or deeply buried base skirt (v_rock_h < 0.28)
	float base_guard = smoothstep(0.22, 0.44, v_rock_h + (n_drip - 0.50) * 0.24) * smoothstep(-0.18, 0.02, n.y);
	// Chunky retro stepped transition (crisp PS1 blocks, zero smooth modern blur!)
	float m_moss = smoothstep(0.56, 0.74, score) * base_guard;

	// Subtle damp lichen darkening right at the rock-to-moss border
	float damp_rim = smoothstep(0.08, 0.45, m_moss) * (1.0 - smoothstep(0.55, 0.94, m_moss));
	vec3 base_stone = rock_col * mix(1.0, 0.84, damp_rim);

	// Gentle chunky PS1 value variation across large rock masses
	float macro_step = floor(n_macro * 4.0) / 4.0;
	float facet_shade = mix(0.90, 1.04, clamp(up_n * 0.55 + 0.45, 0.0, 1.0)) * (0.93 + 0.12 * macro_step);

	ALBEDO = mix(base_stone, moss_col, m_moss) * facet_shade;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
