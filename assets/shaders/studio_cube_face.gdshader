shader_type spatial;
render_mode cull_back;

uniform sampler2D coarse_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D fine_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 face_color : source_color = vec3(0.435, 0.749, 0.165);
uniform vec2 seed = vec2(0.0); // fixed per face so wear doesn't swim when the cube rolls

void fragment() {
	float n = texture(fine_noise, UV * 2.3 + seed).r;
	float n2 = texture(coarse_noise, UV * 0.8 + seed + vec2(0.4, 0.1)).r;
	float n3 = texture(fine_noise, UV * 7.0 + seed * 2.0).r;

	// Enamel paint, slightly sun-faded and uneven.
	float luma = dot(face_color, vec3(0.299, 0.587, 0.114));
	vec3 paint = mix(face_color, vec3(luma), 0.28) * (0.66 + 0.26 * n + (n3 - 0.5) * 0.10);

	// Irregular chips along the edges expose the dark steel body.
	vec2 d = abs(UV - vec2(0.5));
	float e = max(d.x, d.y) + (n2 - 0.5) * 0.10 + (n3 - 0.5) * 0.02;
	float chip = step(0.445, e);
	vec3 steel = vec3(0.10, 0.105, 0.11) * (0.8 + 0.4 * n2);
	vec3 col = mix(paint, steel, chip);

	// Dust settling into the lower half of each face.
	col = mix(col, vec3(0.58, 0.55, 0.50), smoothstep(0.55, 0.85, n) * 0.14 * UV.y);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = mix(mix(0.42, 0.72, n), 0.38, chip);
	METALLIC = chip * 0.7;
}
