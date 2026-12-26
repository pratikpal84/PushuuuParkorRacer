shader_type spatial;
// Metallic flake car paint with a glossy clear-coat look (emulated, works on every renderer)
uniform vec4 base_color : source_color = vec4(0.9, 0.1, 0.2, 1.0);
uniform float flake_scale = 70.0;
varying vec3 lpos;
float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
void vertex() { lpos = VERTEX; }
void fragment() {
	vec3 q = floor(lpos * flake_scale);
	float flake = step(0.9, hash(q));
	float sparkle = flake * (0.5 + 0.5 * sin(TIME * 2.0 + hash(q + 3.0) * 6.28));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = base_color.rgb * 0.8 + flake * vec3(1.0, 0.95, 0.8) * 0.35;
	METALLIC = 0.7 + flake * 0.3;
	ROUGHNESS = mix(0.22, 0.06, flake);
	SPECULAR = 0.9;
	EMISSION = base_color.rgb * fres * 0.3 + vec3(1.0, 0.9, 0.7) * sparkle * 0.25;
}
