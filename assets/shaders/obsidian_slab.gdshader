shader_type spatial;
render_mode cull_back;

uniform sampler2D fine_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 fill_color : source_color = vec3(0.125, 0.128, 0.136);
uniform vec3 bevel_light : source_color = vec3(0.300, 0.305, 0.315);
uniform vec3 bevel_dark : source_color = vec3(0.040, 0.042, 0.048);
uniform vec3 accent_color : source_color = vec3(0.0, 0.0, 0.0);
uniform int state_mode = 0; // 0=normal, 1=challenge_charged, 2=legal_step, 3=queued_path, 4=challenge_dim

void fragment() {
	// Per-slab offset so 49 slabs don't share one identical noise patch.
	vec2 seed = fract(NODE_POSITION_WORLD.xz * 0.37);
	float n1 = texture(fine_noise, UV * 1.3 + seed).r;
	float n2 = texture(fine_noise, UV * 4.7 + seed * 2.0 + vec2(0.31, 0.17)).r;
	float n3 = texture(fine_noise, UV * 13.0 + seed * 3.0).r;

	// Honed basalt: blotchy tone + fine mineral speckle.
	vec3 col = fill_color * (0.80 + 0.40 * n1) + vec3((n3 - 0.5) * 0.035);

	// Machined bevel band, catching the key light top-left.
	vec2 d = min(UV, 1.0 - UV);
	float edge = min(d.x, d.y);
	float bw = 0.045;
	if (edge < bw) {
		float lit = ((1.0 - UV.y) + (1.0 - UV.x)) * 0.5;
		col = mix(bevel_dark, bevel_light, smoothstep(0.25, 0.75, lit)) * (0.85 + 0.3 * n2);
	}
	// Grime packed into the edge, then chips knocked out of the arris.
	col *= mix(0.72, 1.0, smoothstep(0.0, 0.10, edge));
	float chip = step(edge, 0.015 + 0.045 * n2) * step(0.62, n3);
	col = mix(col, bevel_light * 1.35, chip * 0.85);

	// Sparse scuff scratches from cubes being dragged across.
	float s = abs(fract((UV.x * 0.62 + UV.y) * 19.0 + n1 * 4.0) - 0.5);
	float scratch = (1.0 - smoothstep(0.0, 0.025, s)) * step(0.70, n2);
	col += scratch * 0.045;

	float inset = 0.072;
	float stroke = 0.022;
	bool on_frame = (
		(UV.x >= inset && UV.x <= 1.0 - inset && UV.y >= inset && UV.y <= 1.0 - inset)
		&& (UV.x < inset + stroke || UV.x > 1.0 - inset - stroke || UV.y < inset + stroke || UV.y > 1.0 - inset - stroke)
	);

	vec3 glow = vec3(0.0);
	if (state_mode == 1 && on_frame) {
		col = mix(col, accent_color, 0.78);
		glow = accent_color * 0.25;
	} else if (state_mode == 4 && on_frame) {
		col = mix(col, accent_color, 0.32);
	} else if (state_mode == 2) {
		col = mix(col, vec3(0.06, 0.16, 0.13), 0.55);
		glow = vec3(0.06, 0.16, 0.13) * 0.5;
		bool corner_zone = (UV.x < 0.24 || UV.x > 0.76) && (UV.y < 0.24 || UV.y > 0.76);
		if (on_frame && corner_zone) {
			col = accent_color;
			glow = accent_color * 0.45;
		}
	} else if (state_mode == 3) {
		col = mix(col, vec3(0.18, 0.07, 0.11), 0.65);
		glow = vec3(0.18, 0.07, 0.11) * 0.5;
		if (on_frame) {
			col = accent_color;
			glow = accent_color * 0.45;
		}
	}

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	// Highlight states emit a little so they stay readable in shadow.
	EMISSION = glow;
	ROUGHNESS = clamp(mix(0.50, 0.88, n2) - scratch * 0.25 + chip * 0.1, 0.0, 1.0);
	SPECULAR = 0.45;
}
