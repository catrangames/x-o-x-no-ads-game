shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.028, 0.038, 0.075, 1.0);
uniform vec4 orb_primary : source_color = vec4(0.14, 0.78, 1.0, 1.0);
uniform vec4 orb_secondary : source_color = vec4(0.98, 0.32, 0.54, 1.0);
uniform vec4 orb_violet : source_color = vec4(0.55, 0.34, 0.98, 1.0);
uniform vec4 accent_tint : source_color = vec4(0.22, 0.74, 0.97, 1.0);
uniform float accent_strength : hint_range(0.0, 1.2) = 0.45;
uniform float energy_boost : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.35;

	// Deep luxury midnight gradient
	vec2 centered = uv - vec2(0.5, 0.44);
	float radial = length(centered * vec2(1.0, 1.35));
	vec3 col = mix(base_color.rgb * 1.65, base_color.rgb * 0.65, smoothstep(0.0, 1.15, radial));

	// Flowing silky aurora ribbons
	float wave1 = sin(uv.x * 4.2 + t * 1.1 + sin(uv.y * 3.0 - t * 0.7) * 0.9);
	float ribbon1 = exp(-abs(uv.y - (0.28 + wave1 * 0.11)) * 7.5);

	float wave2 = cos(uv.x * 3.6 - t * 0.95 + cos(uv.y * 2.6 + t * 0.6) * 0.8);
	float ribbon2 = exp(-abs(uv.y - (0.72 + wave2 * 0.12)) * 7.0);

	col += mix(orb_primary.rgb, orb_violet.rgb, uv.x) * ribbon1 * (0.22 + energy_boost * 0.14);
	col += mix(orb_violet.rgb, orb_secondary.rgb, uv.x) * ribbon2 * (0.20 + energy_boost * 0.14);

	// Lush drifting volumetric light orbs
	vec2 p1 = vec2(0.18 + sin(t * 0.85) * 0.16, 0.18 + cos(t * 0.65) * 0.12);
	vec2 p2 = vec2(0.84 + cos(t * 0.78) * 0.14, 0.82 + sin(t * 0.62) * 0.12);
	vec2 p3 = vec2(0.50 + sin(t * 0.55 + 1.4) * 0.20, 0.45 + cos(t * 0.58 + 0.9) * 0.14);
	vec2 p4 = vec2(0.78 + sin(t * 0.48 + 2.4) * 0.14, 0.22 + cos(t * 0.52) * 0.10);

	float g1 = exp(-dot(uv - p1, uv - p1) * 3.6);
	float g2 = exp(-dot(uv - p2, uv - p2) * 3.4);
	float g3 = exp(-dot(uv - p3, uv - p3) * 2.6);
	float g4 = exp(-dot(uv - p4, uv - p4) * 4.2);

	col += orb_primary.rgb * g1 * 0.24;
	col += orb_secondary.rgb * g2 * 0.22;
	col += orb_violet.rgb * g4 * 0.18;
	col += accent_tint.rgb * g3 * (0.26 * accent_strength + energy_boost * 0.22);

	// Crisp luminous geometric dot matrix subtly catching aurora light
	vec2 grid_uv = fract(uv * vec2(16.0, 32.0)) - 0.5;
	float dot_mask = smoothstep(0.08, 0.015, length(grid_uv));
	float grid_lit = 0.03 + (ribbon1 + ribbon2 + g3) * 0.06;
	col += mix(vec3(0.55, 0.72, 1.0), accent_tint.rgb, 0.5) * dot_mask * grid_lit;

	// Subtle horizontal glass scan shimmer
	float scan = sin(uv.y * 140.0 + TIME * 1.4) * 0.5 + 0.5;
	col += accent_tint.rgb * scan * 0.008;

	// Cinematic vignette + micro anti-banding grain
	float vig = 1.0 - smoothstep(0.52, 1.28, radial) * 0.36;
	col *= vig;
	col += (hash21(uv * 512.0 + fract(TIME)) - 0.5) * 0.008;

	COLOR = vec4(col, 1.0);
}
