shader_type canvas_item;
render_mode blend_mix;

group_uniforms color;
uniform sampler2D color_ramp : source_color;
uniform float base_alpha : hint_range(0.0, 1.0, 0.001) = 0.75;
uniform vec2  alpha_fade = vec2(0.8, 1.0);

group_uniforms shape;
uniform float distance_falloff = 1.5;
uniform vec2 scale_fade = vec2(0.15, 0.75);

group_uniforms noise;
uniform sampler2D noise_texture : repeat_enable, filter_linear;
uniform float noise_density = 0.8;
uniform vec2 noise_offset_strength = vec2(3.7, 1.3);
uniform float noise_strength = 0.9;

varying float time_value;
varying float random_value;

void vertex() {
	time_value = INSTANCE_CUSTOM.y;
	random_value = INSTANCE_CUSTOM.z;
}

void fragment() {
	vec2 centered_uv = vec2(UV * 2.0 - 1.0);
	float dist = length(centered_uv);

	vec2 noise_uv = UV * noise_density + random_value * noise_offset_strength;
	float noise = texture(noise_texture, noise_uv).r;
	
	float scale = smoothstep(scale_fade.x, scale_fade.y, time_value);

	float mask_dist = (1.0 - dist * distance_falloff) + (noise - 0.5) * noise_strength;
	
	float smoothing = max(fwidth(mask_dist), 0.001);
	float mask = smoothstep(scale - smoothing, scale + smoothing, mask_dist);
	
	COLOR = vec4(vec3(mask_dist), mask);
	
	vec3 color = texture(color_ramp, vec2(mask_dist, 0.5)).rgb;
	float alpha = mask * base_alpha * (1.0 - smoothstep(alpha_fade.x, alpha_fade.y, time_value));
	
	COLOR = vec4(color, alpha);
}