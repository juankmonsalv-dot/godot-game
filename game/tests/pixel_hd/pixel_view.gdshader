shader_type canvas_item;
// Shows the 960×540 pixel world on the HDR main screen (issue #67 test room).
// Both screens work in linear colour for the glow; this undoes the extra sRGB -> linear step
// that happens when the SubViewport picture is drawn again, so sprites keep their real colours.

vec3 linear_to_srgb(vec3 c) {
	vec3 low = c * 12.92;
	vec3 high = 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055;
	return mix(high, low, vec3(lessThan(c, vec3(0.0031308))));
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	COLOR = vec4(linear_to_srgb(max(texel.rgb, vec3(0.0))), texel.a);
}
