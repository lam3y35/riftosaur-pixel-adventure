class_name Player
extends CharacterBody2D

signal state_changed(old_state: int, new_state: int)
signal jumped()
signal landed()
signal slided()
signal dived()
signal air_dashed()
signal ground_slammed()
signal hazard_broken(hazard: Hazard, source: String)
signal died(cause: String)
signal gem_collected(count: int, score_bonus: int)
signal skill_used(type: int)
signal shield_broken()
signal practice_hit_absorbed(cause: String, hazard: Hazard)
signal hearts_changed(current: int, maximum: int)
signal heart_shield_lost(remaining: int)
signal trap_debuff_started(trap_kind: int, duration: float)
signal flight_started(flight_type: int, duration: float)
signal flight_warning(remaining_time: float)
signal flight_ended()
signal flight_time_updated(remaining_time: float, total_time: float)
signal attack_performed(world_pos: Vector2)
signal overdrive_started(duration: float)
signal overdrive_ended()
signal trap_survived(trap_kind: int)
signal super_bounced(world_pos: Vector2)
signal flow_hopped(world_pos: Vector2)
signal gravity_flipped(new_dir: float)
signal mech_ejected()
signal rift_form_changed(new_form: int)

const CombatProjectileScript = preload("res://scripts/objects/combat_projectile.gd")

enum RiftForm {
	NONE = 0,
	GRAVITY_FLIP = 1,
	MECH_SUIT = 2,
	PLASMA_SURF = 3
}

var last_cause_of_death: String = "Collision"

@export var config: GameplayConfig

var state_machine: PlayerStateMachine = PlayerStateMachine.new()
var current_speed: float = 0.0
var jump_buffer_timer: float = 0.0
var coyote_timer: float = 0.0
var jump_hold_timer: float = 0.0
var is_jump_holding: bool = false
var jump_held: bool = false # Virtual/simulated hold flag for touch/tests
var slide_held: bool = false # Virtual/simulated slide hold flag for touch/tests
var steer_input: float = 0.0 # -1.0 to 1.0 (Mode 3 Freestyle)
var is_steer_enabled: bool = false
var invulnerability_timer: float = 0.0 # Spawn shield protection
var slide_timer: float = 0.0
var run_anim_timer: float = 0.0
var current_skin: String = "classic"
var auto_hold_jump: bool = false
var bonus_forward_vx: float = 0.0
var icy_slide_boost: float = 0.0
var fx_container: Node = null
var _anim_tween: Tween = null
var _flash_tween: Tween = null

# Session 5 Skills & Collectibles State
var skill_manager: SkillManager
var gems_collected: int = 0
var is_magnet_active: bool = false
var passive_magnet: bool = false
var base_bounce_multiplier: float = 1.0
var bounce_multiplier: float = 1.0
var is_ground_slamming: bool = false
var is_air_dashing: bool = false
var air_dash_timer: float = 0.0
var practice_shield_enabled: bool = false
var practice_immortal: bool = false
var gravity_scale_modifier: float = 1.0
var trap_debuff_timer: float = 0.0
var trap_speed_penalty: float = 0.0
var trap_type: int = 0
var trap_speed_timer: float = 0.0
var trap_gravity_timer: float = 0.0
var trap_gravity_mult: float = 1.0
var trap_glitch_timer: float = 0.0
var trap_skill_jam_timer: float = 0.0
var max_hearts: int = 1
var current_hearts: int = 1
var _trick_tween: Tween = null

# Session 6 Flight State (M5)
var is_flying: bool = false
var flight_type: int = 0 # 1 = Mechanical Wings, 2 = Rocket Relic
var flight_duration_total: float = 0.0
var flight_timer: float = 0.0
var flight_warning_time: float = 2.0
var flight_warning_triggered: bool = false
var flight_up_input: bool = false
var flight_down_input: bool = false
var flight_anim_timer: float = 0.0
var flight_overlay: Sprite2D = null

# Riftosaur 2.0 Action-Combat, Overdrive, Movement Tech & Rift Forms
var attack_cooldown: float = 1.1
var attack_cooldown_timer: float = 0.0
var is_overdrive_active: bool = false
var overdrive_timer: float = 0.0
var overdrive_total_duration: float = 6.0
var _trap_was_active: bool = false
var _trap_active_kind: int = 0
var _trap_took_damage: bool = false
var max_air_jumps: int = 0
var air_jumps_used: int = 0
var dive_shockwave_level: int = 0
var air_stomp_chain: int = 0
var _flow_hop_window: float = 0.0
var _recent_dive_timer: float = 0.0
var rift_form: int = RiftForm.NONE
var gravity_dir: float = 1.0
var mech_armor_active: bool = false
var _mech_fire_timer: float = 0.0
var _surf_phase: float = 0.0

const SKIN_TEXTURES: Dictionary = {
	"classic": "res://assets/sprites/dinosaur_sheet_classic.png",
	"emerald": "res://assets/sprites/dinosaur_sheet_emerald.png",
	"ruby": "res://assets/sprites/dinosaur_sheet_ruby.png",
	"cyber": "res://assets/sprites/dinosaur_sheet_cyber.png",
	"gold": "res://assets/sprites/dinosaur_sheet_gold.png",
	"cobalt": "res://assets/sprites/dinosaur_sheet_cobalt.png",
	"obsidian": "res://assets/sprites/dinosaur_sheet_obsidian.png",
	"amethyst": "res://assets/sprites/dinosaur_sheet_amethyst.png",
	"inferno": "res://assets/sprites/dinosaur_sheet_inferno.png",
	"plasma": "res://assets/sprites/dinosaur_sheet_plasma.png",
	"jade_emperor": "res://assets/sprites/dinosaur_sheet_jade_emperor.png",
	"crimson_rex": "res://assets/sprites/dinosaur_sheet_crimson_rex.png",
	"celestial": "res://assets/sprites/dinosaur_sheet_celestial.png",
	"void_walker": "res://assets/sprites/dinosaur_sheet_void_walker.png",
	"diamond_apex": "res://assets/sprites/dinosaur_sheet_diamond_apex.png",
	"chromatic_god": "res://assets/sprites/dinosaur_sheet_chromatic_god.png"
}

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var ceiling_ray: RayCast2D = $CeilingRay
@onready var ceiling_ray_back: RayCast2D = $CeilingRayBack

var box_shape: RectangleShape2D

func _init() -> void:
	state_machine.state_changed.connect(_on_state_machine_state_changed)
	state_machine.change_state(PlayerStateMachine.State.RUN)
	skill_manager = SkillManager.new(self)

func _ready() -> void:
	add_to_group("player")
	if config == null:
		config = load("res://resources/gameplay_config/gameplay_config.tres")
		if config == null:
			config = GameplayConfig.new()

	current_speed = config.opening_speed

	# Ensure separate instance of shape to avoid mutating shared resource
	if box_shape == null:
		box_shape = RectangleShape2D.new()
	box_shape.size = config.standing_extents * 2.0
	if collision_shape:
		collision_shape.shape = box_shape
		collision_shape.position = config.standing_offset

	# Apply initial skin
	set_skin(current_skin)

