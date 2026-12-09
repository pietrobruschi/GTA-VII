shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float vignette : hint_range(0.0, 1.0) = 0.0;
uniform vec2 shake_pixels = vec2(0.0);

void fragment() {
	vec2 sample_uv = clamp(SCREEN_UV + shake_pixels * SCREEN_PIXEL_SIZE, vec2(0.0), vec2(1.0));
	vec3 source = textureLod(screen_texture, sample_uv, 0.0).rgb;
	float luminance = dot(source, vec3(0.2126, 0.7152, 0.0722));
	vec3 gray = mix(source, vec3(luminance), strength);
	float edge = smoothstep(0.12, 0.65, length(SCREEN_UV - vec2(0.5)));
	COLOR = vec4(gray * (1.0 - edge * vignette) * mix(1.0, 0.73, strength), 1.0);
}
