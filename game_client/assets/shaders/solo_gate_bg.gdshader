shader_type canvas_item;
// Animated alone leveling Gate x met1n2 Aether Rift backdrop for LoginScreen.

uniform vec4 void_color : source_color = vec4(0.02, 0.025, 0.055, 1.0);
uniform vec4 gate_cyan : source_color = vec4(0.14, 0.72, 1.0, 1.0);
uniform vec4 monarch_violet : source_color = vec4(0.56, 0.20, 0.96, 1.0);
uniform float time_scale = 0.65;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 centered = (uv - vec2(0.5, 0.44)) * vec2(1.6, 1.0);
	float dist = length(centered);
	float angle = atan(centered.y, centered.x);
	float t = TIME * time_scale;

	// Swirling Gate vortex rings
	float spiral = sin(angle * 4.0 - dist * 14.0 + t * 2.4) * 0.5 + 0.5;
	float ring = exp(-abs(dist - 0.34 - sin(angle * 3.0 + t) * 0.015) * 26.0);
	float inner_halo = exp(-dist * 3.2) * (0.45 + 0.35 * spiral);

	// Rising mana motes
	vec2 grid = uv * vec2(26.0, 16.0);
	grid.y += t * 0.85;
	vec2 id = floor(grid);
	vec2 f = fract(grid) - 0.5;
	float rnd = hash21(id);
	float mote = smoothstep(0.16, 0.02, length(f - vec2(sin(t + rnd * 6.28) * 0.22, 0.0))) * step(0.84, rnd);

	// Subtle System HUD scanlines
	float scan = 0.96 + 0.04 * sin(uv.y * 280.0 + t * 3.0);

	vec3 col = void_color.rgb;
	col += monarch_violet.rgb * inner_halo * 0.55;
	col += mix(gate_cyan.rgb, monarch_violet.rgb, spiral) * ring * 0.65;
	col += gate_cyan.rgb * mote * 0.55;

	// Vignette
	float vig = smoothstep(1.15, 0.25, length(uv - 0.5));
	col *= mix(0.45, 1.0, vig) * scan;

	COLOR = vec4(col, 1.0);
}