func set_skin(skin_id: String) -> bool:
	if not SKIN_TEXTURES.has(skin_id):
		return false
	current_skin = skin_id
	var tex_path: String = SKIN_TEXTURES[skin_id]
	if ResourceLoader.exists(tex_path):
		var tex = load(tex_path)
		if tex and sprite:
			sprite.texture = tex
	elif ResourceLoader.exists("res://assets/sprites/dinosaur_sheet.png"):
		var tex = load("res://assets/sprites/dinosaur_sheet.png")
		if tex and sprite:
			sprite.texture = tex
	return true

func get_skin() -> String:
	return current_skin

func _process(delta: float) -> void:
	# Keep mascot alive with subtle idle breathing/blink when frozen on title screen
	if not is_physics_processing() and state_machine.current_state == PlayerStateMachine.State.IDLE:
		state_machine.time_in_state += delta
		_update_presentation(delta)
	if global_position.y < 200.0 or rift_form != RiftForm.NONE or is_overdrive_active:
		queue_redraw()
	elif _was_drawing_landing_guide:
		_was_drawing_landing_guide = false
		queue_redraw()

var _was_drawing_landing_guide: bool = false

func _draw() -> void:
	# 1. Rift Form Procedural Pixel Overlays (Mech Exosuit / Plasma Surfboard / Gravity Halo)
	if state_machine.current_state != PlayerStateMachine.State.DEAD:
		if rift_form == RiftForm.MECH_SUIT:
			# Armored Cyber-Dino Mech Exosuit
			draw_rect(Rect2(-15.0, -18.0, 30.0, 32.0), Color(0.14, 0.22, 0.34, 0.85))
			draw_rect(Rect2(-15.0, -18.0, 30.0, 32.0), Color(0.95, 0.28, 0.52, 0.95), false, 2.0)
			# Twin shoulder cannons
			draw_rect(Rect2(10.0, -13.0, 11.0, 4.0), Color(0.82, 0.88, 0.95))
			draw_rect(Rect2(10.0, -5.0, 11.0, 4.0), Color(0.82, 0.88, 0.95))
			draw_rect(Rect2(19.0, -13.0, 3.0, 4.0), Color(1.0, 0.32, 0.58))
			draw_rect(Rect2(19.0, -5.0, 3.0, 4.0), Color(1.0, 0.32, 0.58))
			# Glowing visor bar
			draw_rect(Rect2(-4.0, -14.0, 13.0, 3.5), Color(0.28, 0.98, 1.0))
			# Thruster jet behind
			draw_colored_polygon(PackedVector2Array([Vector2(-15, -4), Vector2(-24 - sin(_surf_phase * 2.0) * 4.0, 0), Vector2(-15, 4)]), Color(1.0, 0.55, 0.15, 0.9))
		elif rift_form == RiftForm.PLASMA_SURF:
			# Glowing Cyan/Magenta Hover Surfboard underneath feet
			var tilt: float = clampf(velocity.y * 0.0012, -0.22, 0.22)
			draw_set_transform(Vector2(0.0, 13.0), tilt)
			draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(-12, -3.5), Vector2(14, -3.5), Vector2(21, 0), Vector2(13, 3.5), Vector2(-14, 3.5)]), Color(0.18, 0.95, 1.0, 0.95))
			draw_line(Vector2(-14, 0), Vector2(16, 0), Color(1.0, 0.28, 0.82, 0.95), 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-18, -2), Vector2(-32, 0), Vector2(-18, 2)]), Color(0.32, 0.96, 1.0, 0.65))
			draw_set_transform(Vector2.ZERO, 0.0)
		elif rift_form == RiftForm.GRAVITY_FLIP:
			var g_col := Color(0.75, 0.32, 1.0, 0.72) if gravity_dir < 0.0 else Color(0.25, 0.92, 1.0, 0.65)
			draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 18, g_col, 1.6)

	if global_position.y >= 195.0 or state_machine.current_state == PlayerStateMachine.State.DEAD or rift_form == RiftForm.GRAVITY_FLIP:
		return
	_was_drawing_landing_guide = true
	var ground_local_y: float = 229.0 - global_position.y
	if ground_local_y <= 16.0:
		return
	var height_ratio: float = clampf((195.0 - global_position.y) / 140.0, 0.25, 1.0)
	var shadow_w: float = lerpf(11.0, 6.0, height_ratio)
	var shadow_alpha: float = lerpf(0.42, 0.22, height_ratio)
	# Crisp ground shadow + subtle landing ring so player always sees exact landing spot
	draw_rect(Rect2(-shadow_w, ground_local_y - 1.5, shadow_w * 2.0, 3.0), Color(0.05, 0.08, 0.14, shadow_alpha))
	draw_line(Vector2(-shadow_w * 0.7, ground_local_y), Vector2(shadow_w * 0.7, ground_local_y), Color(0.55, 0.92, 1.0, 0.55), 1.0)
	# Subtle vertical guide ticks when very high
	if global_position.y < 145.0:
		var y_cursor: float = 18.0
		while y_cursor < ground_local_y - 6.0:
			draw_line(Vector2(0.0, y_cursor), Vector2(0.0, minf(y_cursor + 4.0, ground_local_y - 6.0)), Color(0.55, 0.92, 1.0, 0.28), 1.0)
			y_cursor += 12.0

func _physics_process(delta: float) -> void:
	# Update timers
	_update_timers(delta)

	# Process state and inputs
	_process_state(delta)

	# Decay forward boost (e.g. from BouncePad) smoothly
	if bonus_forward_vx > 0.0:
		bonus_forward_vx = maxf(bonus_forward_vx - 260.0 * delta, 0.0)

	# Horizontal speed progression
	if state_machine.current_state != PlayerStateMachine.State.DEAD and state_machine.current_state != PlayerStateMachine.State.IDLE:
		var extra_vx: float = bonus_forward_vx + (trap_speed_penalty if trap_debuff_timer > 0.0 else 0.0)
		if is_overdrive_active:
			extra_vx += 65.0
		if rift_form == RiftForm.PLASMA_SURF:
			extra_vx += 105.0
		elif rift_form == RiftForm.MECH_SUIT:
			extra_vx += 25.0
		if state_machine.current_state == PlayerStateMachine.State.SLIDE and icy_slide_boost > 0.0:
			extra_vx += icy_slide_boost
		if state_machine.current_state == PlayerStateMachine.State.AIR_DASH:
			velocity.x = current_speed + 320.0
		elif is_steer_enabled:
			var kb_steer = Input.get_axis("ui_left", "ui_right")
			var final_steer = steer_input if absf(steer_input) > 0.1 else kb_steer
			# Left movement only works while jumping / airborne; right movement works anytime
			if final_steer < 0.0 and is_on_floor():
				final_steer = 0.0
			velocity.x = maxf(current_speed + extra_vx + (final_steer * 150.0), 60.0)
		else:
			velocity.x = current_speed + extra_vx
	else:
		velocity.x = 0.0

	# Apply physics movement
	move_and_slide()

	# Post-movement ground checks & state reconciliation
	_post_movement_check(delta)

	# Update visual presentation
	_update_presentation(delta)

