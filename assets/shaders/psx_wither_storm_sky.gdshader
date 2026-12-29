shader_type sky;

group_uniforms sky_colors;
uniform vec3 zenith_color : source_color = vec3(0.012, 0.030, 0.058);
uniform vec3 mid_sky_color : source_color = vec3(0.035, 0.095, 0.135);
uniform vec3 horizon_mist_color : source_color = vec3(0.110, 0.235, 0.270);
uniform vec3 ground_color : source_color = vec3(0.020, 0.042, 0.055);

group_uniforms nebula_and_stars;
uniform vec3 nebula_deep_color : source_color = vec3(0.035, 0.115, 0.360);
uniform vec3 nebula_glow_color : source_color = vec3(0.085, 0.420, 0.490);
uniform float nebula_intensity : hint_range(0.0, 2.0) = 0.75;
uniform float star_intensity : hint_range(0.0, 2.0) = 0.90;

group_uniforms storm_clouds;
uniform vec3 cloud_dark_color : source_color = vec3(0.022, 0.050, 0.072);
uniform vec3 cloud_mid_color : source_color = vec3(0.068, 0.158, 0.205);
uniform vec3 cloud_lit_color : source_color = vec3(0.320, 0.560, 0.590);
uniform vec3 cloud_rim_color : source_color = vec3(0.760, 0.910, 0.860);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.72;
uniform float cloud_scale : hint_range(0.2, 4.0) = 1.05;
uniform float cloud_speed : hint_range(0.0, 0.2) = 0.011;

group_uniforms moon;
uniform vec3 moon_color : source_color = vec3(0.860, 0.955, 0.875);
uniform vec3 moon_halo_color : source_color = vec3(0.420, 0.740, 0.700);
uniform float moon_size : hint_range(0.005, 0.15) = 0.038;
uniform float moon_energy : hint_range(0.0, 5.0) = 2.4;

group_uniforms lightning;
uniform float lightning_strength : hint_range(0.0, 2.0) = 0.0;
uniform vec3 lightning_dir = vec3(0.45, 0.38, -0.80);
uniform vec3 lightning_color : source_color = vec3(0.620, 0.890, 1.000);
uniform int sky_quality = 0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm2(vec2 p) {
	float val = 0.56 * noise2d(p);
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	val += 0.28 * noise2d(rot * p * 2.06 + vec2(11.3, 7.1));
	return val * 1.18;
}

float fbm3(vec2 p) {
	float val = 0.0;
	float amp = 0.54;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 3; i++) {
		val += amp * noise2d(p);
		p = rot * p * 2.05 + vec2(11.3, 7.1);
		amp *= 0.50;
	}
	return val;
}

float fbm4(vec2 p) {
	float val = 0.0;
	float amp = 0.52;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		val += amp * noise2d(p);
		p = rot * p * 2.04 + vec2(11.3, 7.1);
		amp *= 0.50;
	}
	return val;
}

float fbm5(vec2 p) {
	float val = 0.0;
	float amp = 0.50;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 5; i++) {
		val += amp * noise2d(p);
		p = rot * p * 2.03 + vec2(5.7, 13.4);
		amp *= 0.50;
	}
	return val;
}

float sample_storm_density_fast(vec2 uv, float t, bool med) {
	vec2 wind_a = vec2(t * cloud_speed, -t * cloud_speed * 0.55);
	vec2 wind_b = vec2(-t * cloud_speed * 0.65, -t * cloud_speed * 0.35);
	vec2 q = vec2(
		noise2d(uv * 0.68 + wind_a),
		noise2d(uv * 0.68 + vec2(4.2, 1.9) + wind_b)
	);
	float n1 = med ? fbm3(uv * 1.15 + q * 1.25 + wind_a * 1.2) : fbm2(uv * 1.15 + q * 1.25 + wind_a * 1.2);
	float n2 = fbm2(uv * 2.10 - q * 0.75 + wind_b * 1.6 + vec2(9.1, 3.4));
	float combined = n1 * 0.72 + n2 * 0.38;
	float threshold = mix(0.68, 0.24, cloud_coverage);
	return smoothstep(threshold, threshold + 0.44, combined);
}

