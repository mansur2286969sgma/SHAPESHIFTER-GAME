class_name Player
extends CharacterBody2D

## Player controller for the Shapeshifter prototype.
## Handles forms, stamina, transformation checks, platforming physics, combat, and refunds.

const BaseFormClass = preload("res://scripts/forms/base_form.gd")
const FormRegistryClass = preload("res://scripts/forms/form_registry.gd")
const PickupItemClass = preload("res://scripts/objects/pickup_item.gd")
const HeavyBoxClass = preload("res://scripts/objects/heavy_box.gd")
const InteractableClass = preload("res://scripts/objects/interactable.gd")
const SpriteLoaderClass = preload("res://scripts/core/sprite_loader.gd")
const ParticleBurstClass = preload("res://scripts/effects/particle_burst.gd")

signal form_changed(new_form: Resource)
signal hp_changed(current: int, max_val: int)
signal player_died()
signal stamina_changed(current: float, max_val: float)
signal free_switching_changed(enabled: bool)
signal flight_status_changed(is_bird: bool, is_limited: bool, time_left: float, max_time: float, in_no_fly: bool)
signal chain_window_updated(active: bool, remaining_time: float, max_time: float)
signal refund_triggered(amount: float, source: String)
signal transformation_refused(reason: String)
signal attacked(attack_name: String, damage: int)
signal situation_changed(source: String)
signal spark_collected(streak: int)
signal stomped(enemy: Node)
## Combat style meter: rank 0..4 (D C B A S), hits in the chain, animals used, 0..1 time left
signal style_changed(rank: int, hits: int, forms: int, time_frac: float)
## A free, instant animal switch right after a hit (from -> to)
signal switch_cancelled(from_id: String, to_id: String)

@export_group("Physics Tuning")
@export var gravity: float = 1200.0
@export var fall_gravity_multiplier: float = 1.35
@export var coyote_time_duration: float = 0.12
@export var jump_buffer_duration: float = 0.12

@export_group("Stamina & Refund")
@export var max_stamina: float = 100.0
@export var stamina_regen_rate: float = 15.0
@export var free_switching: bool = false
@export var chain_window_duration: float = 2.0
@export var transform_cooldown: float = 0.12

@export_group("Transformation Animation")
@export var first_transform_duration: float = 1.2
@export var first_transform_slowmo_scale: float = 0.35
@export var first_transform_slowmo_time: float = 0.25
@export var short_transform_duration: float = 0.18

@export_group("Game Feel & Juice Toggles")
@export var enable_dust_particles: bool = true
@export var enable_break_particles: bool = true
@export var enable_water_splash_particles: bool = true
@export var enable_refund_sparkles: bool = true
@export var enable_hitstop: bool = true
@export var hitstop_duration: float = 0.055
@export var enable_screen_shake: bool = true
@export var screen_shake_intensity: float = 4.5
@export var screen_shake_duration: float = 0.16

@export_group("Combat & Health Tuning")
@export var max_hp: int = 5
@export var dive_stun_duration: float = 0.25
## Seconds of invulnerability (blinking) after taking a hit
@export var hurt_invuln_duration: float = 1.0
## Knockback applied when an enemy touches the player
@export var hurt_knockback: Vector2 = Vector2(190.0, -230.0)

@export_group("Debug")
## Shows the "[Form] Held: ..." text above the player
@export var show_debug_label: bool = false

@export_group("Water Tuning")
@export var deep_water_sink_speed: float = 45.0
@export var deep_water_return_time: float = 3.0

# Form system state
## Partial transformations (claws, wings...) and the block; both only work for the Human
var body: BodyParts = null
var guard: PlayerGuard = null
var bite: CrocBite = null
var swim: Swimming = null
var holds: Holds = null
var _swim_anim: String = ""
var _shell_slam := false          # the slam that is on is the turtle's, not the Bear's
var weapons: WeaponHands = null
var arrival := Arrival.new(self)
var beast: BeastRage = null
## Story scenes: a pose to hold, no strength to fight, no harm from anything
var story_anim: String = ""
var weak: bool = false
var story_safe: bool = false

var available_forms: Dictionary = {}
var current_form: Resource = null
var previous_form_id: String = ""
## Flying Squirrel glide state
var in_updraft: bool = false  # set by UpdraftZone while inside rising air
var is_gliding: bool = false
## Cinematic camera focus (boss intros)
var _cam_focus_pos: Vector2 = Vector2.ZERO
var _cam_focus_timer: float = 0.0
var _squirrel_air_jumps: int = 0
var transform_cooldown_timer: float = 0.0

# Stamina, Health & Refund state
var current_hp: int = 5
## Shared health as a fraction (1.0 = full). Each form shows it as hearts out of its own max_hp.
var hp_frac: float = 1.0
var current_stamina: float = 100.0
var chain_window_active: bool = false
var chain_window_timer: float = 0.0
var last_transformation_cost: float = 0.0
var pending_refund_eligible: bool = false

# Movement & Combat state
var facing_direction: float = 1.0 # 1.0 = right, -1.0 = left
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var attack_cooldown_timer: float = 0.0
var held_item: Node = null

# Dash state
var is_dashing: bool = false
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var dash_hit_enemies: Array = []
var dash_tracking_gap: bool = false
var dash_crossed_gap: bool = false
var dash_start_floor_rid: RID
var air_dashes_used: int = 0

# Damage state
var invuln_timer: float = 0.0
var _flash_tween: Tween = null

# Fish turbo swim state
var turbo_timer: float = 0.0
var turbo_cooldown_timer: float = 0.0
var turbo_hit_bodies: Array = []
var _sharp_eye_timer: float = 0.0

# Sparks (small pickups) & stomp
var spark_streak: int = 0
var spark_streak_timer: float = 0.0
var sparks_collected: int = 0
var stomp_count: int = 0

# Juice
var _cam_look: float = 0.0
var _ghost_timer: float = 0.0
var _sprite_squash: Vector2 = Vector2.ONE
var _stomp_grace: float = 0.0
var _dig_timer: float = 0.0
var _dig_target: Node = null
var is_digging: bool = false

# Bird flight & dive state
var in_no_fly_zone: bool = false
var no_fly_zone_count: int = 0
var flight_time_remaining: float = 0.0
var flight_start_y: float = 0.0
var is_aiming_dive: bool = false
var is_diving: bool = false
var dive_timer: float = 0.0
var dive_cooldown_timer: float = 0.0
var dive_stun_timer: float = 0.0
var dive_direction: Vector2 = Vector2.DOWN
var aimed_target: Node2D = null

# Water state
var in_deep_water: bool = false
var deep_water_count: int = 0
var deep_water_timer: float = 0.0
var last_safe_ground_pos: Vector2 = Vector2.ZERO
var water_entry_safe_pos: Vector2 = Vector2.ZERO

# Tiger climb state
var is_climbing: bool = false
var climb_detach_timer: float = 0.0

# Animation & procedural fallback state
var _sprite_frames_cache: Dictionary = {}
var _using_sprites: bool = false
var _was_on_floor: bool = true
var _anim_attack_timer: float = 0.0
var _anim_attack_name: String = "attack"
var _anim_hurt_timer: float = 0.0
var _anim_land_timer: float = 0.0
var _idle_bob_time: float = 0.0
var is_transform_intro: bool = false
var transform_intro_timer: float = 0.0
var _intro_slowmo_timer: float = 0.0
var _short_transform_timer: float = 0.0
var _was_running_on_floor: bool = false
var _shake_timer: float = 0.0
var _shake_strength: float = 0.0
var _hitstop_timer: float = 0.0

# Node references
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var shape_resource: RectangleShape2D = $CollisionShape2D.shape as RectangleShape2D
@onready var visuals_node: Node2D = $Visuals
@onready var anim_sprite: AnimatedSprite2D = $Visuals/AnimatedSprite2D
@onready var body_visual: ColorRect = $Visuals/BodyVisual
@onready var eye_visual: ColorRect = $Visuals/EyeVisual
@onready var held_item_visual: ColorRect = $Visuals/HeldItemVisual
@onready var attack_area: Area2D = $PunchArea
@onready var attack_collision: CollisionShape2D = $PunchArea/CollisionShape2D
@onready var attack_visual: ColorRect = $PunchArea/PunchVisual
@onready var pickup_detector: Area2D = $PickupDetector
@onready var dash_hitbox: Area2D = $DashHitbox
@onready var dive_hitbox: Area2D = $DiveHitbox
@onready var climb_detector: Area2D = $ClimbDetector
@onready var dive_target_marker: Node2D = $DiveTargetMarker
@onready var camera: Camera2D = $Camera2D
@onready var state_label: Label = $StateLabel
@onready var feedback_label: Label = $FeedbackLabel

func _init() -> void:
	available_forms = FormRegistryClass.create_all_forms()
	current_form = available_forms["human"] # Start as Human