func _update_timers(delta: float) -> void:
	state_machine.update(delta)
	_surf_phase += delta * 9.0

	if skill_manager:
		skill_manager.update(delta)

	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer = maxf(attack_cooldown_timer - delta, 0.0)

	if _flow_hop_window > 0.0:
		_flow_hop_window = maxf(_flow_hop_window - delta, 0.0)

	if _recent_dive_timer > 0.0:
		_recent_dive_timer = maxf(_recent_dive_timer - delta, 0.0)

	if is_overdrive_active:
		overdrive_timer = maxf(overdrive_timer - delta, 0.0)
		if overdrive_timer <= 0.0:
			end_overdrive()

	if rift_form == RiftForm.MECH_SUIT and state_machine.current_state != PlayerStateMachine.State.DEAD:
		_mech_fire_timer -= delta
		if _mech_fire_timer <= 0.0:
			_mech_fire_timer = 0.24
			_fire_mech_twin_lasers()

	if invulnerability_timer > 0.0:
		invulnerability_timer = maxf(invulnerability_timer - delta, 0.0)

	if trap_speed_timer > 0.0:
		trap_speed_timer = maxf(trap_speed_timer - delta, 0.0)
		if trap_speed_timer <= 0.0:
			trap_speed_penalty = 0.0

	if trap_gravity_timer > 0.0:
		trap_gravity_timer = maxf(trap_gravity_timer - delta, 0.0)
		if trap_gravity_timer <= 0.0:
			trap_gravity_mult = 1.0

	if trap_glitch_timer > 0.0:
		trap_glitch_timer = maxf(trap_glitch_timer - delta, 0.0)

	if trap_skill_jam_timer > 0.0:
		trap_skill_jam_timer = maxf(trap_skill_jam_timer - delta, 0.0)

	trap_debuff_timer = maxf(trap_speed_timer, maxf(trap_gravity_timer, maxf(trap_glitch_timer, trap_skill_jam_timer)))
	if trap_debuff_timer <= 0.0:
		if _trap_was_active:
			_trap_was_active = false
			if not _trap_took_damage and state_machine.current_state != PlayerStateMachine.State.DEAD:
				trap_survived.emit(_trap_active_kind)
			_trap_took_damage = false
		trap_speed_penalty = 0.0
		trap_gravity_mult = 1.0
		if sprite:
			sprite.modulate = Color.WHITE

	if jump_buffer_timer > 0.0:
		jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)

	if is_on_floor():
		coyote_timer = config.coyote_time
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)

func _process_state(delta: float) -> void:
	var state = state_machine.current_state

	if state == PlayerStateMachine.State.DEAD:
		velocity.y += config.gravity * delta
		return

	# Skill activation input
	if Input.is_action_just_pressed("skill"):
		use_skill()

	# Rift Form special physics overrides (Plasma Surfboard & Gravity-Flip)
	if rift_form == RiftForm.PLASMA_SURF and not is_flying:
		var carve_up: bool = Input.is_action_pressed("jump") or jump_held
		velocity.y = -215.0 if carve_up else 195.0
		if position.y <= 54.0 and velocity.y < 0.0:
			position.y = 54.0
			velocity.y = 0.0
		elif position.y >= 216.0 and velocity.y > 0.0:
			position.y = 216.0
			velocity.y = 0.0
		return

	if rift_form == RiftForm.GRAVITY_FLIP and not is_flying:
		if Input.is_action_just_pressed("jump"):
			flip_gravity()
		velocity.y += config.gravity * 1.15 * gravity_dir * delta
		velocity.y = clampf(velocity.y, -560.0, 560.0)
		return

	# Buffer jump input
	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = config.jump_buffer_time
		# Sky Claws Mid-Air Double Jump (only when max_air_jumps > 0!)
		if not is_on_floor() and coyote_timer <= 0.0 and not is_flying and max_air_jumps > 0 and air_jumps_used < max_air_jumps:
			var st_dj := state_machine.current_state
			if st_dj == PlayerStateMachine.State.JUMP_RISE or st_dj == PlayerStateMachine.State.JUMP_APEX or st_dj == PlayerStateMachine.State.JUMP_FALL or st_dj == PlayerStateMachine.State.DIVE:
				_execute_air_jump()
				return

	# Jump release early (respects Accessibility auto_hold_jump)
	if Input.is_action_just_released("jump") and is_jump_holding and not auto_hold_jump:
		is_jump_holding = false
		if velocity.y < 0.0:
			velocity.y *= config.early_jump_release_multiplier

	match state:
		PlayerStateMachine.State.RUN, PlayerStateMachine.State.IDLE:
			_handle_ground_state(delta)

		PlayerStateMachine.State.JUMP_RISE:
			_handle_jump_rise_state(delta)

		PlayerStateMachine.State.JUMP_APEX:
			_handle_jump_apex_state(delta)

		PlayerStateMachine.State.JUMP_FALL:
			_handle_jump_fall_state(delta)

		PlayerStateMachine.State.LAND:
			_handle_land_state(delta)

		PlayerStateMachine.State.SLIDE:
			_handle_slide_state(delta)

		PlayerStateMachine.State.DIVE:
			_handle_dive_state(delta)

		PlayerStateMachine.State.AIR_DASH:
			_handle_air_dash_state(delta)

		PlayerStateMachine.State.FLIGHT:
			_handle_flight_state(delta)

func trigger_jump_press() -> void:
	if state_machine.current_state == PlayerStateMachine.State.DEAD:
		return
	jump_held = true
	if rift_form == RiftForm.PLASMA_SURF:
		return
	if rift_form == RiftForm.GRAVITY_FLIP:
		flip_gravity()
		return
	jump_buffer_timer = config.jump_buffer_time
	if (state_machine.current_state == PlayerStateMachine.State.RUN or state_machine.current_state == PlayerStateMachine.State.IDLE or state_machine.current_state == PlayerStateMachine.State.LAND or coyote_timer > 0.0) and velocity.y >= -10.0:
		if not is_flying:
			_execute_jump()
	elif not is_flying and max_air_jumps > 0 and air_jumps_used < max_air_jumps:
		_execute_air_jump()

func _execute_air_jump() -> void:
	air_jumps_used += 1
	jump_buffer_timer = 0.0
	jump_hold_timer = 0.0
	is_jump_holding = true
	is_ground_slamming = false
	velocity.y = -config.initial_jump_velocity * 1.12
	state_machine.change_state(PlayerStateMachine.State.JUMP_RISE)
	jumped.emit()
	_apply_takeoff_stretch()
	_spawn_dust_puff()

func trigger_slide_press() -> void:
	if state_machine.current_state == PlayerStateMachine.State.DEAD:
		return
	slide_held = true
	if is_flying:
		return
	var st := state_machine.current_state
	if st == PlayerStateMachine.State.JUMP_RISE or st == PlayerStateMachine.State.JUMP_APEX or st == PlayerStateMachine.State.JUMP_FALL:
		_trigger_dive()
	elif st == PlayerStateMachine.State.RUN or st == PlayerStateMachine.State.IDLE or st == PlayerStateMachine.State.LAND:
		if is_standing_on_one_way_platform():
			drop_through_one_way_platform()
		else:
			_enter_slide()

func _is_slide_pressed() -> bool:
	return Input.is_action_pressed("slide") or slide_held

func is_standing_on_one_way_platform() -> bool:
	if not is_on_floor():
		return false
	for i in range(get_slide_collision_count()):
		var col = get_slide_collision(i)
		var collider = col.get_collider()
		if collider and (collider.is_in_group("one_way_platform") or (collider.has_method("get") and collider.get("is_one_way") == true)):
			if col.get_normal().y < -0.6:
				return true
	return false

