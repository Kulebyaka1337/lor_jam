shader_type canvas_item;

uniform vec4 key_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float key_threshold : hint_range(0.0, 1.0) = 0.03;
uniform float key_softness : hint_range(0.0, 1.0) = 0.08;

void fragment() {
	vec4 sampled_color = texture(TEXTURE, UV) * COLOR;
	float color_distance = distance(sampled_color.rgb, key_color.rgb);
	float alpha_mask = smoothstep(key_threshold, key_threshold + key_softness, color_distance);
	COLOR = vec4(sampled_color.rgb, sampled_color.a * alpha_mask);
}
