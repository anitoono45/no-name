shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

// Holographic advertisement / signage material.
uniform vec4 holo_color : source_color = vec4(0.45, 0.85, 1.0, 1.0);
uniform vec4 holo_color_b : source_color = vec4(0.75, 0.3, 1.0, 1.0);
uniform float intensity = 2.2;
uniform float scroll_speed = 0.35;
uniform float scan_speed = 6.0;
uniform float grid_scale = 9.0;
uniform float glitch_amount : hint_range(0.0, 1.0) = 0.18;
uniform float fade = 1.0;

varying vec3 lpos;

float hash11(float p) {
	return fract(sin(p * 78.233) * 43758.5453);
}

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec2 uv = UV;
	vec3 col = mix(holo_color.rgb, holo_color_b.rgb, sin(uv.y * 3.1415 + TIME * scroll_speed) * 0.5 + 0.5);

	float scan = 0.55 + 0.45 * sin((uv.y + TIME * scroll_speed * 0.15) * 260.0);
	float grid = step(0.92, fract(uv.x * grid_scale)) + step(0.94, fract(uv.y * grid_scale));
	float sweep = smoothstep(0.0, 0.12, abs(fract(uv.y - TIME * 0.12) - 0.5));
	float flicker = 0.85 + 0.15 * sin(TIME * scan_speed + hash11(floor(TIME * 4.0)) * 8.0);

	float a = (0.32 + scan * 0.28 + grid * 0.22) * flicker;
	a += step(0.985, hash11(floor(TIME * 8.0) + uv.y * 3.0)) * glitch_amount;
	ALBEDO = col * intensity * sweep;
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}