func _ready() -> void:
	add_to_group("player")
	# A restart (R) or scene change during hit-stop / slow-mo must not leave the game slowed down
	Engine.time_scale = 1.0
	hp_frac = 1.0
	current_stamina = max_stamina
	
	# The story opens the full animals one by one
	for fid in available_forms:
		available_forms[fid].unlocked = GameState.is_form_unlocked(fid)
	body = BodyParts.new()
	body.name = "BodyParts"
	add_child(body)
	body.setup(self)
	guard = PlayerGuard.new()
	guard.name = "Guard"
	add_child(guard)
	guard.setup(self)
	swim = Swimming.new(self)
	holds = Holds.new(self)
	bite = CrocBite.new()
	bite.name = "CrocBite"
	add_child(bite)
	bite.setup(self)
	weapons = WeaponHands.new()
	weapons.name = "Weapons"
	add_child(weapons)
	weapons.setup(self)
	beast = BeastRage.new()
	beast.name = "BeastRage"
	add_child(beast)
	beast.setup(self)
	apply_form(current_form, false)
	_sync_hp()
	_apply_skin(GameState.skin)
	GameState.skin_changed.connect(_apply_skin)
	
	# Setup attack area signals
	attack_area.monitoring = false
	attack_visual.visible = false
	attack_area.body_entered.connect(_on_attack_body_entered)
	
	# Setup dash hitbox signals
	if dash_hitbox:
		dash_hitbox.monitoring = false
		dash_hitbox.body_entered.connect(_on_dash_body_entered)
	
	# Setup dive hitbox signals
	if dive_hitbox:
		dive_hitbox.monitoring = false
		dive_hitbox.body_entered.connect(_on_dive_body_entered)
	if dive_target_marker:
		dive_target_marker.visible = false
	
	# Listen to internal situation_changed signal for stamina refunds
	situation_changed.connect(on_situation_changed)
	
	if feedback_label:
		feedback_label.visible = false
	if state_label:
		state_label.visible = show_debug_label
	
	update_held_item_visual()
	hp_changed.emit(current_hp, max_hp)
	stamina_changed.emit(current_stamina, max_stamina)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _physics_process(delta: float) -> void:
	if current_form == null:
		return
	
	# Timers
	if transform_cooldown_timer > 0.0:
		transform_cooldown_timer -= delta
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer -= delta
	_process_combat_timers(delta)
	if dash_cooldown_timer > 0.0:
		dash_cooldown_timer -= delta
	if dive_cooldown_timer > 0.0:
		dive_cooldown_timer -= delta
	if dive_stun_timer > 0.0:
		dive_stun_timer -= delta
	if climb_detach_timer > 0.0:
		climb_detach_timer -= delta
	if _anim_attack_timer > 0.0:
		_anim_attack_timer -= delta
	if _anim_hurt_timer > 0.0:
		_anim_hurt_timer -= delta
	if _anim_land_timer > 0.0:
		_anim_land_timer -= delta
	if _short_transform_timer > 0.0:
		_short_transform_timer -= delta
	if turbo_cooldown_timer > 0.0:
		turbo_cooldown_timer -= delta
	if _stomp_grace > 0.0:
		_stomp_grace -= delta
	if spark_streak_timer > 0.0:
		spark_streak_timer -= delta
		if spark_streak_timer <= 0.0:
			spark_streak = 0
	_update_juice(delta)
	if invuln_timer > 0.0:
		invuln_timer -= delta
		if visuals_node:
			visuals_node.modulate.a = (0.85 if beast.wild else 0.5) if fmod(invuln_timer, 0.16) < 0.08 and not (bite and bite.busy()) else 1.0
			if invuln_timer <= 0.0:
				visuals_node.modulate.a = 1.0
	
	# Screen shake & hit-stop timers (run on unscaled delta)
	var unscaled_delta: float = delta / maxf(0.05, Engine.time_scale)
	if _hitstop_timer > 0.0:
		_hitstop_timer -= unscaled_delta
		if _hitstop_timer <= 0.0 and not is_transform_intro and not Input.is_action_pressed("form_wheel"):
			Engine.time_scale = 0.35 if _slow_t > 0.0 else 1.0
	elif _slow_t > 0.0:              # after a parry the world is slow for a moment
		_slow_t -= unscaled_delta
		if _slow_t <= 0.0 and not is_transform_intro and not Input.is_action_pressed("form_wheel"):
			Engine.time_scale = 1.0
	if _shake_timer > 0.0:
		_shake_timer -= unscaled_delta
		if camera:
			if _shake_timer > 0.0:
				camera.offset = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
			else:
				camera.offset = Vector2.ZERO
	
	# First-time transformation intro state (invulnerable, brief slow-mo, skippable)
	if is_transform_intro:
		var unscaled_dt: float = delta / maxf(0.05, Engine.time_scale)
		transform_intro_timer -= unscaled_dt
		if _intro_slowmo_timer > 0.0:
			_intro_slowmo_timer -= unscaled_dt
			if _intro_slowmo_timer <= 0.0 and not Input.is_action_pressed("form_wheel"):
				Engine.time_scale = 1.0
		var skip_pressed: bool = (
			PlayerInput.is_action_just_pressed("jump") or
			Input.is_action_just_pressed("transform_1") or
			Input.is_action_just_pressed("transform_2") or
			Input.is_action_just_pressed("transform_3") or
			Input.is_action_just_pressed("transform_4")
		)
		if skip_pressed or transform_intro_timer <= 0.0:
			_end_transform_intro()
		else:
			velocity = Vector2.ZERO
			_update_animation(unscaled_dt)
			return
	
	guard.update(delta)
	arrival.tick(delta)
	_riposte = maxf(0.0, _riposte - delta)
	weapons.update()
	if bite.busy():
		bite.step(delta)
		_update_animation(delta)
		return
	
	# Stamina regeneration (not while gliding on the wings or holding a block)
	if GameState.cheat("stamina"):
		current_stamina = max_stamina
		stamina_changed.emit(current_stamina, max_stamina)
	elif current_stamina < max_stamina and not guard.active and not (is_gliding and body.active()):
		current_stamina = minf(max_stamina, current_stamina + stamina_regen_rate * delta)
		stamina_changed.emit(current_stamina, max_stamina)
	
	# Chain window countdown
	if chain_window_active:
		chain_window_timer -= delta
		chain_window_updated.emit(true, chain_window_timer, chain_window_duration)
		if chain_window_timer <= 0.0:
			chain_window_active = false
			pending_refund_eligible = false
			chain_window_updated.emit(false, 0.0, chain_window_duration)
	
	# Coyote time & jump buffer timers
	if is_on_floor():
		coyote_timer = coyote_time_duration
		air_dashes_used = 0
		_air_dash_used = false
		_last_wall_jump_dir = 0
		_air_jumps_left = _max_air_jumps()
		_air_forms.clear()
		_last_ring = null
		if _slamming:
			_land_slam()
		if not in_deep_water and _hazard_touch <= 0:
			last_safe_ground_pos = global_position
			_safe_hist_t -= delta
			if _safe_hist_t <= 0.0:
				_safe_hist_t = 0.1
				_safe_history.append(global_position)
				if _safe_history.size() > 12:
					_safe_history.pop_front()
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)
	
	if PlayerInput.is_action_just_pressed("jump"):
		jump_buffer_timer = jump_buffer_duration
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)
	
	# Quick-access transformations (Keys 1-4). They also work while the wheel is open:
	# pressing a number there transforms right away and closes the wheel.
	for _slot in range(1, 5):
		if Input.is_action_just_pressed("transform_%d" % _slot):
			if Input.is_action_pressed("form_wheel"):
				var _hud = get_tree().get_first_node_in_group("hud")
				if _slot > 1 and _hud and "form_wheel" in _hud and _hud.form_wheel and _hud.form_wheel.assign(_slot):
					break
				if _hud and "form_wheel" in _hud and _hud.form_wheel and _hud.form_wheel.has_method("cancel_wheel"):
					_hud.form_wheel.cancel_wheel()
			# the same animal key again turns back into the human
			if current_form.form_id == GameState.get_slot_form_id(_slot) and _slot > 1:
				request_transformation_by_id("human")
			else:
				request_transformation(_slot)
			break
	# Mouse wheel: next / previous quick form (inside the open form wheel it moves the selection instead)
	if not Input.is_action_pressed("form_wheel"):
		if Input.is_action_just_pressed("form_next"):
			cycle_quick_slot(1)
		elif Input.is_action_just_pressed("form_prev"):
			cycle_quick_slot(-1)
	
	# Story water and ledges / vines
	if swim.step(delta) or holds.step(delta):
		return
	
	# Deep water rules for non-Fish forms
	if in_deep_water and current_form.form_id != "fish":
		if current_form.form_id == "bird" and is_diving:
			_finish_dive(false)
			if current_hp > 0:
				_return_from_water()
				return
		elif current_form.form_id in FLIERS and not is_diving:
			# Bird can fly over water; if submerged while not diving, allow flying up or sinking if in no-fly
			if in_no_fly_zone:
				deep_water_timer += delta
				velocity.y = move_toward(velocity.y, deep_water_sink_speed, 300.0 * delta)
				if deep_water_timer >= deep_water_return_time:
					_return_from_water()
					return
		else:
			# Human, Bear, Fox, Tiger sink slowly, cannot jump or attack, return after timeout
			deep_water_timer += delta
			jump_buffer_timer = 0.0
			var input_axis := PlayerInput.get_axis("move_left", "move_right")
			velocity.x = move_toward(velocity.x, input_axis * (current_form.move_speed * 0.45), 600.0 * delta)
			velocity.y = move_toward(velocity.y, deep_water_sink_speed, 300.0 * delta)
			if deep_water_timer >= deep_water_return_time:
				_return_from_water()
				return
			move_and_slide()
			if Input.is_action_just_pressed("restart"):
				get_tree().reload_current_scene()
			return
	else:
		deep_water_timer = 0.0
	
	# Horizontal Movement & Dash / Flight / Dive / Swim
	if is_diving:
		dive_timer -= delta
		if aimed_target != null and is_instance_valid(aimed_target):
			dive_direction = (aimed_target.global_position - global_position).normalized()
		var d_speed = current_form.dive_speed if "dive_speed" in current_form else 750.0
		velocity = dive_direction * d_speed
	elif dive_stun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		if not is_on_floor():
			velocity.y += gravity * delta
	elif turbo_timer > 0.0:
		_process_turbo_swim(delta)
	elif is_dashing:
		dash_timer -= delta
		velocity.x = facing_direction * (_generic_dash_speed if _generic_dash else _form_val("dash_speed", 680.0))
		velocity.y = 0.0
		if not _generic_dash:
			_check_dash_over_gap()
		if dash_timer <= 0.0:
			_end_dash()
	elif current_form.handle_movement(self, delta):
		if is_aiming_dive:
			velocity *= 0.85
			_update_dive_aim()
	else:
		if current_form.form_id in FLIERS and in_no_fly_zone:
			jump_buffer_timer = 0.0
		
		var input_axis := PlayerInput.get_axis("move_left", "move_right")
		if _wall_jump_lock > 0.0:
			# just kicked off a wall: no steering back into it for a moment
			_wall_jump_lock -= delta
			input_axis = 0.0
		var max_speed: float = current_form.move_speed * GameState.cheat_value("speed")
		if guard.active and is_on_floor():
			max_speed *= guard.move_factor
		if weak:
			max_speed *= 0.5
		var grounded := is_on_floor()
		if input_axis != 0.0:
			facing_direction = signf(input_axis)
			update_facing_visuals()
			var accel: float = current_form.acceleration * ACCEL_MULT
			if velocity.x != 0.0 and signf(velocity.x) != input_axis:
				accel *= TURN_MULT   # snappy turnaround
			if not grounded and absf(velocity.x) > max_speed and signf(velocity.x) == input_axis:
				# carried momentum (dash / transform / wall jump) fades slowly in the air
				velocity.x = move_toward(velocity.x, input_axis * max_speed, AIR_MOMENTUM_DECAY * delta)
			else:
				velocity.x = move_toward(velocity.x, input_axis * max_speed, accel * delta)
		elif _wall_jump_lock <= 0.0:
			var fric: float = current_form.friction * FRICTION_MULT
			if not grounded:
				fric *= 0.35
			velocity.x = move_toward(velocity.x, 0.0, fric * delta)
		
		# Jump execution
		if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
			velocity.y = current_form.jump_velocity
			if guard.active and body.shell() != null and WizardTree.has("turtle_3") and spend_stamina(22.0):
				velocity.y *= 1.62       # the shell is a spring
				trigger_screen_shake(3.0, 0.12)
				ShockRing.spawn(get_parent(), global_position + Vector2(0, 22), Color(0.4, 1.0, 0.8), 34.0, 0.3, 3.0)
				_play_sfx("bear_push")
			jump_buffer_timer = 0.0
			coyote_timer = 0.0
			_play_sfx("jump")
		else:
			_process_wall_slide_jump(PlayerInput.get_axis("move_left", "move_right"), delta)
			_try_air_jump()
		
		# Variable jump height: release early to cut jump short
		if PlayerInput.is_action_just_released("jump") and velocity.y < 0.0:
			velocity.y *= 0.55
		
		# Gravity
		if not is_on_floor():
			var effective_gravity = gravity * GameState.cheat_value("gravity")
			if velocity.y > 0.0:
				effective_gravity *= fall_gravity_multiplier
			velocity.y += effective_gravity * delta
			if is_wall_sliding:
				velocity.y = minf(velocity.y, WALL_SLIDE_SPEED)
			if dash_tracking_gap:
				_check_dash_over_gap()
		_process_squirrel_glide(input_axis, delta)
		body.process_glide(input_axis, delta)
	
	# Grapple zip (Human) and Bear slam override normal movement
	if _grappling:
		_process_grapple(delta)
	elif _slamming:
		velocity = Vector2(0.0, SLAM_SPEED)
		_pogo_probe(true)
	# Physics move
	_last_fall_speed = velocity.y
	move_and_slide()
	_process_mole_digging(delta)
	
	# Landing & run-start detection for animation, dust particles & squash/stretch
	if is_on_floor() and not _was_on_floor:
		_anim_land_timer = 0.14
		_sprite_squash = Vector2(1.25, 0.78)
		if not _using_sprites and visuals_node:
			visuals_node.scale = Vector2(1.2, 0.8)
		_spawn_dust_puff(6)
		_play_sfx("land")
		if current_form and current_form.form_id == "bear" and _last_fall_speed > 420.0 and get_parent():
			ShockRing.spawn(get_parent(), global_position + Vector2(0, current_form.collider_size.y * 0.5), Color(0.85, 0.8, 0.7), 22.0, 0.25, 1.0)
			trigger_screen_shake(screen_shake_intensity * 0.3, 0.1)
	elif not is_on_floor() and _was_on_floor and velocity.y < 0.0:
		_sprite_squash = Vector2(0.82, 1.2)
		_spawn_dust_puff(3)
		if not _using_sprites and visuals_node:
			visuals_node.scale = Vector2(0.85, 1.2)
	
	var is_running_now: bool = is_on_floor() and absf(velocity.x) > 35.0
	if is_running_now and not _was_running_on_floor and _was_on_floor:
		_spawn_dust_puff(4)
	_process_footsteps(is_running_now, delta)
	_was_running_on_floor = is_running_now
	_was_on_floor = is_on_floor()
	
	_update_animation(delta)
	
	# Check if active dive hit terrain or timed out
	if is_diving and (is_on_floor() or is_on_wall() or is_on_ceiling() or dive_timer <= 0.0):
		_finish_dive(false)
	
	# Check heavy box pushing
	_handle_pushing()
	
	# Check if Fox dash crossed a gap and landed on a new platform
	if dash_tracking_gap and is_on_floor():
		if dash_crossed_gap:
			var landed_rid = _get_current_floor_rid()
			if landed_rid != dash_start_floor_rid or not dash_start_floor_rid.is_valid():
				situation_changed.emit("fox_dash_gap")
			dash_tracking_gap = false
			dash_crossed_gap = false
		elif not is_dashing:
			dash_tracking_gap = false
			dash_crossed_gap = false
	
	# Human "Sharp Eye" upgrade: nearby secrets shimmer
	if (current_form.form_id == "human" and _has_upg("human_sharp_eye")) or (current_form.form_id == "mole" and _has_upg("mole_tunnel_sense")):
		_sharp_eye_timer -= delta
		if _sharp_eye_timer <= 0.0:
			_sharp_eye_timer = 0.3
			_reveal_nearby_secrets()
	
	if weak:
		_attack_buffer = 0.0
		if PlayerInput.is_action_just_pressed("interact"):
			handle_interact()
		for a in ["attack", "dash", "dive_attack"]:
			if PlayerInput.is_action_just_pressed(a):
				_show_feedback(tr("No strength..."), Color(0.7, 0.75, 0.85))
		return
	
	# Actions
	# Attack with a short input buffer, so mashing during recovery chains the next hit cleanly
	if PlayerInput.is_action_just_pressed("attack") and _wants_down_strike():
		_attack_buffer = 0.0
		if current_form.form_id == "bear" or body.shell() != null:
			_start_slam()
		else:
			perform_down_strike()
	elif PlayerInput.is_action_just_pressed("attack"):
		if attack_cooldown_timer <= 0.0:
			current_form.attack(self)
		else:
			_attack_buffer = 0.22
	elif _attack_buffer > 0.0 and attack_cooldown_timer <= 0.0:
		_attack_buffer = 0.0
		current_form.attack(self)
	
	if PlayerInput.is_action_just_pressed("dash"):
		current_form.special_action(self)
	
	# Heavy attack (RMB / L). The Bird in the air aims its dive instead.
	if current_form.form_id == "bird" and (not is_on_floor() or is_aiming_dive):
		if PlayerInput.is_action_just_pressed("dive_attack"):
			_begin_dive_aim()
		elif PlayerInput.is_action_just_released("dive_attack") and is_aiming_dive:
			_launch_dive()
	elif PlayerInput.is_action_just_pressed("dive_attack"):
		if attack_cooldown_timer <= 0.0:
			perform_heavy_attack()
		else:
			_heavy_buffer = 0.25
	elif _heavy_buffer > 0.0 and attack_cooldown_timer <= 0.0:
		_heavy_buffer = 0.0
		perform_heavy_attack()
	
	if PlayerInput.is_action_just_pressed("interact"):
		handle_interact()
	
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()

func set_free_switching(enabled: bool) -> void:
	free_switching = enabled
	free_switching_changed.emit(enabled)

## Point the camera at a spot for a moment (boss intros), then glide back.
func focus_camera_on(world_pos: Vector2, duration: float) -> void:
	_cam_focus_pos = world_pos
	_cam_focus_timer = duration

func set_camera_limits(left: int, top: int, right: int, bottom: int) -> void:
	if camera:
		camera.limit_left = left
		camera.limit_top = top
		camera.limit_right = right
		camera.limit_bottom = bottom

func set_in_no_fly_zone(entered: bool) -> void:
	if entered:
		no_fly_zone_count += 1
	else:
		no_fly_zone_count = maxi(0, no_fly_zone_count - 1)
	in_no_fly_zone = no_fly_zone_count > 0
	emit_flight_status()

func set_in_deep_water(entered: bool) -> void:
	if entered:
		if deep_water_count == 0:
			water_entry_safe_pos = last_safe_ground_pos if last_safe_ground_pos != Vector2.ZERO else global_position
			deep_water_timer = 0.0
			_spawn_water_splash()
			_play_sfx("water_splash")
		deep_water_count += 1
	else:
		deep_water_count = maxi(0, deep_water_count - 1)
		if deep_water_count == 0:
			deep_water_timer = 0.0
			# Fish swimming up out of the water leaps out (so it can reach the bank)
			if current_form and current_form.form_id == "fish" and velocity.y < -100.0:
				velocity.y = minf(velocity.y, -380.0 * (1.35 if _has_upg("fish_leap") else 1.0))
			_spawn_water_splash()
			_play_sfx("water_splash")
	in_deep_water = deep_water_count > 0

func _return_from_water() -> void:
	deep_water_timer = 0.0
	velocity = Vector2.ZERO
	global_position = water_entry_safe_pos
	_show_feedback("Returned to shore!", Color(0.4, 0.85, 1.0))

func emit_flight_status() -> void:
	var is_bird = (current_form != null and current_form.form_id in FLIERS)
	var is_limited = false
	var max_t = 0.0
	if is_bird and "flight_time_limited" in current_form:
		is_limited = current_form.flight_time_limited
		max_t = current_form.max_flight_time
	flight_status_changed.emit(is_bird, is_limited, flight_time_remaining, max_t, in_no_fly_zone)

func respawn_at(pos: Vector2) -> void:
	if holds.busy():
		holds._let_go(0.3)
	swim.air = Swimming.BREATH
	if beast:
		beast.reset()
	_slamming = false
	_end_grapple(false)
	if is_dashing:
		_end_dash()
	_cancel_dive_state()
	dash_tracking_gap = false
	dash_crossed_gap = false
	turbo_timer = 0.0
	invuln_timer = 0.0
	if visuals_node:
		visuals_node.modulate.a = 1.0
	velocity = Vector2.ZERO
	global_position = pos
	hp_frac = 1.0
	_sync_hp()
	current_stamina = max_stamina
	stamina_changed.emit(current_stamina, max_stamina)
	_show_feedback("RESPAWNED", Color(0.4, 0.9, 1.0))

func heal_full() -> void:
	if hp_frac < 1.0:
		hp_frac = 1.0
		_sync_hp()
		_show_feedback("HP FULL!", Color(0.3, 1.0, 0.5))

const SKIN_SHADER = preload("res://assets/shaders/player_skin.gdshader")

## Unlockable skins are a palette shader on the sprite (works for every form).
func _apply_skin(id: String) -> void:
	if anim_sprite == null:
		return
	var idx: int = int(GameState.SKINS.get(id, ["", "", 0])[2])
	if idx == 0:
		anim_sprite.material = null
		return
	var m := ShaderMaterial.new()
	m.shader = SKIN_SHADER
	m.set_shader_parameter("skin", idx)
	anim_sprite.material = m

## Heal part of the shared health (berries).
func heal_fraction(amount: float) -> void:
	if hp_frac <= 0.0:
		return
	hp_frac = minf(1.0, hp_frac + amount)
	_sync_hp()
	_flash_color(Color(1.0, 0.5, 0.6, 0.25), Color(1.3, 0.95, 1.0), 0.2)

## Recompute hearts for the current form from the shared health fraction.
func _sync_hp() -> void:
	if current_form and "max_hp" in current_form:
		max_hp = current_form.max_hp
	if hp_frac <= 0.0:
		current_hp = 0
	else:
		current_hp = clampi(ceili(hp_frac * max_hp - 0.01), 1, max_hp)
	hp_changed.emit(current_hp, max_hp)

## Use stamina if there is enough of it
func spend_stamina(amount: float) -> bool:
	if GameState.cheat("stamina"):
		return true
	if current_stamina < amount:
		return false
	current_stamina -= amount
	stamina_changed.emit(current_stamina, max_stamina)
	return true

