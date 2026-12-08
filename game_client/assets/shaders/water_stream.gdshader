shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.05, 0.24, 0.30, 0.90);
uniform vec4 shallow_color : source_color = vec4(0.14, 0.50, 0.52, 0.78);
uniform vec4 foam_color : source_color = vec4(0.86, 0.93, 0.95, 0.90);
uniform float flow_speed = 0.55;
uniform float wave_scale = 0.45;

float wave_height(vec2 p, float t) {
	float w1 = sin(p.x * 2.1 + t * 2.2 + cos(p.y * 1.7 - t * 1.3));
	float w2 = cos(p.y * 3.4 - t * 2.7 + sin(p.x * 2.6 + t * 1.9));
	float w3 = sin((p.x + p.y) * 5.2 + t * 3.4) * 0.45;
	return (w1 + w2 + w3) * 0.35;
}

void vertex() {
	float ripple = wave_height(VERTEX.xz * 0.65, TIME) * 0.035;
	VERTEX.y += ripple;
}

void fragment() {
	vec2 wp = UV * vec2(18.0, 2.2);
	vec2 flow_uv1 = wp + vec2(TIME * flow_speed, TIME * 0.12);
	vec2 flow_uv2 = wp * 1.7 + vec2(-TIME * flow_speed * 0.65, TIME * 0.18);

	float h0 = wave_height(flow_uv1 * wave_scale * 4.0, TIME) + wave_height(flow_uv2 * wave_scale * 5.0, TIME * 1.2) * 0.6;
	float hx = wave_height((flow_uv1 + vec2(0.06, 0.0)) * wave_scale * 4.0, TIME) + wave_height((flow_uv2 + vec2(0.06, 0.0)) * wave_scale * 5.0, TIME * 1.2) * 0.6;
	float hz = wave_height((flow_uv1 + vec2(0.0, 0.06)) * wave_scale * 4.0, TIME) + wave_height((flow_uv2 + vec2(0.0, 0.06)) * wave_scale * 5.0, TIME * 1.2) * 0.6;

	vec3 t_normal = normalize(vec3((h0 - hx) * 2.4, (h0 - hz) * 2.4, 1.0));
	NORMAL_MAP = t_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.85;

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	vec3 sky_reflect = vec3(0.92, 0.78, 0.58);
	vec3 water_col = mix(deep_color.rgb, shallow_color.rgb, 0.45 + 0.35 * sin(h0));
	water_col = mix(water_col, sky_reflect, clamp(fresnel * 0.65, 0.0, 0.72));

	// White water foam along both stream banks (UV.y near 0 or 1) + crest highlights
	float bank_edge = 1.0 - smoothstep(0.0, 0.16, min(UV.y, 1.0 - UV.y));
	float foam_break = clamp(bank_edge * (0.62 + 0.38 * sin(wp.x * 3.1 + TIME * 2.4)), 0.0, 1.0);
	float crest_foam = smoothstep(0.58, 0.82, h0) * 0.35;
	float foam_mask = clamp(foam_break + crest_foam, 0.0, 1.0);

	ALBEDO = mix(water_col, foam_color.rgb, foam_mask * 0.85);
	ROUGHNESS = mix(0.06, 0.52, foam_mask);
	METALLIC = 0.14;
	SPECULAR = 0.82;
	ALPHA = clamp(mix(0.84, 0.96, max(fresnel * 0.4, foam_mask)), 0.75, 0.97);
}
