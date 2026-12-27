shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform float cutoff : hint_range(0.0, 1.0, 0.001) = 0.3;

uniform sampler2D color_ramp : source_color, repeat_disable;
uniform sampler2D color_falloff_ramp : source_color, repeat_disable;

uniform float additive_strength : hint_range(0.0, 1.0, 0.001) = 0.5;
uniform vec2 additive_blend = vec2(0.4, 1.0);

group_uniforms color_falloff_noise;
uniform sampler2D noise_texture : repeat_enable;
uniform vec2 noise_speed = vec2(0.1, 0.0);
uniform float noise_strength : hint_range(0.0, 1.0, 0.001) = 0.2;

void fragment() {
	float color_value = max(COLOR.r, max(COLOR.g, COLOR.b));
	
	vec2 centered_uv = vec2(UV * 2.0 - 1.0);
	float dist = length(centered_uv);
	
	vec3 color = texture(color_ramp, vec2(color_value, 0.5)).rgb;
	
	float mask = smoothstep(0.0, cutoff, color_value);
	
	float noise = texture(noise_texture, UV - TIME * noise_speed).r;
	noise = noise * noise_strength - (noise_strength * 0.5);
	
	vec3 color_falloff = texture(color_falloff_ramp, vec2(clamp(dist + noise, 0.0, 1.0), 0.5)).rgb;
	
	float additive = additive_strength * smoothstep(additive_blend.x, additive_blend.y, color_value);
	
	COLOR = vec4(color * color_falloff * mask, mask * (1.0 - additive));
}
