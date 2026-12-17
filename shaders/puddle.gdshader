shader_type spatial;
render_mode cull_disabled, shadows_disabled;

// Elektrikli birikinti: kenari duzensiz koyu su, power arttikca mavi kivilcim damarlari
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float power = 0.0;
uniform float offset = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = texture(noise_tex, UV * 0.5 + offset).r;
	float a = 1.0 - smoothstep(0.80, 0.86, length(p) + (n - 0.5) * 0.35);
	float v = texture(noise_tex, UV * 0.7 + offset + vec2(TIME * 0.35, -TIME * 0.27)).r;
	float w = texture(noise_tex, UV * 1.1 - offset + vec2(-TIME * 0.5, TIME * 0.4)).r;
	float arc = 1.0 - smoothstep(0.0, 0.035, abs(v - w));
	float rim = smoothstep(0.62, 0.8, length(p) + (n - 0.5) * 0.35);
	ALBEDO = vec3(0.03, 0.06, 0.09);
	EMISSION = vec3(0.25, 0.6, 1.0) * (0.10 + rim * 0.35 + power * (arc * 5.0 + 0.35));
	ROUGHNESS = 0.04;
	SPECULAR = 0.8;
	ALPHA = a * 0.9;
}
