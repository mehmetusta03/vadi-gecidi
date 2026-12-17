shader_type spatial;

// Islak gece caddesi: asfalt, serit cizgileri, kaldirim, su birikintileri
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float d = abs(UV.x);        // yol ortasina uzaklik
	float z = UV.y;
	float curb = UV2.x - 5.0;   // kaldirim baslangici
	float tun = COLOR.g;
	float roof = COLOR.b;
	float n1 = texture(noise_tex, wpos.xz * 0.03).r;
	float n2 = texture(noise_tex, wpos.xz * 0.3).r;
	float n3 = texture(noise_tex, wpos.xz * 1.9).r;
	vec3 c = vec3(0.085, 0.09, 0.105) * (0.7 + 0.5 * n2) * (0.8 + 0.4 * n3);
	float wear = smoothstep(0.32, 0.6, n2);
	float dash = step(0.45, fract(z / 7.0)) * (1.0 - smoothstep(0.09, 0.13, d));
	float side_l = 1.0 - smoothstep(0.07, 0.11, abs(d - curb + 0.7));
	c = mix(c, vec3(0.62, 0.6, 0.5), max(dash, side_l) * wear * (1.0 - roof) * (1.0 - tun));
	// tunelde iki ray
	float rail = (1.0 - smoothstep(0.05, 0.09, abs(abs(UV.x - 4.95) - 0.75))) * step(0.9, tun);
	c = mix(c, vec3(0.5), rail);
	float walk = smoothstep(curb - 0.05, curb + 0.05, d) * (1.0 - tun) * (1.0 - roof);
	vec2 tile = abs(fract(wpos.xz / 1.5) - 0.5);
	float joint = smoothstep(0.47, 0.49, max(tile.x, tile.y));
	c = mix(c, vec3(0.21, 0.215, 0.23) * (0.7 + 0.5 * n2) * (1.0 - joint * 0.5), walk);
	c = mix(c, vec3(0.2, 0.2, 0.21) * (0.7 + 0.5 * n2), roof);
	// cokugun dik kenarlari: toprak ve kirik beton
	float cliff = smoothstep(0.2, 0.4, 1.0 - wnorm.y);
	c = mix(c, vec3(0.17, 0.14, 0.12) * (0.6 + 0.8 * n2), cliff);
	float wet = smoothstep(0.52, 0.6, n1 * 0.7 + n2 * 0.3) * (1.0 - cliff) * (1.0 - tun * 0.7);
	ALBEDO = c * mix(1.0, 0.45, wet);
	ROUGHNESS = mix(mix(0.45, 0.8, cliff), 0.04, wet);
	SPECULAR = mix(0.5, 0.8, wet);
}
