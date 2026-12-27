shader_type canvas_item;
render_mode blend_add, unshaded;

uniform float mask_smoothing : hint_range(0.0, 1.0, 0.001) = 0.5;

group_uniforms noise;
uniform sampler2D noise_texture : repeat_enable;
uniform vec2 noise_speed = vec2(0.7, 0.3);
uniform float noise_strength : hint_range(0.0, 2.0, 0.001) = 1.0;

void fragment() {
	vec2 centered_uv = vec2(UV * 2.0 - 1.0);
	float dist = length(centered_uv);
	
	float mask = 1.0 - smoothstep(1.0 - mask_smoothing, 1.0, dist);
	
	float noise = texture(noise_texture, UV + TIME * noise_speed).r * noise_strength;
	
	COLOR.rgb *= vec3(noise);
	
	COLOR.a = mask;
}
