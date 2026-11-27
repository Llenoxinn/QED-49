shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D fine_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 fill_color : source_color = vec3(0.075, 0.086, 0.114);
uniform vec3 bevel_light : source_color = vec3(0.220, 0.247, 0.310);
uniform vec3 bevel_dark : source_color = vec3(0.031, 0.035, 0.051);
uniform vec3 accent_color : source_color = vec3(0.0, 0.0, 0.0);
uniform int state_mode = 0; // 0=normal, 1=challenge_charged, 2=legal_step, 3=queued_path, 4=challenge_dim

void fragment() {
	float grain = (texture(fine_noise, UV * 3.4).r - 0.5) * 0.026;
	// Subtle top-to-bottom anodized studio sheen
	float sheen = (1.0 - UV.y) * 0.024;
	vec3 col = fill_color + vec3(grain + sheen);

	// 45-degree machined outer bevel around the slab perimeter
	float bw = 0.048;
	bool in_bevel = (UV.x < bw || UV.x > 1.0 - bw || UV.y < bw || UV.y > 1.0 - bw);
	if (in_bevel) {
		// Top & Left catch key light; Bottom & Right fall into shadow
		float lit = ((1.0 - UV.y) + (1.0 - UV.x)) * 0.5;
		col = mix(bevel_dark, bevel_light, smoothstep(0.25, 0.75, lit));
	}

	// Precision inset broadcast graphics (replaces cartoon solid borders)
	float inset = 0.072;
	float stroke = 0.022;
	bool on_frame = (
		(UV.x >= inset && UV.x <= 1.0 - inset && UV.y >= inset && UV.y <= 1.0 - inset)
		&& (UV.x < inset + stroke || UV.x > 1.0 - inset - stroke || UV.y < inset + stroke || UV.y > 1.0 - inset - stroke)
	);

	if (state_mode == 1 && on_frame) {
		// Brushed champagne-gold hairline frame for charged Challenge Cells
		col = mix(col, accent_color, 0.78);
	} else if (state_mode == 4 && on_frame) {
		col = mix(col, accent_color, 0.32);
	} else if (state_mode == 2) {
		// Legal step: subtle emerald tint + crisp 4-corner broadcast reticle brackets
		col = mix(col, vec3(0.06, 0.16, 0.13), 0.55);
		bool corner_zone = (UV.x < 0.24 || UV.x > 0.76) && (UV.y < 0.24 || UV.y > 0.76);
		if (on_frame && corner_zone) {
			col = accent_color;
		}
	} else if (state_mode == 3) {
		// Queued path: subtle deep wine tint + crisp crimson frame
		col = mix(col, vec3(0.18, 0.07, 0.11), 0.65);
		if (on_frame) {
			col = accent_color;
		}
	}

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
}
