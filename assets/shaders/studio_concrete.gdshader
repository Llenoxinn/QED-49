shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D coarse_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D fine_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 base_light : source_color = vec3(0.914, 0.922, 0.937);
uniform vec3 base_shade : source_color = vec3(0.765, 0.784, 0.816);

void fragment() {
	vec2 world_uv = UV * 8.0;
	float macro = texture(coarse_noise, world_uv * 0.28).r;
	float mid = texture(coarse_noise, world_uv * 1.1 + vec2(0.37, 0.61)).r;
	float micro = texture(fine_noise, world_uv * 5.5).r;

	// Architectural cast-concrete plaster mottling & fine mineral aggregate
	float plaster = (macro - 0.5) * 0.072 + (mid - 0.5) * 0.040 + (micro - 0.5) * 0.032;

	// Subtle architectural concrete expansion joints
	float gx = abs(fract(UV.x * 5.0 + 0.15) - 0.5);
	float gy = abs(fract(UV.y * 4.0 + 0.25) - 0.5);
	float joint = (1.0 - smoothstep(0.495, 0.50, max(gx, gy)));
	float seam_dark = (1.0 - joint) * 0.032;

	// Studio overhead softbox pool + gentle corner vignette
	vec2 centered = (UV - vec2(0.5, 0.48)) * vec2(1.38, 1.18);
	float falloff = clamp(dot(centered, centered) * 1.15, 0.0, 1.0);
	vec3 col = mix(base_light, base_shade, smoothstep(0.04, 0.96, falloff));
	col += vec3(plaster) - vec3(seam_dark);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
}
