shader_type canvas_item;
render_mode unshaded;

uniform sampler2D water_mask : filter_linear, repeat_disable;
uniform float flow_time = 0.0;
uniform float house_lights = 0.4;
varying vec4 wash;

void vertex() {
	wash = COLOR;
}

// Light the openings on the four painted facades, leaving the eaves in shadow.
float lit_window(vec2 p, vec2 center, vec2 extent) {
	vec2 q = (p - center) / extent;
	q.y -= q.x * 0.10;
	float distance_to_edge = max(abs(q.x), abs(q.y));
	float pane = 1.0 - smoothstep(0.55, 1.1, distance_to_edge);
	float glow = 1.0 - smoothstep(0.8, 2.5, length(q));
	return (pane * 0.78 + glow * 0.22) * (0.93 + 0.07 * sin(flow_time * 1.4 + center.x));
}

void fragment() {
	float water = texture(water_mask, UV).r;
	vec2 p = UV * vec2(844.0, 565.0);
	float swell = sin(p.y * 0.14 + flow_time * 1.16 + sin(p.x * 0.08));
	float wavelet = sin(p.y * 0.47 - flow_time * 1.54 + p.x * 0.034);
	vec2 drag = vec2(swell * 0.91 + wavelet * 0.24, swell * 0.29);
	vec4 paint = texture(TEXTURE, UV + water * drag / vec2(844.0, 565.0));
	float light = smoothstep(0.77, 1.0, swell) * smoothstep(0.46, 1.0, wavelet);
	paint.rgb += water * light * vec3(0.040, 0.048, 0.037);
	vec4 result = paint * wash;
	if (p.x > 108.0 && p.x < 282.0 && p.y > 125.0 && p.y < 197.0) {
		float windows = lit_window(p, vec2(116.5, 133.0), vec2(1.55, 2.45));
		windows += lit_window(p, vec2(150.0, 155.2), vec2(1.35, 2.20));
		windows += lit_window(p, vec2(187.1, 187.8), vec2(1.70, 2.45));
		windows += lit_window(p, vec2(272.2, 166.5), vec2(1.35, 2.35));
		result.rgb += vec3(0.53, 0.31, 0.10) * house_lights * windows;
	}
	COLOR = result;
}
