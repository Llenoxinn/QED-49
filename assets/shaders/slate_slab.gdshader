shader_type spatial;
render_mode cull_back;

uniform sampler2D fine_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D coarse_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 slate : source_color = vec3(0.153, 0.200, 0.180);
uniform vec3 chalk : source_color = vec3(0.902, 0.914, 0.882);
uniform vec3 accent_color : source_color = vec3(0.0);
uniform int state_mode = 0; // 0=normal, 1=challenge_charged, 2=legal_step, 3=queued_path, 4=challenge_spent

void fragment() {
	vec2 seed = fract(NODE_POSITION_WORLD.xz * 0.37);
	float n1 = texture(fine_noise, UV * 1.6 + seed).r;
	float grit = texture(fine_noise, UV * 6.0 + seed * 2.0).r;
	float dust = texture(coarse_noise, UV * 0.6 + seed).r;

	vec3 col = slate * (0.86 + 0.28 * n1);
	// Old chalk dust left by broad eraser strokes.
	float wipe = smoothstep(0.45, 0.8, dust) * (0.5 + 0.5 * sin((UV.x * 0.8 + UV.y) * 9.0 + dust * 6.0));
	col = mix(col, chalk, wipe * 0.08);
	// Dust gathers along the worn edge.
	vec2 d2 = min(UV, 1.0 - UV);
	float edge = min(d2.x, d2.y);
	col = mix(col, chalk * 0.55, (1.0 - smoothstep(0.0, 0.05, edge)) * 0.35);

	vec2 c = abs(UV - 0.5);
	float sq = abs(max(c.x, c.y) - 0.40);
	float mark = 0.0;
	if (state_mode == 1 || state_mode == 4) {
		// Yellow chalk diamond: a Challenge cell. Spent = dashed and faint, so it differs by shape too.
		float diamond = abs(c.x + c.y - 0.44);
		float dashed = state_mode == 1 ? 1.0 : step(0.5, fract((UV.x - UV.y) * 7.0)) * 0.55;
		mark = (1.0 - smoothstep(0.012, 0.026, diamond)) * dashed;
	} else if (state_mode == 2) {
		// Dashed square: a legal next step. White chalk, so it reads without colour.
		float along = c.x > c.y ? UV.y : UV.x;
		mark = (1.0 - smoothstep(0.012, 0.026, sq)) * step(0.45, fract(along * 6.0));
	} else if (state_mode == 3) {
		// Solid square in the mover's chalk: the queued path.
		mark = 1.0 - smoothstep(0.016, 0.032, sq);
		col = mix(col, accent_color, 0.10);
	}
	mark *= 0.55 + 0.45 * smoothstep(0.15, 0.45, grit); // chalk skips on the slate grain
	col = mix(col, accent_color, mark);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	EMISSION = accent_color * mark * 0.25; // marks stay legible inside cast shadows
	ROUGHNESS = mix(0.82, 0.95, n1);
	SPECULAR = 0.25;
}
