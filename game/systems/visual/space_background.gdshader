shader_type canvas_item;
// Deep space behind the arena: three star layers with parallax and a slow
// two-color nebula. One full-screen rectangle (SpaceBackground).

uniform vec2 camera_offset = vec2(0.0);
uniform vec2 screen_size = vec2(1600.0, 900.0);
uniform vec4 nebula_a : source_color = vec4(0.05, 0.22, 0.5, 1.0);
uniform vec4 nebula_b : source_color = vec4(0.35, 0.05, 0.5, 1.0);
uniform float nebula_strength = 0.5;
uniform vec4 star_tint : source_color = vec4(0.75, 0.9, 1.0, 1.0);
uniform vec4 base_color : source_color = vec4(0.02, 0.02, 0.06, 1.0);
uniform float star_energy = 1.6;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return v;
}

float stars(vec2 p, float cell, float density, float size) {
	vec2 g = floor(p / cell);
	vec2 f = fract(p / cell) - 0.5;
	float h = hash(g);
	if (h > density) {
		return 0.0;
	}
	vec2 offset = vec2(hash(g + 3.1), hash(g + 7.7)) - 0.5;
	float d = length(f - offset * 0.7) * cell;
	float twinkle = 0.7 + 0.3 * sin(TIME * (1.0 + h * 4.0) + h * 40.0);
	return smoothstep(size, 0.0, d) * twinkle;
}

void fragment() {
	vec2 screen = UV * screen_size;
	// Nebula: very slow parallax and drift.
	vec2 np = (screen + camera_offset * 0.05) / 520.0 + vec2(TIME * 0.004, 0.0);
	float n = fbm(np);
	float n2 = fbm(np * 1.7 + 4.0);
	vec3 nebula = mix(nebula_a.rgb, nebula_b.rgb, smoothstep(0.3, 0.7, n2));
	float cloud = smoothstep(0.25, 0.8, n) * nebula_strength * 1.6;
	vec3 color = base_color.rgb + nebula * cloud;
	// Stars: far layers move less than near ones.
	float s = stars(screen + camera_offset * 0.1, 22.0, 0.10, 1.2) * 0.45;
	s += stars(screen + camera_offset * 0.22, 46.0, 0.09, 1.6) * 0.8;
	s += stars(screen + camera_offset * 0.4, 90.0, 0.07, 2.2) * 1.2;
	color += star_tint.rgb * s * star_energy;
	COLOR = vec4(color, 1.0);
}
