shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform bool additive_mode = false;
uniform float smoothing : hint_range(0.001, 1.0, 0.001) = 0.1;

void fragment() {
	vec2 centered_uv = vec2(UV * 2.0 - 1.0);
	float dist = length(centered_uv);
	
	float alpha = COLOR.a * (1.0 - smoothstep(1.0 - smoothing, 1.0, dist));
	
	COLOR = vec4(COLOR.rgb * alpha, alpha * (1.0 - float(additive_mode)));
}
