shader_type canvas_item;
render_mode unshaded;

uniform sampler2D lower : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform int motif = 0;
uniform bool reveal_below = false;
uniform vec2 wick = vec2(0.29, 0.50);
uniform vec2 gate_at = vec2(-1.0);
uniform vec2 gate_blend = vec2(0.8, 1.0);

void fragment() {
	vec2 p = UV;
	float field = p.x * 0.7 + (1.0 - p.y) * 0.3;
	float spread = 0.19;
	vec3 tint = vec3(0.71, 0.72, 0.64);
	float pigment = 0.025;
	if (motif == 1) {
		// A little lift along the fore-edge as the ledger opens or closes.
		field = (reveal_below ? p.x : 1.0 - p.x) * 0.75 + p.y * 0.25;
		spread = 0.31;
		pigment = 0.035;
	} else if (motif == 2) {
		// The light travels from the painted wick in slightly rippled bands.
		vec2 scale = vec2(1.28, 0.83);
		vec2 far_corner = max(wick, vec2(1.0) - wick);
		float distance_to_wick = length((p - wick) * scale) / length(far_corner * scale);
		float ripple = sin(p.y * 28.0 + 1.3 * sin(p.x * 9.0));
		field = clamp(distance_to_wick + 0.022 * ripple, 0.0, 1.0);
		spread = 0.51;
		tint = vec3(0.98, 0.73, 0.40);
		pigment = 0.095;
	} else if (motif == 3) {
		// An oblique ink wash crosses the battlement and settles on the report.
		float stroke = sin(18.0 * p.x + 6.0 * p.y) + 0.45 * sin(35.0 * p.y - 4.0 * p.x);
		field = clamp(0.67 * p.y + 0.33 * (1.0 - p.x) + 0.037 * stroke, 0.0, 1.0);
		spread = 0.47;
		tint = vec3(0.12, 0.24, 0.24);
		pigment = 0.13;
	} else if (motif == 4) {
		// Follow the hands at the dispatch table into the painted waterway.
		float bank = sin(p.x * 9.0 + p.y * 4.0) * 0.047;
		field = clamp((1.0 - p.x) * 0.56 + abs(p.y - 0.48 + bank) * 0.68, 0.0, 1.0);
		spread = 0.43;
		tint = vec3(0.43, 0.48, 0.39);
		pigment = 0.055;
	} else if (motif == 5 || motif == 6) {
		// The cassette window and the crease of the river map open at their
		// painted positions on Wenxi's desk.
		vec2 source = motif == 5 ? vec2(0.50, 0.34) : vec2(0.77, 0.60);
		vec2 distance = abs(p - source);
		vec2 edge = max(source, vec2(1.0) - source);
		field = motif == 5 ? length(distance * vec2(1.25, 0.86)) / length(edge * vec2(1.25, 0.86))
				: dot(distance, vec2(0.85, 0.55)) / dot(edge, vec2(0.85, 0.55));
		if (reveal_below) { field = 1.0 - field; }
		spread = 0.63;
		tint = motif == 5 ? vec3(0.42, 0.48, 0.51) : vec3(0.72, 0.61, 0.46);
		pigment = 0.035;
	}
	float front = spread * field;
	float revealed = smoothstep(front, front + 1.0 - spread, amount);
	if (motif == 3 && gate_at.x >= 0.0) {
		vec2 gate_distance = (p - gate_at) * vec2(1280.0 / 35.0, 720.0 / 37.0);
		float near_door = 1.0 - smoothstep(0.27, 0.95, length(gate_distance));
		float last = smoothstep(gate_blend.x, gate_blend.y, amount);
		revealed = mix(revealed, min(revealed, last), near_door);
	}
	float wet_edge = 4.0 * revealed * (1.0 - revealed);
	vec3 old_color = textureLod(lower, SCREEN_UV, 0.0).rgb;
	vec3 brushed = mix(old_color, tint, pigment * wet_edge);
	COLOR = vec4(brushed, reveal_below ? revealed : 1.0 - revealed);
}
