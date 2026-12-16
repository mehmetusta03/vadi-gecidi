shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Vadiyi yutan toz duvari: ust kenari kabaran, kendi icinde donen bulut katmani
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 dark : source_color = vec3(0.10, 0.06, 0.08);
uniform vec3 lit : source_color = vec3(0.42, 0.31, 0.25);
uniform float offset = 0.0;
uniform float flash = 0.0;
uniform float density = 1.0;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xy * 0.011 + vec2(offset, offset * 0.37);
	float a = texture(noise_tex, p + vec2(TIME * 0.018, TIME * 0.03)).r;
	float b = texture(noise_tex, p * 2.6 + vec2(-TIME * 0.05, TIME * 0.06) + a * 0.15).r;
	float c = texture(noise_tex, p * 7.0 + vec2(TIME * 0.12, TIME * 0.05)).r;
	float n = a * 0.55 + b * 0.32 + c * 0.13;
	float edge = smoothstep(0.02, 0.34, UV.y - (1.0 - n) * 0.34);
	vec3 col = mix(dark, lit, smoothstep(0.3, 0.72, n) * (1.0 - UV.y * 0.45));
	ALBEDO = col + vec3(0.75, 0.7, 1.0) * flash * smoothstep(0.35, 0.8, a);
	ALPHA = clamp(edge * (0.72 + 0.5 * n) * density, 0.0, 1.0);
}
