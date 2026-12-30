shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

// ETERNAFALL — Breathing Glowing Interactable Outline (replaces floating arcade cones/diamonds!)
// Hybrid normal + radial vertex inflation keeps sharp low-poly PSX box/chest/book corners watertight.

uniform vec4 outline_color : source_color = vec4(1.0, 0.90, 0.56, 1.0);
uniform float outline_width : hint_range(0.004, 0.08) = 0.022;
uniform float breath_speed : hint_range(0.5, 6.0) = 2.4;
uniform float breath_min : hint_range(0.3, 1.0) = 0.58;
uniform float breath_max : hint_range(0.8, 1.8) = 1.28;

void vertex() {
	// Quantized 30 TPS PSX breathing pulse
	float qt = floor(TIME * 30.0) / 30.0;
	float wave = 0.5 + 0.5 * sin(qt * breath_speed);
	float w = outline_width * mix(0.78, 1.22, wave);
	vec3 radial = normalize(VERTEX + vec3(0.0001, 0.0001, 0.0001));
	vec3 dir = normalize(mix(NORMAL, radial, 0.38));
	VERTEX += dir * w;
}

void fragment() {
	float qt = floor(TIME * 30.0) / 30.0;
	float wave = 0.5 + 0.5 * sin(qt * breath_speed);
	float glow = mix(breath_min, breath_max, wave);
	ALBEDO = outline_color.rgb * glow;
}
