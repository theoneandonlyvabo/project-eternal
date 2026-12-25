shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back;

// ETERNAFALL — Pure PSX Vertex-Weighted Nature Terrain Splat Shader (GL Compatibility)
// Blends chunky 32x32 Nearest sampled PSX world textures (grass, dirt, bedrock) directly via
// terrain vertex color channels (R = dirt/road, G = meadow grass, B = steep cliff bedrock)
// with calm low-contrast anti-shimmer values — zero modern PBR, zero specular, zero blur.

uniform sampler2D tex_grass : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_dirt : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_stone : source_color, filter_nearest, repeat_enable;
uniform float uv_scale = 0.36;
uniform vec3 grass_tint : source_color = vec3(0.76, 0.74, 0.58);
uniform vec3 dirt_tint : source_color = vec3(0.78, 0.74, 0.68);
uniform vec3 stone_tint : source_color = vec3(0.56, 0.62, 0.68);

varying vec3 v_world_pos;
varying vec3 v_weights;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_weights = COLOR.rgb;
}

void fragment() {
	vec2 wuv = v_world_pos.xz * uv_scale;
	vec3 g_col = texture(tex_grass, wuv).rgb * grass_tint;
	vec3 d_col = texture(tex_dirt, wuv * 1.15).rgb * dirt_tint;
	vec3 s_col = texture(tex_stone, wuv * 0.90).rgb * stone_tint;

	float w_sum = max(v_weights.r + v_weights.g + v_weights.b, 0.001);
	vec3 w = v_weights / w_sum;
	// Subtle painterly macro ground mottling so large meadows feel organic & varied
	float macro = 0.90 + 0.14 * sin(v_world_pos.x * 0.085) * cos(v_world_pos.z * 0.095);
	ALBEDO = (d_col * w.r + g_col * w.g + s_col * w.b) * macro;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