func take_player_damage(amount: int, source: String = "") -> void:
	if is_transform_intro or amount <= 0 or GameState.cheat("god") or story_safe:
		return
	# Self-inflicted dive recoil always applies; everything else respects i-frames
	if source != "Dive Recoil":
		if invuln_timer > 0.0:
			return
		invuln_timer = hurt_invuln_duration
	_anim_hurt_timer = 0.25
	if beast:
		beast.on_hurt()
	if bite:
		bite.cancel()       # a blow from the side opens the jaws
	_play_sfx("hurt")
	Settings.rumble(0.4, 0.7, 0.25)
	var taken := float(amount)
	if source != "Dive Recoil" and current_form and current_form.form_id == "bear" and _has_upg("bear_thick_hide"):
		taken *= 0.6
	if current_form and current_form.form_id == "bear" and WizardTree.has("bear_3"):
		taken *= 0.6
	hp_frac = maxf(0.0, hp_frac - taken / float(maxi(1, max_hp)))
	if hp_frac < 0.001:
		hp_frac = 0.0
	_sync_hp()
	_flash_damage()
	if current_hp <= 0:
		player_died.emit()

## Enemy contact: damage + knockback away from the enemy (ignored while dashing/diving/invulnerable)
func take_enemy_hit(amount: int, from_pos: Vector2, source: String = "Enemy", enemy: Node = null) -> bool:
	# Landing on top of an enemy = stomp instead of getting hurt
	if enemy != null and _try_stomp(enemy):
		return false
	if _stomp_grace > 0.0:
		return false
	if invuln_timer > 0.0 or is_transform_intro or is_dashing or is_diving or turbo_timer > 0.0:
		return false
	if guard.try_block(amount, from_pos, enemy):
		return false
	var dir: float = signf(global_position.x - from_pos.x)
	if dir == 0.0:
		dir = -facing_direction
	if is_climbing:
		is_climbing = false
		climb_detach_timer = 0.2
	velocity = Vector2(dir * hurt_knockback.x, hurt_knockback.y)
	_break_style()
	_show_feedback(tr("-%d HP") % amount, Color(1.0, 0.35, 0.3))
	trigger_screen_shake(screen_shake_intensity * 0.6, screen_shake_duration)
	take_player_damage(amount, source)
	return true

func _flash_damage() -> void:
	_flash_color(Color(1.0, 0.25, 0.25), Color(2.2, 0.6, 0.6), 0.2)

## Flashes the placeholder rect AND the sprite (the rect is hidden when sprites are used)
func _flash_color(rect_color: Color, sprite_modulate: Color, duration: float) -> void:
	if not current_form:
		return
	if body_visual:
		body_visual.color = rect_color
		var tween = create_tween()
		tween.tween_property(body_visual, "color", current_form.form_color, duration)
	if anim_sprite and _using_sprites:
		if _flash_tween and _flash_tween.is_valid():
			_flash_tween.kill()
		anim_sprite.modulate = sprite_modulate
		_flash_tween = create_tween()
		_flash_tween.tween_property(anim_sprite, "modulate", Color.WHITE, duration)

## Transformation Request via Quick Slot (1..4)
## Swap back to the form used before the current one (tap Q).
func swap_to_previous_form() -> bool:
	if previous_form_id.is_empty() or (current_form and previous_form_id == current_form.form_id):
		return false
	return request_transformation_by_id(previous_form_id)

## Mouse wheel: step through quick slots 1-4 (skipping empty/locked ones).
func cycle_quick_slot(step: int) -> void:
	var cur := -1
	for i in range(1, 5):
		if current_form and GameState.get_slot_form_id(i) == current_form.form_id:
			cur = i
	if cur < 0:
		cur = 1 if step > 0 else 2
	for n in range(1, 5):
		var idx := ((cur - 1 + step * n) % 4 + 4) % 4 + 1
		var fid := GameState.get_slot_form_id(idx)
		if fid.is_empty() or not available_forms.has(fid):
			continue
		var f = available_forms[fid]
		if "unlocked" in f and not f.unlocked:
			continue
		request_transformation(idx)
		return

func request_transformation(slot_index: int) -> bool:
	var form_id = GameState.get_slot_form_id(slot_index)
	if form_id.is_empty():
		return false
	return request_transformation_by_id(form_id)

## Transformation Request by Form ID with Stamina & Collision Overlap checks
func request_transformation_by_id(form_id: String) -> bool:
	if not available_forms.has(form_id):
		return false
	if GameState.only_form != "" and form_id != GameState.only_form:
		return false
	
	var target_form: Resource = available_forms[form_id]
	if "unlocked" in target_form and not target_form.unlocked:
		return false
	if target_form == current_form:
		return false # Already in this form
	if beast and beast.refuses(form_id):
		return false
	
	# Switch-cancel: right after landing a hit the next animal switch is instant and free
	var cancel_switch: bool = _cancel_window > 0.0 and current_form != null
	if transform_cooldown_timer > 0.0 and not cancel_switch:
		return false
	
	# 1. Stamina Check
	var cost = 0.0 if (free_switching or cancel_switch) else target_form.stamina_cost
	# FORM CHAIN: switching in the middle of a string costs half
	if cost > 0.0 and _combo_step_timer > 0.0 and not _string.is_empty():
		cost *= 0.5
	var in_air := not is_on_floor() and not in_deep_water and not swim.active and not is_climbing
	if in_air:
		cost *= 0.5
	if current_stamina < cost:
		_show_feedback("NOT ENOUGH STAMINA!", Color(1.0, 0.3, 0.3))
		transformation_refused.emit(tr("NOT ENOUGH STAMINA (%d needed)") % int(cost))
		return false
	
	# 2. Collision Check: Does target collider fit without overlapping solid geometry?
	var current_bottom_y = global_position.y + (current_form.collider_size.y / 2.0)
	var target_center_y = current_bottom_y - (target_form.collider_size.y / 2.0)
	var test_position = Vector2(global_position.x, target_center_y)
	
	if not can_fit_form_at(target_form, test_position):
		# Standing right next to a wall? Try sliding sideways a little so the bigger form fits.
		var fitted := false
		var max_shift: float = maxf(0.0, (target_form.collider_size.x - current_form.collider_size.x) * 0.5) + 2.0
		for shift in [max_shift, -max_shift]:
			var alt = test_position + Vector2(shift, 0.0)
			if can_fit_form_at(target_form, alt):
				test_position = alt
				fitted = true
				break
		if not fitted:
			_show_feedback("CANNOT TRANSFORM: BLOCKED!", Color(1.0, 0.25, 0.25))
			transformation_refused.emit("BLOCKED: NOT ENOUGH SPACE")
			return false
	
	# Checks passed: Deduct stamina and apply transformation
	current_stamina -= cost
	stamina_changed.emit(current_stamina, max_stamina)
	transform_cooldown_timer = transform_cooldown
	
	# Reposition so feet stay at the exact same ground level
	global_position = test_position
	if current_form:
		previous_form_id = current_form.form_id
	
	# Apply form
	apply_form(target_form, true)
	GameState.stat_add("switches")
	GameState.stat_add("form_" + target_form.form_id)
	
	# If transformed away from Human while holding an item, drop it
	if held_item and not current_form.can_pick_up:
		var drop_pos = global_position + Vector2(facing_direction * 24.0, 0.0)
		held_item.on_drop(drop_pos)
		held_item = null
		update_held_item_visual()
	
	if in_air:
		_air_change(previous_form_id)
	if cancel_switch:
		_on_switch_cancel(previous_form_id, target_form.form_id)
	arrival.strike(target_form.form_id)
	_on_transform_in_string()
	
	# Start Chain Window for Stamina Refund
	if cost > 0.0:
		chain_window_active = true
		chain_window_timer = chain_window_duration
		last_transformation_cost = cost
		pending_refund_eligible = true
		chain_window_updated.emit(true, chain_window_timer, chain_window_duration)
	
	return true

## Changing in the air: every animal that has not been in this leap yet brings its own jump, dash or
## wings, and a small push up. The leap ends on the ground.
var _air_forms: Array = []

func _air_change(from_id: String) -> void:
	if _air_forms.is_empty():
		_air_forms.append(from_id)
	if current_form.form_id in _air_forms:
		return
	_air_forms.append(current_form.form_id)
	refill_air_actions()
	velocity.y = minf(velocity.y, -190.0)
	coyote_timer = 0.0
	jump_buffer_timer = 0.0
	var n := _air_forms.size() - 1
	if get_parent():
		ShockRing.spawn(get_parent(), global_position, current_form.form_color.lightened(0.35), 24.0 + n * 7.0, 0.3, 2.0 + n * 0.5)
	if n >= 2:
		current_stamina = minf(max_stamina, current_stamina + 6.0 * n)
		stamina_changed.emit(current_stamina, max_stamina)
		_show_feedback(tr("LEAP x%d") % n, Color(0.7, 0.95, 1.0))
		_play_sfx("spark")
		GameState.stats["best_leap"] = maxi(int(GameState.stats.get("best_leap", 0)), n)

## A gate in the air (FormGate) turns the hero into its animal: free, at once, with all the speed
func through_gate(form_id: String) -> bool:
	if not available_forms.has(form_id) or is_transform_intro:
		return false
	var f: Resource = available_forms[form_id]
	if current_form != f:
		var feet: float = global_position.y + current_form.collider_size.y * 0.5
		var at := Vector2(global_position.x, feet - f.collider_size.y * 0.5)
		if not can_fit_form_at(f, at):
			at.y = global_position.y
			if not can_fit_form_at(f, at):
				return false
		var v := velocity
		global_position = at
		previous_form_id = current_form.form_id
		GameState.mark_form_seen(form_id)
		apply_form(f, true)
		velocity = v
	refill_air_actions()
	if not is_on_floor():
		velocity.y = minf(velocity.y, -210.0)
	_air_forms = [form_id]
	return true

func can_fit_form_at(form: Resource, test_pos: Vector2) -> bool:
	var space_state = get_world_2d().direct_space_state
	var test_shape = RectangleShape2D.new()
	# Inset slightly (1 px) to avoid false positives against the floor we are standing on
	test_shape.size = form.collider_size - Vector2(2.0, 2.0)
	
	var query = PhysicsShapeQueryParameters2D.new()
	query.shape = test_shape
	query.transform = Transform2D(0.0, test_pos)
	query.collision_mask = collision_mask # Solid platforms/walls (layer 2)
	query.exclude = [get_rid()]
	
	var results = space_state.intersect_shape(query, 1)
	return results.is_empty()

func apply_form(form: Resource, is_transform: bool = false) -> void:
	_slamming = false
	if _grappling:
		_end_grapple(true)
	if current_form and current_form.has_method("on_exit"):
		current_form.on_exit(self)
	
	# Transforming out of a dash keeps all the speed (dash-cancel momentum)
	if is_dashing and (form.form_id != "fox" or _generic_dash):
		_end_dash(true)
		dash_tracking_gap = false
		dash_crossed_gap = false
	
	# Cancel active dive/aim if transforming out of Bird
	if (is_aiming_dive or is_diving) and form.form_id != "bird":
		_cancel_dive_state()
	if is_climbing and form.form_id != "tiger":
		is_climbing = false
	
	current_form = form
	if current_form.has_method("on_enter"):
		current_form.on_enter(self)
	_sync_hp()
	
	# Update collider and body visuals
	if shape_resource:
		shape_resource.size = current_form.collider_size
	
	if body_visual:
		body_visual.size = current_form.collider_size
		body_visual.position = -current_form.collider_size / 2.0
		body_visual.color = current_form.form_color
	
	# Load SpriteFrames for this form (cached) or fall back to placeholder
	_load_form_sprites(current_form)
	
	update_facing_visuals()
	update_state_label()
	
	if is_transform and current_form.form_id == "bear" and WizardTree.has("bear_2") and beast:
		beast.roar()
	if is_transform:
		var is_first_time: bool = not GameState.has_seen_form(current_form.form_id)
		if is_first_time:
			GameState.mark_form_seen(current_form.form_id)
			_start_first_transform_intro()
		else:
			_start_short_transform()
	
	emit_flight_status()
	form_changed.emit(current_form)

## Situation Changed event handling for Refund Mechanic
func on_situation_changed(source: String) -> void:
	if chain_window_active and pending_refund_eligible and last_transformation_cost > 0.0:
		# Refund stamina in full!
		current_stamina = minf(max_stamina, current_stamina + last_transformation_cost)
		pending_refund_eligible = false
		stamina_changed.emit(current_stamina, max_stamina)
		
		# Visual cues
		refund_triggered.emit(last_transformation_cost, source)
		_show_feedback(tr("+REFUND! (+%d)") % int(last_transformation_cost), Color(0.2, 1.0, 0.4))
		_flash_refund()
		_play_sfx("refund")
		if enable_refund_sparkles and get_parent():
			ParticleBurstClass.spawn_at(get_parent(), global_position, 12, Color(0.25, 1.0, 0.55), Color(0.95, 1.0, 0.5), 40.0, 115.0, 0.4, 3, -40.0)

func _load_form_sprites(form: Resource) -> void:
	if not anim_sprite or form == null:
		return
	var fid = form.form_id if form.sprite_folder == "" else form.sprite_folder
	if fid == "human" and "use_female_variant" in form and form.use_female_variant:
		fid = "human_female"
	if not _sprite_frames_cache.has(fid):
		var folder = "res://assets/sprites/" + fid
		_sprite_frames_cache[fid] = SpriteLoaderClass.build_sprite_frames(folder, form.frame_size, form.animations)
	
	var sf: SpriteFrames = _sprite_frames_cache[fid]
	if sf != null:
		_using_sprites = true
		anim_sprite.sprite_frames = sf
		anim_sprite.visible = true
		# Align bottom of sprite with bottom of collider
		anim_sprite.position = Vector2(0.0, (form.collider_size.y / 2.0) - (form.frame_size.y / 2.0))
		if "centered" in form and form.centered:
			anim_sprite.position.y = 0.0
		if body_visual:
			body_visual.visible = false
		if eye_visual:
			eye_visual.visible = false
	else:
		_using_sprites = false
		anim_sprite.visible = false
		if body_visual:
			body_visual.visible = true
		if eye_visual:
			eye_visual.visible = true

var weapon_anim: String = ""
var weapon_anim_left: float = 0.0

## Start an attack animation from its first frame, stretched to "time" seconds
func restart_anim(anim: String, time: float) -> void:
	weapon_anim = anim
	weapon_anim_left = time
	if anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation(anim):
		anim_sprite.play(anim)
		anim_sprite.frame = 0
		var sf := anim_sprite.sprite_frames
		anim_sprite.speed_scale = (sf.get_frame_count(anim) / sf.get_animation_speed(anim)) / maxf(0.05, time)

