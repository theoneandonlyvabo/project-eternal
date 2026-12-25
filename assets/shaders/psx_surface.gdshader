shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back;

// ETERNAFALL — Reusable ULTRAKILL / PSX Low-Poly Surface Shader (GL Compatibility)
// Crisp Nearest albedo sampling, flat/vertex lighting, zero glossy plastic specular,
// optional subtle clip-space vertex snapping (default 0.0 = off for long RPG comfort).

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform vec2 uv_offset = vec2(0.0, 0.0);
uniform bool use_alpha_scissor = false;
uniform float alpha_scissor_threshold : hint_range(0.0, 1.0) = 0.5;
uniform float vertex_snap_res : hint_range(0.0, 480.0) = 0.0;
uniform vec3 emission_color : source_color = vec3(0.0, 0.0, 0.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;

void vertex() {
	UV = UV * uv_scale + uv_offset;
	if (vertex_snap_res > 1.0) {
		vec4 clip_pos = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		vec2 snap_grid = vec2(vertex_snap_res * 1.7778, vertex_snap_res);
		clip_pos.xy = floor((clip_pos.xy / max(clip_pos.w, 0.001)) * snap_grid + 0.5) / snap_grid * clip_pos.w;
		POSITION = clip_pos;
	}
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV) * albedo_color;
	if (use_alpha_scissor && tex.a < alpha_scissor_threshold) {
		discard;
	}
	ALBEDO = tex.rgb;
	ROUGHNESS = 0.94;
	METALLIC = 0.0;
	if (emission_energy > 0.001) {
		EMISSION = emission_color * emission_energy;
	}
}
