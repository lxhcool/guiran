shader_type canvas_item;

uniform sampler2D water_mask : filter_nearest, repeat_disable;
uniform vec2 dimensions;
varying vec2 location;

void vertex() {
	location = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float time = floor(TIME * 16.0) / 16.0;
	float refraction = sin(location.y * 0.52 - time * 4.6) + 0.35 * sin(location.y * 1.3 + time * 5.0);
	vec4 copy = texture(TEXTURE, UV + vec2(refraction * 1.55 * TEXTURE_PIXEL_SIZE.x, 0.0));
	float wet = texture(water_mask, location / dimensions).r;
	float dissolve = smoothstep(0.15, 0.88, UV.y);
	float bands = 0.55 + 0.45 * step(0.35, refraction);
	COLOR = vec4(mix(vec3(0.19, 0.38, 0.36), copy.rgb * vec3(0.60, 0.79, 0.74), 0.48),
		copy.a * wet * dissolve * bands * 0.55);
}
