shader_type canvas_item;
// Drop pixels near a key color (teal logo / black hole matte).
// Multiply by COLOR so CanvasItem modulate fades still work.

uniform vec3 key_color = vec3(0.0, 0.5, 0.5);
uniform float threshold = 0.28;
uniform float softness = 0.12;

void fragment() {
	vec4 modulate = COLOR;
	vec4 col = texture(TEXTURE, UV);
	float dist = distance(col.rgb, key_color);
	float key_a = smoothstep(threshold, threshold + softness, dist);
	COLOR = vec4(col.rgb, col.a * key_a) * modulate;
}
