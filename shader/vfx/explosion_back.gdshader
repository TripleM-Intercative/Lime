shader_type canvas_item;
render_mode blend_premul_alpha;

uniform float smoothing_scale = 1.5;

group_uniforms anim;
uniform float glow_alpha : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float wave_value : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float wave_alpha : hint_range(0.0, 1.0, 0.001) = 1.0;
uniform float crater_alpha : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float crater_glow_alpha : hint_range(0.0, 1.0, 0.001) = 0.0;

group_uniforms color;
uniform vec3 glow_color : source_color = vec3(1.0, 0.25, 0.03);
uniform float glow_strength = 0.9;

uniform vec3 wave_color : source_color = vec3(1.0, 0.75, 0.45);
uniform float wave_strength = 2.0;

uniform vec3 crater_color : source_color = vec3(0.02, 0.015, 0.012);

uniform vec3 crater_glow_color : source_color = vec3(1.0, 0.35, 0.05);
uniform float crater_glow_strength = 1.3;
uniform float crack_glow_strength = 0.7;

group_uniforms glow_parameters;
uniform float glow_falloff = 2.2;

group_uniforms wave_parameters;
uniform float wave_width = 0.05;
uniform float wave_expand = 3.0;

group_uniforms crater_parameters;
uniform float crater_size = 0.35;
uniform float crater_base_alpha : hint_range(0.0, 1.0, 0.001) = 0.8;
uniform float crater_glow_falloff = 90.0;
uniform float crack_width = 0.12;

group_uniforms noise;
uniform sampler2D soft_noise_texture : repeat_enable, filter_linear;
uniform sampler2D cell_noise_texture : repeat_enable, filter_linear;

uniform float wave_noise_strength = 0.2;
uniform int wave_noise_frequency = 3;
uniform float wave_noise_seed = 0.4;

uniform vec2 crater_noise_strength = vec2(0.7, 0.5);
uniform ivec2 crater_noise_frequency = ivec2(3, 9);
uniform vec2 crater_noise_offset = vec2(0.5, -0.25);
uniform vec2 crater_noise_seed = vec2(0.3, 0.7);

void fragment() {
	vec2 centered_uv = vec2(UV * 2.0 - 1.0);
	float dist = length(centered_uv);
	float angle = atan(centered_uv.y, centered_uv.x) / TAU + 0.5;
	
	float smoothing = max(fwidth(dist) * smoothing_scale, 0.001);
	
	// Glow
	float glow_mask = exp(-dist * dist * glow_falloff) * glow_alpha;
	
	// Wave
	vec2 wave_noise_uv = vec2(angle * float(wave_noise_frequency), wave_noise_seed);
	float wave_noise = 1.0 - texture(soft_noise_texture, wave_noise_uv).r * wave_noise_strength;
	
	float wave_dist = (1.0 - exp(-wave_value * wave_expand)) * wave_noise;
	
	float wave_mask = (1.0 - smoothstep(0.0, wave_width, abs(dist - wave_dist))) * wave_alpha;
	
	// Crater
	vec2 crater_noise_uv = vec2(0.0);
	float crater_noise = 0.0;
	float crater_dist = 0.0;
	
	crater_noise_uv = vec2(angle * float(crater_noise_frequency.x), crater_noise_seed.x);
	crater_noise = texture(soft_noise_texture, crater_noise_uv).r;
	crater_dist += crater_noise * crater_noise_strength.x + crater_noise_offset.x;
	
	crater_noise_uv = vec2(angle * float(crater_noise_frequency.y), crater_noise_seed.y);
	crater_noise = texture(soft_noise_texture, crater_noise_uv).r;
	crater_dist += crater_noise * crater_noise_strength.y + crater_noise_offset.y;
	
	crater_dist *= crater_size;
	
	float crater_base_mask = 1.0 - smoothstep(crater_dist - smoothing, crater_dist + smoothing, dist);
	
	float cell_noise = texture(cell_noise_texture, UV).r;
	
	float crater_mask = crater_base_mask * crater_base_alpha * crater_alpha * mix(0.7, 1.0, cell_noise);
	
	// Crater Glow
	float crater_glow_mask = exp(-dist * dist * crater_glow_falloff);
	crater_glow_mask *= crater_glow_alpha * crater_glow_strength;
	
	float crack_mask = (1.0 - smoothstep(0.0, crack_width, cell_noise));
	crack_mask *= crater_base_mask * crater_glow_alpha * crack_glow_strength;
	
	// Color
	vec3 color = vec3(0.0);
	color += glow_mask * glow_color * glow_strength;
	color += wave_mask * wave_color * wave_strength;
	color += crater_mask * crater_color;
	color += (crater_glow_mask + crack_mask) * crater_glow_color * crater_glow_strength;
	
	COLOR = vec4(color, crater_mask);
}