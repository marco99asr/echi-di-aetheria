shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 root_color : source_color = vec4(0.11, 0.21, 0.08, 1.0);
uniform vec4 tip_color : source_color = vec4(0.38, 0.48, 0.17, 1.0);
uniform vec4 dry_tip_color : source_color = vec4(0.56, 0.49, 0.21, 1.0);
uniform float wind_speed = 1.85;
uniform float wind_strength = 0.18;

varying float v_height_factor;
varying float v_patch_var;

void vertex() {
	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// UV.y = 0 at root, 1 at tip
	float h = clamp(UV.y, 0.0, 1.0);
	v_height_factor = h;
	v_patch_var = fract(sin(dot(world_origin.xz, vec2(12.9898, 78.233))) * 43758.5453);

	float gust = sin(world_origin.x * 0.35 + world_origin.z * 0.22 + TIME * wind_speed)
		+ 0.45 * cos(world_origin.z * 0.55 - TIME * wind_speed * 1.45);
	float bend = gust * wind_strength * (h * h);
	VERTEX.x += bend;
	VERTEX.z += bend * 0.65;
	// Point normals slightly upward for warm soft hillside shading
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.68));
}

void fragment() {
	vec3 warm_tip = mix(tip_color.rgb, dry_tip_color.rgb, smoothstep(0.45, 0.92, v_patch_var) * 0.55);
	ALBEDO = mix(root_color.rgb, warm_tip, smoothstep(0.05, 0.95, v_height_factor));
	ROUGHNESS = mix(0.88, 0.62, v_height_factor);
	METALLIC = 0.0;
	BACKLIGHT = vec3(0.46, 0.52, 0.18) * smoothstep(0.2, 1.0, v_height_factor);
}
