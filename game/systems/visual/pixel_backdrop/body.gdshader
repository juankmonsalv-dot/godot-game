shader_type canvas_item;
// One big body of the backdrop (PixelBackdrop), drawn pixel by pixel with a 4x4 Bayer dither:
//   kind 0 = planet with bands and an optional tilted ring · kind 1 = star with a rippling corona.
// The rectangle is `canvas` backdrop pixels wide; the body sits in its centre.

uniform int kind = 0;
uniform float canvas = 400.0;
uniform float radius = 120.0;
uniform vec3 dark : source_color = vec3(0.04, 0.03, 0.13);
uniform vec3 mid : source_color = vec3(0.2, 0.18, 0.5);
uniform vec3 light : source_color = vec3(0.6, 0.65, 1.0);
uniform vec3 band : source_color = vec3(0.3, 0.25, 0.6);
uniform vec3 rim : source_color = vec3(0.4, 0.9, 1.0);
uniform float fade = 1.0;  // 0-1: the backdrop fades it out while the ship jumps between arenas
uniform float ring = 0.0;  // 0 = no ring, else ring outer radius / radius
uniform float ring_tilt = -0.35;
uniform vec2 light_dir = vec2(-0.6, -0.55);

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

vec3 ramp(float v) {
	// 5 levels: dark, dark-mid, mid, mid-light, light.
	if (v < 0.2) return dark;
	if (v < 0.4) return mix(dark, mid, 0.5);
	if (v < 0.6) return mid;
	if (v < 0.8) return mix(mid, light, 0.5);
	return light;
}

void fragment() {
	vec2 px = floor(UV * canvas);
	ivec2 cell = ivec2(mod(px, 4.0));
	float dither = BAYER[cell.y * 4 + cell.x] / 16.0 - 0.5;
	vec2 o = (px + 0.5 - vec2(canvas * 0.5)) / radius;
	float d = length(o);
	vec4 result = vec4(0.0);
	if (kind == 0) {
		// Ring behind the planet (upper half in ring space), then the planet, then the front half.
		vec2 r = vec2(o.x * cos(ring_tilt) + o.y * sin(ring_tilt), -o.x * sin(ring_tilt) + o.y * cos(ring_tilt));
		float ring_d = length(vec2(r.x, r.y * 3.6));
		bool on_ring = ring > 0.0 && ring_d > 1.25 && ring_d < ring && fract(ring_d * 5.0) > 0.18;
		vec3 ring_color = ramp(0.35 + 0.5 * (1.0 - (ring_d - 1.25) / (ring - 1.25)) + dither * 0.3);
		if (on_ring && r.y < 0.0) result = vec4(ring_color, 1.0);
		if (d <= 1.0) {
			vec3 n = vec3(o, sqrt(max(0.0, 1.0 - d * d)));
			float lit = clamp(dot(n, normalize(vec3(light_dir, 0.6))) * 0.9 + 0.12, 0.0, 1.0);
			float bands = sin((o.y + noise(px * 0.04) * 0.25) * 9.0);
			vec3 c = ramp(lit + dither * 0.35);
			if (bands > 0.45) c = mix(c, band * (0.35 + lit), 0.6);
			result = vec4(c, 1.0);
		} else if (d <= 1.0 + 3.0 / radius) {
			float side = clamp(-dot(normalize(o), normalize(light_dir)) * 0.5 + 0.5, 0.0, 1.0);
			if (side + dither * 0.6 > 0.45) result = vec4(rim, 1.0);
		}
		if (on_ring && r.y >= 0.0) result = vec4(ring_color, 1.0);
	} else {
		float wobble = noise(vec2(atan(o.y, o.x) * 6.0, TIME * 0.4)) * 0.12;
		if (d <= 1.0) {
			float limb = 1.0 - d * d;
			float cells = noise(px * 0.09 + vec2(TIME * 0.3, 0.0)) * 0.25;
			result = vec4(ramp(0.45 + limb * 0.5 + cells + dither * 0.3), 1.0);
		} else {
			float corona = 1.0 - (d - 1.0) / (0.55 + wobble);
			if (corona + dither * 0.5 > 0.66) result = vec4(rim, 1.0);
			else if (corona + dither * 0.5 > 0.33) result = vec4(mix(rim, dark, 0.45), 1.0);
			else if (corona + dither * 0.5 > 0.05) result = vec4(mix(rim, dark, 0.75), 1.0);
		}
	}
	COLOR = vec4(srgb_to_linear(result.rgb), result.a * fade);
}
