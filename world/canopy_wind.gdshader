shader_type canvas_item;

uniform int ground_cover = 0;
uniform vec2 passing_position = vec2(-1000.0);
uniform vec2 passing_direction = vec2(0.0);

varying vec2 root_position;
varying vec4 tint;

void vertex() {
	root_position = MODEL_MATRIX[3].xy;
	tint = COLOR;
	float tick = floor(TIME * 16.0) / 16.0;
	float gust = sin(tick * 1.6 - root_position.x * 0.022 - root_position.y * 0.010);
	float bend = 2.2 * gust;
	if (ground_cover == 1) {
		float proximity = 1.0 - smoothstep(7.0, 27.0, distance(root_position, passing_position));
		bend = gust * 0.98 + proximity * (passing_direction.x + passing_direction.y * 0.42) * 4.5;
		VERTEX.y += proximity * passing_direction.y * 3.0 * (1.0 - UV.y);
	}
	VERTEX.x += (1.0 - UV.y) * bend;
}

void fragment() {
	float tick = floor(TIME * 16.0) / 16.0;
	float crown = 1.0 - smoothstep(0.16, 0.85, UV.y);
	float branch = sin(UV.x * 14.0 + UV.y * 7.0 + root_position.y * 0.03);
	float flutter = sin(tick * 2.75 - root_position.x * 0.018 + branch * 1.3);
	vec2 wind = vec2(flutter * branch * 1.3, flutter * 0.67) * crown * TEXTURE_PIXEL_SIZE;
	vec4 paint = texture(TEXTURE, UV - wind);
	paint.rgb *= 1.0 + 0.035 * crown * flutter;
	COLOR = paint * tint;
}
