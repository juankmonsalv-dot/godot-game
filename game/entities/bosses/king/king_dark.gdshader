shader_type canvas_item;
// Dark over the arena with round holes of light (xy = global position, z = radius).
uniform vec3 lights[8];
uniform int light_count = 0;
uniform float darkness = 0.9;
varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float shown = 0.0;
	for (int i = 0; i < light_count; i++) {
		// Steps of light, like the rest of the pixel art.
		float share = 1.0 - smoothstep(0.72, 1.0, distance(place, lights[i].xy) / lights[i].z);
		shown = max(shown, floor(share * 5.0 + 0.5) / 5.0);
	}
	COLOR = vec4(0.0, 0.0, 0.012, darkness * (1.0 - shown));
}
