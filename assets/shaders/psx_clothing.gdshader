shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_disabled;

// ETERNAFALL — PSX Baked-Shading Single-Layer Cloth Shader (GL Compatibility)
// Pure 1-layer flake cloth (cull_disabled) with automatic darkened interior faces
// and baked-in anatomical / crease shading encoded per-vertex in COLOR:
//   COLOR.r = anatomical AO (armpits/ketiak, chest/dada, waist/pinggang, groin/selangkangan, joints)
//   COLOR.g = geometric fold, pleat, seam & hem relief
//   COLOR.b = vertical ambient gradient & cavity falloff

#include "res://assets/shaders/psx_vertex_snap.gdshaderinc"

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform vec2 uv_offset = vec2(0.0, 0.0);
uniform vec3 shadow_tint : source_color = vec3(0.38, 0.33, 0.30);
uniform float bake_strength : hint_range(0.0, 1.6) = 1.0;
uniform float backface_darken : hint_range(0.25, 1.0) = 0.56;
uniform float vertex_snap_res : hint_range(0.0, 480.0) = 0.0;

varying vec3 v_bake;

void vertex() {
	UV = UV * uv_scale + uv_offset;
	v_bake = COLOR.rgb;
	float snap_res = vertex_snap_res > 1.0 ? vertex_snap_res : psx_vertex_snap;
	POSITION = psx_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), snap_res, VIEWPORT_SIZE);
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 tex = texture(albedo_texture, UV).rgb * albedo_color.rgb;
	float ao_raw = clamp(v_bake.r * v_bake.g * v_bake.b, 0.14, 1.18);
	float ao = mix(1.0, ao_raw, bake_strength);
	// Painterly dark-fantasy crevice shift so baked folds & anatomical hollows hold rich depth
	float crevice = clamp((0.88 - ao) / 0.64, 0.0, 1.0);
	vec3 shaded = mix(tex, tex * shadow_tint * 1.62, crevice * 0.66) * ao;
	if (!FRONT_FACING) {
		shaded = mix(shaded, shaded * shadow_tint * 1.32, 0.45) * backface_darken;
	}
	ALBEDO = clamp(shaded, vec3(0.015), vec3(0.96));
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
