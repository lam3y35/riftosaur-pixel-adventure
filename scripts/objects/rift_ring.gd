class_name RiftRing
extends Area2D

## Glowing procedural Rift Boost Ring that rewards risky/aerial jumps with
## a forward speed burst, bonus score, and combo momentum.

signal ring_passed(ring: RiftRing, player: Player)

@export var boost_vx: float = 95.0
@export var score_bonus: int = 60

var is_passed: bool = false
var _pulse: float = 0.0
var _base_y: float = 0.0

func _ready() -> void:
	_base_y = position.y
	_pulse = randf() * TAU
	z_index = 7
	collision_layer = 0
	collision_mask = 1
	add_to_group("rift_rings")

	if get_node_or_null("CollisionShape2D") == null:
		var col := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 18.0
		col.shape = circ
		add_child(col)

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	queue_redraw()

func _process(delta: float) -> void:
	if is_passed:
		return
	_pulse += delta * 5.2
	position.y = _base_y + sin(_pulse) * 3.0
	queue_redraw()

func _draw() -> void:
	var outer_r: float = 16.0 + sin(_pulse * 1.4) * 1.2
	var inner_r: float = 11.5
	var glow_col := Color(0.25, 0.95, 1.0, 0.35)
	var ring_col := Color(0.35, 0.98, 1.0, 0.95)
	var core_col := Color(1.0, 0.92, 0.38, 0.90)

	# Elliptical vertical speed gate look (crisp arcade ring)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.55, 1.0))
	draw_arc(Vector2.ZERO, outer_r + 3.0, 0.0, TAU, 24, glow_col, 4.0)
	draw_arc(Vector2.ZERO, outer_r, 0.0, TAU, 24, ring_col, 2.8)
	draw_arc(Vector2.ZERO, inner_r, _pulse, _pulse + PI * 1.35, 18, core_col, 2.0)
	# Forward chevron inside ring
	var pts := PackedVector2Array([
		Vector2(-3.0, -5.0),
		Vector2(4.5, 0.0),
		Vector2(-3.0, 5.0)
	])
	draw_polyline(pts, core_col, 2.0)

func _on_body_entered(body: Node2D) -> void:
	if is_passed:
		return
	if body is Player:
		trigger(body as Player)

func trigger(player: Player) -> void:
	if is_passed:
		return
	is_passed = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)

	if player:
		player.bonus_forward_vx = maxf(player.bonus_forward_vx, boost_vx)
		if not player.is_flying and player.velocity.y > -40.0:
			player.velocity.y = minf(player.velocity.y, -110.0)

	ring_passed.emit(self, player)
	AssetJuice.burst(self, global_position, Color(0.35, 0.98, 1.0), 14, 130.0, 0.42)

	if is_inside_tree():
		var tw := create_tween()
		if tw:
			tw.set_parallel(true)
			tw.tween_property(self, "scale", Vector2(1.85, 1.85), 0.18)
			tw.tween_property(self, "modulate:a", 0.0, 0.18)
			tw.chain().tween_callback(queue_free)
			return
	queue_free()
