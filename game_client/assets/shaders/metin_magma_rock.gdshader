shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float hp_ratio : hint_range(0.0, 1.0) = 1.0;
uniform vec4 rock_color : source_color = vec4(0.11, 0.09, 0.10, 1.0);
uniform vec4 crack_color : source_color = vec4(1.0, 0.30, 0.08, 1.0);
uniform float pulse_freq = 2.6;

varying vec3 v_local_pos;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	float damage_factor = 1.0 - clamp(hp_ratio, 0.0, 1.0);

	// 3D seamless obsidian + magma fissure pattern across sculpted boulder surface
	float p1 = sin(v_local_pos.x * 4.8 + sin(v_local_pos.y * 3.6 + v_local_pos.z * 2.9));
	float p2 = cos(v_local_pos.y * 5.2 - cos(v_local_pos.z * 4.4 - v_local_pos.x * 2.4));
	float ridge = 1.0 - abs(p1 * p2);

	float fine_noise = sin(v_local_pos.x * 16.0) * cos(v_local_pos.y * 14.0) * sin(v_local_pos.z * 16.0);
	float threshold = mix(0.84, 0.56, damage_factor);
	float crack_mask = smoothstep(threshold - 0.09, threshold + 0.04, ridge);
	float magma_core = smoothstep(threshold + 0.02, threshold + 0.11, ridge);

	float freq = pulse_freq + damage_factor * 6.0;
	float pulse = 0.72 + 0.32 * sin(TIME * freq + v_local_pos.y * 1.8);

	vec3 obsidian = rock_color.rgb * (0.82 + 0.32 * fine_noise);
	vec3 hot_core = mix(crack_color.rgb, vec3(1.0, 0.92, 0.55), magma_core * (0.45 + 0.45 * damage_factor));
	// alone leveling Aether Gate Fresnel rim aura that intensifies as the Monolith fractures
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 gate_rim = mix(vec3(0.52, 0.18, 1.0), vec3(0.22, 0.84, 1.0), 0.5 + 0.5 * sin(TIME * 2.2 + v_local_pos.y * 2.5));
	vec3 rim_emit = gate_rim * fresnel * (1.1 + damage_factor * 2.6) * pulse;

	ALBEDO = mix(obsidian, hot_core, crack_mask * 0.65);
	METALLIC = mix(0.22, 0.04, crack_mask);
	ROUGHNESS = mix(0.80, 0.16, crack_mask);
	EMISSION = hot_core * crack_mask * (2.6 + damage_factor * 4.5) * pulse + rim_emit;
}
