shader_type canvas_item;

// Ofke: kenarlardan yalayan alev, hiz cizgileri ve renk kaymasi. k: 0 kapali - 1 tam
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float k = 0.0;
uniform float flash = 0.0;

void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p * vec2(1.0, 0.8)) * 2.0;
	float beat = 0.5 + 0.5 * sin(TIME * 14.0);
	// kenarlara dogru renkler ayrilir, goruntu iceri cekilir
	vec2 off = p * (0.012 + 0.008 * beat) * r * r * k;
	vec3 c;
	c.r = texture(screen_tex, SCREEN_UV - off * 1.6).r;
	c.g = texture(screen_tex, SCREEN_UV - off * 0.6).g;
	c.b = texture(screen_tex, SCREEN_UV + off * 0.6).b;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 hot = mix(vec3(g), c, 0.75) * vec3(1.14, 0.9, 0.68);
	hot = mix(hot, hot * hot * 1.35, 0.35);
	c = mix(c, hot, k);
	// alev: kenardan iceri, yukari dogru akar
	float n = texture(noise_tex, vec2(UV.x * 1.6, UV.y * 1.1 + TIME * 0.55)).r;
	n = mix(n, texture(noise_tex, vec2(UV.x * 3.7 + 0.3, UV.y * 2.6 + TIME * 1.1)).r, 0.45);
	float edge = max(abs(p.x) * 2.0, abs(p.y) * 2.0 * mix(0.86, 1.06, step(0.0, p.y)));
	float f = smoothstep(0.0, 0.5, edge - 1.06 + n * 0.6 - (1.0 - k) * 0.6) * k;
	vec3 fire = mix(vec3(0.9, 0.12, 0.0), vec3(1.0, 0.62, 0.08), smoothstep(0.2, 0.75, f));
	fire = mix(fire, vec3(1.0, 0.95, 0.6), smoothstep(0.75, 1.0, f));
	c = mix(c, fire, f * 0.9);
	// hiz cizgileri
	float a = atan(p.y, p.x);
	float line = texture(noise_tex, vec2(a * 2.6, floor(TIME * 18.0) * 0.137)).r;
	c += vec3(1.0, 0.7, 0.35) * smoothstep(0.66, 0.8, line) * smoothstep(0.55, 1.2, r) * 0.35 * k;
	c = mix(c, vec3(1.0, 0.9, 0.7), flash);
	COLOR = vec4(c, 1.0);
}
