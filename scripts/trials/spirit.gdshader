shader_type canvas_item;
// a figure of cold light: the picture keeps its shades, not its colours
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.3, 0.6, 0.1));
	float wave = 0.85 + 0.15 * sin(TIME * 3.0 + UV.y * 30.0);
	COLOR = vec4(mix(vec3(0.10, 0.42, 0.62), vec3(0.80, 1.0, 1.0), g) * wave, c.a * 0.82 * COLOR.a);
}
