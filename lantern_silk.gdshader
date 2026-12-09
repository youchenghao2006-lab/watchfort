shader_type canvas_item;
uniform float beat;

void fragment() {
	vec2 uv = UV;
	float above_hands = 1.0 - smoothstep(0.50, 0.88, uv.y);
	uv.y += above_hands * 0.010 * sin(beat * 1.9 - uv.x * 15.0);
	uv.x += 0.002 * above_hands * sin(beat * 1.4 + uv.y * 6.0);
	vec4 ink = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));
	float silk = smoothstep(0.19, 0.46, ink.r - ink.b);
	ink.rgb *= 1.0 + silk * (0.075 * sin(beat * 3.0 + uv.x * 11.0));
	ink.a *= smoothstep(0.0, 0.09, UV.x) * (1.0 - smoothstep(0.91, 1.0, UV.x));
	ink.a *= smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.90, 1.0, UV.y));
	COLOR = ink;
}
