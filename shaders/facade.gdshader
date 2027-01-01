shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

// Procedural anime skyscraper facade. UV is authored in meters so windows
// tile consistently across every building face of a batched chunk mesh.
uniform vec4 base_color : source_color = vec4(0.52, 0.52, 0.62, 1.0);
uniform vec4 window_color : source_color = vec4(0.55, 0.85, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(0.62, 0.25, 1.0, 1.0);
uniform vec2 window_size = vec2(3.4, 4.4);
uniform float window_inset : hint_range(0.0, 0.45) = 0.14;
uniform float lit_ratio : hint_range(0.0, 1.0) = 0.45;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float glow_strength = 1.8;
uniform float accent_strength = 2.4;
uniform float accent_spacing = 26.0;
uniform float roughness_base = 0.78;
uniform float stripe_bias : hint_range(0.0, 1.0) = 0.0;
uniform float seed_variation = 0.0;

varying vec2 facade_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(127.31, 311.7));
	p += dot(p, p + 34.123);
	return fract(p.x * p.y);
}

void vertex() {
	facade_uv = UV;
}

void fragment() {
	vec2 cell = facade_uv / max(window_size, vec2(0.5));
	vec2 f = fract(cell);
	vec2 id = floor(cell);

	float win_x = step(window_inset, f.x) * step(f.x, 1.0 - window_inset);
	float win_y = step(window_inset, f.y) * step(f.y, 1.0 - window_inset);
	float win = win_x * win_y;

	float rnd = hash21(id + vec2(seed_variation * 17.0, seed_variation * 5.0));
	float lit = step(1.0 - lit_ratio, rnd) * win;
	// Colour variety between neighbouring lit windows.
	vec3 win_tint = mix(window_color.rgb, accent_color.rgb, step(0.78, rnd));
	if (stripe_bias > 0.5) {
		win_tint = mix(window_color.rgb, vec3(1.0, 0.92, 0.72), step(0.6, rnd));
	}

	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 glass = mix(vec3(0.05, 0.08, 0.14), window_color.rgb * 0.35, fres);

	// Vertical light strips on the corners of the facade.
	float sx = facade_uv.x / max(accent_spacing, 1.0);
	float strip = smoothstep(0.965, 1.0, fract(sx)) + smoothstep(0.035, 0.0, fract(sx));

	vec3 albedo = mix(base_color.rgb, glass, win * 0.92);
	vec3 emission = win_tint * lit * glow_strength * (0.25 + night * 1.1);
	emission += accent_color.rgb * strip * accent_strength * (0.18 + night * 0.9);
	emission += window_color.rgb * win * 0.015;

	ALBEDO = albedo;
	ROUGHNESS = mix(roughness_base, 0.12, win);
	METALLIC = mix(0.08, 0.55, win);
	EMISSION = emission;
	SPECULAR = 0.5;
}