func drop_through_one_way_platform() -> void:
	if state_machine.current_state == PlayerStateMachine.State.SLIDE:
		_exit_slide()
	position.y += 4.0
	velocity.y = maxf(velocity.y, 80.0)
	state_machine.change_state(PlayerStateMachine.State.JUMP_FALL)

func bounce_launch(force: float, forward_boost: float = 0.0) -> void:
	if state_machine.current_state == PlayerStateMachine.State.DEAD:
		return
	if is_flying:
		# Do not corrupt active flight state on pad contact; grant gentle upward boost instead
		velocity.y = minf(velocity.y, -180.0)
		return
	var is_super: bool = (state_machine.current_state == PlayerStateMachine.State.DIVE or _recent_dive_timer > 0.0)
	if state_machine.current_state == PlayerStateMachine.State.SLIDE:
		_exit_slide()
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	jump_hold_timer = 0.0
	is_jump_holding = false
	air_jumps_used = 0
	var final_force: float = force * bounce_multiplier * (1.26 if is_super else 1.0)
	velocity.y = final_force
	var final_fwd: float = maxf(forward_boost, 95.0) if is_super else forward_boost
	if final_fwd > 0.0:
		bonus_forward_vx = maxf(bonus_forward_vx, final_fwd)
	_flow_hop_window = 0.14
	state_machine.change_state(PlayerStateMachine.State.JUMP_RISE)
	_apply_takeoff_stretch()
	jumped.emit()
	if is_super:
		super_bounced.emit(global_position)

func _handle_ground_state(_delta: float) -> void:
	# Check for buffered or immediate jump
	if jump_buffer_timer > 0.0:
		_execute_jump()
		return

	# Check for slide or drop-through
	if _is_slide_pressed():
		if is_standing_on_one_way_platform():
			drop_through_one_way_platform()
		else:
			_enter_slide()
		return

	# Check if walked off a ledge
	if not is_on_floor():
		state_machine.change_state(PlayerStateMachine.State.JUMP_FALL)

func _handle_jump_rise_state(delta: float) -> void:
	var is_holding = Input.is_action_pressed("jump") or jump_held or auto_hold_jump
	# Variable jump hold boost
	if is_jump_holding and is_holding:
		jump_hold_timer += delta
		if jump_hold_timer < config.max_jump_hold_time:
			velocity.y -= config.jump_hold_force * delta
		else:
			is_jump_holding = false
	else:
		is_jump_holding = false

	# Apply gravity
	velocity.y += config.gravity * gravity_scale_modifier * trap_gravity_mult * delta

	# Check for dive input
	if Input.is_action_just_pressed("slide"):
		_trigger_dive()
		return

	# Transition to apex when vertical speed nears peak
	if velocity.y >= -40.0:
		state_machine.change_state(PlayerStateMachine.State.JUMP_APEX)

func _handle_jump_apex_state(delta: float) -> void:
	velocity.y += config.gravity * 0.75 * gravity_scale_modifier * trap_gravity_mult * delta # Slight float at apex

	if Input.is_action_just_pressed("slide"):
		_trigger_dive()
		return

	if velocity.y > 40.0:
		state_machine.change_state(PlayerStateMachine.State.JUMP_FALL)

func _handle_jump_fall_state(delta: float) -> void:
	# Fall gravity multiplier for snappy descent
	velocity.y += config.gravity * config.fall_gravity_multiplier * gravity_scale_modifier * trap_gravity_mult * delta

	# Coyote jump check
	if coyote_timer > 0.0 and jump_buffer_timer > 0.0:
		_execute_jump()
		return

	# Dive check
	if Input.is_action_just_pressed("slide"):
		_trigger_dive()
		return

func _trigger_dive() -> void:
	is_jump_holding = false
	_recent_dive_timer = 0.25
	velocity.y = config.dive_velocity
	state_machine.change_state(PlayerStateMachine.State.DIVE)
	dived.emit()

func _handle_land_state(_delta: float) -> void:
	# Responsiveness: allow buffered or new jumps during squash
	if jump_buffer_timer > 0.0:
		_execute_jump()
		return

	if _is_slide_pressed():
		if is_standing_on_one_way_platform():
			drop_through_one_way_platform()
		else:
			_enter_slide()
		return

	# Land state plays squash, then transitions back to run
	if state_machine.time_in_state >= config.squash_duration:
		state_machine.change_state(PlayerStateMachine.State.RUN)

func _handle_slide_state(delta: float) -> void:
	slide_timer += delta

	# If slid off a ledge or in mid-air, apply gravity immediately
	if not is_on_floor():
		_exit_slide()
		velocity.y += config.gravity * delta
		state_machine.change_state(PlayerStateMachine.State.JUMP_FALL)
		return

	# Stay sliding continuously as long as slide input is held; recover once released
	var is_sliding = _is_slide_pressed()
	var wants_to_recover = not is_sliding
	if wants_to_recover:
		# Ensure ceiling is clear (both front and back rays) before standing
		var front_blocked = ceiling_ray != null and ceiling_ray.is_colliding()
		var back_blocked = ceiling_ray_back != null and ceiling_ray_back.is_colliding()
		if not front_blocked and not back_blocked:
			_exit_slide()
		# If ceiling is blocked, stay sliding safely

func _handle_dive_state(_delta: float) -> void:
	if is_ground_slamming:
		velocity.y = 700.0
	else:
		velocity.y = config.dive_velocity

func _handle_air_dash_state(delta: float) -> void:
	air_dash_timer -= delta
	velocity.y = 0.0
	if air_dash_timer <= 0.0:
		is_air_dashing = false
		if sprite:
			sprite.scale = Vector2.ONE
		state_machine.change_state(PlayerStateMachine.State.JUMP_FALL)

func _handle_flight_state(delta: float) -> void:
	flight_timer = maxf(flight_timer - delta, 0.0)
	flight_time_updated.emit(flight_timer, flight_duration_total)

	if flight_timer <= flight_warning_time and not flight_warning_triggered:
		flight_warning_triggered = true
		flight_warning.emit(flight_timer)

	if flight_timer <= 0.0:
		end_flight()
		return

	# Vertical control with up and down input
	var kb_up = Input.is_action_pressed("jump") or Input.is_action_pressed("ui_up")
	var kb_down = Input.is_action_pressed("slide") or Input.is_action_pressed("ui_down")
	var up = kb_up or flight_up_input
	var down = kb_down or flight_down_input

	# Mechanical wings: steady lift & gliding (210 px/s / 130 px/s)
	# Rocket relic: strong thrust (340 px/s / 160 px/s)
	var up_speed = 210.0 if flight_type == 1 else 340.0
	var down_speed = 130.0 if flight_type == 1 else 160.0

	if up and not down:
		velocity.y = -up_speed
	elif down and not up:
		# Spec: in flight, down input gives gradual descent, NEVER a grounded action
		velocity.y = down_speed
	else:
		# Gentle float hover oscillation
		velocity.y = sin(state_machine.time_in_state * 4.0) * 15.0

	# Ceiling bound (y=40)
	if position.y < 40.0 and velocity.y < 0.0:
		velocity.y = 0.0
		position.y = 40.0

	# Floor touch during flight cushioned without crash
	if is_on_floor() and velocity.y > 0.0:
		velocity.y = 0.0

