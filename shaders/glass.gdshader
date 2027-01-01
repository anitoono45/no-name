shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

uniform vec4 tint : source_color = vec4(0.55, 0.82, 1.0, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.3;
uniform float reflectivity : hint_range(0.0, 1.0) = 0.75;
uniform float rim_power = 3.0;

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	ALBEDO = mix(tint.rgb * 0.25, tint.rgb, fres);
	METALLIC = 0.35;
	ROUGHNESS = 0.06;
	SPECULAR = 0.85;
	EMISSION = tint.rgb * fres * reflectivity * 0.45;
	ALPHA = clamp(opacity + fres * (1.0 - opacity) * 0.85, 0.0, 1.0);
}
