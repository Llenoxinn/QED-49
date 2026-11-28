shader_type spatial;
render_mode cull_back, specular_disabled;

#include "res://assets/shaders/pencil_hatch.gdshaderinc"

uniform sampler2D coarse_noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D fine_noise : repeat_enable, filter_linear_mipmap;
uniform vec3 paper : source_color = vec3(0.914, 0.925, 0.902);
uniform vec3 rule : source_color = vec3(0.686, 0.753, 0.827);
uniform float cell = 1.09; // board cell step: major rules land on the slab gutters

varying vec3 world_pos;
varying vec2 hatch_uv;
varying float hatch_aa;

float grid_line(vec2 p, float px) {
	vec2 g = abs(fract(p - 0.5) - 0.5) / max(fwidth(p), vec2(1e-4));
	return 1.0 - clamp(min(g.x, g.y) / px, 0.0, 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = world_pos.xz + vec2(cell * 0.5);
	float minor = grid_line(w / (cell / 5.0), 0.8);
	float major = grid_line(w / cell, 1.4);
	float fibre = (texture(fine_noise, w * 0.9).r - 0.5) * 0.03;
	// Faint eraser smears where the coarse noise pools.
	float smear = smoothstep(0.62, 0.8, texture(coarse_noise, w * 0.045).r) * 0.05;

	vec3 col = paper + vec3(fibre) - vec3(smear * 0.4);
	col = mix(col, rule, max(minor * 0.45, major * 0.8));
	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = 1.0;

	hatch_uv = w * 10.0;
	hatch_aa = length(fwidth(hatch_uv));
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * pencil_light(NORMAL, LIGHT, ATTENUATION, hatch_uv, hatch_aa);
}
