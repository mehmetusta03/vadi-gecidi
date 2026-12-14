shader_type spatial;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 grass_a : source_color = vec3(0.20, 0.34, 0.12);
uniform vec3 grass_b : source_color = vec3(0.34, 0.45, 0.17);
uniform vec3 dirt : source_color = vec3(0.42, 0.33, 0.22);
uniform vec3 rock : source_color = vec3(0.40, 0.38, 0.36);

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n1 = texture(noise_tex, wpos.xz * 0.02).r;
	float n2 = texture(noise_tex, wpos.xz * 0.35).r;
	float n3 = texture(noise_tex, wpos.xz * 1.7).r;
	vec3 g = mix(grass_a, grass_b, smoothstep(0.3, 0.7, n1)) * (0.8 + 0.35 * n2) * (0.9 + 0.2 * n3);
	vec3 d = dirt * (0.75 + 0.35 * n2) * (0.85 + 0.3 * n3);
	float path = COLOR.r + (n2 - 0.5) * 0.35;
	vec3 c = mix(g, d, smoothstep(0.35, 0.65, path));
	float slope = 1.0 - wnorm.y;
	float rn = texture(noise_tex, vec2(wpos.x + wpos.z, wpos.y) * 0.12).r;
	vec3 r = rock * (0.65 + 0.5 * rn) * (0.85 + 0.3 * n3);
	float rk = smoothstep(0.28, 0.42, slope + (n1 - 0.5) * 0.2);
	c = mix(c, r, rk);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.85, rk);
}
