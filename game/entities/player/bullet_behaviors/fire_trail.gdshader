shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Embers of FireTrail, all in one draw call. Each instance only stores when it
// was lit (INSTANCE_CUSTOM.r) and its phase (.g); its waver, rise, shrink and
// fade come from `clock`, so the CPU never touches an ember while it burns.

uniform vec4 outer : source_color = vec4(1.0, 0.3, 0.08, 1.0);
uniform vec4 inner : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform highp float clock = 0.0;
// Lit times wrap here (they are stored as half floats).
uniform highp float clock_wrap = 8.0;
uniform float lifetime = 1.3;
uniform float radius = 12.0;

varying vec2 offset;
varying float ember_radius;
varying float left;

void vertex() {
	float age = mod(clock - INSTANCE_CUSTOM.r + clock_wrap, clock_wrap);
	left = clamp(1.0 - age / lifetime, 0.0, 1.0);
	float wave = sin(age * 14.0 + INSTANCE_CUSTOM.g);
	ember_radius = radius * (0.45 + 0.55 * left) * (1.0 + 0.12 * wave);
	// The mesh goes from -1 to 1; 2 px of margin for the shifted core.
	offset = VERTEX * (ember_radius + 2.0);
	VERTEX = offset + vec2(wave * 2.0, -10.0 * (1.0 - left));
}

void fragment() {
	float away = length(offset);
	float halo = step(away, ember_radius) * 0.22 * left;
	float body = step(away, ember_radius * 0.6) * 0.6 * left;
	float core = step(length(offset - vec2(0.0, 1.5)), ember_radius * 0.3) * 0.9 * left;
	// Halo, body and core laid one over the other (premultiplied).
	vec4 fire = vec4(outer.rgb, 1.0) * halo;
	fire = vec4(outer.rgb, 1.0) * body + fire * (1.0 - body);
	COLOR = vec4(inner.rgb, 1.0) * core + fire * (1.0 - core);
}
