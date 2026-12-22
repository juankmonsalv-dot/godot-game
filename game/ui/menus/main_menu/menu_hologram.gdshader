shader_type canvas_item;
// Turns a menu sprite into a projection of the holo table: one tint, scan lines and a slip of
// a few pixels now and then.

uniform vec4 tint : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform float focus = 0.0;

void fragment() {
	float rows = 1.0 / TEXTURE_PIXEL_SIZE.y;
	float row = floor(UV.y * rows);
	float slip = step(0.985, fract(sin(floor(TIME * 9.0) * 12.9 + floor(row / 7.0) * 4.1) * 437.5));
	vec4 texel = texture(TEXTURE, UV + vec2(slip * 3.0 * TEXTURE_PIXEL_SIZE.x, 0.0));
	float light = pow(dot(texel.rgb, vec3(0.3, 0.55, 0.15)), 0.62);
	float line = mod(row + floor(TIME * 8.0), 3.0) < 1.0 ? 0.62 : 1.0;
	float sweep = smoothstep(0.93, 1.0, 1.0 - abs(fract(TIME * 0.22) * 1.4 - 0.2 - UV.y));
	vec3 color = mix(tint.rgb * 0.16, mix(tint.rgb, vec3(1.0), light * 0.45), light);
	color = color * line * (1.3 + 0.45 * focus) + tint.rgb * sweep * 0.5;
	COLOR = vec4(color, texel.a * COLOR.a * (0.9 + 0.1 * focus));
}
