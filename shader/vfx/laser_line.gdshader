shader_type canvas_item;
render_mode unshaded;

group_uniforms animation;
uniform float appear : hint_range(0.0, 1.0) = 1.0;
uniform float vanish : hint_range(0.0, 1.0) = 0.0;
uniform float appear_smoothing : hint_range(0.001, 0.25) = 0.01;
uniform float vanish_smoothing : hint_range(0.001, 0.25) = 0.04;

group_uniforms color;
uniform sampler2D color_ramp_texture : source_color;
uniform vec2 alpha_blend_edges = vec2(0.0, 1.0);

group_uniforms scale;
uniform float base_scale : hint_range(0.0, 1.0, 0.001) = 1.0;
uniform sampler2D scale_curve_texture;
uniform float scale_curve_width : hint_range(0.0, 1.0, 0.001) = 1.0;

void fragment() {
	float dist = abs(UV.y - 0.5) * 2.0;
	float scale_curve = texture(scale_curve_texture, vec2(min(UV.x / scale_curve_width, 1.0), 0.5)).r;
	
	float scale = base_scale * scale_curve;
	vec3 color = texture(color_ramp_texture, vec2(clamp(dist / scale, 0.0, 1.0), 0.5)).rgb;
	float alpha = smoothstep(alpha_blend_edges.x, alpha_blend_edges.y, 1.0 - dist / scale);
	
	vec2 anim_mask_value = vec2(
		mix(appear_smoothing, 1.0 - appear_smoothing, UV.x),
		mix(vanish_smoothing, 1.0 - vanish_smoothing, UV.x)
	);
	
	vec2 anim_mask = vec2(
		1.0 - smoothstep(appear - appear_smoothing, appear + appear_smoothing, anim_mask_value.x),
		smoothstep(vanish - vanish_smoothing, vanish + vanish_smoothing, anim_mask_value.y)
	);
	
	COLOR = vec4(color, alpha * anim_mask.x * anim_mask.y);
}
