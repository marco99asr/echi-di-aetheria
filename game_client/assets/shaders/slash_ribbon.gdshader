shader_type spatial;
render_mode blend_add, cull_disabled, unshaded;

uniform vec4 slash_color : source_color = vec4(1.0, 0.84, 0.32, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.85, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.5;
uniform float alpha_fade : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// UV.x runs 0..1 around the crescent arc, UV.y runs 0 (inner edge) to 1 (sharp outer edge)
	float arc_envelope = sin(clamp(UV.x, 0.0, 1.0) * 3.14159265);
	float sweep_mask = smoothstep(0.0, 0.22, UV.x) * (1.0 - smoothstep(clamp(progress + 0.25, 0.0, 1.0), 1.0, UV.x * 0.45));
	float blade_edge = pow(clamp(UV.y, 0.0, 1.0), 1.65);
	float streak = 0.72 + 0.28 * sin(UV.x * 28.0 - TIME * 22.0);
	float filament = smoothstep(0.76, 0.96, 0.5 + 0.5 * sin(UV.x * 46.0 + UV.y * 12.0 - TIME * 30.0));

	float intensity = arc_envelope * blade_edge * sweep_mask * (streak + filament * 0.35) * alpha_fade;
	vec3 shadow_rim = mix(vec3(0.42, 0.16, 0.95), slash_color.rgb, smoothstep(0.12, 0.55, UV.y));
	vec3 col = mix(shadow_rim, core_color.rgb, smoothstep(0.62, 0.96, UV.y) + filament * 0.25) * 2.8;

	ALBEDO = col;
	ALPHA = clamp(intensity * slash_color.a, 0.0, 1.0);
}
