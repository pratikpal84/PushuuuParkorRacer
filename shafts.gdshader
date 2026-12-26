shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// Cheap god rays: long additive light shafts that fade with distance from the sun
uniform vec3 tint : source_color = vec3(1.0, 0.65, 0.45);
void fragment() {
	float a = (1.0 - abs(UV.x - 0.5) * 2.0) * (1.0 - UV.y);
	ALBEDO = tint;
	ALPHA = a * a * 0.12;
}
