shader_type canvas_item;
// Pixel art nebula behind everything (PixelBackdrop). Drawn at the backdrop's resolution, so each
// fragment is one backdrop pixel. Colours are cut into a few levels with a 4x4 Bayer dither.
// In the browser it is painted once and then slid (PixelBackdrop.NEBULA_MARGIN).
// Colours are sRGB; they are turned to linear like the sprite textures (view.gdshader undoes it).

uniform vec2 scroll = vec2(0.0);  // camera position × parallax factor, in backdrop pixels
uniform float clock = 0.0;  // seconds the clouds have drifted
uniform vec3 space_color : source_color = vec3(0.027, 0.02, 0.075);
uniform vec3 cold_dark : source_color = vec3(0.04, 0.045, 0.14);
uniform vec3 cold_light : source_color = vec3(0.08, 0.12, 0.3);
uniform vec3 warm_dark : source_color = vec3(0.12, 0.035, 0.17);
uniform vec3 warm_light : source_color = vec3(0.28, 0.07, 0.3);
uniform vec3 hot : source_color = vec3(0.7, 0.25, 0.55);
uniform float density_bias = 0.0;  // > 0 = thicker clouds
uniform float cloud_scale = 260.0;
uniform float dither = 0.9;  // 0 = clean steps between colours (painted scenes)
uniform bool painted = false;  // see view.gdshader

const float BAYER[16] = float[16](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);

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

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 px = floor(local) + floor(scroll);
	vec2 p = px / cloud_scale;
	float cloud = fbm(p + vec2(0.0, clock * 0.004));
	float warmth = fbm(p * 0.6 + vec2(8.0, 3.0));
	float detail = fbm(p * 3.0 - vec2(clock * 0.01, 0.0));
	float density = smoothstep(0.42 - density_bias, 0.9 - density_bias * 0.5, cloud * 0.8 + detail * 0.25);
	ivec2 cell = ivec2(mod(px, 4.0));
	float threshold = BAYER[cell.y * 4 + cell.x] / 16.0 - 0.5;
	float level = floor(density * 4.0 + threshold * dither);
	vec3 dark = mix(cold_dark, warm_dark, step(0.5, warmth));
	vec3 light = mix(cold_light, warm_light, step(0.5, warmth));
	vec3 color = space_color;
	if (level >= 1.0) color = dark;
	if (level >= 2.0) color = mix(dark, light, 0.5);
	if (level >= 3.0) color = light;
	if (level >= 4.0) color = mix(light, hot, 0.45);
	COLOR = vec4(painted ? color : srgb_to_linear(color), 1.0);
}
