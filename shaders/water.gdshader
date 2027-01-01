shader_type spatial;
render_mode blend_mix, cull_disabled, specular_schlick_ggx;

// Ocean / pool water with animated ripples, fresnel and fake caustics.
uniform vec4 deep_color : source_color = vec4(0.03, 0.11, 0.26, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.12, 0.45, 0.62, 1.0);
uniform vec4 sky_tint : source_color = vec4(0.55, 0.6, 0.95, 1.0);
uniform float wave_height = 0.28;
uniform float wave_scale = 0.06;
uniform float wave_speed = 1.1;
uniform float opacity : hint_range(0.0, 1.0) = 0.92;
uniform float caustic_strength = 0.35;

varying vec3 world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(wp.x * wave_scale + TIME * wave_speed) * cos(wp.z * wave_scale * 1.3 - TIME * wave_speed * 0.8);
	VERTEX.y += w * wave_height;
	world_pos = wp;
}

void fragment() {
	float t = TIME * wave_speed;
	float dx = cos(world_pos.x * wave_scale + t) * wave_scale * wave_height;
	float dz = sin(world_pos.z * wave_scale * 1.3 - t * 0.8) * wave_scale * wave_height;
	vec3 n = normalize(vec3(-dx, 1.0, -dz));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	float fres = pow(1.0 - clamp(dot(n, normalize(CAMERA_POSITION_WORLD - world_pos)), 0.0, 1.0), 2.5);
	vec3 water = mix(deep_color.rgb, shallow_color.rgb, fres * 0.8 + 0.15);
	float caust = sin(world_pos.x * 0.8 + t * 2.0) * sin(world_pos.z * 0.9 - t * 1.6);
	water += shallow_color.rgb * max(caust, 0.0) * caustic_strength * 0.25;

	ALBEDO = water;
	EMISSION = sky_tint.rgb * fres * 0.12 + shallow_color.rgb * max(caust, 0.0) * caustic_strength * 0.08;
	ROUGHNESS = 0.08;
	METALLIC = 0.2;
	SPECULAR = 0.75;
	ALPHA = clamp(opacity + fres * 0.08, 0.0, 1.0);
}
