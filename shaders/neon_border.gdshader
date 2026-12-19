shader_type canvas_item;

uniform vec2 rect_size = vec2(340.0, 340.0);
uniform float corner_radius = 26.0;
uniform float border_thickness = 2.2;
uniform vec4 primary_color : source_color = vec4(0.22, 0.74, 0.97, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.98, 0.44, 0.52, 1.0);
uniform float speed = 1.15;
uniform float glow_intensity = 0.92;

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void fragment() {
	vec2 px = (UV - 0.5) * rect_size;
	vec2 half_size = rect_size * 0.5 - vec2(1.5);
	float r = min(corner_radius, min(half_size.x, half_size.y));
	float d = sd_rounded_box(px, half_size, r);

	// Crisp border ring + soft luminous inner & outer halo
	float edge = 1.0 - smoothstep(0.0, border_thickness, abs(d));
	float soft_glow = exp(-abs(d) * 0.24) * 0.42;

	// Revolving dual-beam energy sweep around the perimeter
	float angle = atan(px.y, px.x);
	float beam1 = pow(0.5 + 0.5 * sin(angle + TIME * speed), 5.0);
	float beam2 = pow(0.5 + 0.5 * sin(angle - TIME * speed * 0.72 + 3.14159), 6.0);

	vec3 sweep_col = mix(primary_color.rgb, secondary_color.rgb, 0.5 + 0.5 * sin(angle * 2.0 + TIME * 0.8));
	vec3 hot_col = mix(sweep_col, vec3(1.0), beam1 * 0.55);

	float alpha = edge * (0.28 + beam1 * 0.72 + beam2 * 0.45) + soft_glow * (0.16 + beam1 * 0.48 + beam2 * 0.28);
	// Clip slightly outside outer glow boundary
	float outer_clip = 1.0 - smoothstep(2.0, 9.0, d);
	alpha *= outer_clip * glow_intensity;

	COLOR = vec4(hot_col, clamp(alpha, 0.0, 1.0));
}
