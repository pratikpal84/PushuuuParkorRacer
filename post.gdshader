shader_type canvas_item;
// Post effects: speed (radial) blur, simple bloom, color grading and vignette
uniform sampler2D scr : hint_screen_texture, filter_linear;
uniform float blur = 0.0;
uniform float bloom = 0.3;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 dir = uv - 0.5;
	vec3 c = vec3(0.0);
	for (int i = 0; i < 5; i++) {
		c += texture(scr, uv - dir * blur * float(i)).rgb;
	}
	c /= 5.0;
	vec3 b = vec3(0.0);
	vec2 px = SCREEN_PIXEL_SIZE * 5.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		b += max(texture(scr, uv + vec2(cos(a), sin(a)) * px).rgb - vec3(0.75), vec3(0.0));
	}
	c += b / 8.0 * bloom * 3.0;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, 1.18);
	c = (c - 0.5) * 1.08 + 0.5;
	c *= vec3(1.04, 1.0, 1.07);
	c *= 1.0 - smoothstep(0.45, 0.95, length(dir)) * 0.45;
	COLOR = vec4(c, 1.0);
}
