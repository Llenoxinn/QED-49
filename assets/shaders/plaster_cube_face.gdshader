shader_type spatial;
render_mode cull_back, specular_disabled;

#include "res://assets/shaders/pencil_hatch.gdshaderinc"

uniform sampler2D fine_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 plaster : source_color = vec3(0.933, 0.929, 0.902);
uniform vec3 face_color : source_color = vec3(0.310, 0.384, 0.471); // pencil colour of the pattern
uniform vec3 blind_ink : source_color = vec3(0.784, 0.216, 0.165);
uniform float blind_mix : hint_range(0.0, 1.0) = 0.0;
uniform int pattern = 0; // UWPalette.FacePattern: 0 Rock stipple, 1 Paper ruled, 2 Scissors cut line, 3 Blind scribble
uniform vec2 seed = vec2(0.0); // fixed per face so marks don't swim when the cube rolls

varying vec2 hatch_uv;
varying float hatch_aa;

void fragment() {
	float n = texture(fine_noise, UV * 2.0 + seed).r;
	float grit = texture(fine_noise, UV * 7.0 + seed * 1.3).r;
	vec2 c = UV - 0.5;
	float m = 0.0;

	if (pattern == 0) {
		// Rock: stone stipple, as on a geology map.
		vec2 p = UV * 11.0;
		vec2 j = (texture(fine_noise, floor(p) * 0.137 + seed).rg - 0.5) * 0.45;
		m = 1.0 - smoothstep(0.12, 0.19, length(fract(p) - 0.5 - j));
	} else if (pattern == 1) {
		// Paper: ruled lines.
		m = smoothstep(0.42, 0.47, abs(fract(UV.y * 8.0) - 0.5));
	} else if (pattern == 2) {
		// Scissors: dashed "cut here" border.
		float sq = abs(max(abs(c.x), abs(c.y)) - 0.38);
		float along = abs(c.x) > abs(c.y) ? UV.y : UV.x;
		m = (1.0 - smoothstep(0.018, 0.03, sq)) * step(0.4, fract(along * 7.0));
	}
	float tooth = 0.6 + 0.4 * smoothstep(0.1, 0.4, grit); // pencil tooth
	m *= smoothstep(0.30, 0.34, length(c)) * tooth; // keep a clean plaster disc under the glyph

	float ln = abs(fract(dot(UV, vec2(0.5, 0.866)) * 26.0 + n * 0.6) - 0.5);
	float bm = max(smoothstep(0.16, 0.30, ln), 0.55) * tooth;

	vec3 col = plaster * (0.95 + 0.07 * n);
	vec3 revealed_col = mix(col, face_color, m * 0.85);
	vec3 scribble_col = mix(col, pattern == 3 ? face_color : blind_ink, bm * 0.85);
	float t = blind_mix * 2.35;
	float sweep = pattern == 3 ? 1.0 : (blind_mix <= 0.001 ? 0.0 : (blind_mix >= 0.999 ? 1.0 : (1.0 - smoothstep(t - 0.35, t, UV.x + UV.y))));
	ALBEDO = clamp(mix(revealed_col, scribble_col, sweep), vec3(0.0), vec3(1.0));
	ROUGHNESS = 1.0;

	hatch_uv = UV * 6.0 + seed;
	hatch_aa = length(fwidth(hatch_uv));
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * pencil_light(NORMAL, LIGHT, ATTENUATION, hatch_uv, hatch_aa);
}
