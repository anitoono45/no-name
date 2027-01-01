shader_type spatial;
render_mode unshaded, cull_disabled;

// Animated digital billboard / holo-sign content.
uniform vec4 screen_color : source_color = vec4(0.6, 0.35, 1.0, 1.0);
uniform vec4 screen_color_b : source_color = vec4(0.3, 0.9, 1.0, 1.0);
uniform float intensity = 1.9;
uniform float speed = 0.6;
uniform float bands = 7.0;
uniform float scan_strength = 0.15;

float hash21(vec2 p) {
	p = fract(p * vec2(233.34, 851.73));
	p += dot(p, p + 23.45);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * speed;

	// Moving diagonal colour bands.
	float band = fract((uv.y + uv.x * 0.35) * bands - t);
	vec3 col = mix(screen_color.rgb, screen_color_b.rgb, smoothstep(0.0, 1.0, band));

	// Abstract "content" blocks.
	vec2 cell = floor(uv * vec2(8.0, 6.0));
	float rnd = hash21(cell + floor(t * 0.4));
	float block = step(0.62, rnd) * step(0.5, fract(uv.y * 3.0 + t * 0.2));
	col = mix(col, col * 0.25, block * 0.6);

	// Horizontal sweep line and scanlines.
	float sweep = smoothstep(0.03, 0.0, abs(fract(uv.y - t * 0.25) - 0.5) - 0.47);
	col += screen_color_b.rgb * sweep * 0.8;
	float scan = 1.0 - scan_strength + scan_strength * sin(uv.y * 420.0);
	col *= scan;

	// Vignette so the panel reads as a lit screen.
	vec2 c = uv - vec2(0.5);
	col *= 1.0 - dot(c, c) * 0.55;

	ALBEDO = col * intensity;
}
