shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_disabled;

// ETERNAFALL — High-Res Dark-Fantasy Surface Blood Stain Shader (GL Compatibility)
// World-lit Gouraud shading (sits naturally inside twilight/dungeon lighting instead of neon glow),
// wet-to-dried crimson transition, fast impact pop-in, subtle vertical wall gravity drip,
// and synchronized PS1 vertex snap via global `psx_vertex_snap`.

#include "res://assets/shaders/psx_vertex_snap.gdshaderinc"

uniform sampler2D splat_texture : source_color, filter_nearest, repeat_disable;
uniform vec4 fresh_color : source_color = vec4(0.62, 0.095, 0.090, 1.0);
uniform vec4 dried_color : source_color = vec4(0.45, 0.076, 0.074, 1.0);
uniform float dry_amount : hint_range(0.0, 1.0) = 0.0;
uniform float pop_scale : hint_range(0.15, 1.25) = 1.0;
uniform float drip_slide : hint_range(0.0, 0.35) = 0.0;
uniform float alpha_cutoff : hint_range(0.05, 0.95) = 0.40;

void vertex() {
	POSITION = psx_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), psx_vertex_snap, VIEWPORT_SIZE);
}

void fragment() {
	// Impact wet pop-in expands from center UV (0.5, 0.5)
	vec2 centered_uv = (UV - vec2(0.5)) / max(pop_scale, 0.15) + vec2(0.5);
	// Subtle downward gravity sag on vertical wall splatters (pull texture upward so drips slide down +V)
	centered_uv.y -= drip_slide * smoothstep(0.28, 0.95, centered_uv.y);

	if (centered_uv.x < 0.0 || centered_uv.x > 1.0 || centered_uv.y < 0.0 || centered_uv.y > 1.0) {
		discard;
	}

	vec4 tex = texture(splat_texture, centered_uv);
	if (tex.a < alpha_cutoff) {
		discard;
	}

	// Texture R = arterial thickness/clot value (darker outer meniscus rim & deep pooled core)
	// Texture G = subtle wet sheen mask (fades away smoothly as stain dries matte)
	vec3 base_tint = mix(fresh_color.rgb, dried_color.rgb, dry_amount);
	float wet_lift = tex.g * (1.0 - dry_amount) * 0.11;
	vec3 blood_col = base_tint * tex.r + vec3(wet_lift, wet_lift * 0.28, wet_lift * 0.26);

	ALBEDO = blood_col;
	// Restrained ambient floor keeps dried blood readable over dark mud & twilight shadows without neon glow!
	EMISSION = blood_col * mix(0.24, 0.14, dry_amount);
	ROUGHNESS = mix(0.52, 0.96, dry_amount);
	METALLIC = 0.0;
}
