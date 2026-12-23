shader_type canvas_item;

// Low fog. The noise is read using world positions, so the player walks
// through the fog instead of dragging the same picture along.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 fog_color : source_color = vec4(0.93, 0.98, 0.97, 0.95);
uniform float noise_size = 420.0; // Bigger = larger, softer clouds
uniform float drift_speed = 22.0; // Pixels per second
// 0 = invisible, 1 = full. Changed by foot_fog.gd
uniform float strength : hint_range(0.0, 1.0) = 1.0;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	// Two layers moving in opposite directions make the fog look like it swirls
	vec2 squash = vec2(1.0, 2.2);
	vec2 drift = vec2(TIME * drift_speed, 0.0);
	float a = texture(noise, (world_pos * squash + drift) / noise_size).r;
	float b = texture(noise, (world_pos * squash - drift * 0.6) / (noise_size * 0.6) + 0.37).r;
	float cloud = smoothstep(0.3, 0.65, a * 0.6 + b * 0.4);

	// Fade out toward the left/right ends, the top and the very bottom
	float sides = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
	float top = smoothstep(0.0, 0.6, UV.y);
	float bottom = smoothstep(1.0, 0.85, UV.y);

	// The mix keeps a thin layer of fog in the gaps between clouds
	COLOR = vec4(fog_color.rgb, fog_color.a * mix(0.35, 1.0, cloud) * sides * top * bottom * strength);
}
