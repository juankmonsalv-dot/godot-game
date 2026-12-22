shader_type canvas_item;
// The swirl of energy inside the menu's jump gate: an oval of flat pixel colours that spins
// faster near the middle. `boost` (0-1) brightens it when Play has focus and on the dive.

uniform vec2 texels = vec2(200.0, 100.0);
uniform vec4 deep : source_color = vec4(0.09, 0.02, 0.2, 1.0);
uniform vec4 mid : source_color = vec4(0.45, 0.1, 0.7, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.36, 0.88, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.86, 1.0, 1.0);
uniform float boost = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (floor(UV * texels) + 0.5) / texels * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float angle = atan(p.y, p.x);
	float depth = log(r + 0.06);
	float arms = 0.5 + 0.5 * sin(angle * 3.0 + depth * 6.0 + TIME * 1.6);
	// Noise in a loop around the angle, so there is no seam.
	vec2 swirl = vec2(cos(angle + depth * 1.8 + TIME * 0.5), sin(angle + depth * 1.8 + TIME * 0.5));
	float clouds = noise(swirl * 3.0 + vec2(depth * 3.0 + TIME * 0.9, 4.0));
	float light = (arms * 0.3 + clouds * 0.5) * smoothstep(1.1, 0.45, r) + 0.7 * exp(-r * 5.5);
	light += 0.22 * smoothstep(0.86, 1.0, r) + 0.08 * boost;
	light = floor(clamp(light, 0.0, 1.0) * 9.0) / 8.0;
	vec3 color = mix(deep.rgb, mid.rgb, min(1.0, light / 0.4));
	color = mix(color, hot.rgb, clamp((light - 0.4) / 0.4, 0.0, 1.0));
	color = mix(color, core.rgb, clamp((light - 0.8) / 0.25, 0.0, 1.0));
	// Sparks falling into the gate.
	vec2 lane = vec2(floor((angle + depth * 0.9) * 7.0), floor(depth * 9.0 + TIME * 5.0));
	if (hash(lane) > 0.965 && r > 0.12) {
		color = core.rgb;
	}
	COLOR = vec4(color * (0.8 + 0.3 * boost), 0.95 * COLOR.a);
}
