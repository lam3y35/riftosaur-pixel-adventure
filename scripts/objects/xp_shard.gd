class_name XPShard
extends Area2D

## Glowing diamond XP Shard dropped by slain enemies and shattered crates.
## Auto-magnetizes rapidly toward the Player to fuel mid-run Weapon Evolutions.

signal collected(amount: int)

@export var xp_value: int = 2

var is_collected: bool = false
var _vel: Vector2 = Vector2.ZERO
var _age: float = 0.0
var _player_ref: WeakRef = null

func _ready() -> void:
	z_index = 8
	collision_layer = 0
	collision_mask = 1
	add_to_group("xp_shards")
	_vel = Vector2(randf_range(-40.0, 60.0), randf_range(-135.0, -75.0))

	if get_node_or_null("CollisionShape2D") == null:
		var col := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 12.0
		col.shape = circ
		add_child(col)

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if is_collected:
		return
	_age += delta
	if _age > 8.0:
		queue_free()
		return

	var player: Player = _player_ref.get_ref() as Player if _player_ref else null
	if player == null and is_inside_tree():
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			player = players[0] as Player
			_player_ref = weakref(player)

	if is_instance_valid(player):
		var dist: float = global_position.distance_to(player.global_position)
		if dist <= 260.0 or _age >= 0.35:
			var dir: Vector2 = (player.global_position - global_position).normalized()
			var pull: float = 420.0 + _age * 240.0
			global_position += dir * pull * delta
			if dist <= 18.0:
				_collect()
			return

	_vel.y += 420.0 * delta
	position += _vel * delta
	if position.y > 222.0:
		position.y = 222.0
		_vel.y = -absf(_vel.y) * 0.35
		_vel.x *= 0.8

func _draw() -> void:
	var glow := Color(0.32, 0.96, 0.62, 0.35)
	var core := Color(0.45, 1.0, 0.72, 1.0)
	var hi := Color(0.92, 1.0, 0.95, 0.95)
	draw_circle(Vector2.ZERO, 6.5, glow)
	var pts := PackedVector2Array([
		Vector2(0.0, -5.0),
		Vector2(4.0, 0.0),
		Vector2(0.0, 5.0),
		Vector2(-4.0, 0.0)
	])
	draw_colored_polygon(pts, core)
	draw_rect(Rect2(-1.0, -2.5, 2.0, 2.5), hi)

func _on_body_entered(body: Node2D) -> void:
	if is_collected:
		return
	if body is Player:
		_collect()

func _collect() -> void:
	if is_collected:
		return
	is_collected = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	collected.emit(xp_value)
	queue_free()
