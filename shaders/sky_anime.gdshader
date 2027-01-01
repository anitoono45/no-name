shader_type sky;

// Anime-inspired procedural sky: gradient, sun, stars, drifting cloud bands.
uniform vec3 zenith_color : source_color = vec3(0.12, 0.06, 0.34);
uniform vec3 horizon_color : source_color = vec3(0.95, 0.45, 0.72);
uniform vec3 ground_color : source_color = vec3(0.06, 0.04, 0.16);
uniform vec3 sun_color : source_color = vec3(1.0, 0.85, 0.62);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.78, 0.9);
uniform float sun_energy = 1.0;
uniform float star_amount : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_amount : hint_range(0.0, 1.0) = 0.55;
uniform float cloud_speed = 0.01;
uniform float horizon_sharpness = 1.2;
uniform float aurora_amount : hint_range(0.0, 1.0) = 0.0;

float hash12(vec2 p) {
	p = fract(p * vec2(233.34, 851.73));
	p += dot(p, p + 23.45);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * noise2(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float h = clamp(dir.y, -1.0, 1.0);
	float up = pow(clamp(h, 0.0, 1.0), 1.0 / horizon_sharpness);
	vec3 col = mix(horizon_color, zenith_color, up);
	if (h < 0.0) {
		col = mix(horizon_color, ground_color, clamp(-h * 3.0, 0.0, 1.0));
	}

	// Stars
	if (star_amount > 0.001 && h > 0.02) {
		vec2 sp = vec2(atan(dir.z, dir.x) * 3.6, dir.y * 22.0);
		float star = step(0.9988, hash12(floor(sp * 28.0)));
		float twinkle = 0.6 + 0.4 * sin(TIME * 2.2 + hash12(floor(sp * 28.0)) * 30.0);
		col += vec3(star * twinkle * star_amount * smoothstep(0.0, 0.35, h));
	}

	// Sun / moon disc and halo
	if (LIGHT0_ENABLED) {
		float d = max(dot(dir, -LIGHT0_DIRECTION), 0.0);
		float disc = smoothstep(0.9985, 0.9995, d);
		float halo = pow(d, 90.0) * 0.55 + pow(d, 8.0) * 0.12;
		col += sun_color * (halo + disc * 3.0) * sun_energy * LIGHT0_COLOR;
	}

	// Cloud bands
	if (cloud_amount > 0.001 && h > -0.05) {
		vec2 cp = vec2(dir.x, dir.z) / max(abs(h) + 0.18, 0.18);
		cp = cp * 0.85 + vec2(TIME * cloud_speed, TIME * cloud_speed * 0.4);
		float c = fbm(cp * 1.6);
		c = smoothstep(0.48, 0.92, c) * cloud_amount * smoothstep(-0.05, 0.25, h);
		float lit = smoothstep(0.0, 1.0, (c * 1.6));
		col = mix(col, cloud_color, clamp(c * 0.85, 0.0, 0.92));
		col += cloud_color * lit * 0.06;
	}

	// Aurora ribbons
	if (aurora_amount > 0.001) {
		float band = sin(dir.x * 4.0 + TIME * 0.35) * 0.5 + 0.5;
		band *= smoothstep(0.05, 0.6, h);
		col += vec3(0.15, 0.75, 0.85) * band * aurora_amount * 0.35;
	}

	COLOR = col;
}
