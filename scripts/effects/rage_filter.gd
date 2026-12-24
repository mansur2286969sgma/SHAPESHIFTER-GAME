class_name RageFilter
extends CanvasLayer

## Red, breathing, shaking view of the rage. strength 0 = nothing.

var strength := 0.0
var _rect: ColorRect
var _mat: ShaderMaterial

func _ready() -> void:
	layer = 4
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float k = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	float beat = 0.5 + 0.5 * sin(TIME * 7.0);
	uv.x += sin(uv.y * 38.0 + TIME * 9.0) * 0.0022 * k;
	vec2 c = uv - 0.5;
	uv = 0.5 + c * (1.0 - 0.018 * k * beat);
	float off = 0.0035 * k * (0.4 + beat);
	vec3 col = vec3(texture(screen, uv + vec2(off, 0.0)).r, texture(screen, uv).g, texture(screen, uv - vec2(off, 0.0)).b);
	float g = dot(col, vec3(0.35, 0.5, 0.15));
	vec3 red = vec3(g * 1.75 + 0.07, g * 0.34, g * 0.36);
	col = mix(col, red, 0.82 * k);
	float v = smoothstep(0.28, 0.78, length(c * vec2(1.0, 0.9)));
	col = mix(col, vec3(0.32, 0.0, 0.03), v * k * (0.75 + 0.25 * beat));
	COLOR = vec4(col, 1.0);
}
"""
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	add_child(_rect)

func _process(_delta: float) -> void:
	_rect.visible = strength > 0.01
	_mat.set_shader_parameter("k", strength * (0.65 if GameState.reduce_screen_shake else 1.0))

func fade_to(value: float, time: float) -> void:
	create_tween().tween_property(self, "strength", value, time)
