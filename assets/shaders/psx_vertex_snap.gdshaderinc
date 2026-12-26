// ETERNAFALL — Shared PS1 integer screen-space vertex snap (GTE fixed-point jitter).
// Driven globally by PsxRenderPipeline via the `psx_vertex_snap` shader global
// (360p -> 320, 270p -> 220, 240p -> 160, NATIVE -> 0 = off).
// Vertices behind the camera (w <= 0.05) are never snapped so large terrain
// triangles crossing the near plane cannot fold or tear.

global uniform float psx_vertex_snap;

vec4 psx_snap_clip(vec4 clip, float snap_res, vec2 viewport_size) {
	if (snap_res > 1.0 && clip.w > 0.05) {
		float aspect = viewport_size.x / max(viewport_size.y, 1.0);
		vec2 half_grid = vec2(snap_res * aspect, snap_res) * 0.5;
		vec2 ndc = clip.xy / clip.w;
		ndc = floor(ndc * half_grid + 0.5) / half_grid;
		clip.xy = ndc * clip.w;
	}
	return clip;
}
