shader_type spatial;
render_mode blend_add, cull_disabled, unshaded;
// alone leveling 3D Gate Vortex Shader (BLUE_NORMAL / RED_CHAOS / PURPLE_MONARCH)

uniform vec4 outer_color : source_color = vec4(0.14, 0.68, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.85, 0.96, 1.0, 1.0);
uniform float instability : hint_range(0.0, 1.0) = 0.0;
uniform float swirl_speed = 1.6;

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.0;
	float dist = length(centered);
	if (dist > 1.0) {
		discard;
	}

	float angle = atan(centered.y, centered.x);
	float t = TIME * (swirl_speed + instability * 2.4);

	// Dual-arm dimensional vortex spiral
	float spiral1 = 0.5 + 0.5 * sin(angle * 3.0 - dist * 10.0 + t * 2.2);
	float spiral2 = 0.5 + 0.5 * cos(angle * 5.0 + dist * 7.0 - t * 1.5);
	float energy = mix(spiral1, spiral2, 0.45);

	// Glowing event-horizon rim + deep center core
	float rim = exp(-abs(dist - 0.82) * 14.0);
	float edge_fade = 1.0 - smoothstep(0.86, 1.0, dist);
	float core_void = smoothstep(0.0, 0.42, dist);
	float flicker = 0.88 + 0.12 * sin(TIME * (8.0 + instability * 16.0));

	vec3 col = mix(outer_color.rgb * 0.45, outer_color.rgb * 1.6, core_void * energy);
	col = mix(col, core_color.rgb * 2.2, rim * 0.85 + smoothstep(0.75, 0.98, energy) * 0.35);
	col *= (1.6 + instability * 1.2) * flicker;

	float alpha = clamp((0.35 + energy * 0.55 + rim * 0.8) * edge_fade, 0.0, 1.0);
	ALBEDO = col;
	ALPHA = alpha;
}
