shader_type canvas_item;
// Shows the 960×540 pixel world on the HDR main screen (issue #67 test room).
// Drawn on the HDR screen, the SubViewport picture gets one sRGB -> linear step too many and comes
// out darker than the same sprite drawn directly (mode 4). This undoes that extra step.

vec3 linear_to_srgb(vec3 c) {
	vec3 low = c * 12.92;
	vec3 high = 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055;
	return mix(high, low, vec3(lessThan(c, vec3(0.0031308))));
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	COLOR = vec4(linear_to_srgb(max(texel.rgb, vec3(0.0))), texel.a);
}
