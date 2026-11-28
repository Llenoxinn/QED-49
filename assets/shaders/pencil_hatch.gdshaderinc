// Pencil cross-hatch lighting shared by paper-like materials (DESIGN.md §1).
// The including shader declares `varying vec2 hatch_uv;` (in line periods) and
// `varying float hatch_aa;` (= length(fwidth(hatch_uv))) and writes both in fragment().

float pencil_line(vec2 p, vec2 dir, float aa) {
	float d = abs(fract(dot(p, dir)) - 0.5); // 0.5 at the line centre, 0 between lines
	return smoothstep(0.5 - 0.17 - aa, 0.5 - 0.17 + aa, d);
}

// Graphite coverage 0..1 for a surface receiving `lit` (N.L x shadow) of key light.
float pencil_ink(vec2 p, float lit, float aa) {
	float ink = pencil_line(p, vec2(0.7071, 0.7071), aa) * (1.0 - smoothstep(0.40, 0.62, lit));
	ink = max(ink, pencil_line(p * 1.07, vec2(0.7071, -0.7071), aa) * (1.0 - smoothstep(0.16, 0.32, lit)));
	ink = max(ink, pencil_line(p * 0.93 + 0.5, vec2(1.0, 0.0), aa) * (1.0 - smoothstep(0.03, 0.12, lit)));
	// Lines closer than ~3 px moiré: fade them into an even graphite tone instead.
	float even = (1.0 - smoothstep(0.0, 0.62, lit)) * 0.45;
	return mix(ink, even, smoothstep(0.18, 0.40, aa));
}

// Light multiplier for light(): paper stays paper where lit; shade is drawn, not darkened.
// Use: DIFFUSE_LIGHT += LIGHT_COLOR / PI * pencil_light(NORMAL, LIGHT, ATTENUATION, hatch_uv, hatch_aa);
// Calibrated on Godot 4.6 gl_compatibility: lit paper should land at its albedo, not clip to white.
const float PENCIL_GAIN = 0.25;

float pencil_light(vec3 n, vec3 l, float attenuation, vec2 p, float aa) {
	float lit = clamp(dot(n, l), 0.0, 1.0) * attenuation;
	float tone = mix(0.80, 1.0, smoothstep(0.0, 0.7, lit));
	return PENCIL_GAIN * tone * (1.0 - pencil_ink(p, lit, aa) * 0.70);
}
