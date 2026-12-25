shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back;

// ETERNAFALL — Pure PSX Non-Terrain World Shape Shader (Gouraud + Inner Edge & Corner Depth Shadow)
// Automatically applied by PsxRenderPipeline to opaque lit non-terrain 3D shapes (blocks, walls,
// ramps, stairs, houses, roofs, pillars, doors, furniture, boulders, ruins, props).
// Darkens smoothly toward each face's outer edges & corners in local object space to give
// authentic PS1 baked architectural depth WITHOUT modern SSAO, shadow maps, or extra geometry.

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable;
uniform bool use_texture = false;
uniform bool use_triplanar = true;
uniform vec3 uv_scale = vec3(0.45, 0.45, 0.45);
uniform vec3 aabb_min = vec3(-0.5, -0.5, -0.5);
uniform vec3 aabb_size = vec3(1.0, 1.0, 1.0);
uniform vec3 mesh_scale = vec3(1.0, 1.0, 1.0);
uniform float edge_shadow_strength : hint_range(0.0, 0.75) = 0.38;
uniform float edge_shadow_width : hint_range(0.05, 1.5) = 0.44;

varying vec3 v_local_pos;
varying vec3 v_local_nrm;
varying vec3 v_world_pos;
varying vec3 v_world_nrm;
varying vec2 v_uv;

void vertex() {
	v_local_pos = VERTEX;
	v_local_nrm = normalize(NORMAL);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_uv = UV;
}

vec3 sample_triplanar_nearest(vec3 wpos, vec3 wnrm) {
	vec3 blend = pow(abs(wnrm), vec3(8.0));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);
	vec3 cx = texture(albedo_texture, wpos.zy * uv_scale.zy).rgb;
	vec3 cy = texture(albedo_texture, wpos.xz * uv_scale.xz).rgb;
	vec3 cz = texture(albedo_texture, wpos.xy * uv_scale.xy).rgb;
	return cx * blend.x + cy * blend.y + cz * blend.z;
}

void fragment() {
	vec3 base_col = albedo_color.rgb;
	if (use_texture) {
		if (use_triplanar) {
			base_col *= sample_triplanar_nearest(v_world_pos, v_world_nrm);
		} else {
			base_col *= texture(albedo_texture, v_uv).rgb;
		}
	}

	// Compute real-world local distance inward from the shape's AABB edges
	vec3 sz = max(aabb_size * mesh_scale, vec3(0.02));
	vec3 p_m = (v_local_pos - aabb_min) * mesh_scale;
	vec3 dist_in = max(min(p_m, sz - p_m), vec3(0.0));

	// Adaptive border width: caps at edge_shadow_width on large walls, scales down to 38% on small props
	vec3 border = min(vec3(edge_shadow_width), sz * 0.38);
	vec3 prox = clamp(vec3(1.0) - dist_in / max(border, vec3(0.01)), 0.0, 1.0);
	prox = prox * prox;

	// Mask strictly to the tangent axes of each face so face centers stay clean & outer edges/corners darken
	vec3 tan_w = clamp(vec3(1.0) - abs(normalize(v_local_nrm)), vec3(0.0), vec3(1.0));
	vec3 e = prox * tan_w;
	float edge_max = max(e.x, max(e.y, e.z));
	float corner_boost = clamp((e.x + e.y + e.z) - edge_max, 0.0, 1.0) * 0.42;
	float inner_ao = clamp(edge_max + corner_boost, 0.0, 1.0);

	// Subtle cool-twilight shadow hue shift + authentic PS1 4x4 Bayer ordered dithering on the depth ramp!
	int bx = int(floor(FRAGCOORD.x)) & 3;
	int by = int(floor(FRAGCOORD.y)) & 3;
	int bidx = by * 4 + bx;
	float bayer = 0.0;
	if (bidx == 0) bayer = 0.0;
	else if (bidx == 1) bayer = 8.0;
	else if (bidx == 2) bayer = 2.0;
	else if (bidx == 3) bayer = 10.0;
	else if (bidx == 4) bayer = 12.0;
	else if (bidx == 5) bayer = 4.0;
	else if (bidx == 6) bayer = 14.0;
	else if (bidx == 7) bayer = 6.0;
	else if (bidx == 8) bayer = 3.0;
	else if (bidx == 9) bayer = 11.0;
	else if (bidx == 10) bayer = 1.0;
	else if (bidx == 11) bayer = 9.0;
	else if (bidx == 12) bayer = 15.0;
	else if (bidx == 13) bayer = 7.0;
	else if (bidx == 14) bayer = 13.0;
	else bayer = 5.0;
	float d = (bayer + 0.5) / 16.0 - 0.5;
	float ao_dithered = clamp(floor((inner_ao + d * 0.14) * 7.0 + 0.5) / 7.0, 0.0, 1.0);

	float shade = 1.0 - ao_dithered * edge_shadow_strength;
	vec3 shadow_hue = mix(vec3(1.0), vec3(0.92, 0.94, 1.02), ao_dithered * 0.55);
	ALBEDO = base_col * shade * shadow_hue;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