func _update_animation(delta: float) -> void:
	weapon_anim_left = maxf(0.0, weapon_anim_left - delta)
	if anim_sprite.speed_scale != 1.0 and anim_sprite.animation != weapon_anim:
		anim_sprite.speed_scale = 1.0
	if current_form == null:
		return
	
	var target_anim: String = "idle"
	if story_anim != "":
		target_anim = story_anim
	elif holds.busy():
		target_anim = holds.anim()
	elif _swim_anim != "":
		target_anim = "hurt" if _anim_hurt_timer > 0.0 else _swim_anim
	elif is_transform_intro:
		target_anim = "transform_intro"
	elif is_dashing:
		target_anim = "dash"
	elif is_diving:
		target_anim = "dive"
	elif is_climbing:
		target_anim = "scramble" if current_form.form_id == "human" else "climb"
	elif _anim_attack_timer > 0.0:
		target_anim = _anim_attack_name
	elif _slamming and _shell_slam:
		target_anim = "shell_slam"
	elif guard.active:
		target_anim = "shell" if body.shell() != null else "block"
	elif is_digging:
		target_anim = "dig"
	elif _anim_hurt_timer > 0.0:
		target_anim = "hurt"
	elif _anim_land_timer > 0.0:
		target_anim = "land"
	elif current_form.form_id in FLIERS and not is_on_floor():
		target_anim = "fly"
	elif is_gliding:
		target_anim = "glide"
	elif current_form.form_id == "fish":
		if in_deep_water:
			target_anim = "swim"
		elif absf(velocity.x) > 5.0 or not is_on_floor():
			target_anim = "flop"
	elif not is_on_floor():
		target_anim = "jump" if velocity.y < 0.0 else "fall"
	elif absf(velocity.x) > 10.0:
		target_anim = "run"
	
	if _using_sprites and anim_sprite and anim_sprite.sprite_frames:
		anim_sprite.flip_h = (facing_direction < 0.0)
		var sf = anim_sprite.sprite_frames
		if target_anim in ["swim", "tread"] and not sf.has_animation(target_anim):
			target_anim = "run"
		var play_anim = target_anim if sf.has_animation(target_anim) else ("attack" if (target_anim in ["punch", "smash", "cut", "throw"] and sf.has_animation("attack")) else "idle")
		if sf.has_animation(play_anim) and anim_sprite.animation != play_anim:
			anim_sprite.play(play_anim)
	elif visuals_node:
		# Procedural fallback motion on placeholder ColorRect
		visuals_node.scale = visuals_node.scale.lerp(Vector2.ONE, minf(1.0, 14.0 * delta))
		if target_anim == "idle":
			_idle_bob_time += delta * 4.0
			visuals_node.position.y = sin(_idle_bob_time) * 1.2
		else:
			visuals_node.position.y = 0.0

func _start_first_transform_intro() -> void:
	is_transform_intro = true
	transform_intro_timer = first_transform_duration
	_intro_slowmo_timer = first_transform_slowmo_time
	if not Input.is_action_pressed("form_wheel"):
		Engine.time_scale = first_transform_slowmo_scale
	_flash_transformation()
	_play_sfx("transform_first")
	if get_parent():
		ShockRing.spawn(get_parent(), global_position, current_form.form_color.lightened(0.3), 48.0, 0.5, 3.0)
		ShockRing.spawn(get_parent(), global_position, Color.WHITE, 30.0, 0.35, 1.0)
	if visuals_node:
		visuals_node.scale = Vector2(1.35, 1.35)
		var tw = create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_property(visuals_node, "scale", Vector2(0.92, 1.08), 0.18)
		tw.tween_property(visuals_node, "scale", Vector2(1.12, 0.92), 0.18)
		tw.tween_property(visuals_node, "scale", Vector2.ONE, 0.25)
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent(), global_position, 18, current_form.form_color, Color.WHITE, 45.0, 150.0, 0.55, 4, 110.0)
	_show_feedback(tr("NEW FORM: %s!") % tr(current_form.display_name).to_upper(), Color(1.0, 0.92, 0.45))
	if _using_sprites and anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("transform_intro"):
		anim_sprite.play("transform_intro")

func _end_transform_intro() -> void:
	is_transform_intro = false
	transform_intro_timer = 0.0
	_intro_slowmo_timer = 0.0
	if not Input.is_action_pressed("form_wheel"):
		Engine.time_scale = 1.0
	if visuals_node:
		visuals_node.scale = Vector2.ONE

## Footstep sounds (heavier for the Bear) and a little dust every other step.
var _step_dist: float = 0.0
var _last_fall_speed: float = 0.0
var _step_count: int = 0

func _process_footsteps(running: bool, delta: float) -> void:
	if current_form == null or current_form.form_id in ["fish", "bird", "dragon"] or in_deep_water:
		return
	var heavy: bool = current_form.form_id == "bear"
	var stride: float = 30.0 if heavy else (16.0 if current_form.form_id in ["squirrel", "fox"] else 26.0)
	if not running:
		_step_dist = stride * 0.6
		return
	_step_dist += absf(velocity.x) * delta
	if _step_dist < stride:
		return
	_step_dist = 0.0
	_step_count += 1
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_pitch"):
		am.play_sfx_pitch("step_heavy" if heavy else "step", randf_range(0.88, 1.15), -4.0 if heavy else -8.0)
	if _step_count % 2 == 0 or heavy:
		_spawn_dust_puff(3 if heavy else 2)

func _start_short_transform() -> void:
	_short_transform_timer = short_transform_duration
	_flash_transformation()
	if get_parent():
		ShockRing.spawn(get_parent(), global_position, current_form.form_color.lightened(0.3), 26.0, 0.25, 2.0)
	_play_sfx("transform_short")
	if visuals_node:
		visuals_node.scale = Vector2(1.18, 0.85)
		var tw = create_tween()
		tw.tween_property(visuals_node, "scale", Vector2.ONE, short_transform_duration)
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent(), global_position, 7, current_form.form_color, Color.WHITE, 30.0, 85.0, 0.22, 3, 120.0)

func _spawn_dust_puff(count: int = 5) -> void:
	if not enable_dust_particles or get_parent() == null or current_form == null:
		return
	var feet_pos := global_position + Vector2(0.0, current_form.collider_size.y * 0.5 - 2.0)
	ParticleBurstClass.spawn_at(get_parent(), feet_pos, count, Color(0.78, 0.74, 0.66, 0.9), Color(0.92, 0.9, 0.84, 0.85), 18.0, 55.0, 0.24, 2, -20.0, Vector2.UP, 140.0)

func _spawn_water_splash() -> void:
	if not enable_water_splash_particles or get_parent() == null:
		return
	ParticleBurstClass.spawn_at(get_parent(), global_position, 10, Color(0.4, 0.82, 1.0, 0.95), Color.WHITE, 35.0, 105.0, 0.35, 3, 220.0, Vector2.UP, 130.0)

func trigger_hitstop(duration: float = 0.055) -> void:
	if not enable_hitstop or is_transform_intro or Input.is_action_pressed("form_wheel"):
		return
	_hitstop_timer = duration
	Engine.time_scale = 0.08

var _slow_t := 0.0

func slow(time: float) -> void:
	if enable_hitstop and not is_transform_intro:
		_slow_t = time

## After a parry: the next hit is twice as strong and the change of the animal is free
var _riposte := 0.0

func open_riposte() -> void:
	_riposte = 1.7
	_cancel_window = 1.4
	attack_cooldown_timer = 0.0

func trigger_screen_shake(intensity: float = 4.5, duration: float = 0.16) -> void:
	if not enable_screen_shake or GameState.reduce_screen_shake:
		return
	_shake_strength = intensity
	_shake_timer = duration

func _play_sfx(event_name: String) -> void:
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx(event_name)

func _flash_transformation() -> void:
	_flash_color(Color.WHITE, Color(2.5, 2.5, 2.5), 0.12)

func _flash_refund() -> void:
	_flash_color(Color(0.3, 1.0, 0.5), Color(0.8, 2.0, 1.0), 0.25)

func _show_feedback(text: String, text_color: Color) -> void:
	if not feedback_label:
		return
	feedback_label.text = text
	feedback_label.add_theme_color_override("font_color", text_color)
	feedback_label.add_theme_constant_override("outline_size", 4)
	feedback_label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.08, 0.9))
	feedback_label.visible = true
	feedback_label.position = Vector2(-80.0, -current_form.collider_size.y / 2.0 - 32.0)
	var tween = create_tween()
	tween.tween_property(feedback_label, "position:y", feedback_label.position.y - 20.0, 0.8)
	tween.parallel().tween_property(feedback_label, "modulate:a", 0.0, 0.8).from(1.0)
	tween.tween_callback(func(): feedback_label.visible = false)

func update_facing_visuals() -> void:
	if eye_visual and current_form:
		var eye_size = Vector2(4, 4)
		eye_visual.size = eye_size
		var half_w = current_form.collider_size.x / 2.0
		var eye_x = (half_w - 6.0) if facing_direction > 0.0 else (-half_w + 2.0)
		eye_visual.position = Vector2(eye_x, -current_form.collider_size.y / 2.0 + 8.0)
	
	update_held_item_visual()

func update_held_item_visual() -> void:
	if not held_item_visual:
		return
	
	if held_item != null and current_form != null and current_form.can_pick_up:
		held_item_visual.visible = true
		held_item_visual.color = held_item.item_color
		held_item_visual.size = held_item.item_size
		var x_offset = (current_form.collider_size.x / 2.0 + 4.0) * facing_direction
		if facing_direction < 0.0:
			x_offset -= held_item.item_size.x
		held_item_visual.position = Vector2(x_offset, -held_item.item_size.y / 2.0)
	else:
		held_item_visual.visible = false

func update_state_label() -> void:
	if not state_label or current_form == null:
		return
	state_label.visible = show_debug_label
	var item_str = "None"
	if held_item and current_form.can_pick_up:
		item_str = "%s (+%d)" % [held_item.item_name, held_item.damage_bonus]
	state_label.text = "[%s]\nHeld: %s" % [current_form.display_name, item_str]

## Human Form: Melee Punch
func perform_human_punch() -> void:
	if attack_cooldown_timer > 0.0:
		return
	if weapons.attack_light():
		return
	if body.attack_light():
		return
	
	attack_cooldown_timer = _form_val("punch_cooldown", 0.25)
	_play_sfx("human_punch")
	
	var damage: int = _form_val("punch_damage_unarmed", 1)
	var reach: float = _form_val("punch_reach_unarmed", 26.0)
	var hit_name = "Fist Punch"
	
	if held_item:
		damage += held_item.damage_bonus
		reach += held_item.reach_bonus
		hit_name = held_item.item_name + " Strike"
	
	_trigger_attack_hitbox(reach, current_form.collider_size.y * 0.75, damage, hit_name, Color(1.0, 0.9, 0.4, 0.8))

## Bear Form: Strong Smash
func perform_bear_smash() -> void:
	if attack_cooldown_timer > 0.0:
		return
	
	attack_cooldown_timer = _form_val("smash_cooldown", 0.45)
	_play_sfx("bear_smash")
	var dmg: int = _form_val("smash_damage", 3)
	var reach: float = _form_val("smash_reach", 36.0)
	if _has_upg("bear_heavy_smash"):
		dmg += 2
		reach += 6.0
	_trigger_attack_hitbox(reach, current_form.collider_size.y * 0.9, dmg, "Bear Smash", Color(0.9, 0.5, 0.2, 0.85))

## Fox Form: Quick Bite
func perform_fox_bite() -> void:
	if attack_cooldown_timer > 0.0:
		return
	
	attack_cooldown_timer = 0.2
	_play_sfx("human_punch")
	_trigger_attack_hitbox(22.0, current_form.collider_size.y, _form_val("bite_damage", 1), "Fox Bite", Color(1.0, 0.6, 0.2, 0.85))

## Flying Squirrel: hold jump while falling to glide (works in storm winds too).
## Upgrades: Long Glide (slower fall, faster glide) and Double Jump.
func _process_squirrel_glide(input_axis: float, delta: float) -> void:
	is_gliding = false
	if current_form == null or current_form.form_id != "squirrel":
		return
	if is_on_floor() or is_climbing or in_deep_water:
		_squirrel_air_jumps = 1 if _has_upg("squirrel_double_jump") else 0
		return
	# Double jump
	if jump_buffer_timer > 0.0 and coyote_timer <= 0.0 and _squirrel_air_jumps > 0:
		_squirrel_air_jumps -= 1
		jump_buffer_timer = 0.0
		velocity.y = current_form.jump_velocity * 0.85
		_play_sfx("jump")
		_spawn_dust_puff(3)
		return
	if PlayerInput.is_action_pressed("jump") and (velocity.y > 0.0 or in_updraft):
		is_gliding = true
		var long_glide := _has_upg("squirrel_long_glide")
		var max_fall: float = _form_val("glide_fall_speed", 60.0) * (0.6 if long_glide else 1.0)
		var speed: float = _form_val("glide_speed", 210.0) * (1.2 if long_glide else 1.0)
		velocity.y = minf(velocity.y, max_fall)
		var target := (input_axis if input_axis != 0.0 else facing_direction * 0.7) * speed
		velocity.x = move_toward(velocity.x, target, 900.0 * delta)

func perform_squirrel_bite() -> void:
	if attack_cooldown_timer > 0.0:
		return
	attack_cooldown_timer = 0.18
	_play_sfx("human_punch")
	_trigger_attack_hitbox(16.0, current_form.collider_size.y, _form_val("bite_damage", 1), "Squirrel Bite", Color(0.8, 0.65, 0.45, 0.85))

func perform_fish_bite() -> void:
	if attack_cooldown_timer > 0.0:
		return
	attack_cooldown_timer = 0.2
	_play_sfx("human_punch")
	_trigger_attack_hitbox(24.0, current_form.collider_size.y * 1.3, 2, "Fish Bite", Color(0.6, 0.95, 1.0, 0.85))

## Tiger Form: Fast Claw Attack & Wall Climb Helper
func perform_tiger_claw() -> void:
	if attack_cooldown_timer > 0.0:
		return
	var cd = current_form.claw_cooldown if "claw_cooldown" in current_form else 0.22
	var dmg = current_form.claw_damage if "claw_damage" in current_form else 2
	if _has_upg("tiger_strong_claws"):
		dmg += 1
	var reach = current_form.claw_reach if "claw_reach" in current_form else 30.0
	attack_cooldown_timer = cd
	_play_sfx("tiger_cut")
	_trigger_attack_hitbox(reach, current_form.collider_size.y * 0.9, dmg, "Tiger Claw", Color(1.0, 0.7, 0.2, 0.85))

func get_adjacent_climbable_wall_dir() -> int:
	if not climb_detector:
		return 0
	for body in climb_detector.get_overlapping_bodies():
		if body.is_in_group("climbable_walls"):
			return 1 if body.global_position.x > global_position.x else -1
	return 0

## Bird Form: Weak Peck
func perform_bird_peck() -> void:
	if attack_cooldown_timer > 0.0:
		return
	var cd = current_form.peck_cooldown if "peck_cooldown" in current_form else 0.2
	var dmg = current_form.peck_damage if "peck_damage" in current_form else 1
	var reach = current_form.peck_reach if "peck_reach" in current_form else 20.0
	attack_cooldown_timer = cd
	_play_sfx("bird_fly")
	_trigger_attack_hitbox(reach, current_form.collider_size.y, dmg, "Bird Peck", Color(1.0, 0.95, 0.4, 0.85))

## Bird Form: Dive Attack (Hold L to aim, release L to dive)
func _begin_dive_aim() -> void:
	if is_on_floor() or is_diving or dive_cooldown_timer > 0.0 or dive_stun_timer > 0.0:
		return
	is_aiming_dive = true
	_update_dive_aim()

func _update_dive_aim() -> void:
	var aim_range = current_form.dive_aim_range if "dive_aim_range" in current_form else 280.0
	var enemies = get_tree().get_nodes_in_group("enemies")
	var best_target: Node2D = null
	var best_score: float = 999999.0
	
	for enemy in enemies:
		if not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		if "is_dead" in enemy and enemy.is_dead:
			continue
		var to_enemy = enemy.global_position - global_position
		var dist = to_enemy.length()
		if dist > aim_range:
			continue
		# Prefer enemies in facing direction
		var facing_bonus = 0.0 if signf(to_enemy.x) == facing_direction or absf(to_enemy.x) < 20.0 else 80.0
		var score = dist + facing_bonus
		if score < best_score:
			best_score = score
			best_target = enemy
	
	aimed_target = best_target
	if dive_target_marker:
		if aimed_target != null:
			dive_target_marker.visible = true
			dive_target_marker.global_position = aimed_target.global_position
		else:
			dive_target_marker.visible = false

func _launch_dive() -> void:
	is_aiming_dive = false
	if dive_target_marker:
		dive_target_marker.visible = false
	
	if aimed_target != null and is_instance_valid(aimed_target):
		dive_direction = (aimed_target.global_position - global_position).normalized()
	else:
		dive_direction = Vector2.DOWN
	
	is_diving = true
	dive_timer = 0.45
	dive_cooldown_timer = current_form.dive_cooldown if "dive_cooldown" in current_form else 1.0
	_play_sfx("bird_dive")
	if dive_hitbox:
		dive_hitbox.set_deferred("monitoring", true)
	if body_visual:
		body_visual.color = Color(1.0, 0.5, 0.2)

