shader_type canvas_item;
// Covers the player in hardened glass: a thick bright outline, cut glass facets on top
// of the body, glowing seams between them, and a shine that slides across

uniform vec4 glass_color : source_color = vec4(0.55, 0.68, 0.86, 1.0);
uniform vec4 edge_color : source_color = vec4(0.86, 0.95, 1.0, 1.0);
uniform vec4 seam_color : source_color = vec4(1.0, 0.54, 0.23, 1.0);

// How much of the player the glass hides. 0 = invisible glass, 1 = solid
uniform float strength : hint_range(0.0, 1.0) = 0.5;

// In pixels of the sprite sheet
uniform float outline_width : hint_range(0.0, 20.0) = 9.0;
uniform float facet_size : hint_range(10.0, 120.0) = 46.0;

// Seconds between two shines
uniform float shine_delay : hint_range(0.5, 10.0) = 2.5;

// The same as Hframes and Vframes on the sprite
uniform vec2 frames = vec2(10.0, 4.0);

// The player's own tint, like the dash and burn colors
varying vec4 tint;


void vertex() {
	tint = COLOR;
}


vec2 random_point(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5);
}


// Never reads the frame next to this one
float get_alpha(sampler2D sheet, vec2 uv, vec2 frame) {
	if (floor(uv * frames) != frame) {
		return 0.0;
	}
	return texture(sheet, uv).a;
}


void fragment() {
	vec4 body = texture(TEXTURE, UV);
	vec2 frame = floor(UV * frames);

	// Position inside the frame, so the glass doesn't jump when the animation plays
	vec2 pos = fract(UV * frames) / (TEXTURE_PIXEL_SIZE * frames);

	// The most solid pixel around this one, and the least solid
	float outside = 0.0;
	float inside = 1.0;
	for (int i = 0; i < 16; i++) {
		float angle = float(i) * TAU / 16.0;
		vec2 dir = vec2(cos(angle), sin(angle)) * TEXTURE_PIXEL_SIZE;
		outside = max(outside, get_alpha(TEXTURE, UV + dir * outline_width, frame));
		outside = max(outside, get_alpha(TEXTURE, UV + dir * outline_width * 0.5, frame));
		inside = min(inside, get_alpha(TEXTURE, UV + dir * outline_width * 0.6, frame));
	}

	// Splits the body into facets around random points
	vec2 p = pos / facet_size;
	float nearest = 9.0;
	float second = 9.0;
	vec2 facet = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = floor(p) + vec2(float(x), float(y));
			float dist = distance(p, cell + random_point(cell));
			if (dist < nearest) {
				second = nearest;
				nearest = dist;
				facet = cell;
			} else if (dist < second) {
				second = dist;
			}
		}
	}

	// Every facet catches the light differently
	float light = random_point(facet + 7.0).x;
	vec3 glass = glass_color.rgb * mix(0.45, 1.35, light);
	vec3 color = mix(body.rgb, glass, strength);

	float seam = 1.0 - smoothstep(0.03, 0.07, second - nearest);
	color = mix(color, seam_color.rgb, seam * 0.75);

	// A diagonal band of light
	float band = pos.x + pos.y - fract(TIME / shine_delay) * 1600.0 + 300.0;
	color += edge_color.rgb * (1.0 - smoothstep(12.0, 26.0, abs(band))) * 0.45;

	// Bright rim, inside and outside the body
	color = mix(color, edge_color.rgb, (1.0 - inside) * 0.8);
	vec3 rim = mix(glass_color.rgb * 0.8, edge_color.rgb, light);

	COLOR = vec4(mix(rim, color, body.a), max(body.a, outside * 0.9)) * tint;
}
