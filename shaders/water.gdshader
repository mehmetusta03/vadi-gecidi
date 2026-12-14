shader_type spatial;
render_mode cull_disabled;

uniform vec3 deep : source_color = vec3(0.04, 0.16, 0.22);
uniform vec3 shallow : source_color = vec3(0.16, 0.38, 0.42);
uniform sampler2D nmap : hint_normal, filter_linear_mipmap, repeat_enable;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(TIME * 1.4 + wpos.x * 0.25) * 0.04;
}

void fragment() {
	vec3 n1 = texture(nmap, wpos.xz * 0.07 + vec2(TIME * 0.02, TIME * 0.06)).rgb;
	vec3 n2 = texture(nmap, wpos.xz * 0.13 - vec2(TIME * 0.05, -TIME * 0.02)).rgb;
	NORMAL_MAP = mix(n1, n2, 0.5);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep, shallow, fres);
	ALPHA = 0.85;
	ROUGHNESS = 0.04;
	METALLIC = 0.1;
	SPECULAR = 0.7;
}