func _on_dive_body_entered(body: Node2D) -> void:
	if not is_diving or body == self:
		return
	if body.has_method("take_damage"):
		var dmg = current_form.dive_damage if "dive_damage" in current_form else 3
		if _has_upg("bird_talons"):
			dmg += 2
		body.take_damage(dmg, "Bird Dive!")
		_dive_killed = not is_instance_valid(body) or ("is_dead" in body and body.is_dead)
		situation_changed.emit("damaged_enemy")
		_finish_dive(true)
		if _has_upg("bird_falcon"):
			# Falcon: bounce off the hit and dive again right away
			velocity = Vector2(-facing_direction * 60.0, -380.0)
			dive_cooldown_timer = 0.0
			dive_stun_timer = 0.0
			flight_time_remaining = maxf(flight_time_remaining, 1.0)

var _dive_killed := false

func _finish_dive(hit_enemy: bool) -> void:
	if not is_diving:
		return
	is_diving = false
	aimed_target = null
	if dive_hitbox:
		dive_hitbox.set_deferred("monitoring", false)
	if body_visual and current_form:
		body_visual.color = current_form.form_color
	
	trigger_hitstop(hitstop_duration)
	trigger_screen_shake(screen_shake_intensity, screen_shake_duration)
	
	# "Dive Break" upgrade: the impact shatters breakable walls / cracked floors around the bird
	if _has_upg("bird_dive_break"):
		_break_walls_around(30.0, "Dive Break")
	
	# Bird ALWAYS takes self-damage after a dive (hit or miss).
	# "Soft Landing" upgrade: a dive that hits an enemy costs no HP.
	var self_dmg: int = current_form.dive_self_damage if "dive_self_damage" in current_form else 1
	if hit_enemy and _has_upg("bird_soft_landing"):
		self_dmg = 0
	if _dive_killed and WizardTree.has("eagle_3"):
		self_dmg = 0
	_dive_killed = false
	velocity = Vector2(-facing_direction * 140.0, -210.0)
	dive_stun_timer = dive_stun_duration
	var msg = (tr("Dive Hit! -%d HP") % self_dmg if hit_enemy else tr("Dive Recoil! -%d HP") % self_dmg) if self_dmg > 0 else tr("Soft Landing!")
	_show_feedback(msg, Color(1.0, 0.4, 0.3))
	take_player_damage(self_dmg, "Dive Recoil")

func _cancel_dive_state() -> void:
	is_aiming_dive = false
	is_diving = false
	aimed_target = null
	if dive_target_marker:
		dive_target_marker.visible = false
	if dive_hitbox:
		dive_hitbox.set_deferred("monitoring", false)

## Fox Form: Horizontal Dash
func perform_fox_dash() -> void:
	if is_dashing:
		return
	var airborne: bool = not is_on_floor()
	if airborne:
		# One air dash normally; "Double Dash" upgrade allows a second one (ignores the cooldown)
		var max_air: int = 2 if _has_upg("fox_double_dash") else 1
		if air_dashes_used >= max_air:
			return
		if dash_cooldown_timer > 0.0 and not (_has_upg("fox_double_dash") and air_dashes_used == 1):
			return
		air_dashes_used += 1
	elif dash_cooldown_timer > 0.0:
		return
	
	is_dashing = true
	dash_timer = _form_val("dash_duration", 0.34)
	dash_cooldown_timer = _form_val("dash_cooldown", 0.55) * (0.6 if _has_upg("fox_light_paws") else 1.0)
	_play_sfx("fox_dash")
	dash_hit_enemies.clear()
	dash_tracking_gap = true
	dash_crossed_gap = false
	dash_start_floor_rid = _get_current_floor_rid() if is_on_floor() else RID()
	
	if dash_hitbox:
		dash_hitbox.set_deferred("monitoring", true)
	
	if body_visual:
		body_visual.color = Color(1.0, 0.8, 0.35)

func _end_dash(keep_momentum: bool = false) -> void:
	is_dashing = false
	if dash_hitbox:
		dash_hitbox.set_deferred("monitoring", false)
	if body_visual and current_form:
		body_visual.color = current_form.form_color
	if not keep_momentum:
		velocity.x *= 0.7 if _generic_dash else 0.6
	_generic_dash = false

func _check_dash_over_gap() -> void:
	if dash_crossed_gap:
		return
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0.0, 120.0))
	query.collision_mask = collision_mask # Solid platforms (layer 2)
	query.exclude = [get_rid()]
	var result = space_state.intersect_ray(query)
	if result.is_empty():
		dash_crossed_gap = true

func _get_current_floor_rid() -> RID:
	for i in get_slide_collision_count():
		var col = get_slide_collision(i)
		if col.get_normal().y < -0.7:
			return col.get_collider_rid()
	return RID()

func _handle_pushing() -> void:
	for i in get_slide_collision_count():
		var col = get_slide_collision(i)
		var collider = col.get_collider()
		if collider is HeavyBoxClass and absf(col.get_normal().x) > 0.7:
			var push_dir = -signf(col.get_normal().x)
			var force: float = current_form.push_force
			if current_form.form_id == "bear" and _has_upg("bear_strong_push"):
				force *= 1.6
			collider.try_push(push_dir, force, self)

func _on_dash_body_entered(body: Node2D) -> void:
	if not is_dashing or body == self or body in dash_hit_enemies:
		return
	# Without the "Dash Strike" upgrade the dash passes through enemies safely but deals no damage
	if body.has_method("take_damage") and (arrival.fox or _has_upg("fox_dash_strike")):
		dash_hit_enemies.append(body)
		body.take_damage(_form_val("dash_damage", 1) + (2 if arrival.fox else 0), "Fox Dash")
		if arrival.fox:
			if body.has_method("stagger"):
				body.stagger(0.8)
			trigger_hitstop(0.06)
			_play_sfx("attack_hit")
			_register_style_hit(false, true)
		situation_changed.emit("damaged_enemy")
		if _has_upg("fox_phantom"):
			# Phantom: slipping through an enemy readies a boosted strike
			attack_cooldown_timer = 0.0
			_switch_strike = SWITCH_STRIKE_TIME
			_show_feedback(tr("PHANTOM!"), Color(1.0, 0.7, 0.4))

func _trigger_attack_hitbox(reach: float, height: float, damage: int, hit_name: String, col: Color) -> void:
	# --- Strings mix light (L) and heavy (H) hits, across animals:
	#   L L L        light string, 3rd hit is the FINISHER
	#   H then L     quick FOLLOW-UP
	#   L H          LAUNCHER: knocks the enemy up, you hop after it
	#   L L H        CRUSHER: huge finisher with a shockwave
	#   H H          DOUBLE HEAVY
	var kind: String = _next_kind
	_next_kind = "L"
	var opts: Dictionary = _heavy_opts
	_heavy_opts = {}
	if _combo_step_timer <= 0.0:
		_string.clear()
	var mult := 1.0
	var finisher := false
	var launch := false
	var move := ""
	var fx_kind: String = opts.get("fx", "arc")
	var claws := fx_kind == "claws"
	var both_sides: bool = opts.get("both_sides", false)
	var last := "" if _string.is_empty() else str(_string[-1])
	if kind == "L":
		var n := 0
		for i in range(_string.size() - 1, -1, -1):
			if _string[i] == "L":
				n += 1
			else:
				break
		var step := n % 3
		mult = COMBO_STEP_MULT[step]
		finisher = step == 2
		if last == "H":
			mult = 1.3
			move = "FOLLOW-UP"
			attack_cooldown_timer *= 0.6
		if finisher:
			move = "FINISHER"
			if not claws:
				fx_kind = "heavy"
		combo_step = (step + 1) % 3
	else:
		var prev2 := _string.slice(maxi(0, _string.size() - 2))
		if prev2.size() == 2 and prev2[0] == "L" and prev2[1] == "L":
			mult = 1.6
			finisher = true
			move = "CRUSHER"
		elif last == "L":
			mult = 1.15
			launch = true
			move = "LAUNCHER"
			if fx_kind == "arc" or fx_kind == "heavy":
				fx_kind = "upper"
			elif claws:
				fx_kind = "claws_up"
		elif last == "H":
			mult = 1.3
			move = "DOUBLE HEAVY"
		else:
			move = ""
		if opts.get("launch", false):
			launch = true
		combo_step = 0
	_string.append(kind)
	if _string.size() > 4:
		_string.remove_at(0)
	if not move.is_empty():
		_show_feedback(tr(move), Color(1.0, 0.85, 0.45) if kind == "H" else Color(1.0, 0.95, 0.75))
	var switch_hit: bool = _switch_strike > 0.0
	if switch_hit:
		mult *= 1.5
		_switch_strike = 0.0
		col = Color(0.5, 1.0, 1.0, 0.9)
		_show_feedback(tr("SWITCH STRIKE!"), Color(0.45, 1.0, 1.0))
		if get_parent():
			ShockRing.spawn(get_parent(), global_position + Vector2(facing_direction * 14.0, 0), Color(0.5, 1.0, 1.0), 22.0, 0.2, 2.0)
	if _riposte > 0.0:
		_riposte = 0.0
		mult *= 2.0
		finisher = true
		col = Color(1.0, 0.95, 0.6, 0.95)
		_show_feedback(tr("RIPOSTE!"), Color(1.0, 0.95, 0.6))
	mult *= STYLE_DAMAGE_MULT[style_rank()]
	mult *= _skill_damage_mult(kind)
	mult *= GameState.cheat_value("damage")
	damage = maxi(1, roundi(float(damage) * mult))
	if finisher:
		reach *= 1.3
		height *= 1.15
		col = col.lightened(0.35)
		attack_cooldown_timer *= 1.35
	_combo_step_timer = COMBO_CONTINUE_TIME * (1.25 if kind == "H" else 1.0)
	# Step into the swing (not while climbing, flying, swimming or on a wall)
	if is_on_floor() and not is_climbing and not in_deep_water:
		var lunge: float = opts.get("lunge", 150.0 if finisher else 95.0) * (0.7 if current_form.form_id == "bear" else 1.0)
		if lunge > 0.0 and (signf(velocity.x) != facing_direction or absf(velocity.x) < lunge):
			velocity.x = facing_direction * lunge
	if launch and kind == "H" and not in_deep_water:
		# hop up after the enemy for an air follow-up
		velocity.y = minf(velocity.y, -300.0)
	attack_area.set_meta("finisher", finisher)
	attack_area.set_meta("switch_hit", switch_hit)
	attack_area.set_meta("launch", launch)
	attack_area.set_meta("heavy", kind == "H")
	var shape = attack_collision.shape as RectangleShape2D
	if shape:
		if both_sides:
			shape.size = Vector2(reach * 2.0 + current_form.collider_size.x, height)
			attack_collision.position = Vector2(0.0, current_form.collider_size.y * 0.5 - height * 0.5)
		else:
			# from the middle of the body: whoever stands right at (or in) him is hit too
			var half: float = current_form.collider_size.x * 0.5
			shape.size = Vector2(reach + half, height)
			attack_collision.position = Vector2((half + reach) * 0.5 * facing_direction, 0.0)
	attack_visual.visible = false   # the old flat rectangle is gone: SlashFX draws the swing
	
	attack_area.set_meta("damage", damage)
	attack_area.set_meta("hit_name", hit_name)
	attack_area.set_deferred("monitoring", true)
	# hits only land once per swing even if the area stays on a little longer
	_hit_this_swing.clear()
	
	var active: float = opts.get("active", 0.16 if kind == "H" else 0.12)
	var tween = create_tween()
	tween.tween_interval(active)
	tween.tween_callback(func():
		attack_area.set_deferred("monitoring", false)
	)
	_spawn_swing_fx(fx_kind, reach, height, col, kind == "H" or finisher, both_sides)
	
	_anim_attack_timer = 0.24 if kind == "H" else 0.2
	_anim_attack_name = "smash" if current_form.form_id == "bear" else ("cut" if current_form.form_id == "tiger" else ("punch" if current_form.form_id == "human" else "attack"))
	if opts.has("anim"):
		_anim_attack_name = opts["anim"]
	if opts.has("weapon"):   # the swing animation is already running
		_anim_attack_timer = maxf(0.12, weapon_anim_left)
		_anim_attack_name = weapon_anim
	attacked.emit(hit_name, damage)

