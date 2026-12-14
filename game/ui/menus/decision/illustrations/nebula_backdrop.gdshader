shader_type canvas_item;
// Backdrop of a decision illustration: deep space, a slow nebula tinted with
// the event color (brighter around the scene) and twinkling stars. The right
// side, behind the panel, is darker so the text stays readable.

uniform vec4 tint : source_color = vec4(1.0, 0.3, 0.9, 1.0);
uniform vec4 second_tint : source_color = vec4(0.1, 0.3, 0.7, 1.0);
uniform vec4 deep : source_color = vec4(0.01, 0.012, 0.04, 1.0);
uniform vec2 focus_uv = vec2(0.28, 0.5);
uniform float aspect = 1.78;
uniform float seed = 0.0;
uniform float strength = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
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
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

float stars(vec2 p, float cells, float threshold) {
	vec2 g = floor(p * cells);
	vec2 f = fract(p * cells) - 0.5;
	float h = hash(g + seed);
	vec2 offset = vec2(hash(g + 3.1), hash(g + 7.7)) - 0.5;
	float d = length(f - offset * 0.6);
	float twinkle = 0.55 + 0.45 * sin(TIME * (1.0 + h * 3.0) + h * 60.0);
	return step(threshold, h) * smoothstep(0.09, 0.0, d) * twinkle;
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	float t = TIME * 0.015;
	float n = fbm(p * 2.2 + vec2(t, -t * 0.6) + seed);
	float n2 = fbm(p * 4.5 - vec2(t * 1.4, 0.0) + n * 1.6 + seed * 1.7);
	vec2 to_focus = (p - focus_uv * vec2(aspect, 1.0));
	float glow = exp(-dot(to_focus, to_focus) * 2.2);
	vec3 col = deep.rgb;
	col += tint.rgb * pow(n2, 2.6) * (0.18 + 0.75 * glow) * strength;
	col += second_tint.rgb * pow(n, 3.2) * 0.35 * strength;
	col += vec3(0.75, 0.88, 1.0) * stars(p, 90.0, 0.975);
	col += vec3(0.75, 0.88, 1.0) * stars(p + 0.37, 180.0, 0.985) * 0.6;
	// Darker behind the panel and at the edges.
	col *= mix(1.0, 0.4, smoothstep(0.5, 0.8, UV.x));
	vec2 v = UV - 0.5;
	col *= 1.0 - 0.9 * dot(v, v);
	COLOR = vec4(col, 1.0);
}
