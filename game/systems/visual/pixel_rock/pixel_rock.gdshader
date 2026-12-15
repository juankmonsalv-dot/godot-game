shader_type canvas_item;
// Pixel art rock fill for big polygons (asteroid fields, meteors) without baking a texture.
// Draw the rock as a fan of triangles from its centre (PixelRock.draw_rock): UV = offset / radius,
// vertex colour r = 0 at the centre and 1 on the edge, g = outline width as a fraction of the radius.
// The shader treats the rock as a dome:
// light from the top-left, a 5-colour ramp cut with a 4x4 Bayer dither on the screen-pixel grid,
// a few dark craters, a lit rim on the far side and a dark outline at the edge.

uniform vec3 c0 : source_color = vec3(0.047, 0.039, 0.078);
uniform vec3 c1 : source_color = vec3(0.11, 0.094, 0.157);
uniform vec3 c2 : source_color = vec3(0.18, 0.165, 0.25);
uniform vec3 c3 : source_color = vec3(0.275, 0.25, 0.345);
uniform vec3 c4 : source_color = vec3(0.41, 0.376, 0.47);
uniform vec3 rim : source_color = vec3(0.35, 0.42, 1.0);
uniform vec3 outline : source_color = vec3(0.027, 0.027, 0.1);
uniform float pixel_size = 1.0;  // screen pixels per rock pixel
uniform float light_angle = 0.0;  // turns the light (meteors spin; keep the light top-left)
uniform float seed = 0.0;

const float BAYER[16] = float[16](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), u.x), u.y);
}

void fragment() {
	vec2 grid = floor(FRAGCOORD.xy / pixel_size);
	ivec2 cell = ivec2(mod(grid, 4.0));
	float dither = BAYER[cell.y * 4 + cell.x] / 16.0 - 0.5;
	vec2 o = UV;
	float d = length(o);
	vec2 light2 = vec2(cos(light_angle) * -0.6 - sin(light_angle) * -0.55, sin(light_angle) * -0.6 + cos(light_angle) * -0.55);
	vec3 n = normalize(vec3(o * 0.9, sqrt(max(0.05, 1.0 - min(d, 1.0) * min(d, 1.0)))));
	float lit = clamp(dot(n, normalize(vec3(light2, 0.65))) * 0.85 + 0.15, 0.0, 1.0);
	// Lumpy surface and craters.
	lit += (noise(o * 4.0 + seed) - 0.5) * 0.25;
	float crater = noise(o * 2.6 + seed * 1.7);
	if (crater > 0.72) lit -= 0.28;
	float v = lit * 4.0 + dither * 0.9;
	vec3 color = c0;
	if (v >= 0.8) color = c1;
	if (v >= 1.6) color = c2;
	if (v >= 2.4) color = c3;
	if (v >= 3.2) color = c4;
	// Rim light on the side away from the light, then the dark outline.
	float edge = COLOR.r;
	float width = COLOR.g;
	if (edge > 1.0 - width * 3.0 && dot(normalize(o), normalize(light2)) < -0.35) color = rim;
	if (edge > 1.0 - width) color = outline;
	COLOR = vec4(color, 1.0);
}