## The visible swing: a smooth arc + the body leaning into it
func _spawn_swing_fx(fx_kind: String, reach: float, height: float, col: Color, big: bool, both_sides: bool) -> void:
	var c := Color(col.r, col.g, col.b, 1.0)
	if c.v < 0.5:
		c = c.lightened(0.4)
	var r := clampf(maxf(reach, height * 0.6) * (0.85 if not big else 1.0) + current_form.collider_size.x * 0.25, 12.0, 60.0)
	var center := global_position + Vector2(facing_direction * current_form.collider_size.x * 0.25, -2.0)
	var dur := 0.2 if not big else 0.26
	if both_sides or fx_kind == "spin":
		center = global_position
	if fx_kind == "ground":
		center = global_position + Vector2(0, current_form.collider_size.y * 0.5)
		r = reach + current_form.collider_size.x * 0.5
	if get_parent():
		SlashFX.spawn(get_parent(), center, facing_direction, r, c, fx_kind, dur)
	# anticipation is done before the swing; here the body snaps forward
	_sprite_squash = Vector2(1.22, 0.84) if big else Vector2(1.12, 0.92)
	if anim_sprite:
		anim_sprite.position.x = facing_direction * (3.0 if big else 2.0)
		var tw := create_tween()
		tw.tween_property(anim_sprite, "position:x", 0.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _on_attack_body_entered(body: Node2D) -> void:
	if body == self:
		return
	
	var damage = attack_area.get_meta("damage", 1)
	var hit_name = attack_area.get_meta("hit_name", "Attack")
	var is_heavy_hit: bool = (current_form != null and current_form.form_id == "bear")
	
	if body.has_method("try_break"):
		var can_break = (current_form != null and current_form.form_id == "bear")
		# Mole with "Rock Claws" also cracks ordinary breakable walls (not steel ones)
		if current_form != null and current_form.form_id == "mole" and _has_upg("mole_rock_claws") and not ("requires_heavy_smash" in body and body.requires_heavy_smash):
			can_break = true
		if can_break and "requires_heavy_smash" in body and body.requires_heavy_smash and not _has_upg("bear_heavy_smash"):
			can_break = false
			if body.has_method("show_hint"):
				body.show_hint("Need Heavy Smash!")
				return
		if body.try_break(can_break):
			if is_heavy_hit:
				trigger_hitstop(hitstop_duration)
				trigger_screen_shake(screen_shake_intensity, screen_shake_duration)
			beast.on_broke()
			situation_changed.emit("broke_wall")
		return
	
	if body.has_method("try_cut"):
		var can_cut = (current_form != null and current_form.form_id == "tiger")
		if can_cut and "requires_strong_claws" in body and body.requires_strong_claws and not _has_upg("tiger_strong_claws"):
			if body.has_method("show_hint"):
				body.show_hint("Need Strong Claws!")
			return
		if body.try_cut(can_cut):
			trigger_screen_shake(screen_shake_intensity * 0.5, screen_shake_duration * 0.7)
			situation_changed.emit("cut_object")
		return
	
	if body.has_method("take_damage"):
		if _hit_this_swing.has(body.get_instance_id()):
			return
		_hit_this_swing[body.get_instance_id()] = true
		var finisher: bool = attack_area.get_meta("finisher", false)
		var switch_hit: bool = attack_area.get_meta("switch_hit", false)
		var launch: bool = attack_area.get_meta("launch", false)
		var heavy: bool = attack_area.get_meta("heavy", false)
		if heavy:
			is_heavy_hit = true
		body.take_damage(damage, hit_name)
		if current_form.form_id == "bird" and not is_on_floor() and WizardTree.has("eagle_2") and "max_flight_time" in current_form:
			flight_time_remaining = minf(current_form.max_flight_time, flight_time_remaining + 0.6)
		_on_skill_hit(body, heavy, finisher)
		weapons.on_hit(body)
		beast.on_hit(body)
		Settings.rumble(0.15, 0.25, 0.08)
		_play_sfx("attack_hit")
		if body.has_method("apply_knockback") and not body.is_in_group("boss"):
			var kb := Vector2(facing_direction * (300.0 if finisher else 120.0), -200.0 if finisher else -40.0)
			if launch:
				kb = Vector2(facing_direction * 60.0, -400.0)
			elif heavy:
				kb = Vector2(facing_direction * 240.0, -140.0)
			body.apply_knockback(kb * _skill_knockback_mult())
		if is_heavy_hit or finisher or switch_hit:
			trigger_hitstop(hitstop_duration * (1.4 if finisher else 1.0))
			trigger_screen_shake(screen_shake_intensity * (1.0 if is_heavy_hit else 0.7), screen_shake_duration)
		else:
			trigger_hitstop(hitstop_duration * 0.5)
			trigger_screen_shake(screen_shake_intensity * 0.45, screen_shake_duration * 0.65)
		if finisher and get_parent():
			ShockRing.spawn(get_parent(), body.global_position, current_form.form_color.lightened(0.4), 20.0, 0.2, 2.0)
		_register_style_hit(finisher, switch_hit)
		situation_changed.emit("damaged_enemy")

# ---------------------------------------------------------------- Combat v2: strings, switch-cancel, style

## Damage multiplier of hit 1 / hit 2 / finisher in a string
const COMBO_STEP_MULT := [1.0, 1.2, 2.0]
## Time after a swing to continue the string
const COMBO_CONTINUE_TIME := 0.6
## After a confirmed hit: window for a free, instant animal switch
const CANCEL_WINDOW := 0.8
## After a switch-cancel: time to land the boosted SWITCH STRIKE
const SWITCH_STRIKE_TIME := 1.0
## Style rank thresholds (points) and damage bonus per rank: D C B A S
const STYLE_THRESHOLDS := [0, 6, 13, 21, 30]
const STYLE_DAMAGE_MULT := [1.0, 1.1, 1.2, 1.35, 1.5]
const STYLE_TIME := 2.6
const STYLE_TOKENS_PER_LEVEL := 3

var combo_step: int = 0
var _combo_step_timer: float = 0.0
var _string: Array = []            # recent hits of the current string: "L" / "H"
var _next_kind: String = "L"
var _heavy_opts: Dictionary = {}
var _heavy_buffer: float = 0.0
var _heavy_token: int = 0
var _hit_this_swing: Dictionary = {}
var _attack_buffer: float = 0.0
var _cancel_window: float = 0.0
var _switch_strike: float = 0.0
var style_points: int = 0
var style_hits: int = 0
var style_forms: Dictionary = {}
var best_style_hits: int = 0
var _style_timer: float = 0.0
var _style_tokens_given: int = 0

func style_rank() -> int:
	var r := 0
	for i in STYLE_THRESHOLDS.size():
		if style_points >= STYLE_THRESHOLDS[i]:
			r = i
	return r

func _process_combat_timers(delta: float) -> void:
	if _down_strike_cd > 0.0:
		_down_strike_cd -= delta
	if _down_strike_active > 0.0:
		_down_strike_active -= delta
		if is_on_floor():
			_down_strike_active = 0.0
		else:
			_pogo_probe(false)
	if _combo_step_timer > 0.0:
		_combo_step_timer -= delta
		if _combo_step_timer <= 0.0:
			combo_step = 0
			_string.clear()
	if _heavy_buffer > 0.0:
		_heavy_buffer -= delta
	if _attack_buffer > 0.0:
		_attack_buffer -= delta
	if _cancel_window > 0.0:
		_cancel_window -= delta
	if _switch_strike > 0.0:
		_switch_strike -= delta
	if _style_timer > 0.0:
		_style_timer -= delta
		if _style_timer <= 0.0:
			_end_style()
		else:
			style_changed.emit(style_rank(), style_hits, style_forms.size(), _style_timer / STYLE_TIME)

func _register_style_hit(finisher: bool, switch_hit: bool) -> void:
	var before := style_rank()
	style_hits += 1
	style_points += 1 + (1 if finisher else 0) + (3 if switch_hit else 0)
	if current_form and not style_forms.has(current_form.form_id):
		style_forms[current_form.form_id] = true
		if style_forms.size() > 1:
			style_points += 2
	_style_timer = STYLE_TIME
	_cancel_window = CANCEL_WINDOW
	best_style_hits = maxi(best_style_hits, style_hits)
	var after := style_rank()
	style_changed.emit(after, style_hits, style_forms.size(), 1.0)
	if after > before and after >= 2:
		_play_sfx("refund")

## Called by request_transformation_by_id for a free switch right after a hit
func _on_switch_cancel(from_id: String, to_id: String) -> void:
	_cancel_window = 0.0
	_switch_strike = SWITCH_STRIKE_TIME
	attack_cooldown_timer = 0.0
	_combo_step_timer = maxf(_combo_step_timer, 0.8)
	_style_timer = maxf(_style_timer, STYLE_TIME * 0.8)
	style_points += 1
	style_changed.emit(style_rank(), style_hits, style_forms.size(), _style_timer / STYLE_TIME)
	_show_feedback(tr("SWITCH!"), Color(0.5, 1.0, 1.0))
	switch_cancelled.emit(from_id, to_id)
	GameState.stat_add("switch_cancels")

## The chain ran out: pay out for good style
func _end_style() -> void:
	var rank := style_rank()
	if rank >= 3:
		current_stamina = minf(max_stamina, current_stamina + 30.0)
		stamina_changed.emit(current_stamina, max_stamina)
	if rank >= 4:
		GameState.unlock_achievement("wild_style")
		if _style_tokens_given < STYLE_TOKENS_PER_LEVEL:
			_style_tokens_given += 1
			GameState.add_tokens(1)
			_show_feedback(tr("WILD STYLE! +1 token"), Color(1.0, 0.85, 0.3))
	if style_hits > 0:
		GameState.stats["best_combo"] = maxi(int(GameState.stats.get("best_combo", 0)), style_hits)
	_reset_style()

func _break_style() -> void:
	if style_hits > 0 and style_rank() >= 1:
		_show_feedback(tr("STYLE BROKEN"), Color(1.0, 0.5, 0.4))
	_reset_style()

func _reset_style() -> void:
	style_points = 0
	style_hits = 0
	style_forms.clear()
	_style_timer = 0.0
	_cancel_window = 0.0
	style_changed.emit(0, 0, 0, 0.0)

# ---------------------------------------------------------------- Movement v2: snappier run, wall jumps, dodge dash

const ACCEL_MULT := 1.6
const FRICTION_MULT := 1.7
const TURN_MULT := 2.0
const AIR_MOMENTUM_DECAY := 260.0
const WALL_SLIDE_SPEED := 85.0
const WALL_JUMP_LOCK := 0.16

var _wall_jump_lock: float = 0.0
var _wall_coyote: float = 0.0
var _wall_dir: int = 0
var _last_wall_jump_dir: int = 0
var is_wall_sliding: bool = false
var _wall_dust_t: float = 0.0
var _generic_dash: bool = false
var _generic_dash_speed: float = 400.0
var _air_dash_used: bool = false

## -1 = wall on the left, 1 = wall on the right, 0 = none (checks 2 px to each side)
func _touching_wall_dir() -> int:
	for d in [-1, 1]:
		if test_move(global_transform, Vector2(d * 2.0, 0.0)):
			return d
	return 0

func _can_wall_jump_form() -> bool:
	if current_form == null or in_deep_water or is_digging or is_climbing or climb_detach_timer > 0.0:
		return false
	if SlopeRun.near(self):
		return false               # a slope is no wall to kick off
	return not (current_form.form_id in ["bird", "fish", "dragon"])

## Wall slide (hold toward a wall while falling) and wall jump (jump next to a wall).
## You can't kick off the same side twice in a row, so single walls can't be climbed;
## two walls close together (a chimney) can.
func _process_wall_slide_jump(input_axis: float, delta: float) -> void:
	is_wall_sliding = false
	if is_on_floor() or not _can_wall_jump_form():
		_wall_coyote = 0.0
		return
	var wd := _touching_wall_dir()
	if wd != 0:
		_wall_dir = wd
		_wall_coyote = 0.1
		if input_axis == float(wd) and velocity.y > 0.0:
			is_wall_sliding = true
			velocity.y = minf(velocity.y, WALL_SLIDE_SPEED * (0.35 if current_form.form_id == "squirrel" and _has_upg("squirrel_cling") else 1.0))
			_wall_dust_t -= delta
			if _wall_dust_t <= 0.0:
				_wall_dust_t = 0.12
				if get_parent():
					ParticleBurstClass.spawn_at(get_parent(), global_position + Vector2(wd * current_form.collider_size.x * 0.5, 0.0), 2, Color(0.78, 0.74, 0.66, 0.9), Color(0.92, 0.9, 0.84, 0.85), 10.0, 30.0, 0.2, 2, -20.0)
	else:
		_wall_coyote = maxf(0.0, _wall_coyote - delta)
	# Only kick off when falling and not right above the ground; otherwise the press stays
	# buffered for the landing (so jumping onto ledges next to walls still works)
	var near_floor := test_move(global_transform, Vector2(0.0, 14.0))
	if jump_buffer_timer > 0.0 and _wall_coyote > 0.0 and _wall_dir != _last_wall_jump_dir and velocity.y > -40.0 and not near_floor:
		jump_buffer_timer = 0.0
		_wall_coyote = 0.0
		_last_wall_jump_dir = _wall_dir
		facing_direction = -float(_wall_dir)
		update_facing_visuals()
		velocity = Vector2(-_wall_dir * current_form.move_speed * 1.15, current_form.jump_velocity * 0.92)
		if current_form.form_id == "squirrel" and _has_upg("squirrel_cling"):
			velocity.y *= 1.2
		_wall_jump_lock = WALL_JUMP_LOCK
		_air_dash_used = false
		_sprite_squash = Vector2(0.8, 1.2)
		_play_sfx("jump")
		_spawn_dust_puff(4)

## Dodge dash for every form without its own special: on the ground any time (short cooldown),
## in the air once per jump. You can't be hurt while dashing.
func perform_generic_dash() -> void:
	if is_dashing or in_deep_water or is_climbing or is_diving or current_form == null:
		return
	var airborne := not is_on_floor()
	if airborne:
		if _air_dash_used:
			return
		_air_dash_used = true
	elif dash_cooldown_timer > 0.0:
		return
	var axis := PlayerInput.get_axis("move_left", "move_right")
	if axis != 0.0:
		facing_direction = signf(axis)
		update_facing_visuals()
	is_dashing = true
	_generic_dash = true
	_generic_dash_speed = 330.0 if current_form.form_id == "bear" else 400.0
	dash_timer = 0.16
	dash_cooldown_timer = 0.42
	dash_tracking_gap = false
	_sprite_squash = Vector2(1.25, 0.8)
	_play_sfx("fox_dash")
	_spawn_dust_puff(3)

# ---------------------------------------------------------------- Platforming v3: air jumps, pogo, slam, grapple, hazards

const POGO_VELOCITY := 420.0
const SLAM_SPEED := 760.0
const GRAPPLE_RANGE := 150.0
const GRAPPLE_SPEED := 560.0

var _air_jumps_left: int = 0
var _slamming: bool = false
var _grappling: bool = false
var _grapple_target: Node2D = null
var _grapple_t: float = 0.0
var _rope: Line2D = null
## the ring you just swung from is skipped until you land or reach another one
var _last_ring: Node2D = null
var _hazard_touch: int = 0
## safe ground positions from the last ~1.2 s (for hazard respawns)
var _safe_history: Array = []
var _safe_hist_t: float = 0.0
var _down_strike_cd: float = 0.0
## the down strike stays active for a few frames (so fast falls don't skip past targets)
var _down_strike_active: float = 0.0

## Everybody who walks can jump once more in the air; the number is its strength (of the usual
## jump). The Tiger's is the strongest. The Squirrel has its own, see glide.
const AIR_JUMP := {"human": 0.8, "tiger": 0.92, "fox": 0.82, "bear": 0.72, "mole": 0.72}

func _max_air_jumps() -> int:
	return 2 if current_form != null and current_form.form_id == "tiger" and _has_upg("tiger_triple_jump") else 1

## Forms that fly by themselves
const FLIERS := ["bird", "dragon"]

func _try_air_jump() -> void:
	if jump_buffer_timer <= 0.0 or coyote_timer > 0.0 or is_on_floor() or _air_jumps_left <= 0:
		return
	if current_form == null or weak or not AIR_JUMP.has(current_form.form_id):
		return
	var tiger: bool = current_form.form_id == "tiger"
	# right above the ground the press waits for the landing: that is an ordinary jump
	if not tiger and velocity.y > 0.0 and test_move(global_transform, Vector2(0.0, 14.0)):
		return
	_air_jumps_left -= 1
	jump_buffer_timer = 0.0
	velocity.y = current_form.jump_velocity * float(AIR_JUMP[current_form.form_id])
	if body:
		body.ready_to_glide()
	_sprite_squash = Vector2(0.75, 1.3)
	_play_sfx("jump")
	if get_parent():
		ShockRing.spawn(get_parent(), global_position + Vector2(0, current_form.collider_size.y * 0.5), Color(1.0, 0.75, 0.3) if tiger else Color(0.85, 0.93, 1.0), 16.0 if tiger else 11.0, 0.22, 2.0)
		ParticleBurstClass.spawn_at(get_parent(), global_position + Vector2(0, current_form.collider_size.y * 0.5), 6, Color(1.0, 0.8, 0.4), Color(1, 1, 0.8), 30.0, 90.0, 0.3, 2, 120.0, Vector2.DOWN, 60.0)

## Dash crystals, springs, pogo bounces and grapple launches all give back the air moves
func refill_air_actions() -> void:
	_air_dash_used = false
	air_dashes_used = 0
	dash_cooldown_timer = 0.0
	_air_jumps_left = _max_air_jumps()
	if current_form and current_form.form_id in FLIERS and "max_flight_time" in current_form:
		flight_time_remaining = current_form.max_flight_time
	if current_form and current_form.form_id == "squirrel" and _has_upg("squirrel_double_jump"):
		_squirrel_air_jumps = 1

## Launch the hero (springs, pogo): sets the speed and refreshes air moves
func launch(v: Vector2) -> void:
	velocity = v
	coyote_timer = 0.0
	_slamming = false
	_end_grapple(false)
	refill_air_actions()
	_sprite_squash = Vector2(0.75, 1.35)

func _wants_down_strike() -> bool:
	if is_on_floor() or current_form == null or is_climbing or in_deep_water or _grappling:
		return false
	if current_form.form_id in ["bird", "fish", "mole", "dragon"]:
		return false
	return PlayerInput.is_action_pressed("move_down")

## Hollow-Knight style downward strike: hits what's below you and bounces you up
## off enemies, pogo lanterns and spikes.
func perform_down_strike() -> void:
	if _down_strike_cd > 0.0:
		return
	_down_strike_cd = 0.28
	_play_sfx("human_punch")
	_anim_attack_timer = 0.18
	_anim_attack_name = "attack"
	if get_parent():
		SlashFX.spawn(get_parent(), global_position + Vector2(0, current_form.collider_size.y * 0.5 - 8.0), facing_direction, current_form.collider_size.x * 0.5 + 10.0, Color(1.0, 0.95, 0.7), "down", 0.18)
	_down_strike_active = 0.14
	if _pogo_probe(false):
		_down_strike_active = 0.0

## Check right below the feet: damage enemies, bounce off pogo targets.
## For the Bear slam (slam = true) it keeps checking every frame while falling.
func _pogo_probe(slam: bool) -> bool:
	if current_form == null:
		return false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(current_form.collider_size.x + 14.0, 30.0 if not slam else 16.0)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, global_position + Vector2(0.0, current_form.collider_size.y * 0.5 + shape.size.y * 0.5 - 8.0))
	q.collision_mask = 0xFFFF
	q.collide_with_areas = true
	q.collide_with_bodies = true
	q.exclude = [get_rid()]
	var bounced := false
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 16):
		var c = hit["collider"]
		if c == null or c == self:
			continue
		if c.has_method("take_damage") and (c.is_in_group("enemies") or c.is_in_group("boss")):
			if slam and _shell_slam:
				continue           # the shell goes all the way down to the ground
			var dmg: int = (3 if current_form.form_id == "bear" else 1) + (1 if current_form.form_id == "tiger" else 0)
			c.take_damage(dmg, "Down Strike")
			_register_style_hit(false, false)
			bounced = true
		elif c.is_in_group("pogo"):
			if c.has_method("on_pogo"):
				c.on_pogo(self)
			bounced = true
	if bounced:
		_down_strike_active = 0.0
		_slamming = false
		launch(Vector2(velocity.x, -POGO_VELOCITY * (1.1 if slam else 1.0)))
		trigger_hitstop(hitstop_duration * 0.7)
		_play_sfx("attack_hit")
		if get_parent():
			ShockRing.spawn(get_parent(), global_position + Vector2(0, current_form.collider_size.y * 0.5 + 6.0), Color(1.0, 0.95, 0.6), 18.0, 0.2, 2.0)
		GameState.stat_add("pogos")
	return bounced

