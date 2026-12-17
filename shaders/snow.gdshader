shader_type spatial;

// Karli arazi: yumusak kar, ezilmis patika, dik yamaclarda kaya, gunese gore pariltili taneler
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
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
	vec3 snow = mix(vec3(0.60, 0.70, 0.86), vec3(0.86, 0.90, 0.96), smoothstep(0.3, 0.7, n1 * 0.6 + n2 * 0.4));
	vec3 trod = mix(vec3(0.46, 0.50, 0.58), vec3(0.62, 0.66, 0.74), n2) * (0.85 + 0.25 * n3);
	vec3 c = mix(snow, trod, smoothstep(0.35, 0.7, COLOR.r + (n2 - 0.5) * 0.4));
	float slope = 1.0 - wnorm.y;
	float rn = texture(noise_tex, vec2(wpos.x + wpos.z, wpos.y) * 0.12).r;
	float rk = smoothstep(0.34, 0.5, slope + (n1 - 0.5) * 0.25);
	c = mix(c, vec3(0.27, 0.29, 0.34) * (0.6 + 0.7 * rn), rk);
	ALBEDO = c;
	float spark = step(0.83, texture(noise_tex, wpos.xz * 5.3).r) * step(0.6, texture(noise_tex, wpos.xz * 3.1 + VIEW.xy * 0.4).r);
	EMISSION = vec3(0.5, 0.65, 0.9) * spark * 0.5 * (1.0 - rk);
	ROUGHNESS = mix(0.75, 0.9, rk);
}
