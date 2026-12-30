shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back;

// ETERNAFALL — PSX Baked-Shading Solid Armor / Leather Shader (GL Compatibility)
// Companion to psx_clothing.gdshader for solid plate armor, helms, greaves & leather boots
// sharing identical baked anatomical AO, crease shading, Nearest sampling & Gouraud lighting.

#include "res://assets/shaders/psx_vertex_snap.gdshaderinc"

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform vec2 uv_offset = vec2(0.0, 0.0);
uniform vec3 shadow_tint : source_color = vec3(0.36, 0.38, 0.44);
uniform float bake_strength : hint_range(0.0, 1.6) = 1.0;
uniform float vertex_snap_res : hint_range(0.0, 480.0) = 0.0;

varying vec3 v_bake;

void vertex() {
	UV = UV * uv_scale + uv_offset;
	v_bake = COLOR.rgb;
	float snap_res = vertex_snap_res > 1.0 ? vertex_snap_res : psx_vertex_snap;
	POSITION = psx_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), snap_res, VIEWPORT_SIZE);
}

void fragment() {
	vec3 tex = texture(albedo_texture, UV).rgb * albedo_color.rgb;
	float ao_raw = clamp(v_bake.r * v_bake.g * v_bake.b, 0.14, 1.20);
	float ao = mix(1.0, ao_raw, bake_strength);
	float crevice = clamp((0.88 - ao) / 0.64, 0.0, 1.0);
	vec3 shaded = mix(tex, tex * shadow_tint * 1.62, crevice * 0.66) * ao;
	ALBEDO = clamp(shaded, vec3(0.015), vec3(0.96));
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
