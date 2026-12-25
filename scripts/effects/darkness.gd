class_name Darkness
extends Node2D

## Darkness of caves. A small circle around the hero stays visible, and so do the lights given
## in "lamps". With the cat's eyes the circle slowly grows until he sees everything
## (GameState.eye_adapt_time, which can be improved later).

const NEAR := 62.0
const FAR := 420.0

var player: Player
## [[position, radius], ...] at most 12
var lamps: Array = []
## 0..1, extra blackness (deep dark: even the near circle shrinks)
var depth := 0.0
var radius := NEAR
## 0 = daylight, 1 = full darkness (a level can fade it at the mouth of a cave)
var strength := 1.0
var _rect: ColorRect
var _mat: ShaderMaterial

func _ready() -> void:
	z_index = 90
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
render_mode unshaded;
uniform vec2 size = vec2(700.0, 440.0);
uniform vec2 hero;
uniform float radius = 60.0;
uniform vec3 lamps[12];
uniform int lamp_count = 0;
uniform float alpha = 0.97;
void fragment() {
	vec2 p = floor(UV * size / 2.0) * 2.0;
	float light = 1.0 - smoothstep(radius * 0.55, radius, length(p - hero));
	for (int i = 0; i < lamp_count; i++) {
		light = max(light, (1.0 - smoothstep(lamps[i].z * 0.3, lamps[i].z, length(p - lamps[i].xy))) * 0.95);
	}
	light = floor(light * 6.0 + 0.5) / 6.0;
	COLOR = vec4(0.012, 0.01, 0.03, alpha * (1.0 - light));
}
"""
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect = ColorRect.new()
	_rect.size = Vector2(700, 440)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	add_child(_rect)

func _process(delta: float) -> void:
	if player == null:
		return
	_rect.visible = strength > 0.01
	_mat.set_shader_parameter("alpha", 0.97 * strength)
	if strength <= 0.01:
		radius = NEAR
		return
	var goal := FAR if GameState.has_ability("cat_eyes") else lerpf(NEAR, 26.0, depth)
	var speed := (FAR - NEAR) / maxf(0.3, GameState.eye_adapt_time) if goal > radius else 90.0
	radius = move_toward(radius, goal, speed * delta)
	var c := player.camera.get_screen_center_position()
	var corner := (c - _rect.size * 0.5).snapped(Vector2(2, 2))
	_rect.global_position = corner
	_mat.set_shader_parameter("hero", player.global_position - corner)
	_mat.set_shader_parameter("radius", radius)
	var arr := PackedVector3Array()
	for l in lamps:
		var at: Vector2 = l[0] - corner
		if at.x > -150.0 and at.x < 850.0 and arr.size() < 12:
			arr.append(Vector3(at.x, at.y, l[1]))
	_mat.set_shader_parameter("lamp_count", arr.size())
	while arr.size() < 12:
		arr.append(Vector3.ZERO)
	_mat.set_shader_parameter("lamps", arr)
