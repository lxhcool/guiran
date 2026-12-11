shader_type canvas_item;
render_mode unshaded;

uniform bool window_only = false;

float flakes(vec2 uv, vec2 density, float speed, float radius) {
	vec2 drift = uv * density - vec2(TIME * speed * 0.21, TIME * speed);
	vec2 cell = floor(drift);
	float seed = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.54);
	vec2 center = vec2(0.23 + 0.53 * seed, 0.22 + 0.54 * fract(seed * 7.31));
	float distance_to_flake = length(fract(drift) - center);
	return (1.0 - smoothstep(radius * 0.43, radius, distance_to_flake)) * step(0.27, seed);
}

void fragment() {
	float coverage = 1.0;
	vec2 uv = UV;
	if (window_only) {
		vec2 grid = uv * vec2(4.0, 3.0);
		vec2 pane = fract(grid);
		coverage = step(0.045, pane.x) * step(pane.x, 0.93)
			* step(0.075, pane.y) * step(pane.y, 0.86);
		uv = uv * vec2(0.38, 0.39);
	}
	float far_snow = flakes(uv, vec2(52.0, 32.0), 1.17, 0.076);
	float close_snow = flakes(uv + 0.23, vec2(25.0, 16.0), 1.55, 0.071);
	COLOR = vec4(0.80, 0.88, 1.0, coverage * (far_snow * 0.29 + close_snow * 0.57));
}
