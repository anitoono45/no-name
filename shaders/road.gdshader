shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

// Wet neon asphalt. UV is authored in meters.
uniform vec4 asphalt_color : source_color = vec4(0.07, 0.07, 0.1, 1.0);
uniform vec4 neon_tint : source_color = vec4(0.65, 0.3, 1.0, 1.0);
uniform float wetness : hint_range(0.0, 1.0) = 0.35;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float noise_scale = 0.6;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 21.31);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grain = noise2(world_pos.xz * noise_scale) * 0.5 + noise2(world_pos.xz * noise_scale * 7.0) * 0.25;
	vec3 col = asphalt_color.rgb * (0.75 + grain * 0.5);

	// Puddle streaks that pick up the neon skyline.
	float puddle = smoothstep(0.62, 0.86, noise2(world_pos.xz * 0.12));
	vec3 reflection = neon_tint.rgb * (0.35 + night * 0.9);
	col = mix(col, col + reflection * 0.55, puddle * wetness);

	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.18, puddle * wetness);
	METALLIC = 0.05 + puddle * wetness * 0.35;
	EMISSION = reflection * puddle * wetness * (0.12 + night * 0.35);
}
