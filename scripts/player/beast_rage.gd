class_name BeastRage
extends Node

## The Bear's own will. While the hero is the Bear, rage grows (faster when he strikes or is
## struck); as a man it calms down. At 100 the Bear takes over for a few seconds: it runs at
## whoever is near and smashes. Pressing Block again and again holds it back.
## GameState.bear_control (0..1) makes all of it easier and grows from blows that hit something.

signal broke_out()
signal held_back()
signal calmed()          # the wild run ended and the hero is a man again

const PER_SECOND := 3.0
const PER_HIT := 2.6
const PER_WOUND := 7.0
const COOL_DOWN := 13.0      # per second, as a man
const WILD_TIME := 3.2

var player: Player
var rage := 0.0
var wild := false
var tired := 0.0             # seconds until the Bear can be called again
var tired_max := 1.0
var presses := 0
var always := false          # lessons: the Bear has a will even in Test Mode
var _t := 0.0
var _smash_t := 0.0
var _filter: RageFilter
var _ui: Control
var _pop := 0.0

func setup(p: Player) -> void:
	player = p

## Does the current body have a will of its own?
func ruling() -> bool:
	return player.current_form != null and player.current_form.form_id == "bear" and not (player.current_form is RageBearForm) and (always or GameState.bear_has_rage())

## Presses of Block needed to win the Bear over
func needed() -> int:
	return roundi(lerpf(10.0, 5.0, GameState.bear_control))

func _ease() -> float:
	return (1.0 - 0.65 * GameState.bear_control) * (0.5 if WizardTree.has("bear_1") else 1.0)

## The tree's second leaf: whoever stands near is stunned
func roar() -> void:
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(5.0, 0.3)
	ShockRing.spawn(player.get_parent(), player.global_position, Color(1.0, 0.8, 0.5), 120.0, 0.4, 3.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.global_position.distance_to(player.global_position) < 130.0 and e.has_method("stagger"):
			e.stagger(1.0)

## Called before every transformation. True = not now.
func refuses(form_id: String) -> bool:
	if wild:
		return true
	if form_id == "bear" and tired > 0.0 and (always or GameState.bear_has_rage()):
		player._show_feedback(tr("The Bear is resting: %d s") % ceili(tired), Color(1.0, 0.75, 0.5))
		return true
	return false

func on_hit(body: Node) -> void:
	if not ruling():
		return
	_add(PER_HIT)
	if body.is_in_group("enemies"):
		_learn(0.0035)

func on_broke() -> void:
	if ruling():
		_learn(0.006)

func on_hurt() -> void:
	if ruling() and not wild:
		_add(PER_WOUND)

func _add(v: float) -> void:
	if not wild:
		rage = minf(100.0, rage + v * _ease())

func _learn(v: float) -> void:
	var before := int(GameState.bear_control * 20.0)
	GameState.train_bear(v)
	if int(GameState.bear_control * 20.0) > before:
		player._show_feedback(tr("You feel the Bear better"), Color(0.6, 1.0, 0.7))

func reset() -> void:
	rage = 0.0
	tired = 0.0
	if wild:
		_stop()

func _physics_process(delta: float) -> void:
	if player == null:
		return
	tired = maxf(0.0, tired - delta)
	_pop = maxf(0.0, _pop - delta * 6.0)
	if wild:
		_run_wild(delta)
		return
	if ruling():
		_add(PER_SECOND * delta)
		if rage >= 100.0 and player.is_on_floor() and not player.is_transform_intro and not PlayerInput.locked and player.current_hp > 0:
			_break_out()
	elif rage > 0.0:
		rage = maxf(0.0, rage - COOL_DOWN * delta)

# ------------------------------------------------------------------ the wild run

func _break_out() -> void:
	wild = true
	presses = 0
	_t = WILD_TIME
	_smash_t = 0.35
	PlayerInput.puppet = true
	PlayerInput.puppet_axis = 0.0
	_filter = RageFilter.new()
	add_child(_filter)
	_filter.fade_to(0.6, 0.2)
	_build_ui()
	AudioManager.play_sfx("yeti_roar")
	player.trigger_screen_shake(6.0, 0.4)
	player._show_feedback(tr("THE BEAR BREAKS LOOSE!"), Color(1.0, 0.4, 0.3))
	_wear("rage_bear")
	broke_out.emit()

## The same bear with burning eyes while it is out of control
func _wear(folder: String) -> void:
	var f: Resource = player.available_forms["bear"]
	f.sprite_folder = folder
	if player.current_form == f:
		player._load_form_sprites(f)

func _run_wild(delta: float) -> void:
	_t -= delta
	_smash_t -= delta
	if not get_tree().paused and Input.is_action_just_pressed("block"):
		presses += 1
		_pop = 1.0
		AudioManager.play_sfx_pitch("step_heavy", 0.8 + presses * 0.05, -4.0)
	_ui.queue_redraw()
	if presses >= needed():
		rage = 40.0
		_learn(0.02)
		_stop()
		player._show_feedback(tr("You held it back!"), Color(0.6, 1.0, 0.7))
		AudioManager.play_sfx("star")
		held_back.emit()
		return
	if _t <= 0.0 or player.current_hp <= 0 or player.current_form.form_id != "bear":
		_stop()
		rage = 0.0
		tired_max = lerpf(16.0, 9.0, GameState.bear_control)
		tired = tired_max
		if player.current_form.form_id == "bear":
			player.apply_form(player.available_forms["human"], true)
		player._show_feedback(tr("The Bear is worn out"), Color(1.0, 0.75, 0.5))
		calmed.emit()
		return
	var foe := _nearest()
	var dx := foe.global_position.x - player.global_position.x if foe else 0.0
	if foe == null or absf(dx) > 34.0:
		PlayerInput.puppet_axis = signf(dx) if foe else player.facing_direction * 0.8
		if player.is_on_wall():
			if player.is_on_floor():
				player.velocity.y = -330.0
			if foe == null:
				player.facing_direction = -player.facing_direction
	else:
		PlayerInput.puppet_axis = 0.0
		if dx != 0.0:
			player.facing_direction = signf(dx)
			player.update_facing_visuals()
	if _smash_t <= 0.0 and (foe == null or absf(dx) < 70.0):
		_smash_t = 0.42
		player.attack_cooldown_timer = 0.0
		player.perform_bear_smash()

func _nearest() -> Node2D:
	var best: Node2D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D) or ("is_dead" in e and e.is_dead):
			continue
		var d: Vector2 = e.global_position - player.global_position
		if absf(d.x) < 340.0 and absf(d.y) < 120.0 and (best == null or absf(d.x) < absf(best.global_position.x - player.global_position.x)):
			best = e
	return best

