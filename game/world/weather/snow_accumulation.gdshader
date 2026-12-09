shader_type spatial;
render_mode cull_back, shadows_disabled;

uniform float coverage : hint_range(0.0, 1.0) = 0.5;
uniform bool road_surface = false;
varying vec3 world_position;

float hash21(vec2 point) {
	vec3 p = fract(vec3(point.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float soft_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = fract(point);
	blend = blend * blend * (3.0 - 2.0 * blend);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), blend.x), mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), blend.x), blend.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float broad = soft_noise(world_position.xz * 0.46);
	float fine = soft_noise(world_position.xz * 3.8);
	float amount = broad * 0.78 + fine * 0.22;
	float cutoff = 1.0 - coverage;
	float snow = smoothstep(cutoff - 0.05, cutoff + 0.06, amount);
	if (road_surface) {
		// Four worn wheel tracks, two in each lane. Existing markings remain above this layer.
		float track = min(min(abs(world_position.x - 9.9), abs(world_position.x - 11.1)), min(abs(world_position.x - 12.9), abs(world_position.x - 14.1)));
		snow *= smoothstep(0.19, 0.46, track);
	}
	ALBEDO = mix(vec3(0.76, 0.84, 0.89), vec3(0.94, 0.97, 1.0), fine);
	ROUGHNESS = 0.96;
	SPECULAR = 0.18;
	ALPHA = snow;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
}