func _execute_jump() -> void:
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	jump_hold_timer = 0.0
	is_jump_holding = true
	if _flow_hop_window > 0.0:
		_flow_hop_window = 0.0
		bonus_forward_vx = maxf(bonus_forward_vx, 48.0)
		flow_hopped.emit(global_position)
	velocity.y = -config.initial_jump_velocity
	state_machine.change_state(PlayerStateMachine.State.JUMP_RISE)
	jumped.emit()
	_apply_takeoff_stretch()

func _enter_slide() -> void:
	if not is_on_floor():
		# Mid-air slide becomes dive down, cannot hover in air
		_trigger_dive()
		return
	slide_timer = 0.0
	state_machine.change_state(PlayerStateMachine.State.SLIDE)
	if box_shape:
		box_shape.size = config.sliding_extents * 2.0
	if collision_shape:
		collision_shape.position = config.sliding_offset
	slided.emit()

func _exit_slide() -> void:
	if box_shape:
		box_shape.size = config.standing_extents * 2.0
	if collision_shape:
		collision_shape.position = config.standing_offset
	state_machine.change_state(PlayerStateMachine.State.RUN)

func _post_movement_check(_delta: float) -> void:
	if is_on_floor():
		air_jumps_used = 0
		air_stomp_chain = 0
		var st = state_machine.current_state
		if st == PlayerStateMachine.State.JUMP_FALL or st == PlayerStateMachine.State.JUMP_RISE or st == PlayerStateMachine.State.JUMP_APEX or st == PlayerStateMachine.State.DIVE or st == PlayerStateMachine.State.AIR_DASH:
			var was_dive: bool = (st == PlayerStateMachine.State.DIVE)
			# Just landed
			velocity.y = 0.0
			landed.emit()
			_spawn_dust_puff()
			_apply_landing_squash()
			if was_dive:
				_flow_hop_window = 0.14

			if is_ground_slamming or (was_dive and dive_shockwave_level > 0) or rift_form == RiftForm.MECH_SUIT:
				_execute_ground_slam_shockwave(140.0 if is_ground_slamming else (120.0 if dive_shockwave_level >= 2 else 95.0))
				is_ground_slamming = false

			if skill_manager:
				skill_manager.on_player_landed()

			# Check if jump was buffered during fall
			if jump_buffer_timer > 0.0:
				_execute_jump()
			elif _is_slide_pressed():
				if is_standing_on_one_way_platform():
					drop_through_one_way_platform()
				else:
					_enter_slide()
			else:
				state_machine.change_state(PlayerStateMachine.State.LAND)

func _kill_anim_tween() -> void:
	if _anim_tween and _anim_tween.is_valid():
		_anim_tween.kill()
	_anim_tween = null

func _kill_flash_tween() -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null

func _apply_landing_squash() -> void:
	if not is_inside_tree() or sprite == null:
		return
	_kill_anim_tween()
	_anim_tween = create_tween()
	if _anim_tween:
		_anim_tween.tween_property(sprite, "scale", config.landing_squash_scale, config.squash_duration * 0.5)
		_anim_tween.tween_property(sprite, "scale", Vector2.ONE, config.squash_duration * 0.5)

func _apply_takeoff_stretch() -> void:
	if not is_inside_tree() or sprite == null:
		return
	_kill_anim_tween()
	_anim_tween = create_tween()
	if _anim_tween:
		_anim_tween.tween_property(sprite, "scale", config.takeoff_stretch_scale, config.stretch_duration * 0.5)
		_anim_tween.tween_property(sprite, "scale", Vector2.ONE, config.stretch_duration * 0.5)

func _spawn_dust_puff() -> void:
	var target_parent: Node = fx_container if is_instance_valid(fx_container) else get_parent()
	if not is_inside_tree() or target_parent == null:
		return
	var dust = preload("res://scripts/player/dust_puff.gd").new()
	dust.global_position = global_position + Vector2(-6, 12)
	target_parent.add_child(dust)

func hit_hazard(cause: String = "Collision", force: bool = false, hazard: Hazard = null) -> void:
	if state_machine.current_state == PlayerStateMachine.State.DEAD:
		return
	if invulnerability_timer > 0.0 and not force:
		return

	# True Fever Overdrive Rampage: smash straight through hazards!
	if not force and is_overdrive_active:
		if is_instance_valid(hazard):
			if hazard.category == Hazard.Category.ENVIRONMENTAL:
				velocity.y = -320.0
				bonus_forward_vx = maxf(bonus_forward_vx, 120.0)
			else:
				hazard.destroy_hazard()
				hazard_broken.emit(hazard, "overdrive")
		_play_shield_break_fx()
		return

	# Rift-Mech Armor Shield: ejects mech safely instead of hurting hearts!
	if not force and rift_form == RiftForm.MECH_SUIT and mech_armor_active:
		mech_armor_active = false
		set_rift_form(RiftForm.NONE)
		invulnerability_timer = maxf(invulnerability_timer, 1.0)
		if is_instance_valid(hazard):
			if hazard.category == Hazard.Category.ENVIRONMENTAL:
				velocity.y = -320.0
			else:
				hazard.destroy_hazard()
				hazard_broken.emit(hazard, "mech_eject")
		_play_shield_break_fx()
		mech_ejected.emit()
		return

	if _trap_was_active:
		_trap_took_damage = true

	# Stone Shield absorption check
	if not force and skill_manager and skill_manager.has_shield:
		if skill_manager.absorb_shield_hit(hazard, practice_shield_enabled):
			if practice_shield_enabled:
				invulnerability_timer = maxf(invulnerability_timer, 0.85)
			if is_instance_valid(hazard):
				if hazard.category == Hazard.Category.ENVIRONMENTAL:
					velocity.y = -280.0
				else:
					hazard.destroy_hazard()
					hazard_broken.emit(hazard, "shield")
			_play_shield_break_fx()
			shield_broken.emit()
			return # Absorbed hit!

	# Practice & Tutorial immortality: never die, absorb hit and notify runner for adaptive hints / retry
	if not force and practice_immortal:
		invulnerability_timer = maxf(invulnerability_timer, 1.1)
		if is_instance_valid(hazard) and hazard.category == Hazard.Category.ENVIRONMENTAL:
			velocity.y = -320.0
			bonus_forward_vx = maxf(bonus_forward_vx, 115.0)
		elif is_on_floor():
			velocity.y = minf(velocity.y, -180.0)
		_play_shield_break_fx()
		practice_hit_absorbed.emit(cause, hazard)
		return

	# Difficulty Mode Extra Hearts / Shield Lives (Easy=2 hearts, Hard=3 hearts)
	if not force and current_hearts > 1:
		current_hearts -= 1
		invulnerability_timer = maxf(invulnerability_timer, 1.25)
		if is_instance_valid(hazard):
			if hazard.category == Hazard.Category.ENVIRONMENTAL:
				velocity.y = -320.0
				bonus_forward_vx = maxf(bonus_forward_vx, 115.0)
			else:
				hazard.destroy_hazard()
				hazard_broken.emit(hazard, "heart_shield")
		_play_shield_break_fx()
		hearts_changed.emit(current_hearts, max_hearts)
		heart_shield_lost.emit(current_hearts)
		return

	if max_hearts > 0:
		current_hearts = 0
		hearts_changed.emit(0, max_hearts)

	if is_flying:
		end_flight()
	jump_held = false
	slide_held = false
	is_jump_holding = false
	steer_input = 0.0
	bonus_forward_vx = 0.0
	if box_shape:
		box_shape.size = config.standing_extents * 2.0
	if collision_shape:
		collision_shape.position = config.standing_offset

	last_cause_of_death = cause
	state_machine.change_state(PlayerStateMachine.State.DEAD)
	velocity = Vector2.ZERO
	died.emit(cause)

