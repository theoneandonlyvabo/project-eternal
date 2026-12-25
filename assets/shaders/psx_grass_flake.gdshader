shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_disabled;

// ETERNAFALL — Pure PSX 1-Triangle Vertical Grass Flake Shader (30 TPS Wind Sway)
// Uses crisp 64x64 Nearest ALPHA_SCISSOR tuft texture, Gouraud per-vertex lighting,
// per-instance MultiMesh tone modulation (COLOR), and rolling world-space 30 TPS wind gusts
// where roots (UV.y = 1) stay planted and tips (UV.y = 0) sway organically.

uniform sampler2D flake_texture : source_color, filter_nearest, repeat_disable;
uniform float alpha_scissor : hint_range(0.1, 0.9) = 0.42;
uniform float wind_strength : hint_range(0.0, 0.4) = 0.11;
uniform float wind_speed : hint_range(0.0, 6.0) = 2.0;
uniform vec2 wind_dir = vec2(0.82, 0.57);
uniform float gust_scale : hint_range(0.05, 1.5) = 0.34;

varying vec3 v_inst_color;

void vertex() {
	v_inst_color = COLOR.rgb;
	// Quantize shader time to 30 TPS for authentic retro animation cadence!
	float t = floor(TIME * 30.0) / 30.0;
	vec3 world_origin = MODEL_MATRIX[3].xyz;
	// Tip flexibility: 0 at rooted base (UV.y = 1.0), 1 at upper tips (UV.y = 0.0)
	float flex = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.55);

	// Rolling Ghibli / Limgrave meadow wind wave + subtle high-frequency flutter
	float phase = dot(world_origin.xz, wind_dir) * gust_scale + t * wind_speed;
	float wave = sin(phase) + 0.42 * cos(phase * 1.9 + world_origin.x * 0.45 - world_origin.z * 0.38);
	float sway = wave * wind_strength * flex;

	// Project world wind vector onto orthonormalized local blade axes (handles non-uniform blade scale cleanly!)
	vec3 bx = normalize(MODEL_MATRIX[0].xyz);
	vec3 by = normalize(MODEL_MATRIX[1].xyz);
	vec3 bz = normalize(MODEL_MATRIX[2].xyz);
	vec3 world_push = vec3(wind_dir.x * sway, -abs(sway) * 0.28, wind_dir.y * sway);
	vec3 local_push = vec3(dot(world_push, bx), dot(world_push, by), dot(world_push, bz));
	// Compensate for local instance scale so wind amplitude stays consistent in world meters
	vec3 inv_scale = vec3(
		1.0 / max(length(MODEL_MATRIX[0].xyz), 0.05),
		1.0 / max(length(MODEL_MATRIX[1].xyz), 0.05),
		1.0 / max(length(MODEL_MATRIX[2].xyz), 0.05)
	);
	VERTEX += local_push * inv_scale;
}

void fragment() {
	vec4 tex = texture(flake_texture, UV);
	if (tex.a < alpha_scissor) {
		discard;
	}
	// Subtle baked root darkening + per-instance organic tone variation
	float root_fade = mix(0.76, 1.08, clamp(1.0 - UV.y, 0.0, 1.0));
	ALBEDO = clamp(tex.rgb * v_inst_color * root_fade, vec3(0.0), vec3(1.0));
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
