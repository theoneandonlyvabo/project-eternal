shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_disabled;

// ETERNAFALL — Pure PSX Sharp 1-Triangle Grass Blade Shader (30 TPS Wind + Player Parting)
// Razor-sharp defined 3D polygonal 1-triangle grass blades grouped in wild jabrik 3D tufts
// (ZERO Minecraft blocky alpha-cutout edges!), textured with our constrained 16x16 Nearest
// 4x4-Bayer-dithered Elden Ring grass blade texture, 30 TPS wind gusts, and radial player parting.

uniform sampler2D flake_texture : source_color, filter_nearest, repeat_disable;
uniform float wind_strength : hint_range(0.0, 0.4) = 0.16;
uniform float wind_speed : hint_range(0.0, 6.0) = 2.1;
uniform vec2 wind_dir = vec2(0.82, 0.57);
uniform float gust_scale : hint_range(0.05, 1.5) = 0.34;
uniform vec3 player_world_pos = vec3(9999.0, 9999.0, 9999.0);
uniform float bend_radius : hint_range(0.2, 2.5) = 1.05;
uniform float bend_strength : hint_range(0.0, 0.9) = 0.42;

varying vec3 v_inst_color;

void vertex() {
	v_inst_color = COLOR.rgb;
	// Quantize shader time to 30 TPS for authentic retro cadence
	float t = floor(TIME * 30.0) / 30.0;
	vec3 world_origin = MODEL_MATRIX[3].xyz;
	// Root (UV.y=1) stays pinned to ground; sharp tip (UV.y=0) bends cleanly
	float flex = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.35);

	// 1. Rolling 30 TPS wind gusts across the meadow
	float phase = dot(world_origin.xz, wind_dir) * gust_scale + t * wind_speed;
	float wave = sin(phase) + 0.45 * cos(phase * 1.9 + world_origin.x * 0.45 - world_origin.z * 0.38);
	float sway = wave * wind_strength * flex;
	vec3 world_push = vec3(wind_dir.x * sway, -abs(sway) * 0.24, wind_dir.y * sway);

	// 2. Player-parting radial bend (tall jabrik blades part organically around Eterna's legs!)
	vec2 away_xz = world_origin.xz - player_world_pos.xz;
	float dist_p = length(away_xz);
	float y_diff = abs(world_origin.y - player_world_pos.y);
	if (dist_p < bend_radius && y_diff < 1.6) {
		float falloff = 1.0 - (dist_p / max(bend_radius, 0.05));
		falloff = falloff * falloff;
		vec2 push_dir = (dist_p > 0.01) ? (away_xz / dist_p) : wind_dir;
		float p_amt = falloff * bend_strength * flex;
		world_push.x += push_dir.x * p_amt;
		world_push.z += push_dir.y * p_amt;
		world_push.y -= p_amt * 0.34;
	}

	// Project world push cleanly into local blade axes (compensating slender width vs tall height scale)
	vec3 bx = normalize(MODEL_MATRIX[0].xyz);
	vec3 by = normalize(MODEL_MATRIX[1].xyz);
	vec3 bz = normalize(MODEL_MATRIX[2].xyz);
	vec3 local_push = vec3(dot(world_push, bx), dot(world_push, by), dot(world_push, bz));
	vec3 inv_scale = vec3(
		1.0 / max(length(MODEL_MATRIX[0].xyz), 0.02),
		1.0 / max(length(MODEL_MATRIX[1].xyz), 0.02),
		1.0 / max(length(MODEL_MATRIX[2].xyz), 0.02)
	);
	VERTEX += local_push * inv_scale;
}

void fragment() {
	// 100% opaque sharp polygonal blade + constrained 16x16 Nearest 4x4-dithered PSX texture!
	vec3 tex = texture(flake_texture, UV).rgb;
	float root_fade = mix(0.76, 1.12, clamp(1.0 - UV.y, 0.0, 1.0));
	ALBEDO = clamp(tex * v_inst_color * root_fade, vec3(0.0), vec3(1.0));
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
