shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back;

// ETERNAFALL — Pure PSX Non-Terrain World Shape Shader (Gouraud + Inner Edge & Corner Depth Shadow)
// Automatically applied by PsxRenderPipeline to opaque lit non-terrain 3D shapes (blocks, walls,
// ramps, stairs, houses, roofs, pillars, doors, furniture, boulders, ruins, props).
// Darkens smoothly toward each face's outer edges & corners in local object space to give
// authentic PS1 baked architectural depth WITHOUT modern SSAO, shadow maps, or extra geometry.

#include "res://assets/shaders/psx_vertex_snap.gdshaderinc"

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
	// POSITION must be written unconditionally (Godot leaves it undefined in untaken branches);
	// psx_snap_clip() passes the clip position through untouched when snap is off.
	POSITION = psx_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), psx_vertex_snap, VIEWPORT_SIZE);
}

vec3 sample_triplanar_nearest(vec3 wpos, vec3 wnrm) {
	// Fast 1-tap PS1 dominant-axis projection (3x fewer texture reads than 3-tap triplanar + crisper PS1 edges!)
	vec3 an = abs(wnrm);
	vec2 uv_p;
	if (an.y >= an.x && an.y >= an.z) {
		uv_p = wpos.xz * uv_scale.xz;
	} else if (an.x >= an.z) {
		uv_p = wpos.zy * uv_scale.zy;
	} else {
		uv_p = wpos.xy * uv_scale.xy;
	}
	return texture(albedo_texture, uv_p).rgb;
}

void fragment() {
	vec3 base_col = albedo_color.rgb;
	if (use_texture) {
		if (use_triplanar) {
			base_col *= sample_triplanar_nearest(v_world_pos, v_world_nrm);
		} else {
			base_col *= texture(albedo_texture, v_uv * uv_scale.xy).rgb;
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

	// Clean smooth cool-twilight inner edge & corner depth shadow (zero dither grain)
	float shade = 1.0 - inner_ao * edge_shadow_strength;
	vec3 shadow_hue = mix(vec3(1.0), vec3(0.92, 0.94, 1.02), inner_ao * 0.55);
	ALBEDO = base_col * shade * shadow_hue;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
