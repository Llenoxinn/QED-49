shader_type spatial;
render_mode cull_back;

uniform sampler2D icon_tex : source_color, filter_linear_mipmap;
uniform sampler2D coarse_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D fine_noise : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform vec2 seed = vec2(0.0); // fixed per decal so wear doesn't swim when a cube rolls
const float WEAR = 0.58; // higher = less worn area

void fragment() {
	vec4 t = texture(icon_tex, UV);
	float patch_v = texture(coarse_noise, UV * 0.45 + seed).r;
	float grit = texture(fine_noise, UV * 2.0 + seed).r;
	// Scuffed paint in a few broad patches; worn spots keep >=45% alpha so the glyph stays readable.
	float worn = smoothstep(WEAR, WEAR + 0.12, patch_v + (grit - 0.5) * 0.15);
	ALBEDO = tint.rgb * (0.9 + 0.1 * grit);
	ALPHA = t.a * tint.a * (1.0 - worn * 0.55) * opacity;
	ROUGHNESS = 0.92;
}
