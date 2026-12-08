shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D splat_map : repeat_disable, filter_linear;

uniform sampler2D grass_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

uniform sampler2D cobble_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cobble_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

uniform sampler2D dirt_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

uniform sampler2D cliff_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

uniform vec3 metin_pos_1 = vec3(0.0, 0.0, 22.0);
uniform vec3 metin_pos_2 = vec3(24.0, 0.0, -12.0);
uniform vec3 biome_tint = vec3(1.0, 1.0, 1.0);
uniform float snow_amount = 0.0;
uniform float magma_glow = 0.0;
uniform vec3 fissure_color = vec3(1.0, 0.30, 0.08);

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec2 rotate_uv(vec2 uv, float ang) {
	float c = cos(ang);
	float s = sin(ang);
	return vec2(uv.x * c - uv.y * s, uv.x * s + uv.y * c);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 splat = texture(splat_map, UV);
	float cobble_w = splat.r;
	float dirt_w = splat.g;
	float manual_cliff = splat.b;
	float macro_tint = splat.a;

	// Slope-based cliff exposure for rolling hills and mountain ridges
	float slope = 1.0 - clamp(v_world_normal.y, 0.0, 1.0);
	float slope_cliff = smoothstep(0.14, 0.34, slope);
	float cliff_w = clamp(max(manual_cliff, slope_cliff), 0.0, 1.0);

	// Remaining weight goes to meadow grass
	float mask_sum = cobble_w + dirt_w + cliff_w;
	float grass_w = max(0.0, 1.0 - mask_sum);
	if (mask_sum > 1.0) {
		cobble_w /= mask_sum;
		dirt_w /= mask_sum;
		cliff_w /= mask_sum;
		grass_w = 0.0;
	}

	// Anti-tiling dual-octave UV coordinates in world meters
	vec2 wp = v_world_pos.xz;
	float n_macro = value_noise(wp * 0.045);
	float n_mid = value_noise(wp * 0.14 + vec2(11.3, 7.1));

	vec2 uv_g1 = wp * 0.19;
	vec2 uv_g2 = rotate_uv(wp, 0.62) * 0.075 + vec2(0.37, 0.71);
	vec3 g_alb = mix(texture(grass_albedo, uv_g1).rgb, texture(grass_albedo, uv_g2).rgb, n_macro * 0.55);
	// Warm sunset olive variation across meadows
	vec3 dry_meadow = g_alb * vec3(1.16, 1.04, 0.78);
	g_alb = mix(g_alb, dry_meadow, smoothstep(0.35, 0.78, n_mid) * 0.48 + macro_tint * 0.2);
	vec3 g_nrm = mix(texture(grass_normal, uv_g1).rgb, texture(grass_normal, uv_g2).rgb, n_macro * 0.5);

	// Village Plaza Cobble
	vec2 uv_c = wp * 0.28;
	vec3 c_alb = texture(cobble_albedo, uv_c).rgb;
	vec3 c_nrm = texture(cobble_normal, uv_c).rgb;

	// Dirt Road (tri-scale subtle blend to hide repetition)
	vec2 uv_d1 = wp * 0.24;
	vec2 uv_d2 = rotate_uv(wp, 0.45) * 0.11;
	vec3 d_alb = mix(texture(dirt_albedo, uv_d1).rgb, texture(dirt_albedo, uv_d2).rgb, 0.42);
	vec3 d_nrm = mix(texture(dirt_normal, uv_d1).rgb, texture(dirt_normal, uv_d2).rgb, 0.42);

	// Cliff Rock (tri-planar blend for vertical mountain faces)
	vec3 tri_weights = abs(v_world_normal);
	tri_weights = pow(tri_weights, vec3(3.0));
	tri_weights /= max(tri_weights.x + tri_weights.y + tri_weights.z, 0.001);
	vec2 uv_rx = v_world_pos.zy * 0.11;
	vec2 uv_ry = v_world_pos.xz * 0.10;
	vec2 uv_rz = v_world_pos.xy * 0.11;
	vec3 r_alb = texture(cliff_albedo, uv_rx).rgb * tri_weights.x
		+ mix(texture(cliff_albedo, uv_ry).rgb, texture(cliff_albedo, rotate_uv(uv_ry, 0.75) * 0.55).rgb, n_macro * 0.5) * tri_weights.y
		+ texture(cliff_albedo, uv_rz).rgb * tri_weights.z;
	vec3 r_nrm = texture(cliff_normal, uv_rx).rgb * tri_weights.x
		+ texture(cliff_normal, uv_ry).rgb * tri_weights.y
		+ texture(cliff_normal, uv_rz).rgb * tri_weights.z;

	vec3 final_albedo = g_alb * grass_w + c_alb * cobble_w + d_alb * dirt_w + r_alb * cliff_w;
	vec3 final_normal = g_nrm * grass_w + c_nrm * cobble_w + d_nrm * dirt_w + r_nrm * cliff_w;
	float final_rough = 0.88 * grass_w + 0.72 * cobble_w + 0.90 * dirt_w + 0.86 * cliff_w;

	// Volcanic scorched earth & subtle ember veins around both Metin stones
	float d_m1 = length(v_world_pos.xz - metin_pos_1.xz);
	float d_m2 = length(v_world_pos.xz - metin_pos_2.xz);
	float scorch_1 = 1.0 - smoothstep(1.8, 5.8, d_m1);
	float scorch_2 = 1.0 - smoothstep(1.8, 6.2, d_m2);
	float scorch = clamp(max(scorch_1, scorch_2), 0.0, 1.0);
	float ember_noise = value_noise(wp * 1.45);
	float ember_crack = smoothstep(0.76, 0.90, ember_noise) * scorch;

	vec3 char_col = r_alb * vec3(0.28, 0.24, 0.25);
	final_albedo = mix(final_albedo, char_col, scorch * 0.86);
	final_normal = mix(final_normal, r_nrm, scorch * 0.75);
	final_rough = mix(final_rough, 0.94, scorch * 0.65);

	// Live 10-Region Biome Transformation (tint + alpine snowcaps + volcanic/aether fissures)
	final_albedo *= biome_tint;
	float alt_snow = smoothstep(26.0, 48.0, v_world_pos.y) * smoothstep(0.38, 0.75, v_world_normal.y);
	float biome_snow = clamp(snow_amount * smoothstep(0.32, 0.78, v_world_normal.y) + alt_snow * (0.35 + snow_amount * 0.65), 0.0, 1.0);
	final_albedo = mix(final_albedo, vec3(0.90, 0.94, 0.99), biome_snow * 0.88);
	final_rough = mix(final_rough, 0.42, biome_snow * 0.65);

	float fissure_n = value_noise(wp * 0.16 + vec2(3.7, 9.2));
	float fissure_line = smoothstep(0.76, 0.90, fissure_n) * magma_glow * (0.35 + cliff_w * 0.65);

	ALBEDO = final_albedo;
	NORMAL_MAP = clamp(final_normal, vec3(0.0), vec3(1.0));
	NORMAL_MAP_DEPTH = 1.15;
	ROUGHNESS = final_rough;
	METALLIC = 0.02 + cobble_w * 0.04;
	vec3 metin_em = mix(vec3(1.0, 0.28, 0.06), vec3(0.68, 0.22, 1.0), step(scorch_1, scorch_2)) * ember_crack * 1.65;
	EMISSION = metin_em + fissure_color * fissure_line * 1.85;
}
