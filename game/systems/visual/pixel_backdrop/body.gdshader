shader_type canvas_item;
// One big body of the backdrop (PixelBackdrop), drawn pixel by pixel with a 4x4 Bayer dither:
//   kind 0 = planet with bands and an optional tilted ring · kind 1 = star with a rippling corona
//   kind 2 = black hole with a lensed accretion disk · kind 3 = supernova remnant (gas shell, bright core)
//   kind 4 = rocky moon with craters (rim = glowing lava cracks when it is set bright).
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
uniform float cracks = 0.0;  // kind 4: 1 = glowing lava cracks in `rim`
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

// Black hole: dark disk, thin photon ring, tilted accretion disk that swirls; the far half of the
// disk is bent over the top of the hole (lensing). Brighter on the side coming toward us.
vec4 black_hole(vec2 o, float d, float dither) {
	vec4 result = vec4(0.0);
	float tilt = 0.28;
	vec2 r = vec2(o.x, o.y / tilt);
	float rd = length(r);
	float ang = atan(r.y, r.x);
	float swirl = noise(vec2(rd * 5.0 - TIME * 0.6, ang * 3.0 + TIME * 0.8));
	float beam = 0.5 + 0.5 * cos(ang);  // left side brighter (approaching)
	bool on_disk = rd > 1.25 && rd < 3.2;
	float heat = on_disk ? 1.0 - (rd - 1.25) / 1.95 : 0.0;
	float v = heat * 0.75 + swirl * 0.35 + beam * 0.25 + dither * 0.3 - 0.15;
	vec3 disk_color = v > 0.85 ? light : (v > 0.6 ? rim : (v > 0.38 ? mid : band));
	bool disk_back = on_disk && o.y < 0.0 && v > 0.12;
	bool disk_front = on_disk && o.y >= 0.0 && v > 0.12;
	if (disk_back) result = vec4(disk_color, 1.0);
	// Lensed far side: an arc hugging the top of the hole.
	float arc = abs(d - 1.32);
	if (o.y < 0.25 && arc < 0.16 + swirl * 0.06) {
		float a = 1.0 - arc / 0.22 + dither * 0.4;
		result = vec4(a > 0.7 ? light : (a > 0.4 ? rim : mid), 1.0);
	}
	if (d <= 1.0) result = vec4(dark * 0.25, 1.0);
	else if (d <= 1.0 + 2.5 / 60.0 + dither * 0.02) result = vec4(light, 1.0);  // photon ring
	if (disk_front && d > 0.92) result = vec4(disk_color, 1.0);
	else if (disk_front && abs(o.y) < tilt * 0.35) result = vec4(disk_color, 1.0);
	return result;
}

// Supernova remnant: a torn shell of glowing gas with filaments, faint wisps inside and a pulsing core.
vec4 supernova(vec2 o, float d, vec2 px, float dither) {
	vec4 result = vec4(0.0);
	float ang = atan(o.y, o.x);
	float tear = noise(vec2(ang * 4.0, 1.7)) * 0.35 + noise(px * 0.05) * 0.25;
	float shell = 1.0 - abs(d - 0.85 - tear * 0.3) / (0.14 + tear * 0.2);
	float fil = noise(px * 0.11 + vec2(TIME * 0.05, 0.0));
	float v = shell + fil * 0.45 + dither * 0.35 - 0.35;
	if (v > 0.75) result = vec4(light, 1.0);
	else if (v > 0.5) result = vec4(rim, 1.0);
	else if (v > 0.28) result = vec4(mid, 1.0);
	else if (v > 0.12) result = vec4(band, 1.0);
	else if (d < 0.8) {
		float wisp = noise(px * 0.04 + 3.0) + dither * 0.3;
		if (wisp > 0.72) result = vec4(mix(band, dark, 0.4), 1.0);
	}
	float pulse = 0.09 + 0.02 * sin(TIME * 2.0);
	float spike = max(1.0 - abs(o.x) / 0.025, 0.0) * step(abs(o.y), 0.35) + max(1.0 - abs(o.y) / 0.025, 0.0) * step(abs(o.x), 0.35);
	if (d < pulse || spike > 0.5 - dither * 0.3) result = vec4(vec3(1.0), 1.0);
	else if (d < pulse * 1.8 + dither * 0.04) result = vec4(light, 1.0);
	return result;
}

// Rocky moon: lit sphere with craters (worley cells on the sphere); bright `rim` cracks if lava.
vec4 rocky(vec2 o, float d, vec2 px, float dither) {
	if (d > 1.0) return vec4(0.0);
	vec3 n = vec3(o, sqrt(max(0.0, 1.0 - d * d)));
	float lit = clamp(dot(n, normalize(vec3(light_dir, 0.6))) * 0.9 + 0.12, 0.0, 1.0);
	vec2 q = o / (0.35 + n.z * 0.65) * 3.2;  // squash toward the limb
	vec2 cell = floor(q);
	float best = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 p = c + vec2(hash(c), hash(c + 7.1)) * 0.8 + 0.1;
			best = min(best, length(q - p) / (0.25 + hash(c + 3.3) * 0.35));
		}
	}
	float shade = lit + noise(px * 0.08) * 0.15 - 0.05;
	if (best < 0.8) shade -= 0.22;  // crater floor
	else if (best < 1.0) shade += 0.12;  // crater rim
	vec3 c = ramp(shade + dither * 0.35);
	float crack = abs(noise(px * 0.05) - 0.5);
	if (cracks > 0.5 && crack < 0.03 + dither * 0.01) c = rim;
	return vec4(c, 1.0);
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
	} else if (kind == 2) {
		result = black_hole(o, d, dither);
	} else if (kind == 3) {
		result = supernova(o, d, px, dither);
	} else if (kind == 4) {
		result = rocky(o, d, px, dither);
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
