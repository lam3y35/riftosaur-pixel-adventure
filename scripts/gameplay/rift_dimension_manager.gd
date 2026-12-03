class_name RiftDimensionManager
extends Node2D

## Manages wild 10-12s Rift Portal Transformations for Riftosaur 2.0:
## - GRAVITY_FLIP: Neon ceiling track + tap-to-flip gravity + inverted ceiling spikes & gem lanes
## - MECH_SUIT: Armored Cyber-Dino Mech with rapid twin laser cannons + extra enemy targets
## - PLASMA_SURF: High-speed hover surfboard wave carving through Boost Rings & Gem Streams

const RiftPortalScript = preload("res://scripts/objects/rift_portal.gd")
const RiftRingScript = preload("res://scripts/objects/rift_ring.gd")
const GemScene = preload("res://scenes/objects/collectible_gem.tscn")
const CrawlerScene = preload("res://scenes/obstacles/obstacle_crawler.tscn")
const PterodactylScene = preload("res://scenes/obstacles/obstacle_pterodactyl.tscn")
const LowCactusScene = preload("res://scenes/obstacles/obstacle_ground_low.tscn")

signal dimension_started(form_type: int, label: String, duration: float, color: Color)
signal dimension_updated(remaining: float, total: float, form_type: int)
signal dimension_ended(form_type: int)
signal portal_spawned(portal: Node2D)

var player: Player = null
var fx_container: Node2D = null

var active_form: int = Player.RiftForm.NONE
var form_timer: float = 0.0
var form_total_duration: float = 11.0
var next_portal_distance_m: float = 125.0
var _last_form_picked: int = Player.RiftForm.NONE
var _stream_spawn_timer: float = 0.0
var _ceiling_body: StaticBody2D = null
var _spawned_nodes: Array[Node] = []

func _ready() -> void:
	z_index = 11

func bind(p_player: Player, p_fx: Node2D) -> void:
	player = p_player
	fx_container = p_fx

func reset() -> void:
	if active_form != Player.RiftForm.NONE and is_instance_valid(player):
		player.set_rift_form(Player.RiftForm.NONE)
	active_form = Player.RiftForm.NONE
	form_timer = 0.0
	next_portal_distance_m = 125.0
	_stream_spawn_timer = 0.0
	_destroy_ceiling()
	_clear_spawned_nodes()
	queue_redraw()

func _clear_spawned_nodes() -> void:
	for n in _spawned_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_spawned_nodes.clear()

func _destroy_ceiling() -> void:
	if is_instance_valid(_ceiling_body):
		_ceiling_body.queue_free()
	_ceiling_body = null

func _ensure_ceiling() -> void:
	if is_instance_valid(_ceiling_body):
		return
	_ceiling_body = StaticBody2D.new()
	_ceiling_body.name = "GravityRiftCeiling"
	_ceiling_body.collision_layer = 2
	_ceiling_body.collision_mask = 1
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(960.0, 24.0)
	col.shape = rect
	col.position = Vector2(0.0, 0.0)
	_ceiling_body.add_child(col)
	_ceiling_body.position = Vector2(player.global_position.x + 120.0 if is_instance_valid(player) else 240.0, 24.0)
	add_child(_ceiling_body)

func is_active() -> bool:
	return active_form != Player.RiftForm.NONE

func get_form_label(form: int) -> String:
	match form:
		Player.RiftForm.GRAVITY_FLIP:
			return "⇅ GRAVITY RIFT"
		Player.RiftForm.MECH_SUIT:
			return "🤖 CYBER RIFT-MECH"
		Player.RiftForm.PLASMA_SURF:
			return "⚡ PLASMA SURFBOARD"
		_:
			return ""

func get_form_color(form: int) -> Color:
	match form:
		Player.RiftForm.MECH_SUIT:
			return Color(1.0, 0.28, 0.52, 1.0)
		Player.RiftForm.PLASMA_SURF:
			return Color(0.18, 0.96, 1.0, 1.0)
		_:
			return Color(0.76, 0.34, 1.0, 1.0)

func start_dimension(form: int, duration: float = 11.0) -> void:
	if not is_instance_valid(player) or player.state_machine.current_state == PlayerStateMachine.State.DEAD:
		return
	if player.is_flying:
		player.end_flight()
	active_form = form
	form_total_duration = maxf(duration, 2.0)
	form_timer = form_total_duration
	_stream_spawn_timer = 0.45

	if form == Player.RiftForm.GRAVITY_FLIP:
		_ensure_ceiling()
	else:
		_destroy_ceiling()

	player.set_rift_form(form)
	dimension_started.emit(form, get_form_label(form), form_total_duration, get_form_color(form))
	dimension_updated.emit(form_timer, form_total_duration, form)
	queue_redraw()

func end_dimension() -> void:
	if active_form == Player.RiftForm.NONE:
		return
	var prev_form: int = active_form
	active_form = Player.RiftForm.NONE
	form_timer = 0.0
	_destroy_ceiling()
	if is_instance_valid(player):
		player.set_rift_form(Player.RiftForm.NONE)
	dimension_ended.emit(prev_form)
	queue_redraw()