## Bear: down + attack in the air = SLAM straight down; landing sends a shockwave that hurts
## enemies around and breaks cracked walls / floors right below.
func _start_slam() -> void:
	if _slamming:
		return
	_slamming = true
	_shell_slam = current_form.form_id == "human"
	velocity = Vector2(0.0, SLAM_SPEED)
	_play_sfx("bear_push")
	_sprite_squash = Vector2(0.8, 1.25)

func _land_slam() -> void:
	_slamming = false
	trigger_screen_shake(screen_shake_intensity * 1.1, screen_shake_duration)
	trigger_hitstop(hitstop_duration)
	_play_sfx("bear_smash")
	var feet := global_position + Vector2(0, current_form.collider_size.y * 0.5)
	if get_parent():
		ShockRing.spawn(get_parent(), feet, Color(0.95, 0.8, 0.55), 46.0, 0.35, 3.0)
		ParticleBurstClass.spawn_at(get_parent(), feet, 14, Color(0.7, 0.6, 0.5), Color(0.95, 0.9, 0.8), 60.0, 170.0, 0.4, 3, 300.0, Vector2.UP, 80.0)
	var shape := RectangleShape2D.new()
	var turtle: BodyPart = body.shell() if _shell_slam else null
	shape.size = Vector2(96.0 if turtle == null else turtle.slam_width, 40.0)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, feet + Vector2(0, -8.0))
	q.collision_mask = 0xFFFF
	q.collide_with_bodies = true
	q.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 16):
		var c = hit["collider"]
		if c == null or c == self:
			continue
		if c.has_method("take_damage") and (c.is_in_group("enemies") or c.is_in_group("boss")):
			if turtle:
				c.take_damage(turtle.slam_damage, "Shell Slam")
			else:
				c.take_damage(4 if _has_upg("bear_heavy_smash") else 3, "Bear Slam")
			if c.has_method("apply_knockback") and not c.is_in_group("boss"):
				c.apply_knockback(Vector2(signf(c.global_position.x - global_position.x + 0.01) * 260.0, -220.0))
			_register_style_hit(true, false)
		elif c.has_method("try_break") and c.global_position.y > global_position.y:
			if c.try_break(true):
				situation_changed.emit("broke_wall")
	GameState.stat_add("slams")

## Human: grapple hook to the nearest ring in reach (RMB). Returns true if it fired.
func try_grapple() -> bool:
	if current_form == null or current_form.form_id != "human" or _grappling:
		return false
	if holds.throw_hook():
		return true
	var best: Node2D = null
	var best_d := GRAPPLE_RANGE * (1.6 if _has_upg("human_hookmaster") else 1.0)
	for r in get_tree().get_nodes_in_group("grapple_rings"):
		if not is_instance_valid(r) or r == _last_ring:
			continue
		var d: Vector2 = r.global_position - global_position
		if d.length() > best_d or d.y > 40.0:
			continue
		# prefer rings ahead of you or above you
		if d.x * facing_direction < -30.0 and absf(d.x) > absf(d.y):
			continue
		var ray := PhysicsRayQueryParameters2D.create(global_position, r.global_position)
		ray.collision_mask = 2
		ray.exclude = [get_rid()]
		if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		best = r
		best_d = d.length()
	if best == null:
		return false
	_grappling = true
	if _has_upg("human_hookmaster"):
		refill_air_actions()
	_grapple_target = best
	_last_ring = best
	_grapple_t = 0.7
	_slamming = false
	if is_dashing:
		_end_dash(true)
	if _rope == null:
		_rope = Line2D.new()
		_rope.width = 1.5
		_rope.default_color = Color(0.85, 0.8, 0.65)
		_rope.top_level = true
		_rope.z_index = 4
		add_child(_rope)
	_rope.visible = true
	_play_sfx("human_throw")
	if best.has_method("on_grapple"):
		best.on_grapple()
	return true

func _process_grapple(delta: float) -> void:
	_grapple_t -= delta
	if _grapple_target == null or not is_instance_valid(_grapple_target) or _grapple_t <= 0.0:
		_end_grapple(true)
		return
	var to: Vector2 = _grapple_target.global_position - global_position
	if _rope:
		_rope.points = PackedVector2Array([global_position, _grapple_target.global_position])
	if to.length() < 14.0 or (is_on_wall() or is_on_ceiling()) and _grapple_t < 0.6:
		_end_grapple(true)
		return
	velocity = to.normalized() * GRAPPLE_SPEED
	facing_direction = signf(to.x) if absf(to.x) > 2.0 else facing_direction
	update_facing_visuals()

func _end_grapple(fling: bool) -> void:
	if not _grappling:
		return
	_grappling = false
	if _rope:
		_rope.visible = false
	if fling:
		# fling past the ring, Silksong style
		var dir := velocity.normalized() if velocity.length() > 1.0 else Vector2(facing_direction, -1.0).normalized()
		velocity = Vector2(dir.x * 300.0, minf(dir.y * 300.0, 0.0) - 260.0)
		refill_air_actions()
		_sprite_squash = Vector2(0.8, 1.25)
	_grapple_target = null

## Spikes and other hazards: lose some health and go back to the last safe ground
func hazard_hit(amount: int = 1) -> void:
	if invuln_timer > 0.0 or is_transform_intro:
		return
	_slamming = false
	_end_grapple(false)
	_break_style()
	trigger_screen_shake(screen_shake_intensity * 0.6, screen_shake_duration)
	take_player_damage(amount, "Spikes")
	if holds.busy():
		holds._let_go(0.3)
	if current_hp > 0:
		velocity = Vector2.ZERO
		# go back to where you stood a moment ago, well away from the spikes
		var back: Vector2 = last_safe_ground_pos
		for i in range(_safe_history.size() - 1, -1, -1):
			var pos: Vector2 = _safe_history[i]
			if pos.distance_to(global_position) > 56.0:
				back = pos
				break
		global_position = back
		_safe_history.clear()
		invuln_timer = 0.8
		_wall_jump_lock = 0.35   # brief freeze of the controls
		_show_feedback(tr("Ouch! Back to safe ground"), Color(1.0, 0.5, 0.4))

## Pick up, Drop, and Interactable handling
func handle_interact() -> void:
	# First check for Hub Interactables (doors, NPCs, board) — works in any form
	if pickup_detector:
		var areas = pickup_detector.get_overlapping_areas()
		var nearest_interactable: Node = null
		var nearest_dist: float = 999999.0
		for area in areas:
			if area is InteractableClass:
				var d = global_position.distance_to(area.global_position)
				if d < nearest_dist:
					nearest_dist = d
					nearest_interactable = area
		if nearest_interactable != null:
			nearest_interactable.interact(self)
			return
	
	if not current_form.can_pick_up:
		return
	
	if held_item != null:
		var drop_pos = global_position + Vector2(facing_direction * 24.0, 0.0)
		held_item.on_drop(drop_pos)
		held_item = null
		update_held_item_visual()
		update_state_label()
	else:
		var overlapping_areas = pickup_detector.get_overlapping_areas()
		var candidate: Node = null
		var min_dist: float = 999999.0
		
		for area in overlapping_areas:
			if area is PickupItemClass and not area.is_held:
				var dist = global_position.distance_to(area.global_position)
				if dist < min_dist:
					min_dist = dist
					candidate = area
		
		if candidate != null:
			weapons.put_away()
			held_item = candidate
			held_item.on_pickup(self)
			_play_sfx("human_pickup")
			update_held_item_visual()
			update_state_label()

## ---------------------------------------------------------------------------
## Helpers
## ---------------------------------------------------------------------------

## Reads a tunable stat from the current form resource (falls back if the form has no such property)
func _form_val(prop: String, fallback: Variant) -> Variant:
	if current_form != null and prop in current_form:
		return current_form.get(prop)
	return fallback

func _has_upg(upgrade_id: String) -> bool:
	var gs = get_node_or_null("/root/GameState")
	return gs != null and gs.has_upgrade(upgrade_id)

## Breaks every breakable wall overlapping a box around the player (used by Dive Break / Grate Breaker)
func _break_walls_around(margin: float, source: String) -> bool:
	if current_form == null:
		return false
	var space_state = get_world_2d().direct_space_state
	var shape = RectangleShape2D.new()
	shape.size = current_form.collider_size + Vector2(margin, margin) * 2.0
	var query = PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	var broke_any := false
	for hit in space_state.intersect_shape(query, 8):
		var body = hit.get("collider")
		if body and is_instance_valid(body) and body.has_method("try_break") and not ("is_broken" in body and body.is_broken):
			if body.try_break(true):
				broke_any = true
	if broke_any:
		_show_feedback(tr(source).to_upper() + "!", Color(1.0, 0.8, 0.35))
		trigger_screen_shake(screen_shake_intensity, screen_shake_duration)
		situation_changed.emit("broke_wall")
	return broke_any

## Human: throw the held item ([K]) — needs the "Throw Item" upgrade
func perform_human_throw() -> void:
	if held_item == null:
		return
	if not _has_upg("human_throw"):
		_show_feedback("Buy THROW in the village!", Color(1.0, 0.85, 0.4))
		return
	if attack_cooldown_timer > 0.0:
		return
	attack_cooldown_timer = 0.3
	var item = held_item
	held_item = null
	update_held_item_visual()
	update_state_label()
	var start_pos = global_position + Vector2(facing_direction * (current_form.collider_size.x * 0.5 + 6.0), -6.0)
	if item.has_method("throw_item"):
		item.throw_item(start_pos, Vector2(facing_direction * 420.0, -110.0), self)
	else:
		item.on_drop(start_pos)
	_play_sfx("human_throw")
	_anim_attack_timer = 0.2
	_anim_attack_name = "throw"
	attacked.emit("Throw", 1 + item.damage_bonus)

## Fish: short fast burst underwater ([K]) — needs the "Turbo Swim" upgrade
func perform_fish_turbo() -> void:
	if not in_deep_water:
		return
	if not _has_upg("fish_turbo_swim"):
		_show_feedback("Buy TURBO SWIM in the village!", Color(1.0, 0.85, 0.4))
		return
	if turbo_timer > 0.0 or turbo_cooldown_timer > 0.0:
		return
	var dir := PlayerInput.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir == Vector2.ZERO:
		dir = Vector2(facing_direction, 0.0)
	turbo_dir = dir.normalized()
	turbo_timer = 0.3
	turbo_cooldown_timer = 0.9
	turbo_hit_bodies.clear()
	_play_sfx("fish_swim_burst")
	_flash_color(Color(0.6, 1.0, 1.0), Color(1.4, 2.0, 2.2), 0.3)

var turbo_dir: Vector2 = Vector2.RIGHT

func _process_turbo_swim(delta: float) -> void:
	turbo_timer -= delta
	if not in_deep_water or current_form == null or current_form.form_id != "fish":
		turbo_timer = 0.0
		return
	velocity = turbo_dir * 620.0
	# "Grate Breaker" upgrade: the burst smashes breakable walls / grates it rams into
	if _has_upg("fish_grate_breaker"):
		_break_walls_around(10.0, "Grate Breaker")
	# The burst also rams enemies (enemies are on layer 8 and don't block the player, so query them)
	var space_state = get_world_2d().direct_space_state
	var q = PhysicsShapeQueryParameters2D.new()
	var sh = RectangleShape2D.new()
	sh.size = current_form.collider_size + Vector2(8, 8)
	q.shape = sh
	q.transform = Transform2D(0.0, global_position)
	q.collision_mask = 8
	for hit in space_state.intersect_shape(q, 4):
		var body = hit.get("collider")
		if body and body.has_method("take_damage") and not (body in turbo_hit_bodies):
			turbo_hit_bodies.append(body)
			body.take_damage(5 if _has_upg("fish_tidal_ram") else 2, "Turbo Ram")
			if _has_upg("fish_tidal_ram") and body.has_method("apply_knockback") and not body.is_in_group("boss"):
				body.apply_knockback(turbo_dir * 320.0)
			situation_changed.emit("damaged_enemy")
	if turbo_timer <= 0.0:
		velocity *= 0.4

func _reveal_nearby_secrets() -> void:
	for group_name in ["secrets", "collectibles"]:
		for n in get_tree().get_nodes_in_group(group_name):
			if is_instance_valid(n) and n is Node2D and n.has_method("reveal_shimmer"):
				if global_position.distance_to(n.global_position) <= 240.0:
					n.reveal_shimmer()


## ---------------------------------------------------------------------------
## Stomp, sparks and juice
## ---------------------------------------------------------------------------

## Falling onto an enemy's head damages it and bounces the player up (hold Jump to bounce higher).
func _try_stomp(enemy: Node) -> bool:
	if current_form == null or is_on_floor() or velocity.y < -20.0 or is_climbing or in_deep_water:
		return false
	if not (enemy is Node2D) or ("is_dead" in enemy and enemy.is_dead):
		return false
	var feet_y: float = global_position.y + current_form.collider_size.y * 0.5
	if feet_y > (enemy as Node2D).global_position.y + 2.0:
		return false
	var dmg := 2 if current_form.form_id == "bear" else 1
	if enemy.has_method("take_damage"):
		enemy.take_damage(dmg, "Stomp")
	stomp_count += 1
	GameState.unlock_achievement("first_stomp")
	velocity.y = -460.0 if PlayerInput.is_action_pressed("jump") else -320.0
	Settings.rumble(0.2, 0.3, 0.1)
	coyote_timer = 0.0
	_stomp_grace = 0.2
	_sprite_squash = Vector2(1.3, 0.75)
	_play_sfx("stomp")
	trigger_screen_shake(screen_shake_intensity * 0.4, 0.1)
	if get_parent():
		ParticleBurstClass.spawn_at(get_parent(), global_position + Vector2(0, current_form.collider_size.y * 0.5), 8, Color(1.0, 0.95, 0.6), Color.WHITE, 40.0, 110.0, 0.25, 2, 200.0, Vector2.UP, 160.0)
	situation_changed.emit("damaged_enemy")
	stomped.emit(enemy)
	return true

## Called by Spark pickups: restores a bit of stamina; picking several in a row builds a streak.
func collect_spark(amount: float) -> void:
	sparks_collected += 1
	spark_streak = spark_streak + 1 if spark_streak_timer > 0.0 else 1
	spark_streak_timer = 1.4
	var bonus: float = amount + minf(float(spark_streak - 1), 6.0)
	current_stamina = minf(max_stamina, current_stamina + bonus)
	stamina_changed.emit(current_stamina, max_stamina)
	var am = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_pitch"):
		am.play_sfx_pitch("spark", 1.0 + minf(float(spark_streak - 1), 10.0) * 0.06, -4.0)
	if spark_streak >= 10:
		GameState.unlock_achievement("spark_chain")
	spark_collected.emit(spark_streak)

