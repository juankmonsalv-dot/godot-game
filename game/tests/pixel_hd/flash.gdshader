shader_type canvas_item;
// White hit flash for pixel sprites (issue #67 test room).
// `full_screen` is on for sprites drawn straight on the HDR main screen (mode 4); they need the
// same colour fix that pixel_view.gdshader gives to the 960×540 picture.

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform bool full_screen = false;

vec3 linear_to_srgb(vec3 c) {
	vec3 low = c * 12.92;
	vec3 high = 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055;
	return mix(high, low, vec3(lessThan(c, vec3(0.0031308))));
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	vec3 rgb = full_screen ? linear_to_srgb(max(texel.rgb, vec3(0.0))) : texel.rgb;
	COLOR = vec4(mix(rgb, vec3(1.0), flash), texel.a) * COLOR;
}