func _play_shield_break_fx() -> void:
	# Visual shield break sparkle / flash
	if is_inside_tree() and sprite:
		_kill_flash_tween()
		_flash_tween = create_tween()
		if _flash_tween:
			_flash_tween.tween_property(sprite, "modulate", Color(2.0, 2.0, 2.0), 0.08)
			_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.12)

# --- Skill Actions ---

func use_skill(slot_idx: int = -1) -> bool:
	if skill_manager:
		var success: bool = skill_manager.activate_slot(slot_idx) if slot_idx >= 0 else skill_manager.activate()
		if success:
			skill_used.emit(skill_manager.current_skill)
		return success
	return false

func execute_bone_blade() -> void:
	# Forward slash attack: queries hazards in front of dinosaur
	_play_attack_anim()
	if not is_inside_tree():
		return

	var hazards = get_tree().get_nodes_in_group("hazards")
	for h in hazards:
		if h is Hazard and not h.is_destroyed:
			var dx = h.global_position.x - global_position.x
			var dy = absf(h.global_position.y - global_position.y)
			# Front reach 0..65px, height diff < 35px
			if dx >= -5.0 and dx <= 65.0 and dy <= 35.0:
				if h.category == Hazard.Category.BREAKABLE:
					h.destroy_hazard()
					hazard_broken.emit(h, "bone_blade")

func execute_boomerang() -> void:
	_play_attack_anim()
	var boom = BoomerangProjectile.new()
	boom.origin_player = self
	boom.global_position = global_position + Vector2(16, -6)
	var col = CollisionShape2D.new()
	var circ = CircleShape2D.new()
	circ.radius = 12.0
	col.shape = circ
	boom.add_child(col)

	var spr = Sprite2D.new()
	if ResourceLoader.exists("res://assets/sprites/skill_boomerang.png"):
		spr.texture = load("res://assets/sprites/skill_boomerang.png")
		spr.scale = Vector2(0.5, 0.5)
	boom.add_child(spr)

	var target_parent: Node = fx_container if is_instance_valid(fx_container) else get_parent()
	if target_parent:
		target_parent.add_child(boom)
	elif is_inside_tree():
		get_tree().current_scene.add_child(boom)

func execute_ground_slam() -> void:
	is_ground_slamming = true
	state_machine.change_state(PlayerStateMachine.State.DIVE)
	velocity.y = 700.0
	dived.emit()

func _execute_ground_slam_shockwave(radius: float = 140.0) -> void:
	if not is_inside_tree():
		return
	var hazards = get_tree().get_nodes_in_group("hazards")
	for h in hazards:
		if h is Hazard and not h.is_destroyed:
			var dist = global_position.distance_to(h.global_position)
			if dist <= radius:
				if h.category == Hazard.Category.BREAKABLE or h.category == Hazard.Category.CRAWLER or h.category == Hazard.Category.PROJECTILE:
					h.destroy_hazard()
					hazard_broken.emit(h, "ground_slam")

	ground_slammed.emit()

	# Shockwave ground flash
	if is_inside_tree() and sprite:
		_kill_flash_tween()
		_flash_tween = create_tween()
		if _flash_tween:
			_flash_tween.tween_property(sprite, "modulate", Color(1.5, 1.2, 0.5), 0.1)
			_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)

func execute_air_dash() -> void:
	is_air_dashing = true
	air_dash_timer = 0.18
	velocity = Vector2(current_speed + 320.0, 0.0)
	state_machine.change_state(PlayerStateMachine.State.AIR_DASH)
	_apply_takeoff_stretch()
	air_dashed.emit()

func execute_shockwave_roar() -> void:
	if not is_inside_tree():
		return
	var hazards = get_tree().get_nodes_in_group("hazards")
	for h in hazards:
		if is_instance_valid(h) and h is Hazard:
			var dx = h.global_position.x - global_position.x
			if dx >= -40.0 and dx <= 340.0 and h.category != Hazard.Category.ENVIRONMENTAL:
				h.destroy_hazard()
				hazard_broken.emit(h, "shockwave_roar")

func set_magnet_active(active: bool) -> void:
	is_magnet_active = active or passive_magnet

func set_bounce_multiplier(mult: float) -> void:
	bounce_multiplier = mult * base_bounce_multiplier

func add_gems(amount: int = 1, score_bonus: int = 15) -> void:
	gems_collected += amount
	gem_collected.emit(gems_collected, score_bonus)
	# Subtle collect hop / flash
	if is_inside_tree() and sprite:
		_kill_flash_tween()
		_flash_tween = create_tween()
		if _flash_tween:
			_flash_tween.tween_property(sprite, "modulate", Color(1.3, 1.3, 1.0), 0.06)
			_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.08)

func _play_attack_anim() -> void:
	if is_inside_tree() and sprite:
		_kill_anim_tween()
		_anim_tween = create_tween()
		if _anim_tween:
			_anim_tween.tween_property(sprite, "rotation_degrees", 15.0, 0.08)
			_anim_tween.tween_property(sprite, "rotation_degrees", 0.0, 0.12)

func perform_trick() -> void:
	if state_machine.current_state == PlayerStateMachine.State.DEAD:
		return
	if is_inside_tree() and sprite:
		if _trick_tween and _trick_tween.is_valid():
			_trick_tween.kill()
		sprite.rotation_degrees = 0.0
		_trick_tween = create_tween()
		if _trick_tween:
			_trick_tween.set_parallel(true)
			_trick_tween.tween_property(sprite, "rotation_degrees", 360.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_trick_tween.tween_property(sprite, "scale", Vector2(1.22, 1.22), 0.14)
			_trick_tween.chain().tween_property(sprite, "scale", Vector2.ONE, 0.16)
			_trick_tween.chain().tween_callback(func():
				if is_instance_valid(sprite):
					sprite.rotation_degrees = 0.0
			)
		_kill_flash_tween()
		_flash_tween = create_tween()
		if _flash_tween:
			_flash_tween.tween_property(sprite, "modulate", Color(1.4, 1.35, 0.5), 0.12)
			_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.25)

func set_hearts(total: int) -> void:
	max_hearts = maxi(total, 1)
	current_hearts = max_hearts
	hearts_changed.emit(current_hearts, max_hearts)

func heal_heart(amount: int = 1) -> void:
	if state_machine.current_state == PlayerStateMachine.State.DEAD:
		return
	var prev: int = current_hearts
	current_hearts = mini(current_hearts + maxi(amount, 1), max_hearts)
	if current_hearts != prev:
		hearts_changed.emit(current_hearts, max_hearts)

func can_attack() -> bool:
	return state_machine.current_state != PlayerStateMachine.State.DEAD and attack_cooldown_timer <= 0.0

