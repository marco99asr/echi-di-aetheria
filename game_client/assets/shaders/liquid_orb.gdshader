shader_type canvas_item;

uniform float fill_ratio : hint_range(0.0, 1.0) = 1.0;
uniform vec4 liquid_dark : source_color = vec4(0.42, 0.02, 0.04, 1.0);
uniform vec4 liquid_bright : source_color = vec4(0.95, 0.14, 0.16, 1.0);
uniform vec4 meniscus_color : source_color = vec4(1.0, 0.62, 0.48, 1.0);
uniform float wave_speed = 3.2;
uniform float seed_offset = 0.0;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered);
	if (dist > 0.49) {
		discard;
	}

	float edge_aa = 1.0 - smoothstep(0.465, 0.49, dist);
	// Sphere normal approximation for 3D glass ball refraction look
	float z_sph = sqrt(max(0.0, 0.24 - dot(centered, centered)));
	vec3 sph_n = normalize(vec3(centered.x, -centered.y, z_sph));

	// Dark smoked midnight glass interior behind the liquid
	vec3 glass_bg = vec3(0.03, 0.04, 0.07) + vec3(0.04, 0.07, 0.11) * pow(1.0 - sph_n.z, 2.2);

	// Liquid surface wave (UV.y = 0 is top, 1 is bottom)
	float wave = sin(UV.x * 11.0 + TIME * wave_speed + seed_offset) * 0.022
		+ cos(UV.x * 19.0 - TIME * wave_speed * 1.45) * 0.011;
	float fill_y = mix(0.94, 0.06, clamp(fill_ratio, 0.0, 1.0)) + wave;
	float liquid_mask = smoothstep(fill_y - 0.016, fill_y + 0.016, UV.y);

	// Depth swirl & alone leveling mana-crystal shimmer inside the orb
	float swirl = 0.5 + 0.5 * sin(UV.x * 9.0 + UV.y * 7.0 - TIME * 2.1 + seed_offset);
	float caustic = 0.5 + 0.5 * cos((UV.x - UV.y) * 14.0 + TIME * 1.6 - seed_offset);
	vec3 liq_col = mix(liquid_dark.rgb, liquid_bright.rgb, clamp(1.0 - (UV.y - fill_y) * 0.85, 0.18, 1.0) * (0.72 + 0.20 * swirl + 0.08 * caustic));

	// Rising glowing mana motes
	float bx1 = fract(sin(floor(TIME * 0.55 + UV.y * 4.5) * 17.3) * 43.2);
	float b_dist = length(vec2(UV.x - (0.30 + 0.40 * bx1), fract(UV.y + TIME * 0.30 + seed_offset) - 0.5));
	float bubble = (1.0 - smoothstep(0.012, 0.030, b_dist)) * 0.65;
	liq_col += meniscus_color.rgb * bubble;

	// Glowing top liquid meniscus line + pulse when low
	float low_pulse = (fill_ratio < 0.25) ? (0.5 + 0.5 * sin(TIME * 8.0)) * 0.35 : 0.0;
	float meniscus = exp(-abs(UV.y - fill_y) * 62.0) * step(0.02, fill_ratio) * step(fill_ratio, 0.99);
	liq_col = mix(liq_col, meniscus_color.rgb, clamp(meniscus * 0.90 + low_pulse, 0.0, 1.0));

	vec3 col = mix(glass_bg, liq_col, liquid_mask);

	// Crisp specular glass highlight + dual Fresnel System rim glow
	float spec = pow(max(0.0, dot(sph_n, normalize(vec3(-0.42, 0.48, 0.76)))), 26.0);
	float rim = pow(clamp(dist / 0.48, 0.0, 1.0), 3.6);
	float ring = exp(-abs(dist - 0.455) * 90.0) * 0.45;
	col += vec3(0.95, 0.98, 1.0) * spec * 0.74;
	col += mix(vec3(0.24, 0.78, 0.98), liquid_bright.rgb, 0.55) * (rim * 0.62 + ring);

	COLOR = vec4(col, edge_aa);
}
