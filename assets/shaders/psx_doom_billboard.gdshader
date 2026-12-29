shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_disabled;

// ETERNAFALL — DOOM-Style Y-Axis Cylindrical 2D Foliage Billboard Shader (GL Compatibility)
// Renders distant trees, bushes, and ferns as authentic camera-facing 2D PSX sprites (only 2 tris each!)
// preserving per-instance MultiMesh scale & color tinting, Gouraud vertex lighting, PS1 depth fog,
// Nearest alpha-scissor crispness, and global GTE vertex snap.

#include "res://assets/shaders/psx_vertex_snap.gdshaderinc"

uniform sampler2D sprite_texture : source_color, filter_nearest, repeat_disable;
uniform float alpha_scissor : hint_range(0.1, 0.9) = 0.45;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec3 v_inst_color;

void vertex() {
	v_inst_color = COLOR.rgb * tint_color.rgb;

	// Extract world position & X/Y scale directly from each MultiMesh instance transform
	vec3 inst_pos = MODEL_MATRIX[3].xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);

	// Cylindrical Y-axis billboard (DOOM / N64 / PS1 style: stays strictly upright, always faces camera!)
	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	vec3 to_cam = cam_pos - inst_pos;
	to_cam.y = 0.0;
	float len_xz = length(to_cam);
	vec3 fwd = (len_xz > 0.0001) ? (to_cam / len_xz) : vec3(0.0, 0.0, 1.0);
	vec3 right = vec3(fwd.z, 0.0, -fwd.x);

	mat4 bb_model = mat4(
		vec4(right * sx, 0.0),
		vec4(0.0, sy, 0.0, 0.0),
		vec4(fwd * sx, 0.0),
		vec4(inst_pos, 1.0)
	);
	MODELVIEW_MATRIX = VIEW_MATRIX * bb_model;
	// Unit-length rotation basis so Gouraud lighting stays uniform across all instance scales (sx, sy)!
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX) * mat3(right, vec3(0.0, 1.0, 0.0), fwd);
	POSITION = psx_snap_clip(PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0), psx_vertex_snap, VIEWPORT_SIZE);
}

void fragment() {
	vec4 tex = texture(sprite_texture, UV);
	if (tex.a < alpha_scissor) {
		discard;
	}
	// Trunk pixels encode alpha in [0.55..0.85] to keep warm dark bark; canopy pixels (>0.88) take full instance tint!
	vec3 final_col = (tex.a < 0.88) ? tex.rgb : (tex.rgb * v_inst_color);
	ALBEDO = clamp(final_col, vec3(0.0), vec3(1.0));
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
