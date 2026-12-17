shader_type spatial;

// Terk edilmis bina: pencere izgarasi koordinattan cizilir, tek tuk isik yanar, zemin kat kepenkli dukkan
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 lp;
varying vec3 ln;

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = (VERTEX + 0.5) * s;
	ln = NORMAL;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float seed = floor(COLOR.r * 97.0);
	float far_b = COLOR.b;
	vec2 uv = abs(ln.x) > 0.5 ? lp.zy : lp.xy;
	uv.y -= far_b > 0.5 ? 48.0 : 8.0;
	float n = texture(noise_tex, uv * 0.04 + seed * 0.13).r;
	float n2 = texture(noise_tex, uv * vec2(0.5, 0.06) + seed * 0.3).r;
	vec3 wall = mix(vec3(0.20, 0.17, 0.16), vec3(0.17, 0.19, 0.23), COLOR.g);
	wall *= (0.55 + 0.6 * n) * (0.65 + 0.55 * n2);
	vec3 emi = vec3(0.0);
	float rough = 0.85;
	vec2 cell = vec2(2.5, 3.2);
	vec2 id = floor(uv / cell);
	vec2 f = fract(uv / cell);
	float h = hash(id + seed * 7.0);
	float aa = clamp(fwidth(uv.x) * 0.6, 0.02, 0.4);
	float win = smoothstep(0.2, 0.2 + aa, f.x) * (1.0 - smoothstep(0.8 - aa, 0.8, f.x)) * smoothstep(0.28, 0.28 + aa, f.y) * (1.0 - smoothstep(0.82 - aa, 0.82, f.y));
	if (uv.y > 3.8) {
		vec3 glass = vec3(0.02, 0.03, 0.045);
		wall = mix(wall, glass, win);
		rough = mix(rough, h > 0.4 ? 0.15 : 0.9, win);
		float on = step(0.89, h);
		vec3 lc = h > 0.965 ? vec3(0.35, 0.65, 1.0) : vec3(1.0, 0.66, 0.3);
		float flick = h > 0.985 ? step(0.3, fract(sin(floor(TIME * 9.0) + seed) * 91.7)) : 1.0;
		emi = lc * on * win * flick * (0.5 + 0.5 * f.y) * 0.85;
		// kat silmesi
		wall *= 1.0 - 0.35 * step(0.95, f.y);
	} else if (uv.y > 0.0) {
		vec2 sid = floor(vec2(uv.x / 4.2, 0.0));
		float sh = hash(sid + seed * 3.0);
		float sx = fract(uv.x / 4.2);
		float open = step(0.08, sx) * step(sx, 0.92) * step(uv.y, 3.0);
		float slat = 0.75 + 0.25 * step(0.5, fract(uv.y * 5.0));
		vec3 shut = mix(vec3(0.16, 0.18, 0.19), vec3(0.22, 0.10, 0.07), step(0.6, sh)) * slat * (0.6 + 0.7 * n);
		wall = mix(wall, sh < 0.25 ? vec3(0.015, 0.02, 0.025) : shut, open);
		rough = mix(rough, sh < 0.25 ? 0.12 : 0.5, open);
	}
	if (ln.y > 0.5) {
		wall = vec3(0.05);
		emi = vec3(0.0);
		rough = 0.9;
	}
	ALBEDO = wall;
	EMISSION = emi;
	ROUGHNESS = rough;
}
