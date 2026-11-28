shader_type spatial;
render_mode cull_back;

uniform sampler2D coarse_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D fine_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 base_light : source_color = vec3(0.640, 0.632, 0.615);
uniform vec3 base_shade : source_color = vec3(0.500, 0.494, 0.480);

void fragment() {
	vec2 world_uv = UV * 8.0;
	float macro = texture(coarse_noise, world_uv * 0.28).r;
	float mid = texture(coarse_noise, world_uv * 1.1 + vec2(0.37, 0.61)).r;
	float micro = texture(fine_noise, world_uv * 5.5).r;
	float pores = texture(fine_noise, world_uv * 17.0 + vec2(0.2, 0.9)).r;

	// Poured concrete: blotchy cure marks, aggregate, and pinhole pores.
	float mottling = (macro - 0.5) * 0.07 + (mid - 0.5) * 0.05 + (micro - 0.5) * 0.07;
	float pits = smoothstep(0.74, 0.82, pores) * 0.10; // soft edge: hard step shimmers at grazing angles
	// Old water/oil stains where the coarse noise pools.
	float stain = smoothstep(0.45, 0.85, mid) * smoothstep(0.4, 0.8, macro) * 0.07;

	// Saw-cut control joints.
	float gx = abs(fract(UV.x * 5.0 + 0.15) - 0.5);
	float gy = abs(fract(UV.y * 4.0 + 0.25) - 0.5);
	float joint = smoothstep(0.488, 0.497, max(gx, gy));

	vec2 centered = (UV - vec2(0.5, 0.48)) * vec2(1.38, 1.18);
	float falloff = clamp(dot(centered, centered) * 1.15, 0.0, 1.0);
	vec3 col = mix(base_light, base_shade, smoothstep(0.04, 0.96, falloff));
	col = col * (1.0 + mottling) - vec3(pits + stain + joint * 0.18);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(0.86 + (micro - 0.5) * 0.15 - stain * 0.6, 0.0, 1.0);
	SPECULAR = 0.3;
}
