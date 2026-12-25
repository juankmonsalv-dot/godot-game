shader_type canvas_item;
render_mode blend_disabled;  // covers the whole screen: nothing behind it to mix with
// Shows the half-resolution backdrop (PixelBackdrop) on the HDR main screen.
// Drawn on the HDR screen, the SubViewport picture gets one sRGB -> linear step too many and comes
// out darker than the same sprite drawn directly (mode 4). This undoes that extra step.

vec3 linear_to_srgb(vec3 c) {
	vec3 low = c * 12.92;
	vec3 high = 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055;
	return mix(high, low, vec3(lessThan(c, vec3(0.0031308))));
}

// Calm zone around the ship (issue #121): the backdrop gets darker and greyer near `focus`
// (screen UV) and is untouched far from it, so ships and bullets stand out where the action is.
uniform vec2 focus = vec2(0.5, 0.5);
uniform float aspect = 1.7778;
// Painted scenes: the picture is already as it must look, so it skips the extra step.
uniform bool painted = false;
uniform float dim : hint_range(0.0, 1.0) = 0.0;
uniform float desaturate : hint_range(0.0, 1.0) = 0.0;
// Radius of the calm zone in screen heights: full effect inside `inner`, none past `outer`.
uniform float inner = 0.05;
uniform float outer = 0.6;

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	vec3 rgb = max(texel.rgb, vec3(0.0));
	if (!painted) rgb = linear_to_srgb(rgb);
	float d = length((UV - focus) * vec2(aspect, 1.0));
	float calm = 1.0 - smoothstep(inner, outer, d);
	float grey = dot(rgb, vec3(0.299, 0.587, 0.114));
	rgb = mix(rgb, vec3(grey), desaturate * calm);
	COLOR = vec4(rgb * (1.0 - dim * calm), texel.a);
}
