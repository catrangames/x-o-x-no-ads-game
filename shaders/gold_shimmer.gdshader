shader_type canvas_item;

uniform vec4 sheen_color : source_color = vec4(1.0, 0.92, 0.68, 0.45);
uniform float speed : hint_range(0.05, 2.0) = 0.28;
uniform float band_width : hint_range(0.05, 0.5) = 0.22;

void fragment() {
	float cycle = fract(TIME * speed);
	float sweep = mix(-0.45, 2.8, cycle);
	float diag = UV.x * 0.85 + UV.y * 0.30;
	float dist = abs(diag - sweep);
	float sheen = smoothstep(band_width, 0.0, dist);
	sheen = sheen * sheen;

	// Subtle top glass rim highlight
	float top_rim = smoothstep(0.18, 0.0, UV.y) * 0.14;
	float alpha = clamp(sheen * sheen_color.a + top_rim * sheen_color.a, 0.0, 1.0);
	COLOR = vec4(sheen_color.rgb, alpha);
}
