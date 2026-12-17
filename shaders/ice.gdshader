shader_type spatial;

// Donmus gol: derin mavi, beyaz catlaklar, parlak yuzey
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(noise_tex, wpos.xz * 0.018).r;
	float b = texture(noise_tex, wpos.xz * 0.05 + a * 0.12).r;
	float crack = 1.0 - smoothstep(0.0, 0.022, abs(b - 0.5));
	crack = max(crack, 0.6 * (1.0 - smoothstep(0.0, 0.014, abs(texture(noise_tex, wpos.xz * 0.13).r - 0.48))));
	float dust = smoothstep(0.55, 0.75, texture(noise_tex, wpos.xz * 0.028 + 0.4).r);
	vec3 c = mix(vec3(0.10, 0.27, 0.42), vec3(0.30, 0.55, 0.70), a);
	c = mix(c, vec3(0.80, 0.90, 0.97), crack * 0.7);
	c = mix(c, vec3(0.82, 0.88, 0.95), dust * 0.75);
	ALBEDO = c;
	ROUGHNESS = mix(0.07, 0.6, max(dust, crack * 0.5));
	SPECULAR = 0.7;
}
