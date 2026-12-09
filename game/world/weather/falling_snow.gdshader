shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

// CPU-owned time stops with ordinary game pause, unlike the built-in TIME.
uniform float snow_time = 0.0;
uniform vec3 field_center = vec3(0.0, 0.0, 10.0);
uniform vec3 eye_position = vec3(0.0, 2.0, 10.0);
uniform vec4 building_rects[10];
uniform int building_count = 0;
varying float flake_alpha;

bool under_roof(vec2 point) {
	for (int i = 0; i < 10; i++) {
		if (i >= building_count) { break; }
		vec4 box = building_rects[i];
		if (point.x > box.x && point.x < box.z && point.y > box.y && point.y < box.w) { return true; }
	}
	return false;
}

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float speed = 1.15 + seed.w * 1.2;
	float sway = sin(snow_time * 0.48 + seed.w * 40.0) * 0.55;
	vec3 center;
	center.x = mod(seed.x * 56.0 + snow_time * 0.27 + sway - field_center.x + 28.0, 56.0) - 28.0 + field_center.x;
	center.z = mod(seed.z * 56.0 + snow_time * 0.12 - field_center.z + 28.0, 56.0) - 28.0 + field_center.z;
	center.y = mod(seed.y * 19.5 - snow_time * speed, 19.5) + 0.22;
	float size = 0.052 + seed.w * 0.075;
	vec3 offset = (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	// This weather node is identity-transformed beneath the village world.
	VERTEX = (VIEW_MATRIX * vec4(center + offset, 1.0)).xyz;
	float distance_to_eye = length(center - eye_position);
	flake_alpha = smoothstep(0.35, 1.4, distance_to_eye) * (1.0 - smoothstep(29.0, 43.0, distance_to_eye));
	if (center.x < -78.0 || center.x > 78.0 || center.z < -98.0 || center.z > 65.0 || under_roof(center.xz)) { flake_alpha = 0.0; }
}

void fragment() {
	float radius = length((UV - vec2(0.5)) * 2.0);
	float soft_disc = 1.0 - smoothstep(0.28, 1.0, radius);
	ALBEDO = vec3(0.93, 0.97, 1.0);
	ALPHA = soft_disc * flake_alpha * 0.86;
}
