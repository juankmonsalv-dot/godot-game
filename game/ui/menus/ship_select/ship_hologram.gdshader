shader_type canvas_item;
// A ship projected by the holo table: one tint, scan lines on the screen and a slip of a few
// pixels now and then. The vertex colour's red is how lit the slice is.

uniform vec4 tint : source_color = vec4(0.4, 0.9, 1.0, 1.0);
/// 0-1: how much of the ship the beam has drawn already.
uniform float reveal = 1.0;

varying vec4 slice;

void vertex() {
	slice = COLOR;
}

void fragment() {
	float row = floor(FRAGCOORD.y / 2.0);
	float slip = step(0.985, fract(sin(floor(TIME * 9.0) * 12.9 + floor(row / 6.0) * 4.1) * 437.5));
	slip += (1.0 - reveal) * (fract(sin(row * 91.7 + floor(TIME * 30.0)) * 437.5) - 0.5) * 8.0;
	vec4 texel = texture(TEXTURE, UV + vec2(slip * 2.0 * TEXTURE_PIXEL_SIZE.x, 0.0));
	float light = pow(max(0.0, dot(texel.rgb, vec3(0.3, 0.55, 0.15))), 0.6);
	float line = mod(row + floor(TIME * 10.0), 4.0) < 1.0 ? 0.6 : 1.0;
	vec3 color = mix(tint.rgb * 0.14, mix(tint.rgb, vec3(1.0), light * 0.5), light);
	COLOR = vec4(color * slice.r * line * 1.4, texel.a * slice.a * smoothstep(0.0, 0.7, reveal));
}
