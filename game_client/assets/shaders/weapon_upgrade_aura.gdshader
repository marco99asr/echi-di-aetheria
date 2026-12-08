shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform int upgrade_level = 0;
uniform vec4 base_color : source_color = vec4(0.84, 0.89, 0.96, 1.0);
uniform float pulse_speed = 3.2;
uniform float fresnel_power = 2.6;
uniform float scroll_speed = 1.4;

void fragment() {
	// Subtle Damascus steel pattern along blade UV
	float damascus = 0.5 + 0.5 * sin(UV.y * 42.0 + sin(UV.x * 18.0) * 2.4);
	vec3 steel_tint = mix(base_color.rgb * 0.84, base_color.rgb * 1.06, damascus * 0.55);

	ALBEDO = steel_tint;
	METALLIC = 0.95;
	ROUGHNESS = mix(0.24, 0.11, clamp(float(upgrade_level) / 9.0, 0.0, 1.0));

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), fresnel_power);
	float wave = 0.5 + 0.5 * sin(UV.y * 16.0 - TIME * scroll_speed * 3.8);
	float vein = smoothstep(0.68, 0.96, wave);
	float pulse = 0.74 + 0.26 * sin(TIME * pulse_speed);

	vec3 emit = vec3(0.0);
	float spark = smoothstep(0.84, 0.99, 0.5 + 0.5 * sin(UV.y * 54.0 - TIME * scroll_speed * 7.5 + sin(UV.x * 24.0)));
	if (upgrade_level == 7) {
		// +7 System Azure Lightning Sheen
		emit = vec3(0.20, 0.84, 1.0) * (fresnel * 2.9 + vein * 0.60 + spark * 0.95 + 0.24) * pulse;
	} else if (upgrade_level == 8) {
		// +8 Shadow Monarch Violet-Indigo Flow
		vec3 monarch = mix(vec3(0.54, 0.18, 1.0), vec3(0.24, 0.80, 1.0), spark * 0.65);
		emit = monarch * (fresnel * 3.4 + vein * 1.05 + spark * 1.10 + 0.28) * pulse;
	} else if (upgrade_level >= 9) {
		// +9 Sovereign Dragon Gold-Fire & Monarch Core Aura
		float intense_pulse = 0.90 + 0.38 * sin(TIME * pulse_speed * 1.55);
		vec3 core_flame = mix(vec3(1.0, 0.44, 0.08), vec3(1.0, 0.90, 0.34), vein);
		core_flame = mix(core_flame, vec3(0.85, 0.55, 1.0), spark * 0.30);
		emit = core_flame * (fresnel * 4.2 + vein * 1.40 + spark * 1.25 + 0.36) * intense_pulse;
	} else if (upgrade_level >= 4) {
		emit = mix(base_color.rgb, vec3(0.28, 0.78, 1.0), 0.35) * 0.18 * fresnel;
	}
	EMISSION = emit;
}