func try_spawn_portal(distance_m: float, allow_spawn: bool, rng: RandomNumberGenerator) -> void:
	if not allow_spawn or is_active() or not is_instance_valid(player):
		return
	if distance_m < next_portal_distance_m:
		return
	next_portal_distance_m = distance_m + rng.randf_range(145.0, 185.0)

	var forms: Array[int] = [Player.RiftForm.GRAVITY_FLIP, Player.RiftForm.MECH_SUIT, Player.RiftForm.PLASMA_SURF]
	var choices: Array[int] = []
	for f in forms:
		if f != _last_form_picked:
			choices.append(f)
	var picked: int = choices[int(rng.randi() % choices.size())]
	_last_form_picked = picked

	var portal := RiftPortalScript.new()
	portal.form_type = picked
	portal.position = Vector2(player.global_position.x + 420.0, 182.0)
	portal.portal_entered.connect(_on_portal_entered)
	add_child(portal)
	_spawned_nodes.append(portal)
	portal_spawned.emit(portal)

func _on_portal_entered(form_type: int, _portal: Node2D) -> void:
	var dur: float = 11.5 if form_type == Player.RiftForm.MECH_SUIT else (10.5 if form_type == Player.RiftForm.PLASMA_SURF else 11.0)
	start_dimension(form_type, dur)

func tick(delta: float, is_running: bool, rng: RandomNumberGenerator) -> void:
	# Prune stale spawned nodes far behind player
	if is_instance_valid(player):
		var cutoff: float = player.global_position.x - 420.0
		for i in range(_spawned_nodes.size() - 1, -1, -1):
			var n = _spawned_nodes[i]
			if not is_instance_valid(n):
				_spawned_nodes.remove_at(i)
			elif n is Node2D and (n as Node2D).global_position.x < cutoff:
				n.queue_free()
				_spawned_nodes.remove_at(i)

	if not is_running or not is_active() or not is_instance_valid(player):
		return

	# Keep player mech eject synced if player left mech early via armor hit
	if active_form == Player.RiftForm.MECH_SUIT and player.rift_form == Player.RiftForm.NONE:
		end_dimension()
		return

	form_timer = maxf(form_timer - delta, 0.0)
	dimension_updated.emit(form_timer, form_total_duration, active_form)

	if active_form == Player.RiftForm.GRAVITY_FLIP and is_instance_valid(_ceiling_body):
		_ceiling_body.position.x = player.global_position.x + 120.0
		queue_redraw()

	_stream_spawn_timer -= delta
	if _stream_spawn_timer <= 0.0:
		_spawn_dimension_content(rng)

	if form_timer <= 0.0:
		end_dimension()

func _spawn_dimension_content(rng: RandomNumberGenerator) -> void:
	if not is_instance_valid(player):
		return
	var base_x: float = player.global_position.x + 420.0
	match active_form:
		Player.RiftForm.GRAVITY_FLIP:
			_stream_spawn_timer = 1.05
			var on_ceiling: bool = (rng.randi() % 2 == 0)
			if on_ceiling:
				# Inverted ceiling spike + floor gem lane!
				var spike := LowCactusScene.instantiate() as Node2D
				if spike:
					spike.position = Vector2(base_x, 38.0)
					spike.scale = Vector2(1.0, -1.0)
					add_child(spike)
					_spawned_nodes.append(spike)
				for i in range(3):
					var g := GemScene.instantiate() as Node2D
					if g:
						g.position = Vector2(base_x - 24.0 + float(i * 24), 210.0)
						add_child(g)
						_spawned_nodes.append(g)
			else:
				# Ceiling gem stream rewarding flip!
				for i in range(4):
					var g := GemScene.instantiate() as Node2D
					if g:
						g.position = Vector2(base_x - 30.0 + float(i * 24), 56.0)
						add_child(g)
						_spawned_nodes.append(g)
		Player.RiftForm.MECH_SUIT:
			_stream_spawn_timer = 0.85
			# Extra laser fodder targets for explosive fun!
			var enemy_scene := PterodactylScene if (rng.randi() % 2 == 0) else CrawlerScene
			var en := enemy_scene.instantiate() as Node2D
			if en:
				en.position = Vector2(base_x, rng.randf_range(155.0, 195.0) if enemy_scene == PterodactylScene else 222.0)
				add_child(en)
				_spawned_nodes.append(en)
		Player.RiftForm.PLASMA_SURF:
			_stream_spawn_timer = 0.65
			var lane_y: float = rng.randf_range(76.0, 188.0)
			if rng.randi() % 2 == 0:
				var ring := RiftRingScript.new()
				ring.position = Vector2(base_x, lane_y)
				add_child(ring)
				_spawned_nodes.append(ring)
			for i in range(4):
				var g := GemScene.instantiate() as Node2D
				if g:
					g.position = Vector2(base_x - 20.0 + float(i * 22), lane_y + sin(float(i) * 0.8) * 16.0)
					add_child(g)
					_spawned_nodes.append(g)

func _draw() -> void:
	if active_form == Player.RiftForm.GRAVITY_FLIP and is_instance_valid(_ceiling_body):
		var cx: float = _ceiling_body.position.x
		# Neon ceiling beam rail
		draw_rect(Rect2(cx - 480.0, 16.0, 960.0, 20.0), Color(0.14, 0.06, 0.24, 0.92))
		draw_line(Vector2(cx - 480.0, 36.0), Vector2(cx + 480.0, 36.0), Color(0.76, 0.34, 1.0, 0.95), 3.0)
		draw_line(Vector2(cx - 480.0, 33.0), Vector2(cx + 480.0, 33.0), Color(0.28, 0.96, 1.0, 0.75), 1.5)
