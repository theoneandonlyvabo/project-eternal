shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_disabled;

// ETERNAFALL — Ballistic ULTRAKILL Blood Droplet & Ribbon Shader (GL Compatibility)
// Velocity-stretched droplets rendered in a single pooled MultiMeshInstance3D.
// Moody dark-fantasy arterial crimson with subtle motion readability (never neon red).

#include "res://assets/shaders/psx_vertex_snap.gdshaderinc"

uniform sampler2D droplet_texture : source_color, filter_nearest, repeat_disable;
uniform float alpha_cutoff : hint_range(0.05, 0.95) = 0.36;

void vertex() {
	POSITION = psx_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), psx_vertex_snap, VIEWPORT_SIZE);
}

void fragment() {
	vec4 tex = texture(droplet_texture, UV);
	if (tex.a < alpha_cutoff) {
		discard;
	}
	vec3 col = tex.rgb * COLOR.rgb;
	ALBEDO = col;
	// Clear motion readability in twilight/dungeons while staying desaturated dark-fantasy crimson (never neon!)
	EMISSION = col * 0.40;
	ROUGHNESS = 0.65;
	METALLIC = 0.0;
}