func _stop() -> void:
	wild = false
	PlayerInput.puppet = false
	PlayerInput.puppet_axis = 0.0
	_wear("")
	if _filter:
		var f := _filter
		_filter = null
		f.fade_to(0.0, 0.35)
		get_tree().create_timer(0.5, true, false, true).timeout.connect(func():
			if is_instance_valid(f):
				f.queue_free())
	if _ui:
		_ui.get_parent().queue_free()
		_ui = null

func _exit_tree() -> void:
	PlayerInput.puppet = false

func _build_ui() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 7
	add_child(cl)
	_ui = Control.new()
	_ui.position = Vector2(240, 212)
	_ui.draw.connect(func():
		if _ui == null:
			return   # the last frame before it is gone
		var n := needed()
		var w := n * 9.0
		_ui.draw_texture_rect(UIStyle.tex("button_on"), Rect2(-15, -12 - roundf(_pop * 3.0), 30, 20), false)
		UIStyle.draw_text(_ui, Vector2(-15, 2 - roundf(_pop * 3.0)), Settings.binding_text("block"), 12, UIStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 30.0)
		for i in n:
			_ui.draw_rect(Rect2(-w * 0.5 + i * 9.0, 13, 8, 5), UIStyle.DARK)
			_ui.draw_rect(Rect2(-w * 0.5 + i * 9.0 + 1.0, 14, 6, 3), Color("d9e08a") if i < presses else Color("4a2f21"))
		_ui.draw_rect(Rect2(-w * 0.5, 20, w - 1.0, 3), UIStyle.DARK)
		_ui.draw_rect(Rect2(-w * 0.5 + 1.0, 21, roundf((w - 3.0) * clampf(_t / WILD_TIME, 0.0, 1.0)), 1), Color("d0453f")))
	cl.add_child(_ui)
