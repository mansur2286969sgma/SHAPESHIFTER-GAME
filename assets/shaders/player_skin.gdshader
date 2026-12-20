shader_type canvas_item;
// Player skins: 0 = normal, 1 = gold, 2 = shadow, 3 = snow, 4 = starlight, 5 = prism (NG+)
uniform int skin = 0;

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec4 c = COLOR; // already texture * modulate
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 o = c.rgb;
	if (skin == 1) {
		o = mix(vec3(0.35, 0.2, 0.02), vec3(1.0, 0.86, 0.35), smoothstep(0.05, 0.85, l));
		o += vec3(0.25, 0.2, 0.05) * pow(max(0.0, sin(TIME * 3.0 + UV.x * 12.0 - UV.y * 6.0)), 12.0);
	} else if (skin == 2) {
		o = mix(vec3(0.08, 0.03, 0.16), vec3(0.6, 0.35, 0.95), smoothstep(0.1, 0.9, l));
	} else if (skin == 3) {
		o = mix(vec3(0.25, 0.4, 0.6), vec3(0.92, 0.97, 1.0), smoothstep(0.05, 0.8, l));
	} else if (skin == 4) {
		o = mix(c.rgb, hue(fract(TIME * 0.25 + UV.y * 0.6)) * (0.4 + 0.8 * l), 0.55);
	} else if (skin == 5) {
		// prism: crisp rainbow bands by brightness + a white glint sweeping across
		float band = floor(l * 5.0) / 5.0;
		o = hue(fract(band * 0.8 + TIME * 0.15)) * (0.35 + 0.85 * l);
		o += vec3(0.6) * pow(max(0.0, sin(TIME * 2.0 - UV.x * 10.0 + UV.y * 4.0)), 24.0);
	}
	COLOR = vec4(o, c.a);
}
