shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_disabled;

// ETERNAFALL — Pure PSX Oversized 1-Triangle Jabrik Grass Flake Shader (30 TPS Wind + Player Parting)
// Renders a full unclipped 32x32 Nearest ALPHA_SCISSOR jabrik straw card strictly inside ONE single triangle
// via oversized bounding UVs (-0.5,1), (1.5,1), (0.5,-1), with 30 TPS rolling wind waves and radial
// player-parting bend when Eterna walks/rolls through tall Elden Ring meadows (ref: ozHPii3C9AU).

#include "res://assets/shaders/psx_vertex_snap.gdshaderinc"

uniform sampler2D flake_texture : source_color, filter_nearest, repeat_disable;
uniform float alpha_scissor : hint_range(0.1, 0.9) = 0.42;
uniform float wind_strength : hint_range(0.0, 0.4) = 0.14;
uniform float wind_speed : hint_range(0.0, 6.0) = 2.1;
uniform vec2 wind_dir = vec2(0.82, 0.57);
uniform float gust_scale : hint_range(0.05, 1.5) = 0.34;
uniform vec3 player_world_pos = vec3(9999.0, 9999.0, 9999.0);
uniform float bend_radius : hint_range(0.2, 2.5) = 1.05;
uniform float bend_strength : hint_range(0.0, 0.8) = 0.34;

varying vec3 v_inst_color;

void vertex() {
	v_inst_color = COLOR.rgb;
	// Quantize shader time to 30 TPS for authentic retro cadence
	float t = floor(TIME * 30.0) / 30.0;
	vec3 world_origin = MODEL_MATRIX[3].xyz;
	// Linear flex from UV.y=1 (root=0) -> UV.y=0 (visible top=1.0) -> UV.y=-1 (oversized apex=2.0)
	// Preserves exact linear sway across the visible [0..1] card!
	float flex = max(0.0, 1.0 - UV.y);

	// 1. Rolling 30 TPS wind gusts across the meadow
	float phase = dot(world_origin.xz, wind_dir) * gust_scale + t * wind_speed;
	float wave = sin(phase) + 0.45 * cos(phase * 1.9 + world_origin.x * 0.45 - world_origin.z * 0.38);
	float sway = wave * wind_strength * flex;
	vec3 world_push = vec3(wind_dir.x * sway, -abs(sway) * 0.24, wind_dir.y * sway);

	// 2. Player-parting radial bend (grass parts organically around Eterna's legs!)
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
		world_push.y -= p_amt * 0.32;
	}

	// Project world push cleanly into local instance axes (compensating non-uniform width/height scale)
	vec3 bx = normalize(MODEL_MATRIX[0].xyz);
	vec3 by = normalize(MODEL_MATRIX[1].xyz);
	vec3 bz = normalize(MODEL_MATRIX[2].xyz);
	vec3 local_push = vec3(dot(world_push, bx), dot(world_push, by), dot(world_push, bz));
	vec3 inv_scale = vec3(
		1.0 / max(length(MODEL_MATRIX[0].xyz), 0.05),
		1.0 / max(length(MODEL_MATRIX[1].xyz), 0.05),
		1.0 / max(length(MODEL_MATRIX[2].xyz), 0.05)
	);
	VERTEX += local_push * inv_scale;
	// POSITION must be written unconditionally (Godot leaves it undefined in untaken branches);
	// psx_snap_clip() passes the clip position through untouched when snap is off.
	POSITION = psx_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), psx_vertex_snap, VIEWPORT_SIZE);
}

void fragment() {
	// Discard outer bounding area of the oversized 1-triangle mesh outside the [0..1] card
	if (UV.x < 0.0 || UV.x > 1.0 || UV.y < 0.0 || UV.y > 1.0) {
		discard;
	}
	vec4 tex = texture(flake_texture, UV);
	if (tex.a < alpha_scissor) {
		discard;
	}
	// Calm shadowed root -> soft sun-caught dry straw tips (low contrast anti-shimmer!)
	float root_fade = mix(0.76, 1.10, clamp(1.0 - UV.y, 0.0, 1.0));
	ALBEDO = clamp(tex.rgb * v_inst_color * root_fade, vec3(0.0), vec3(1.0));
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
