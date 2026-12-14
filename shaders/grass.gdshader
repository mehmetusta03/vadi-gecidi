shader_type spatial;
render_mode cull_disabled;

uniform vec3 base_col : source_color = vec3(0.12, 0.22, 0.07);
uniform vec3 tip_col : source_color = vec3(0.46, 0.58, 0.22);

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float sway = sin(TIME * 1.7 + w.x * 0.35 + w.z * 0.22) * 0.12 + sin(TIME * 3.3 + w.x * 1.3) * 0.03;
	VERTEX.x += sway * UV.y;
	VERTEX.z += sway * 0.6 * UV.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = mix(base_col, tip_col, UV.y) * (0.75 + 0.5 * COLOR.r);
	ROUGHNESS = 0.85;
	BACKLIGHT = vec3(0.25, 0.3, 0.1);
}
