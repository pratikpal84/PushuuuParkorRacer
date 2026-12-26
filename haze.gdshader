shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Heat haze: bends the screen behind the exhaust
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float strength = 0.03;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 n = texture(noise_tex, UV * 3.0 + vec2(0.0, -TIME * 1.5)).rg - 0.5;
	float fade = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = textureLod(screen_tex, SCREEN_UV + n * strength * fade, 0.0).rgb;
	ALPHA = fade;
}
