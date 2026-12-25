shader_type canvas_item;

// ETERNAFALL — ULTRAKILL-Disciplined Crisp PSX Post-Process Pass (GL Compatibility)
// Runs on CanvasLayer 1 strictly beneath native-res UI/HUD layers (>= 8):
//   1. Aspect-aware nearest-center virtual pixel downscale (640x360 default @ 16:9)
//   2. High-contrast shadow-pocket & saturation grading (anti-mud)
//   3. 4x4 Bayer ordered dithering strictly anchored to the downscaled virtual pixel grid
//   4. 15-bit / configurable per-channel color quantization

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform bool enabled = true;
uniform float virtual_height : hint_range(0.0, 1080.0) = 360.0;
uniform float color_levels : hint_range(4.0, 256.0) = 28.0;
uniform float dither_strength : hint_range(0.0, 1.5) = 0.55;
uniform float contrast : hint_range(0.5, 1.6) = 1.08;
uniform float saturation : hint_range(0.0, 1.6) = 1.06;
uniform float shadow_crush : hint_range(0.0, 0.15) = 0.022;

float bayer4(vec2 px) {
	int x = int(mod(px.x, 4.0));
	int y = int(mod(px.y, 4.0));
	int idx = y * 4 + x;
	float m[16] = float[16](
		0.0, 8.0, 2.0, 10.0,
		12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0,
		15.0, 7.0, 13.0, 5.0
	);
	return (m[idx] + 0.5) / 16.0;
}

void fragment() {
	if (!enabled || virtual_height <= 1.0) {
		COLOR = texture(screen_texture, SCREEN_UV);
	} else {
		// Exact native viewport dimensions -> aspect-correct square virtual PSX pixels
		vec2 vp_size = vec2(1.0) / max(SCREEN_PIXEL_SIZE, vec2(0.00001));
		float aspect = vp_size.x / max(vp_size.y, 1.0);
		vec2 v_res = vec2(max(1.0, floor(virtual_height * aspect + 0.5)), max(1.0, virtual_height));

		// Nearest-center sampling on the virtual pixel grid (crisp pixel blocks, zero bilinear blur)
		vec2 v_px = floor(SCREEN_UV * v_res);
		vec2 snapped_uv = (v_px + vec2(0.5)) / v_res;
		vec3 col = texture(screen_texture, snapped_uv).rgb;

		// ULTRAKILL-style high-contrast grading: crush muddy blacks, preserve vivid combat/biome colors
		col = max(col - vec3(shadow_crush), vec3(0.0)) / max(1.0 - shadow_crush, 0.001);
		col = clamp((col - vec3(0.5)) * contrast + vec3(0.5), 0.0, 1.0);
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		col = clamp(mix(vec3(luma), col, saturation), 0.0, 1.0);

		// 4x4 Bayer ordered dithering anchored to virtual PSX pixel coordinates + color quantization
		float bayer = bayer4(v_px) - 0.5;
		float steps = max(color_levels - 1.0, 1.0);
		col = clamp(col + vec3(bayer * (dither_strength / steps)), 0.0, 1.0);
		col = floor(col * steps + 0.5) / steps;

		COLOR = vec4(col, 1.0);
	}
}
