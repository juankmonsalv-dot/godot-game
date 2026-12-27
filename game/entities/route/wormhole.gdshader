shader_type canvas_item;
render_mode unshaded;
// Wormhole after a boss (WormholePortal): a sphere that bends the space around it and shows the
// next stage's backdrop turning inside. Distances are in radii: r = 1 is the rim.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
// The next stage's scenery (BackdropPreview), PREVIEW_SIZE pixels.
uniform sampler2D beyond : source_color, repeat_disable, filter_nearest;
uniform vec2 beyond_size = vec2(960.0, 540.0);
// Point of the picture (UV) in the middle of the sphere.
uniform vec2 focus = vec2(0.5);
// The picture is already as it must look on the HDR screen (see view.gdshader).
uniform bool painted = true;
uniform vec3 rim_color = vec3(0.45, 0.8, 1.0);
// Half-size of the quad, in radii.
uniform float extent = 2.4;
// One radius in screen UV.
uniform vec2 screen_radius = vec2(0.2, 0.3);
// Size of one picture pixel, in radii.
uniform float texel = 0.01;
uniform float clock = 0.0;
// 0 = sphere in the arena; 1 = it swallowed the screen: the new backdrop, undistorted.
uniform float expand : hint_range(0.0, 1.0) = 0.0;

vec3 linear_to_srgb(vec3 c) {
	vec3 low = c * 12.92;
	vec3 high = 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055;
	return mix(high, low, vec3(lessThan(c, vec3(0.0031308))));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * extent;
	p = (floor(p / texel) + 0.5) * texel;
	float r = max(length(p), 0.001);
	vec2 dir = p / r;
	if (r < 1.0) {
		float s = asin(r) / 1.5708;
		float turn = atan(p.y, p.x) + clock * 0.35 + (1.0 - s) * 0.8;
		vec2 ball = focus + vec2(cos(turn), sin(turn)) * s * 255.0 / beyond_size;
		vec2 at = mix(ball, SCREEN_UV, smoothstep(0.15, 1.0, expand));
		vec3 rgb = max(texture(beyond, at).rgb, vec3(0.0));
		if (!painted) rgb = linear_to_srgb(rgb);
		float edge = floor(max(0.0, s - 0.8) * 5.0 * 5.0) / 5.0;
		COLOR = vec4(rgb + rim_color * edge * 0.8 * (1.0 - expand), COLOR.a);
	} else {
		// Space bends towards the rim; no bending left at the edge of the quad.
		float bend = 0.85 / r * smoothstep(extent, 1.1, r);
		vec2 center = SCREEN_UV - (UV - 0.5) * 2.0 * extent * screen_radius;
		vec2 at = bend > 0.02 ? center + dir * (r - bend) * screen_radius : SCREEN_UV;
		float glow = clamp(1.0 - (r - 1.0) / 0.45, 0.0, 1.0);
		glow = floor(glow * glow * 6.0) / 6.0;
		COLOR = vec4(texture(screen, at).rgb + rim_color * glow * 0.6, COLOR.a);
	}
}
