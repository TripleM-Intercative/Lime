shader_type canvas_item;
render_mode blend_premul_alpha;

uniform float smoothing_scale = 1.5;

group_uniforms anim;
uniform float spark_alpha : hint_range(0.0, 1.0, 0.001) = 1.0;
uniform float core_size_value : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float core_rotation_value : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float core_heat_value : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float core_noise_value : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float core_alpha : hint_range(0.0, 1.0, 0.001) = 1.0;

group_uniforms color;
uniform vec3 spark_color : source_color = vec3(1.00, 0.85, 0.55);
uniform float spark_glow_strength = 1.0;

uniform float heat_threshold = 0.10;

uniform sampler2D lower_color_ramp : source_color;
uniform sampler2D higher_color_ramp : source_color;

uniform float additive_strength : hint_range(0.0, 1.0, 0.001) = 0.30;

group_uniforms spark_parameters;
uniform float spark_inner_falloff = 45.0;
uniform float spark_outer_falloff = 3.5;
uniform float spark_glow_falloff = 80.0;
uniform float spark_rotation_ammont = 1.5;

group_uniforms core_parameters;
uniform float core_size : hint_range(0.0, 1.0, 0.001) = 0.8;
uniform float core_rotation_ammont = 1.5;

uniform float global_heat_strength : hint_range(0.0, 1.0, 0.001) = 0.6;
uniform float radial_heat_strength : hint_range(0.0, 1.0, 0.001) = 0.5;
uniform vec2 global_heat_fade = vec2(0.12, 0.85);
uniform vec2 radial_heat_fade = vec2(0.25, 0.65);

uniform float core_brightness_strenght = 2.0;
uniform float core_base_alpha : hint_range(0.0, 1.0, 0.001) = 0.9;

group_uniforms noise;
uniform sampler2D soft_noise_texture : repeat_enable, filter_linear;
uniform sampler2D cell_noise_texture : repeat_enable, filter_linear;

uniform float radius_noise_strength : hint_range(0.0, 1.0, 0.001) = 0.45;
uniform ivec2 radius_noise_frquency = ivec2(2, 5);
uniform vec2 radius_noise_seed = vec2(0.15, 0.62);

uniform float soft_noise_strength : hint_range(0.0, 1.0, 0.001) = 0.35;

uniform float cell_noise_strength : hint_range(0.0, 1.0, 0.001) = 0.55;
uniform float cell_noise_density = 1.5;
uniform float cell_noise_distortion_strength : hint_range(0.0, 1.0, 0.001) = 0.3;

uniform vec3 noise_speed = vec3(0.08, 0.3, 0.5);

void fragment() {
	vec2 centered_uv = vec2(UV * 2.0 - 1.0);
	float dist = length(centered_uv);
	float angle = atan(centered_uv.y, centered_uv.x) / TAU + 0.5;
	
	float smoothing = max(fwidth(dist) * smoothing_scale, 0.001);
	
	// Spark
	float spark_rotation = spark_rotation_ammont;
	mat2 spark_rotation_mat = mat2(
		vec2(cos(spark_rotation), -sin(spark_rotation)),
		vec2(sin(spark_rotation), cos(spark_rotation))
	);

	vec2 spark_uv = centered_uv * spark_rotation_mat;
	
	float spark_mask = exp(-abs(spark_uv.y) * spark_inner_falloff)
		* exp(-abs(spark_uv.x) * spark_outer_falloff)
		+ exp(-abs(spark_uv.x) * spark_inner_falloff)
		* exp(-abs(spark_uv.y) * spark_outer_falloff);
	
	float spark_glow_mask = exp(-dist * dist * spark_glow_falloff);
	
	spark_mask = (spark_mask + spark_glow_mask) * spark_alpha;
	
	// Core Mask
	float core_radius = core_size * core_size_value;
	
	vec2 radius_noise_uv = vec2(0.0);
	float radius_noise = 0.0;
	float core_radius_scale = 1.0;
	
	radius_noise_uv = vec2(angle * float(radius_noise_frquency.x), radius_noise_seed.x);
	radius_noise_uv += vec2(0.0, core_noise_value * noise_speed.x);
	radius_noise = texture(soft_noise_texture, radius_noise_uv).r;
	core_radius_scale += (radius_noise - 0.5) * radius_noise_strength;
	
	radius_noise_uv = vec2(angle * float(radius_noise_frquency.y), radius_noise_seed.y);
	radius_noise = texture(soft_noise_texture, radius_noise_uv).r;
	core_radius_scale += (radius_noise - 0.5) * radius_noise_strength * 0.5;
	
	vec2 core_uv = centered_uv / max(core_radius, 0.01);
	float core_dist = length(core_uv);
	
	float core_rotation = core_rotation_ammont * core_rotation_value * (1.0 - clamp(core_dist, 0.0, 1.0));
	mat2 core_rotation_mat = mat2(
		vec2(cos(core_rotation), -sin(core_rotation)), 
		vec2(sin(core_rotation), cos(core_rotation))
	);
	
	core_uv *= core_rotation_mat;
	
	core_radius *= core_radius_scale;
	float core_mask = 1.0 - smoothstep(core_radius - smoothing, core_radius + smoothing, dist);
	
	// Core Texture
	vec2 soft_noise_uv = core_uv * 0.5 + 0.5;
	soft_noise_uv += vec2(core_noise_value * noise_speed.y, 0.0);
	float soft_noise = texture(soft_noise_texture, soft_noise_uv).r;
	
	vec2 cell_noise_distortion = vec2(soft_noise - 0.5) * cell_noise_distortion_strength;
	
	vec2 cell_noise_uv = core_uv * 0.5 * cell_noise_density + 0.5 + cell_noise_distortion;
	cell_noise_uv += vec2(0.0, core_noise_value * noise_speed.z);
	float cell_noise = texture(cell_noise_texture, cell_noise_uv).r;
	
	core_dist = clamp(core_dist, 0.0, 1.0);
	
	float global_heat = 1.0 - smoothstep(global_heat_fade.x, global_heat_fade.y, core_heat_value);
	float radial_heat = mix(1.0 - core_dist, core_dist, smoothstep(radial_heat_fade.x, radial_heat_fade.y, core_heat_value));
	
	float heat = 0.0;
	heat += (soft_noise - 0.5) * soft_noise_strength;
	heat += (cell_noise - 0.5) * cell_noise_strength;
	heat += global_heat * global_heat_strength - (global_heat_strength * 0.5);
	heat += radial_heat * radial_heat_strength;
	
	float heat_threshold_mask = smoothstep(heat_threshold - smoothing, heat_threshold + smoothing, heat);
	
	float color_ramp_value = (heat - heat_threshold) * core_brightness_strenght;
	
	vec3 lower_color = texture(lower_color_ramp, vec2(1.0 + clamp(color_ramp_value, -1.0, 0.0), 0.5)).rgb;
	vec3 higher_color = texture(higher_color_ramp, vec2(clamp(color_ramp_value, 0.0, 1.0), 0.5)).rgb;
	
	vec3 color = mix(lower_color, higher_color, heat_threshold_mask);
	float alpha = mix(core_base_alpha, 1.0, heat_threshold_mask) * core_alpha * core_mask;
	color *= alpha;
	
	color += spark_mask * spark_color * spark_glow_strength;
	
	COLOR = vec4(color, alpha * (1.0 - heat_threshold_mask * additive_strength));
}