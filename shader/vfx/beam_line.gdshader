shader_type canvas_item;
render_mode blend_add, unshaded;

group_uniforms animation;
uniform float appear : hint_range(0.0, 1.0) = 1.0;
uniform float vanish : hint_range(0.0, 1.0) = 0.0;
uniform float appear_smoothing : hint_range(0.001, 0.25) = 0.01;
uniform float vanish_smoothing : hint_range(0.001, 0.25) = 0.04;

group_uniforms texture_and_shape;
uniform sampler2D inner_noise_texture : repeat_enable, filter_linear;
uniform sampler2D outer_noise_texture : repeat_enable, filter_linear;
uniform sampler2D rim_noise_texture : repeat_enable, filter_linear;

uniform float noise_frequency = 1.0;
uniform vec2 noise_speed = vec2(1.0, 0.22);

uniform vec2 inner_noise_offset = vec2(0.15, 0.65);
uniform vec2 outer_noise_offset = vec2(0.15, 0.65);
uniform vec2 rim_noise_offset = vec2(0.15, 0.65);

uniform float noise_smoothing : hint_range(0.0, 0.1, 0.001) = 0.05;

group_uniforms size_and_scale;
uniform float inner_base_size : hint_range(0.0, 1.0, 0.001) = 0.1;
uniform float outer_base_size : hint_range(0.0, 0.5, 0.001) = 0.2;
uniform float rim_base_size : hint_range(0.0, 0.5, 0.001) = 0.3;

uniform sampler2D scale_curve_texture;
uniform float inner_base_scale : hint_range(0.0, 1.0, 0.001) = 0.1;
uniform float outer_base_scale : hint_range(0.0, 1.0, 0.001) = 0.2;
uniform float rim_base_scale : hint_range(0.0, 1.0, 0.001) = 0.3;

group_uniforms colors;
uniform vec3 inner_color : source_color = vec3(0.95, 0.98, 1.0);
uniform vec3 outer_color : source_color = vec3(0.05, 0.88, 1.0);
uniform vec3 rim_color : source_color = vec3(0.2, 0.55, 1.0);

void fragment() {
	float dist = abs(UV.y - 0.5) * 2.0;
	vec2 noise_coord = vec2(UV.x * noise_frequency - TIME * noise_speed.x, TIME * noise_speed.y);
	
	float scale_curve = texture(scale_curve_texture, vec2(UV.x, 0.5)).r;
	
	// Inner noise calcualtion
	vec2 i_noise_top_uv = vec2(noise_coord.x, -noise_coord.y + inner_noise_offset.x);
	vec2 i_noise_bottom_uv = vec2(noise_coord.x, noise_coord.y + inner_noise_offset.y);
	
	float i_noise_top = texture(inner_noise_texture, i_noise_top_uv).r;
	float i_noise_bottom = texture(inner_noise_texture, i_noise_bottom_uv).r;
	
	float i_noise = (UV.y < 0.5) ? i_noise_top : i_noise_bottom;
	
	// Outer noise calcualtion
	vec2 o_noise_top_uv = vec2(noise_coord.x * 0.5, -noise_coord.y + outer_noise_offset.x);
	vec2 o_noise_bottom_uv = vec2(noise_coord.x * 0.5, noise_coord.y + outer_noise_offset.y);
	
	float o_noise_top = texture(outer_noise_texture, o_noise_top_uv).r;
	float o_noise_bottom = texture(outer_noise_texture, o_noise_bottom_uv).r;
	
	float o_noise = (UV.y < 0.5) ? o_noise_top : o_noise_bottom;
	
	// Rim noise calcualtion
	vec2 r_noise_top_uv = vec2(noise_coord.x * 0.5, -noise_coord.y + rim_noise_offset.x);
	vec2 r_noise_bottom_uv = vec2(noise_coord.x * 0.5, noise_coord.y + rim_noise_offset.y);
	
	float r_noise_top = texture(rim_noise_texture, r_noise_top_uv).r;
	float r_noise_bottom = texture(rim_noise_texture, r_noise_bottom_uv).r;
	
	float r_noise = (UV.y < 0.5) ? r_noise_top : r_noise_bottom;
	
	// Mask calculation
	float i_radius = (inner_base_size + i_noise * inner_base_scale) * scale_curve * 0.5;
	float o_radius = i_radius + (outer_base_size + o_noise * outer_base_scale) * scale_curve * 0.5;
	float r_radius = o_radius + (rim_base_size + r_noise * rim_base_scale) * scale_curve * 0.5;
	
	vec3 noise_mask = vec3(
		1.0 - smoothstep(i_radius - noise_smoothing, i_radius + noise_smoothing, dist),
		1.0 - smoothstep(o_radius - noise_smoothing, o_radius + noise_smoothing, dist),
		1.0 - smoothstep(r_radius - noise_smoothing, r_radius + noise_smoothing, dist)
	);
	
	vec2 anim_mask = vec2(
		1.0 - smoothstep(appear - appear_smoothing, appear + appear_smoothing, UV.x),
		smoothstep(vanish - vanish_smoothing, vanish + vanish_smoothing, UV.x * (1.0 - vanish_smoothing))
	);
	
	// Color
	vec3 color_value = mix(outer_color, rim_color, (1.0 - noise_mask.y) * noise_mask.z);
	color_value = mix(color_value, inner_color, noise_mask.x);
	
	COLOR = vec4(color_value, noise_mask.z * anim_mask.x * anim_mask.y);
}