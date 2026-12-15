shader_type canvas_item;
// Pixel art nebula for the test room (issue #67). Drawn at the internal resolution, so each
// fragment is one game pixel. Colours are cut into a few levels with a 4x4 Bayer dither.

uniform vec2 scroll = vec2(0.0);  // camera position × parallax factor, in game pixels
uniform vec3 space_color = vec3(0.027, 0.02, 0.075);
uniform vec3 cold_dark = vec3(0.04, 0.045, 0.14);
uniform vec3 cold_light = vec3(0.08, 0.12, 0.3);
uniform vec3 warm_dark = vec3(0.12, 0.035, 0.17);
uniform vec3 warm_light = vec3(0.28, 0.07, 0.3);
uniform vec3 hot = vec3(0.7, 0.25, 0.55);

const float BAYER[16] = float[16](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);

// The colours above are sRGB. Sprite textures reach the 960×540 picture in linear colour, so the
// nebula converts its colours the same way to match them (pixel_view.gdshader converts back).
vec3 srgb_to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, vec3(lessThan(c, vec3(0.04045))));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.3);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 px = floor(FRAGCOORD.xy) + floor(scroll);
	vec2 p = px / 260.0;
	float cloud = fbm(p + vec2(0.0, TIME * 0.004));
	float warmth = fbm(p * 0.6 + vec2(8.0, 3.0));
	float detail = fbm(p * 3.0 - vec2(TIME * 0.01, 0.0));
	float density = smoothstep(0.42, 0.9, cloud * 0.8 + detail * 0.25);
	ivec2 cell = ivec2(mod(px, 4.0));
	float threshold = BAYER[cell.y * 4 + cell.x] / 16.0 - 0.5;
	float level = floor(density * 4.0 + threshold * 0.9);
	vec3 dark = mix(cold_dark, warm_dark, step(0.5, warmth));
	vec3 light = mix(cold_light, warm_light, step(0.5, warmth));
	vec3 color = space_color;
	if (level >= 1.0) color = dark;
	if (level >= 2.0) color = mix(dark, light, 0.5);
	if (level >= 3.0) color = light;
	if (level >= 4.0) color = mix(light, hot, 0.45);
	COLOR = vec4(srgb_to_linear(color), 1.0);
}
