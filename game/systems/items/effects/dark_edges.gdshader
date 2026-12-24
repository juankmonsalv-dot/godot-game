shader_type canvas_item;
render_mode unshaded;
// Darkness that grows toward the edges of the rectangle, with a lit circle.

uniform vec2 area_size = vec2(1600.0, 900.0);
uniform vec2 light_at = vec2(0.0);
uniform float light_radius = 130.0;
uniform float depth = 340.0;
uniform float darkness : hint_range(0.0, 1.0) = 0.93;

void fragment() {
	// Blocks of 4 px, like the rest of the pixel art.
	vec2 at = floor(UV * area_size / 4.0) * 4.0;
	vec2 border = min(at, area_size - at);
	float edge = 1.0 - smoothstep(depth * 0.45, depth, min(border.x, border.y));
	float light = 1.0 - smoothstep(light_radius * 0.55, light_radius, distance(at, light_at));
	COLOR = vec4(0.01, 0.01, 0.03, darkness * edge * (1.0 - light));
}
