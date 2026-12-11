shader_type canvas_item;

uniform sampler2D water_mask : filter_nearest, repeat_disable;
uniform vec2 dimensions = vec2(896.0, 608.0);
uniform vec2 direction = vec2(0.0, 1.0);
uniform int channel = 0;
uniform float open_gate = 0.0;
uniform bool calm_surface = false;
uniform vec2 first_pier = vec2(-200.0);
uniform vec2 second_pier = vec2(-200.0);
uniform vec2 mooring = vec2(-200.0);

float wet(vec2 point) {
	return texture(water_mask, point / dimensions).r;
}

float random_value(vec2 point) {
	return fract(sin(dot(point, vec2(41.7, 59.3))) * 21475.8);
}

// Streaks are advected in channel space and broke up into pixel-length wave crests.
float crests(vec2 point, vec2 size, float seed_offset) {
	vec2 grid = floor(point / size);
	float seed = random_value(grid + seed_offset);
	vec2 cell = mod(point, size);
	float stroke = abs(cell.x - (1.5 + seed * (size.x - 3.0)));
	float span = mod(cell.y + floor(seed * size.y), size.y);
	return step(stroke, 0.53 + step(0.79, seed)) * step(span, size.y * (0.17 + seed * 0.32)) * seed;
}

float wake(vec2 point, vec2 origin, vec2 along, float tick) {
	vec2 delta = point - origin;
	float forward = dot(delta, along);
	float across = abs(dot(delta, vec2(along.y, -along.x)));
	float fan = abs(across - (3.0 + forward * 0.27));
	float ripple = step(0.32, fract((forward - tick * 15.0) * 0.13 + across * 0.12));
	return (1.0 - smoothstep(0.75, 2.2, fan)) * step(1.0, forward)
		* (1.0 - smoothstep(16.0, 61.0, forward)) * ripple;
}

void fragment() {
	vec2 pixel = floor(UV * dimensions);
	float mask = wet(pixel);
	if (mask < 0.02) {
		discard;
	}
	float tick = floor(TIME * 18.0) / 18.0;
	vec2 along = normalize(direction);
	if (channel == 0) {
		along = normalize(vec2(pixel.y > 376.0 ? 0.12 : -0.48 * exp(-pow((pixel.y - 314.0) / 94.0, 2.0)), 1.0));
	}
	if (channel == 1) {
		along = normalize(vec2(1.0, 0.3 * sin((pixel.x - 60.0) / 48.0)));
	}
	vec2 across = vec2(along.y, -along.x);
	float cross_distance = dot(pixel, across);
	float longitudinal = dot(pixel, along);
	float speed = channel == 1 ? 8.0 : (channel == 2 ? mix(8.0, 23.0, open_gate) : mix(16.0, 22.0, open_gate));
	float drift = floor(tick * speed);
	vec2 flow = vec2(cross_distance + sin(longitudinal * 0.061 - tick * 0.64) * 4.0, longitudinal - drift);
	float volume = smoothstep(-0.55, 0.83, sin(flow.x * 0.082 + sin(flow.y * 0.059) * 1.83));
	// Slow, short transverse crests suit a quiet stretch between the town banks.
	vec2 crest_space = calm_surface ? flow.yx : flow;
	float low_crest = crests(crest_space, calm_surface ? vec2(39.0, 24.0) : vec2(13.0, 39.0), 0.0);
	float high_crest = crests(crest_space + vec2(4.0, 11.0),
		calm_surface ? vec2(51.0, 29.0) : vec2(19.0, 52.0), 11.5);
	float edge = 1.0 - min(wet(pixel + across * 4.0), wet(pixel - across * 4.0));
	float shore_wash = edge * smoothstep(0.1, 0.85, sin(longitudinal * 0.27 - tick * 2.8));
	float eddies = wake(pixel, first_pier, along, tick) + wake(pixel, second_pier, along, tick + 0.2);
	float hull_wake = wake(pixel, mooring, along, tick) * 0.76;
	vec2 gate_delta = pixel - vec2(430.0, 201.0);
	float center = gate_delta.x + gate_delta.y * 0.30;
	float current = 1.0 - smoothstep(8.0, 20.0 + max(gate_delta.y, 0.0) * 0.10,
		abs(center + 3.5 * sin(gate_delta.y * 0.11 - tick * 2.2)));
	float jet_noise = sin(center * 0.31 + gate_delta.y * 0.085 + sin(gate_delta.y * 0.132 - tick * 3.3));
	vec2 surge = vec2(center + jet_noise * 3.1, gate_delta.y - floor(tick * 38.0));
	float bubbles = crests(surge, vec2(5.0, 17.0), 14.0);
	float surface_break = smoothstep(0.1, 0.93, sin(surge.y * 0.32 + center * 0.45 + jet_noise * 1.8));
	float spill = float(channel == 2) * open_gate * step(-1.0, gate_delta.y) * current
		* (1.0 - smoothstep(52.0, 92.0, gate_delta.y))
		* (0.19 + 0.39 * surface_break + 0.64 * bubbles);
	float foam = clamp(low_crest * 0.23 + high_crest * 0.42 + shore_wash * 0.26
		+ eddies * 0.61 + hull_wake * 0.57 + spill * 0.66, 0.0, 1.0);
	foam *= calm_surface ? 0.55 : 1.0;
	vec3 ink = mix(vec3(0.12, 0.31, 0.30), vec3(0.34, 0.65, 0.59), volume);
	ink = mix(ink, vec3(0.80, 0.92, 0.74), clamp(foam * 1.74, 0.0, 1.0));
	COLOR = vec4(ink, mask * (0.12 + volume * 0.10 + foam * 0.70));
}