func _update_juice(delta: float) -> void:
	# Camera looks ahead in the direction you're moving
	if camera and _cam_focus_timer > 0.0:
		_cam_focus_timer -= delta
		camera.position = camera.position.lerp(_cam_focus_pos - global_position, minf(1.0, 5.0 * delta))
		if _cam_focus_timer <= 0.0:
			_cam_look = camera.position.x
	elif camera:
		camera.position.y = move_toward(camera.position.y, 0.0, 400.0 * delta)
		var target: float = 0.0
		if absf(velocity.x) > 40.0:
			target = signf(velocity.x) * 34.0
		_cam_look = move_toward(_cam_look, target, 70.0 * delta)
		camera.position.x = _cam_look
	# Sprite squash & stretch relaxes back to normal
	_sprite_squash = _sprite_squash.lerp(Vector2.ONE, minf(1.0, 12.0 * delta))
	if anim_sprite and _using_sprites:
		anim_sprite.scale = _sprite_squash
	# Afterimages while dashing / diving / turbo swimming
	if is_dashing or is_diving or turbo_timer > 0.0:
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.04
			_spawn_ghost()

func _spawn_ghost() -> void:
	if not anim_sprite or not _using_sprites or anim_sprite.sprite_frames == null or get_parent() == null:
		return
	var tex: Texture2D = anim_sprite.sprite_frames.get_frame_texture(anim_sprite.animation, anim_sprite.frame)
	if tex == null:
		return
	var g := Sprite2D.new()
	g.texture = tex
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.flip_h = anim_sprite.flip_h
	g.global_position = anim_sprite.global_position
	g.modulate = Color(current_form.form_color.r + 0.3, current_form.form_color.g + 0.3, current_form.form_color.b + 0.3, 0.45)
	g.z_index = z_index - 1
	get_parent().add_child(g)
	var tw = g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.22)
	tw.tween_callback(g.queue_free)


## ---------------------------------------------------------------------------
## Mole digging
## ---------------------------------------------------------------------------

## Called every physics frame after move_and_slide: pushing into dirt digs it.
func _process_mole_digging(delta: float) -> void:
	is_digging = false
	if current_form == null or current_form.form_id != "mole" or in_deep_water:
		_dig_timer = 0.0
		return
	var input := Vector2(PlayerInput.get_axis("move_left", "move_right"), PlayerInput.get_axis("move_up", "move_down"))
	if input == Vector2.ZERO:
		_dig_timer = 0.0
		return
	var target: Node = null
	# Horizontal: wall of dirt in front
	if input.x != 0.0:
		target = _diggable_at(global_position + Vector2(signf(input.x) * (current_form.collider_size.x * 0.5 + 4.0), 2.0))
	# Down: dirt under the feet / Up: dirt above the head (check the middle and both sides)
	if target == null and input.y != 0.0 and (input.y < 0.0 or is_on_floor()):
		# Up reaches a bit further: the mole is shorter than a dirt cell, so the cell above may start ~8px higher
		var yoff: float = (current_form.collider_size.y * 0.5 + (4.0 if input.y > 0.0 else 20.0)) * signf(input.y)
		for xoff in [0.0, -current_form.collider_size.x * 0.4, current_form.collider_size.x * 0.4]:
			target = _diggable_at(global_position + Vector2(xoff, yoff))
			if target:
				break
	if target == null:
		_dig_timer = 0.0
		return
	is_digging = true
	# Burrowing upward: press against the dirt above instead of falling back down
	if input.y < 0.0 and input.x == 0.0:
		velocity.y = -60.0
	if target != _dig_target:
		_dig_target = target
		_dig_timer = 0.0
	_dig_timer += delta
	var need: float = current_form.dig_time if "dig_time" in current_form else 0.16
	if _has_upg("mole_fast_dig"):
		need /= 3.0
	if _dig_timer >= need:
		_dig_timer = 0.0
		# Vertical digging: line the mole up with the dirt column so it fits through the 24px hole
		if input.x == 0.0 and target is Node2D:
			var col_x: float = (target as Node2D).global_position.x
			if absf(col_x - global_position.x) <= 12.5:
				global_position.x = col_x
		_dig_cell(target)
		# Digging down / up: also clear the neighbouring cell under/over the mole,
		# so it doesn't stay propped up when standing across two blocks
		if input.x == 0.0 and input.y != 0.0:
			var yoff: float = (current_form.collider_size.y * 0.5 + (4.0 if input.y > 0.0 else 20.0)) * signf(input.y)
			for xoff in [-current_form.collider_size.x * 0.4, current_form.collider_size.x * 0.4]:
				var extra := _diggable_at(global_position + Vector2(xoff, yoff))
				if extra and extra != target:
					_dig_cell(extra)
		# Digging up: give a little hop so the mole can climb through the tunnel it makes
		if input.y < 0.0:
			velocity.y = -160.0

func _diggable_at(p: Vector2) -> Node:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = 2
	for hit in get_world_2d().direct_space_state.intersect_point(q, 4):
		var c = hit.get("collider")
		if c and c.is_in_group("diggable"):
			return c
	return null

func _dig_cell(cell: Node) -> void:
	if cell and is_instance_valid(cell) and cell.has_method("dig"):
		cell.dig()
		GameState.dirt_dug += 1
		if GameState.dirt_dug >= 10:
			GameState.unlock_achievement("digger")
		situation_changed.emit("mole_dig")

## [J] as Mole: dig the block in front (or below with S) right away; with Rock Claws also cracks walls
func perform_mole_dig() -> void:
	if attack_cooldown_timer > 0.0:
		return
	attack_cooldown_timer = 0.22
	_anim_attack_timer = 0.18
	_anim_attack_name = "attack"
	var down := PlayerInput.is_action_pressed("move_down")
	var p := global_position + (Vector2(0.0, current_form.collider_size.y * 0.5 + 4.0) if down else Vector2(facing_direction * (current_form.collider_size.x * 0.5 + 4.0), 0.0))
	var cell := _diggable_at(p)
	if cell:
		_dig_cell(cell)
		return
	# Claw swipe against enemies / cracked walls
	_play_sfx("human_punch")
	var dmg: int = current_form.claw_damage if "claw_damage" in current_form else 1
	_trigger_attack_hitbox(20.0, current_form.collider_size.y, dmg, "Mole Claws", Color(0.75, 0.6, 0.45, 0.85))

# ---------------------------------------------------------------- Combat v3: heavy attacks, mixed strings, skill tree

## Heavy attack of each animal: [damage, reach, height mult, cooldown, windup, fx, both sides, lunge, launch]
const HEAVY_MOVES := {
	"human":    {"name": "Overhead Swing", "dmg": 2, "reach": 34.0, "h": 0.95, "cd": 0.5, "windup": 0.1, "fx": "heavy", "lunge": 120.0, "col": Color(1.0, 0.85, 0.45)},
	"bear":     {"name": "Earth Pound", "dmg": 4, "reach": 46.0, "h": 0.8, "cd": 0.7, "windup": 0.16, "fx": "ground", "both_sides": true, "lunge": 0.0, "col": Color(0.95, 0.6, 0.3)},
	"fox":      {"name": "Tail Spin", "dmg": 2, "reach": 24.0, "h": 1.3, "cd": 0.45, "windup": 0.04, "fx": "spin", "both_sides": true, "lunge": 60.0, "col": Color(1.0, 0.6, 0.25)},
	"tiger":    {"name": "Pounce", "dmg": 3, "reach": 34.0, "h": 1.0, "cd": 0.6, "windup": 0.08, "fx": "thrust", "lunge": 0.0, "active": 0.24, "pounce": true, "col": Color(1.0, 0.72, 0.25)},
	"squirrel": {"name": "Spin Kick", "dmg": 1, "reach": 18.0, "h": 1.3, "cd": 0.4, "windup": 0.04, "fx": "spin", "both_sides": true, "lunge": 40.0, "col": Color(0.85, 0.7, 0.5)},
	"mole":     {"name": "Drill Uppercut", "dmg": 3, "reach": 24.0, "h": 1.7, "cd": 0.55, "windup": 0.1, "fx": "upper", "lunge": 50.0, "launch": true, "col": Color(0.8, 0.65, 0.5)},
	"fish":     {"name": "Tail Slap", "dmg": 2, "reach": 26.0, "h": 1.0, "cd": 0.5, "windup": 0.06, "fx": "heavy", "lunge": 60.0, "col": Color(0.5, 0.85, 1.0)},
	"bird":     {"name": "Wing Buffet", "dmg": 2, "reach": 24.0, "h": 1.1, "cd": 0.5, "windup": 0.06, "fx": "heavy", "lunge": 60.0, "col": Color(1.0, 0.95, 0.5)},
}

func perform_heavy_attack() -> void:
	if current_form == null or attack_cooldown_timer > 0.0 or is_transform_intro:
		return
	if current_form.has_method("heavy_action"):
		current_form.heavy_action(self)
		return
	if weapons.attack_heavy() or body.try_bite():
		return
	var fid: String = current_form.form_id
	if fid == "bear" and not is_on_floor() and not in_deep_water:
		_start_slam()
		return
	var m: Dictionary = HEAVY_MOVES.get(fid, HEAVY_MOVES["human"])
	if not body.heavy_move().is_empty():
		m = body.heavy_move()   # the worn arms bring their own heavy attack
	var cd: float = m["cd"]
	if fid == "tiger" and _has_upg("tiger_frenzy"):
		cd *= 0.75
	attack_cooldown_timer = cd + float(m["windup"])
	_heavy_token += 1
	var token := _heavy_token
	# anticipation: crouch and pull back
	_sprite_squash = Vector2(0.86, 1.14)
	if anim_sprite:
		anim_sprite.position.x = -facing_direction * 2.0
	if fid == "tiger" and is_on_floor():
		velocity.x *= 0.3
	_play_sfx("bear_smash" if fid == "bear" else "tiger_cut" if fid == "tiger" else "human_punch")
	get_tree().create_timer(float(m["windup"]), false, true).timeout.connect(func():
		if token != _heavy_token or current_form == null or current_form.form_id != fid:
			return
		_release_heavy(m)
	)

func _release_heavy(m: Dictionary) -> void:
	var fid: String = current_form.form_id
	var dmg: int = m["dmg"]
	var reach: float = m["reach"]
	var name: String = m["name"]
	match fid:
		"human":
			if held_item:
				dmg += held_item.damage_bonus * 2
				reach += held_item.reach_bonus
				name = held_item.item_name + " Smash"
		"bear":
			if _has_upg("bear_heavy_smash"):
				dmg += 2
			if _has_upg("bear_earthquake"):
				reach *= 1.6
		"tiger":
			if _has_upg("tiger_strong_claws"):
				dmg += 1
			# the pounce: a low leap forward with the claws out
			velocity.x = facing_direction * 400.0
			if is_on_floor():
				velocity.y = -150.0
		"mole":
			if _has_upg("mole_tremor"):
				_spawn_tremor()
		"squirrel":
			if _has_upg("squirrel_acorns"):
				_throw_acorn()
	_next_kind = "H"
	_heavy_opts = m.duplicate()
	_heavy_opts.erase("dmg")
	if fid == "human" and _has_upg("human_haymaker"):
		dmg = roundi(float(dmg) * 1.5)
		_heavy_opts["launch"] = true
	if fid == "bear":
		_heavy_opts["active"] = 0.14
	_trigger_attack_hitbox(reach, current_form.collider_size.y * float(m["h"]), dmg, name, m["col"])
	if fid == "fox" and _has_upg("fox_twin_tails"):
		# a second spin hits again a moment later
		get_tree().create_timer(0.14, false, true).timeout.connect(func():
			if current_form and current_form.form_id == "fox":
				_hit_this_swing.clear()
				attack_area.set_deferred("monitoring", false)
				await get_tree().physics_frame
				attack_area.set_meta("damage", maxi(1, dmg - 1))
				attack_area.set_deferred("monitoring", true)
				SlashFX.spawn(get_parent(), global_position, -facing_direction, 20.0, Color(1.0, 0.7, 0.35), "spin", 0.18)
				get_tree().create_timer(0.1, false, true).timeout.connect(func(): attack_area.set_deferred("monitoring", false))
		)
	if fid == "bear" and is_on_floor():
		trigger_screen_shake(screen_shake_intensity * 0.8, screen_shake_duration)
		_spawn_dust_puff(8)

## Transforming while a string is going: the string carries on in the new body,
## and a held / buffered attack fires straight away ("FORM CHAIN").
func _on_transform_in_string() -> void:
	if _combo_step_timer <= 0.0 or _string.is_empty():
		return
	_heavy_token += 1
	attack_cooldown_timer = 0.0
	_combo_step_timer = maxf(_combo_step_timer, 0.7)
	_style_timer = maxf(_style_timer, STYLE_TIME * 0.6)
	style_points += 1
	_show_feedback(tr("FORM CHAIN!"), Color(0.7, 1.0, 0.8))
	if get_parent():
		ShockRing.spawn(get_parent(), global_position, current_form.form_color.lightened(0.3), 18.0, 0.18, 2.0)
	var want_heavy := _heavy_buffer > 0.0 or PlayerInput.is_action_pressed("dive_attack")
	var want_light := _attack_buffer > 0.0 or PlayerInput.is_action_pressed("attack")
	if want_heavy and current_form.form_id != "bird":
		_heavy_buffer = 0.0
		perform_heavy_attack.call_deferred()
	elif want_light:
		_attack_buffer = 0.0
		_deferred_light_attack.call_deferred()

func _deferred_light_attack() -> void:
	if attack_cooldown_timer <= 0.0 and current_form:
		current_form.attack(self)

## Damage bonuses from the skill tree
func _skill_damage_mult(kind: String) -> float:
	var m := 1.0
	if current_form == null:
		return m
	match current_form.form_id:
		"human":
			if kind == "L" and _has_upg("human_brawler"):
				m *= 1.35
		"bear":
			if _has_upg("bear_rage") and current_hp * 3 <= max_hp:
				m *= 2.0
		"tiger":
			if _has_upg("tiger_apex") and not is_on_floor():
				m *= 1.5
		"mole":
			if _has_upg("mole_earthshaker"):
				m *= 1.3
	return m

func _skill_knockback_mult() -> float:
	if current_form and current_form.form_id == "mole" and _has_upg("mole_earthshaker"):
		return 1.5
	return 1.0

## After any hit lands
func _on_skill_hit(_body: Node, _heavy: bool, _finisher: bool) -> void:
	if current_form == null:
		return
	if current_form.form_id == "squirrel" and _has_upg("squirrel_sky_dancer") and not is_on_floor():
		refill_air_actions()

## Mole "Tremor": a rock spike bursts out of the ground a little ahead
func _spawn_tremor() -> void:
	if get_parent() == null:
		return
	var at := global_position + Vector2(facing_direction * 64.0, current_form.collider_size.y * 0.5)
	SlashFX.spawn(get_parent(), at, facing_direction, 22.0, Color(0.75, 0.6, 0.45), "ground", 0.3)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(28, 40)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, at - Vector2(0, 20))
	q.collision_mask = 0xFFFF
	q.collide_with_areas = false
	q.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 8):
		var b = hit.collider
		if b and b.has_method("take_damage") and b != self:
			b.take_damage(2, "Tremor")
			if b.has_method("apply_knockback") and not b.is_in_group("boss"):
				b.apply_knockback(Vector2(facing_direction * 60.0, -320.0))

## Squirrel "Acorn Toss": throws an acorn in an arc
func _throw_acorn() -> void:
	if get_parent() == null:
		return
	var a := AcornShot.new()
	a.global_position = global_position + Vector2(facing_direction * 8.0, -6.0)
	a.velocity = Vector2(facing_direction * 260.0, -160.0)
	get_parent().add_child(a)
