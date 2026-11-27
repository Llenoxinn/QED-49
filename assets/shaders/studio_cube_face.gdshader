shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D fine_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 face_color : source_color = vec3(0.435, 0.749, 0.165);
uniform float light_mul = 1.0;

void fragment() {
	float grain = (texture(fine_noise, UV * 2.8).r - 0.5) * 0.032;
	// Subtle edge ambient-occlusion + center studio specular cushion
	vec2 d = abs(UV - vec2(0.5));
	float edge_dist = max(d.x, d.y);
	float edge_ao = 1.0 - smoothstep(0.36, 0.50, edge_dist) * 0.16;
	float top_grad = 1.0 + (0.5 - UV.y) * 0.06;

	// Subtle inner highlight hairline inside the dark cube seam
	float rim = smoothstep(0.455, 0.485, edge_dist) * (1.0 - smoothstep(0.485, 0.50, edge_dist));
	vec3 col = (face_color * light_mul * edge_ao * top_grad) + vec3(grain) + vec3(rim * 0.08);
	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
}
