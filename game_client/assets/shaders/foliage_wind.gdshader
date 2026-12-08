shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 foliage_color : source_color = vec4(0.18, 0.36, 0.16, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.32, 0.48, 0.20, 1.0);
uniform vec4 subsurface_color : source_color = vec4(0.48, 0.55, 0.18, 1.0);
uniform float sway_speed = 1.45;
uniform float sway_amp = 0.085;
uniform float roughness_val = 0.78;

varying float v_canopy_var;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float edge_weight = clamp(length(VERTEX) * 0.85, 0.0, 1.4);
	float flutter = sin(wp.x * 1.3 + wp.z * 0.9 + TIME * sway_speed)
		+ 0.4 * cos(wp.y * 2.1 + TIME * sway_speed * 1.7);
	VERTEX.x += flutter * sway_amp * edge_weight;
	VERTEX.z += flutter * sway_amp * 0.72 * edge_weight;
	v_canopy_var = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
}

void fragment() {
	ALBEDO = mix(foliage_color.rgb, highlight_color.rgb, smoothstep(0.25, 0.92, v_canopy_var));
	ROUGHNESS = roughness_val;
	METALLIC = 0.02;
	BACKLIGHT = subsurface_color.rgb * 0.85;
}