func trigger_attack() -> bool:
	if not can_attack():
		return false
	attack_cooldown_timer = attack_cooldown * (0.65 if is_overdrive_active else 1.0)
	_play_attack_anim()

	# 1. Immediate melee cleave (95px forward)
	if is_inside_tree():
		for h in get_tree().get_nodes_in_group("hazards"):
			if is_instance_valid(h) and h is Hazard and not h.is_destroyed:
				var dx: float = h.global_position.x - global_position.x
				var dy: float = absf(h.global_position.y - global_position.y)
				if dx >= -10.0 and dx <= 95.0 and dy <= 44.0:
					if h.category == Hazard.Category.BREAKABLE or h.category == Hazard.Category.CRAWLER or h.category == Hazard.Category.AIRBORNE or h.category == Hazard.Category.PROJECTILE:
						if h.has_method("take_damage"):
							h.take_damage(2, "rift_strike", self)
						else:
							h.destroy_hazard()
							hazard_broken.emit(h, "rift_strike")

		# Melee cleave also hits active bosses if within reach
		for b in get_tree().get_nodes_in_group("active_boss"):
			if is_instance_valid(b) and b.has_method("take_boss_damage") and b.has_method("is_alive") and b.is_alive():
				var bpos: Vector2 = b.get_target_position() if b.has_method("get_target_position") else (b as Node2D).global_position
				if global_position.distance_to(bpos) <= 115.0:
					b.take_boss_damage(2, "rift_strike")

		# 2. Launch forward Ember Bolt projectile
		var target_parent: Node = fx_container if is_instance_valid(fx_container) else get_parent()
		if target_parent:
			var bolt := CombatProjectileScript.new()
			bolt.kind = CombatProjectileScript.ProjectileKind.EMBER_BOLT
			bolt.damage = 2 if is_overdrive_active else 1
			bolt.speed = 560.0
			bolt.velocity = Vector2(560.0, 0.0)
			bolt.pierce = 2
			bolt.max_lifetime = 0.52
			bolt.owner_player = self
			bolt.source_tag = "rift_strike"
			bolt.global_position = global_position + Vector2(18.0, -4.0)
			target_parent.add_child(bolt)

	attack_performed.emit(global_position)
	return true

func start_overdrive(duration: float = 6.0) -> void:
	if state_machine.current_state == PlayerStateMachine.State.DEAD:
		return
	overdrive_total_duration = maxf(duration, 1.0)
	overdrive_timer = maxf(overdrive_timer, overdrive_total_duration)
	if not is_overdrive_active:
		is_overdrive_active = true
		overdrive_started.emit(overdrive_total_duration)

func end_overdrive() -> void:
	if not is_overdrive_active:
		return
	is_overdrive_active = false
	overdrive_timer = 0.0
	invulnerability_timer = maxf(invulnerability_timer, 0.65)
	overdrive_ended.emit()

func set_rift_form(new_form: int) -> void:
	if rift_form == new_form:
		return
	# Clean up previous form
	if rift_form == RiftForm.GRAVITY_FLIP:
		gravity_dir = 1.0
		up_direction = Vector2.UP
		if sprite:
			sprite.flip_v = false
	rift_form = new_form
	mech_armor_active = (new_form == RiftForm.MECH_SUIT)
	_mech_fire_timer = 0.12
	if new_form == RiftForm.GRAVITY_FLIP:
		gravity_dir = 1.0
		up_direction = Vector2.UP
		if state_machine.current_state == PlayerStateMachine.State.SLIDE:
			_exit_slide()
	elif new_form == RiftForm.PLASMA_SURF:
		if state_machine.current_state == PlayerStateMachine.State.SLIDE:
			_exit_slide()
		velocity.y = 0.0
	elif new_form == RiftForm.NONE:
		gravity_dir = 1.0
		up_direction = Vector2.UP
		if sprite:
			sprite.flip_v = false
		invulnerability_timer = maxf(invulnerability_timer, 0.85)
		if not is_on_floor() and state_machine.current_state != PlayerStateMachine.State.DEAD:
			state_machine.change_state(PlayerStateMachine.State.JUMP_FALL)
	rift_form_changed.emit(new_form)
	queue_redraw()

func flip_gravity() -> void:
	if rift_form != RiftForm.GRAVITY_FLIP or state_machine.current_state == PlayerStateMachine.State.DEAD:
		return
	gravity_dir = -gravity_dir
	up_direction = Vector2(0.0, -gravity_dir)
	velocity.y = 320.0 * gravity_dir
	if sprite:
		sprite.flip_v = (gravity_dir < 0.0)
	_apply_takeoff_stretch()
	jumped.emit()
	gravity_flipped.emit(gravity_dir)
	queue_redraw()

func _fire_mech_twin_lasers() -> void:
	var target_parent: Node = fx_container if is_instance_valid(fx_container) else get_parent()
	if target_parent == null:
		return
	for y_off in [-11.0, -3.0]:
		var laser := CombatProjectileScript.new()
		laser.kind = CombatProjectileScript.ProjectileKind.MECH_LASER
		laser.damage = 1
		laser.speed = 660.0
		laser.velocity = Vector2(660.0, 0.0)
		laser.pierce = 1
		laser.max_lifetime = 0.72
		laser.owner_player = self
		laser.source_tag = "mech_laser"
		laser.global_position = global_position + Vector2(22.0, y_off)
		target_parent.add_child(laser)

func apply_trap_debuff(duration: float = 3.5, speed_boost: float = 115.0, kind: int = 0) -> void:
	if state_machine.current_state == PlayerStateMachine.State.DEAD or practice_immortal:
		return
	_trap_was_active = true
	_trap_active_kind = clampi(kind, 0, 3)
	_trap_took_damage = false
	trap_type = clampi(kind, 0, 3)
	var tint := Color(1.5, 0.85, 0.2)
	match trap_type:
		1: # HEAVY_GRAVITY
			trap_gravity_timer = maxf(trap_gravity_timer, duration)
			trap_gravity_mult = 1.55
			tint = Color(0.85, 0.55, 1.45)
		2: # VISION_GLITCH
			trap_glitch_timer = maxf(trap_glitch_timer, duration)
			tint = Color(0.45, 1.35, 1.45)
		3: # SKILL_JAM
			trap_skill_jam_timer = maxf(trap_skill_jam_timer, duration)
			tint = Color(1.45, 0.42, 0.45)
		_: # SPEED_SURGE
			trap_speed_timer = maxf(trap_speed_timer, duration)
			trap_speed_penalty = speed_boost
			tint = Color(1.5, 0.85, 0.2)
	trap_debuff_timer = maxf(trap_speed_timer, maxf(trap_gravity_timer, maxf(trap_glitch_timer, trap_skill_jam_timer)))

	trap_debuff_started.emit(trap_type, duration)
	if is_inside_tree() and sprite:
		_kill_flash_tween()
		_flash_tween = create_tween()
		if _flash_tween:
			_flash_tween.tween_property(sprite, "modulate", tint, 0.14)
			_flash_tween.tween_property(sprite, "modulate", Color(tint.r * 0.85, tint.g * 0.85, tint.b * 0.85), 0.25)

# --- Session 6 Flight System ---