float sample_storm_density(vec2 uv, float t) {
	// Slow menacing wind drift + domain warp for turbulent rolling storm billows
	vec2 wind_a = vec2(t * cloud_speed, -t * cloud_speed * 0.55);
	vec2 wind_b = vec2(-t * cloud_speed * 0.65, -t * cloud_speed * 0.35);

	vec2 q = vec2(
		fbm4(uv * 0.65 + wind_a),
		fbm4(uv * 0.65 + vec2(4.2, 1.9) + wind_b)
	);

	// Primary towering storm cloud deck
	float n1 = fbm5(uv * 1.15 + q * 1.35 + wind_a * 1.2);
	// Secondary denser lower rain-cloud shelf
	float n2 = fbm4(uv * 2.15 - q * 0.85 + wind_b * 1.7 + vec2(9.1, 3.4));

	float combined = n1 * 0.72 + n2 * 0.38;
	float threshold = mix(0.68, 0.24, cloud_coverage);
	return smoothstep(threshold, threshold + 0.44, combined);
}

void sky() {
	float t30 = floor(TIME * 30.0) / 30.0;
	vec3 dir = normalize(EYEDIR);
	vec3 moon_dir = LIGHT0_ENABLED ? normalize(LIGHT0_DIRECTION) : normalize(vec3(-0.377, 0.454, -0.808));
	float moon_dot = max(dot(dir, moon_dir), 0.0);

	// Base vertical moody dark-teal sky gradient
	float up = clamp(dir.y, 0.0, 1.0);
	vec3 base_sky = mix(horizon_mist_color, mid_sky_color, pow(up, 0.45));
	base_sky = mix(base_sky, zenith_color, smoothstep(0.18, 0.82, up));

	// Fast IBL/radiance cubemap approximation to keep GL Compatibility 30 FPS smooth
	if (AT_CUBEMAP_PASS) {
		vec3 cubemap_col = mix(ground_color, base_sky, smoothstep(-0.08, 0.06, dir.y));
		cubemap_col += moon_halo_color * pow(moon_dot, 5.0) * 0.35;
		cubemap_col += lightning_color * lightning_strength * 0.25;
		COLOR = cubemap_col;
	} else if (dir.y < -0.05) {
		float below = clamp(-dir.y * 4.0, 0.0, 1.0);
		COLOR = mix(horizon_mist_color * 0.65, ground_color, smoothstep(0.0, 1.0, below));
	} else {
		// Squashed rotating storm skybox ceiling (Legend 64 skybox trick!):
		// Compresses vertical projection & slowly swirls storm layers so players see oppressive cloud tops
		// and ghostly storm light peeking through breaks across the horizon!
		float rot_ang = t30 * cloud_speed * 0.48;
		float cr = cos(rot_ang);
		float sr = sin(rot_ang);
		vec2 rot_xz = vec2(dir.x * cr - dir.z * sr, dir.x * sr + dir.z * cr);
		float squashed_h = pow(max(dir.y, 0.0), 0.74) * 0.58 + 0.14;
		vec2 cloud_uv = (rot_xz / squashed_h) * (cloud_scale * 0.62);

		// 1. Deep cosmic indigo/cyan nebula & faint stars visible through upper cloud breaks
		vec2 sky_uv = dir.xz / (max(dir.y, 0.05) + 0.55);
		if (sky_quality >= 2 && nebula_intensity > 0.01) {
			float neb_base = fbm4(sky_uv * 1.45 + vec2(2.3, -1.7));
			float neb_core = fbm4(sky_uv * 2.8 - vec2(neb_base * 1.4, -neb_base * 0.9));
			vec3 nebula = nebula_deep_color * smoothstep(0.32, 0.78, neb_base)
				+ nebula_glow_color * smoothstep(0.56, 0.88, neb_core) * 0.85;
			base_sky += nebula * nebula_intensity * smoothstep(0.08, 0.55, up);
		} else if (nebula_intensity > 0.01) {
			// Fast single-tap PS1 twilight glow band (saves 8 noise octaves per pixel on integrated GPUs!)
			float neb_fast = noise2d(sky_uv * 1.55 + vec2(2.3, -1.7));
			vec3 nebula = mix(nebula_deep_color, nebula_glow_color, smoothstep(0.45, 0.85, neb_fast)) * smoothstep(0.28, 0.80, neb_fast);
			base_sky += nebula * nebula_intensity * 0.72 * smoothstep(0.08, 0.55, up);
		}

		// Crisp pinprick stars in high gaps (skip completely when star_intensity == 0)
		if (star_intensity > 0.01) {
			vec2 star_grid = floor(sky_uv * 155.0);
			vec2 star_f = fract(sky_uv * 155.0) - 0.5;
			float star_rnd = hash21(star_grid);
			if (star_rnd > 0.986) {
				float dist = length(star_f);
				float twinkle = 0.65 + 0.35 * sin(t30 * (1.8 + star_rnd * 4.0) + star_rnd * 62.0);
				float star_dot = smoothstep(0.24, 0.02, dist) * twinkle;
				base_sky += vec3(0.75, 0.88, 1.0) * star_dot * star_intensity * smoothstep(0.10, 0.48, up);
			}
		}

		// 2. Veiled Moon disc & wide eerie scattering halo behind clouds
		float moon_ang = acos(clamp(dot(dir, moon_dir), -1.0, 1.0));
		float moon_disc = smoothstep(moon_size, moon_size * 0.72, moon_ang);
		float moon_inner_glow = pow(moon_dot, 36.0) * 1.15;
		float moon_wide_glow = pow(moon_dot, 5.5) * 0.52;
		vec3 sky_with_moon = base_sky
			+ moon_halo_color * moon_wide_glow
			+ mix(moon_halo_color, moon_color, 0.65) * moon_inner_glow
			+ moon_color * moon_disc * moon_energy;

		// 3. Turbulent brooding storm clouds with directional moon backlighting
		float density;
		float density_toward_moon;
		vec2 to_moon_uv = normalize(moon_dir.xz + vec2(0.0001)) * 0.14;
		if (sky_quality >= 2) {
			density = sample_storm_density(cloud_uv, t30);
			density_toward_moon = sample_storm_density(cloud_uv + to_moon_uv, t30);
		} else {
			density = sample_storm_density_fast(cloud_uv, t30, sky_quality == 1);
			// Fast 1-tap directional backlight approximation (cuts cloud ALU by ~6x on Intel HD GPUs!)
			float offset_n = noise2d((cloud_uv + to_moon_uv) * 1.35 + vec2(t30 * cloud_speed, -t30 * cloud_speed * 0.55));
			density_toward_moon = clamp(density * 0.68 + offset_n * 0.42, 0.0, 1.0);
		}

		// Cloud edge translucency (thin edges catch eerie moonlight; thick cores stay oppressive charcoal)
		float edge_translucency = clamp(1.0 - density_toward_moon * 0.85, 0.0, 1.0);
		float silver_lining = edge_translucency * (0.28 + pow(moon_dot, 4.0) * 1.45 + pow(moon_dot, 18.0) * 1.35);
		float thickness_shade = smoothstep(0.15, 0.92, density);

		vec3 cloud_col = mix(cloud_mid_color, cloud_dark_color, thickness_shade);
		// Backlit eerie teal-silver glow penetrating cloud edges near the moon
		cloud_col = mix(cloud_col, cloud_lit_color, clamp(silver_lining * 0.65, 0.0, 1.0));
		cloud_col += cloud_rim_color * pow(clamp(silver_lining, 0.0, 1.0), 2.2) * (0.28 + pow(moon_dot, 6.0) * 0.95);

		// 4. Distant muffled cloud-sheet lightning + crisp PSX-style emerald-green forked sky bolts!
		if (lightning_strength > 0.001) {
			vec3 l_dir = normalize(lightning_dir);
			float l_dot = max(dot(dir, l_dir), 0.0);
			float pocket = pow(l_dot, 6.5);
			// Pixel-stepped PSX vertical lightning fork descending from clouds to horizon
			vec2 l_horiz = normalize(l_dir.xz + vec2(0.0001));
			vec2 l_perp = vec2(-l_horiz.y, l_horiz.x);
			vec2 d_horiz = normalize(dir.xz + vec2(0.0001));
			float ang_x = dot(d_horiz, l_perp);
			float q_y = floor(up * 44.0) / 44.0;
			float jitter = (hash21(vec2(q_y * 19.0, floor(l_dir.x * 13.0))) - 0.5) * 0.048
				+ (hash21(vec2(q_y * 7.0, floor(l_dir.z * 11.0))) - 0.5) * 0.075;
			float bolt_dist = abs(ang_x - jitter);
			float bolt_mask = step(bolt_dist, 0.0085) * step(0.02, up) * step(up, 0.58) * step(0.70, l_dot);
			// Secondary jagged branch splitting mid-way down
			float branch_off = (0.34 - q_y) * 0.24 + jitter * 1.4;
			float branch_mask = step(abs(ang_x - branch_off), 0.0055) * step(0.10, up) * step(up, 0.34) * step(0.70, l_dot);
			float bolt_glow = smoothstep(0.055, 0.0, bolt_dist) * step(0.01, up) * step(up, 0.60) * step(0.65, l_dot);

			float crack_n = (sky_quality >= 2) ? fbm4(cloud_uv * 3.8 + vec2(t30 * 0.3, -t30 * 0.2)) : fbm2(cloud_uv * 3.8 + vec2(t30 * 0.3, -t30 * 0.2));
			float vein = pow(clamp(1.0 - abs(crack_n * 2.0 - 1.0), 0.0, 1.0), 14.0);
			float sheet_glow = pocket * (0.50 + 0.50 * (1.0 - thickness_shade * 0.55));
			cloud_col += lightning_color * lightning_strength * (sheet_glow * 1.35 + vein * pow(l_dot, 10.0) * 2.6 + bolt_glow * 0.95);
			cloud_col = mix(cloud_col, mix(lightning_color, vec3(0.92, 1.0, 0.94), 0.55) * 1.65, clamp((bolt_mask + branch_mask) * lightning_strength, 0.0, 1.0));
		}

		// Composite clouds over moon & deep cosmic sky (clouds partially veil the moon!)
		float cloud_alpha = clamp(density * 0.96, 0.0, 0.985) * smoothstep(-0.02, 0.16, dir.y);
		vec3 final_col = mix(sky_with_moon, cloud_col, cloud_alpha);

		// Bleed subtle moon radiance back through thin cloud veil so the veiled moon haunts the sky
		float moon_veil = exp(-density * 2.15);
		final_col += moon_color * moon_disc * moon_veil * moon_energy * 0.72;
		final_col += moon_halo_color * pow(moon_dot, 14.0) * (0.18 + moon_veil * 0.38);

		// 5. Seamless oppressive teal-slate horizon fog merge
		float horizon_fog = 1.0 - smoothstep(-0.02, 0.27, dir.y);
		vec3 horizon_col = horizon_mist_color + moon_halo_color * pow(moon_dot, 6.0) * 0.22;
		final_col = mix(final_col, horizon_col, horizon_fog * 0.88);
		final_col = mix(ground_color, final_col, smoothstep(-0.05, 0.02, dir.y));

		COLOR = final_col;
	}
}
