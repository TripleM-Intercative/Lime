shader_type canvas_item;
render_mode blend_premul_alpha;

group_uniforms color;
uniform sampler2D color_ramp_texture;
uniform vec2 alpha_fade = vec2(0.8, 1.0);

uniform float heat_strength = 2.0;

uniform float glow_intensity : hint_range(1.0, 8.0) = 2.5;
uniform vec2 glow_blend = vec2(0.25, 0.8);
uniform float glow_additive : hint_range(0.0, 1.0) = 0.8;

group_uniforms rock_parameters;
uniform vec2 rock_heat_fade = vec2(0.4, 0.9);

group_uniforms trail_parameters;
uniform sampler2D scale_curve_texture;
uniform vec2 trail_heat_fade = vec2(0.0, 0.8);

uniform float flicker_strength : hint_range(0.0, 0.5, 0.001) = 0.15;
uniform float flicker_speed = 25.0;

group_uniforms noise;
uniform sampler2D rock_shape_noise_texture : repeat_disable, filter_linear;
uniform sampler2D rock_noise_texture : repeat_disable, filter_linear;

uniform float rock_noise_strength = 1.2;

varying float time_value;
varying float random_value;

void vertex() {
	time_value = INSTANCE_CUSTOM.y;
	random_value = INSTANCE_CUSTOM.z;
}

void fragment() {
	// Rock
	float rock_aspect = TEXTURE_PIXEL_SIZE.x / TEXTURE_PIXEL_SIZE.y;
	float rock_heat = 1.0 - smoothstep(rock_heat_fade.x, rock_heat_fade.y, time_value);
	
	vec2 rock_uv = vec2(UV.x, (1.0 - UV.y) * rock_aspect);
	float rock_uv_mask = 1.0 - step(1.0, rock_uv.y);
	
	rock_uv = rock_uv * 2.0 - 1.0;
	
	float rotation = random_value * TAU;
	mat2 rot_mat = mat2(
		vec2(cos(rotation), -sin(rotation)), 
		vec2(sin(rotation), cos(rotation))
	);
	
	rock_uv *= rot_mat;
	rock_uv = rock_uv * 0.5 + 0.5;
	
	float rock_shape_noise = texture(rock_shape_noise_texture, rock_uv).r;
	float rock_mask = step(1.0, rock_shape_noise) * rock_uv_mask;
	
	float rock_noise = texture(rock_noise_texture, rock_uv).r;
	
	float rock_value = rock_heat * heat_strength - rock_noise * rock_noise_strength;
	
	// Trail
	float trail_aspect = 0.5 * TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x;
	float trail_heat = 1.0 - smoothstep(trail_heat_fade.x, trail_heat_fade.y, time_value);
	
	float scale_curve = max(texture(scale_curve_texture, vec2(UV.y, 0.5)).r, 0.001);
	float dist = abs(UV.x - 0.5) * 2.0;
	
	float scaled_dist = dist / scale_curve;
	float trail_smoothing = max(fwidth(scaled_dist), 0.001);
	
	float trail_uv_mask = step(trail_aspect, 1.0 - UV.y);
	
	float trail_mask = (1.0 - smoothstep(1.0 - trail_smoothing, 1.0, scaled_dist)) * trail_uv_mask;
	
	float trail_value = (1.0 - dist) * UV.y * trail_heat * heat_strength * trail_uv_mask;
	
	// Color
	vec3 rock_color = texture(color_ramp_texture, vec2(rock_value, 0.5)).rgb;
	vec3 trail_color = texture(color_ramp_texture, vec2(trail_value, 0.5)).rgb;
	
	float alpha = clamp(rock_mask + trail_mask, 0.0, 1.0);
	alpha *= 1.0 - smoothstep(alpha_fade.x, alpha_fade.y, time_value);
	
	vec3 color = mix(trail_color, rock_color, rock_mask);
	
	float heat = mix(trail_value, rock_value, rock_mask);
	float glow_mask = smoothstep(glow_blend.x, glow_blend.y, heat);
	
	float flicker = 1.0 + flicker_strength * sin(TIME * flicker_speed + random_value * TAU);
	color *= mix(1.0, glow_intensity * flicker, glow_mask);
	
	COLOR = vec4(color * alpha, alpha * (1.0 - glow_mask * glow_additive));
}