func start_flight(type: int, duration: float = 0.0) -> void:
	if state_machine.current_state == PlayerStateMachine.State.DEAD:
		return
	if state_machine.current_state == PlayerStateMachine.State.SLIDE:
		_exit_slide()
	is_jump_holding = false
	jump_held = false
	slide_held = false
	jump_buffer_timer = 0.0

	flight_type = type
	if duration <= 0.0:
		duration = 7.0 if type == 1 else 5.0
	flight_duration_total = duration
	flight_timer = duration
	flight_warning_triggered = false
	is_flying = true
	_setup_flight_overlay()
	state_machine.change_state(PlayerStateMachine.State.FLIGHT)
	flight_started.emit(flight_type, flight_duration_total)

func end_flight() -> void:
	if not is_flying:
		return
	is_flying = false
	flight_timer = 0.0
	flight_up_input = false
	flight_down_input = false
	if flight_overlay:
		flight_overlay.visible = false

	# Spec: Return to normal physics gradually, with no sudden drop, and support landing.
	velocity.y = 60.0 # Gentle forward glide descent
	state_machine.change_state(PlayerStateMachine.State.JUMP_FALL)
	flight_ended.emit()

func set_flight_input(up: bool, down: bool) -> void:
	flight_up_input = up
	flight_down_input = down

func _setup_flight_overlay() -> void:
	if flight_overlay == null:
		flight_overlay = Sprite2D.new()
		flight_overlay.name = "FlightOverlay"
		flight_overlay.hframes = 4
		add_child(flight_overlay)

	if flight_type == 1:
		# Mechanical wings
		if ResourceLoader.exists("res://assets/sprites/flight_wings_anim.png"):
			flight_overlay.texture = load("res://assets/sprites/flight_wings_anim.png")
			flight_overlay.position = Vector2(0, -6)
			flight_overlay.rotation_degrees = 0.0
			flight_overlay.scale = Vector2.ONE
	elif flight_type == 2:
		# Rocket thruster flame
		if ResourceLoader.exists("res://assets/sprites/flight_flame_anim.png"):
			flight_overlay.texture = load("res://assets/sprites/flight_flame_anim.png")
			flight_overlay.position = Vector2(-16, 4)
			flight_overlay.rotation_degrees = -90.0
			flight_overlay.scale = Vector2.ONE

	flight_overlay.visible = true
	flight_anim_timer = 0.0

func reset() -> void:
	_kill_anim_tween()
	_kill_flash_tween()
	if state_machine.current_state == PlayerStateMachine.State.DEAD:
		state_machine.change_state(PlayerStateMachine.State.RESPAWN)
	state_machine.change_state(PlayerStateMachine.State.RUN)
	current_speed = config.opening_speed
	velocity = Vector2.ZERO
	is_jump_holding = false
	jump_held = false
	slide_held = false
	steer_input = 0.0
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	jump_hold_timer = 0.0
	slide_timer = 0.0
	run_anim_timer = 0.0
	bonus_forward_vx = 0.0
	icy_slide_boost = 0.0
	invulnerability_timer = 0.35 # Spawn shield against stale overlaps
	gems_collected = 0
	is_magnet_active = passive_magnet
	bounce_multiplier = base_bounce_multiplier
	gravity_scale_modifier = 1.0
	trap_debuff_timer = 0.0
	trap_speed_timer = 0.0
	trap_gravity_timer = 0.0
	trap_speed_penalty = 0.0
	trap_type = 0
	trap_gravity_mult = 1.0
	trap_glitch_timer = 0.0
	trap_skill_jam_timer = 0.0
	_trap_was_active = false
	_trap_active_kind = 0
	_trap_took_damage = false
	attack_cooldown_timer = 0.0
	is_overdrive_active = false
	overdrive_timer = 0.0
	max_air_jumps = 0
	air_jumps_used = 0
	dive_shockwave_level = 0
	air_stomp_chain = 0
	_flow_hop_window = 0.0
	_recent_dive_timer = 0.0
	rift_form = RiftForm.NONE
	gravity_dir = 1.0
	up_direction = Vector2.UP
	mech_armor_active = false
	_mech_fire_timer = 0.0
	if sprite:
		sprite.flip_v = false
	current_hearts = max_hearts
	hearts_changed.emit(current_hearts, max_hearts)
	if _trick_tween and _trick_tween.is_valid():
		_trick_tween.kill()
		_trick_tween = null
	is_ground_slamming = false
	is_air_dashing = false
	air_dash_timer = 0.0
	is_flying = false
	flight_type = 0
	flight_duration_total = 0.0
	flight_timer = 0.0
	flight_warning_triggered = false
	flight_anim_timer = 0.0
	flight_up_input = false
	flight_down_input = false
	if flight_overlay:
		flight_overlay.visible = false
		flight_overlay.rotation_degrees = 0.0
	if skill_manager:
		skill_manager.clear_skill()
	_exit_slide()
	if sprite:
		sprite.rotation_degrees = 0.0
		sprite.scale = Vector2.ONE
		sprite.modulate = Color.WHITE

func _on_state_machine_state_changed(old_st: PlayerStateMachine.State, new_st: PlayerStateMachine.State) -> void:
	state_changed.emit(old_st, new_st)

func _update_presentation(delta: float) -> void:
	if sprite == null:
		return

	# Frame index mapping based on assets/sprites/dinosaur_sheet.png
	match state_machine.current_state:
		PlayerStateMachine.State.IDLE:
			sprite.frame = 0 if int(state_machine.time_in_state * 2.0) % 6 != 0 else 1
			sprite.rotation_degrees = 0.0

		PlayerStateMachine.State.RUN:
			run_anim_timer += delta * (current_speed / 40.0)
			sprite.frame = 2 + (int(run_anim_timer) % 6)
			sprite.rotation_degrees = 0.0

		PlayerStateMachine.State.JUMP_RISE:
			sprite.frame = 8
			sprite.rotation_degrees = 0.0

		PlayerStateMachine.State.JUMP_APEX:
			sprite.frame = 9
			sprite.rotation_degrees = 0.0

		PlayerStateMachine.State.JUMP_FALL:
			sprite.frame = 10
			sprite.rotation_degrees = 0.0

		PlayerStateMachine.State.LAND:
			sprite.frame = 11
			sprite.rotation_degrees = 0.0

		PlayerStateMachine.State.SLIDE:
			sprite.frame = 13 + (int(state_machine.time_in_state * 8.0) % 2)
			sprite.rotation_degrees = 0.0

		PlayerStateMachine.State.DIVE:
			sprite.frame = 15
			sprite.rotation_degrees = 0.0

		PlayerStateMachine.State.AIR_DASH:
			sprite.frame = 8
			sprite.scale = Vector2(1.25, 0.8)

		PlayerStateMachine.State.FLIGHT:
			sprite.frame = 8
			sprite.rotation_degrees = -6.0 if velocity.y < -30.0 else (8.0 if velocity.y > 30.0 else 0.0)
			if flight_overlay and flight_overlay.visible:
				flight_anim_timer += delta * 12.0
				flight_overlay.frame = int(flight_anim_timer) % 4

		PlayerStateMachine.State.HURT:
			sprite.frame = 19 + (int(state_machine.time_in_state * 8.0) % 2)
			sprite.rotation_degrees = 0.0

		PlayerStateMachine.State.DEAD:
			var death_f = mini(int(state_machine.time_in_state * 14.0), 5)
			sprite.frame = 21 + death_f
			sprite.rotation_degrees = 0.0
