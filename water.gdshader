shader_type spatial;
// Water: noise displacement, sine waves and expanding ripples from a splash
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 rip_c = vec2(0.0);
uniform float rip_age = 99.0;
uniform vec3 deep : source_color = vec3(0.02, 0.04, 0.16);
uniform vec3 shallow : source_color = vec3(0.2, 0.25, 0.6);
varying vec3 wp;
float wave(vec2 p) {
	return texture(noise_tex, p * 0.004 + vec2(TIME * 0.01, TIME * 0.007)).r * 2.0 - 1.0;
}
float ripple(vec2 p) {
	float d = distance(p, rip_c);
	return cos(d * 0.9 - rip_age * 9.0) * exp(-d * 0.04) * exp(-rip_age * 0.5);
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = wave(w.xz) * 1.4 + sin(w.x * 0.08 + TIME * 1.3) * 0.4 + sin(w.z * 0.11 + TIME * 1.1) * 0.3;
	h += ripple(w.xz) * 2.0;
	VERTEX.y += h;
	wp = w;
}
void fragment() {
	vec2 e = vec2(2.0, 0.0);
	vec3 n = normalize(vec3(wave(wp.xz - e.xy) - wave(wp.xz + e.xy), 0.5, wave(wp.xz - e.yx) - wave(wp.xz + e.yx)));
	vec2 dir = normalize(wp.xz - rip_c + vec2(0.001));
	n.xz += dir * ripple(wp.xz) * 0.7;
	n = normalize(n);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep, shallow, fr);
	ROUGHNESS = 0.08;
	METALLIC = 0.3;
	SPECULAR = 0.9;
	EMISSION = vec3(0.95, 0.4, 0.55) * fr * 0.6;
}
