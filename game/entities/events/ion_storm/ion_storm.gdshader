shader_type canvas_item;
// Ion storm darkness: black everywhere except a soft circle around the ship
// and short flashes where enemies just fired. Drawn as one rectangle over
// the camera view, in world coordinates.

uniform vec2 light_center;
uniform float light_radius = 260.0;
uniform float darkness : hint_range(0.0, 1.0) = 0.94;
uniform float time_now;
// xy = where a shot came from, z = when (seconds). 16 slots.
uniform vec3 shots[16];
uniform float shot_radius = 90.0;
uniform float shot_glow_time = 0.45;
uniform vec4 static_color : source_color = vec4(0.35, 0.6, 1.0, 1.0);

varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float d = distance(world_position, light_center);
	float light = 1.0 - smoothstep(light_radius * 0.55, light_radius, d);
	for (int i = 0; i < 16; i++) {
		float age = time_now - shots[i].z;
		if (age >= 0.0 && age < shot_glow_time) {
			float fade = 1.0 - age / shot_glow_time;
			float ds = distance(world_position, shots[i].xy);
			light = max(light, (1.0 - smoothstep(shot_radius * 0.3, shot_radius, ds)) * fade);
		}
	}
	// Ion static: faint flickering streaks in the dark.
	vec2 cell = floor(world_position / vec2(6.0, 3.0));
	float noise = hash(cell + floor(time_now * 24.0));
	float streak = step(0.996, noise) * 0.3;
	vec3 rgb = static_color.rgb * streak;
	COLOR = vec4(rgb, darkness * (1.0 - light));
}
