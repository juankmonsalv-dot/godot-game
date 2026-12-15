shader_type canvas_item;
// Neon floor grid that ripples where things explode. Drawn on one rectangle
// (NeonGrid); the ripples come from up to 16 shockwaves in `ripples`
// (xy = center in local px, z = age in s, w = strength).

uniform vec4 grid_color : source_color = vec4(0.15, 0.45, 1.0, 0.26);
uniform vec4 crest_color : source_color = vec4(0.2, 0.9, 1.0, 1.0);
uniform float step_size = 80.0;
uniform vec4 area = vec4(-1200.0, -1200.0, 2400.0, 2400.0);
uniform float border_width = 4.0;
uniform float line_width = 1.6;
uniform float glow_energy = 1.8;
uniform vec4 ripples[16];
uniform int ripple_count = 0;
uniform float wave_speed = 520.0;
uniform float wave_length = 70.0;
uniform float ripple_life = 0.9;
uniform float lines_visible = 1.0;  // 0 = border only (pixel art floor: no grid)

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 p = local_pos;
	float crest = 0.0;
	for (int i = 0; i < ripple_count; i++) {
		vec4 r = ripples[i];
		vec2 d = p - r.xy;
		float dist = length(d);
		float front = r.z * wave_speed;
		float x = (dist - front) / wave_length;
		float fade = 1.0 - clamp(r.z / ripple_life, 0.0, 1.0);
		float envelope = exp(-x * x * 2.0) * fade * fade * r.w;
		if (dist > 0.001) {
			p += d / dist * sin(x * 3.14159) * envelope * 18.0;
		}
		crest += envelope;
	}
	vec2 cell = abs(fract(p / step_size + 0.5) - 0.5) * step_size;
	vec2 aa = fwidth(p) * 0.75 + 0.0001;
	vec2 lines = 1.0 - smoothstep(vec2(line_width) - aa, vec2(line_width) + aa, cell);
	float line = max(lines.x, lines.y);
	// Brighter dots where lines cross.
	float node = lines.x * lines.y;
	crest = clamp(crest, 0.0, 1.0);
	vec3 color = mix(grid_color.rgb, crest_color.rgb * glow_energy, crest);
	float alpha = (line * mix(grid_color.a, 0.9, crest) + node * 0.35) * lines_visible;
	color *= 1.0 + node;
	// Arena border: bright line along the rectangle's edge (not rippled).
	vec2 to_edge = min(local_pos - area.xy, area.xy + area.zw - local_pos);
	float edge = min(to_edge.x, to_edge.y);
	float border = 1.0 - smoothstep(border_width - 1.0, border_width + 1.0, edge);
	color = mix(color, crest_color.rgb * glow_energy, border);
	alpha = max(alpha, border);
	COLOR = vec4(color, clamp(alpha, 0.0, 1.0));
}
