class_name RiftPortal
extends Area2D

## Spinning neon Rift Portal that warps the Dino into wild 10-12s arcade dimensions:
## GRAVITY_FLIP (ceiling running), MECH_SUIT (twin lasers), or PLASMA_SURF (wave carving).

signal portal_entered(form_type: int, portal: RiftPortal)

@export var form_type: int = Player.RiftForm.GRAVITY_FLIP

var is_entered: bool = false
var _spin: float = 0.0

func _ready() -> void:
	z_index = 9
	collision_layer = 0
	collision_mask = 1
	add_to_group("rift_portals")

	if get_node_or_null("CollisionShape2D") == null:
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(32.0, 92.0)
		col.shape = rect
		add_child(col)

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	queue_redraw()

func get_portal_color() -> Color:
	match form_type:
		Player.RiftForm.MECH_SUIT:
			return Color(1.0, 0.28, 0.52, 1.0)
		Player.RiftForm.PLASMA_SURF:
			return Color(0.18, 0.96, 1.0, 1.0)
		_:
			return Color(0.76, 0.34, 1.0, 1.0)

func get_portal_label() -> String:
	match form_type:
		Player.RiftForm.MECH_SUIT:
			return "RIFT MECH!"
		Player.RiftForm.PLASMA_SURF:
			return "PLASMA SURF!"
		_:
			return "GRAVITY FLIP!"

func _process(delta: float) -> void:
	if is_entered:
		return
	_spin += delta * 4.8
	queue_redraw()

func _draw() -> void:
	var c := get_portal_color()
	var glow := Color(c.r, c.g, c.b, 0.30)
	var inner := Color(1.0, 1.0, 1.0, 0.92)

	# Tall shimmering portal ellipse
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.42, 1.0))
	draw_circle(Vector2.ZERO, 44.0, glow)
	draw_arc(Vector2.ZERO, 38.0, 0.0, TAU, 28, c, 4.5)
	draw_arc(Vector2.ZERO, 28.0, _spin, _spin + PI * 1.4, 20, inner, 3.0)
	draw_arc(Vector2.ZERO, 18.0, -_spin * 1.4, -_spin * 1.4 + PI * 1.2, 16, c.lightened(0.35), 2.5)
	draw_set_transform(Vector2.ZERO, 0.0)

	# Floating crisp label above portal
	var fnt := ThemeDB.fallback_font
	if fnt:
		var lbl := get_portal_label()
		draw_string(fnt, Vector2(-34.0, -48.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 72.0, 9, Color(0, 0, 0, 0.85))
		draw_string(fnt, Vector2(-35.0, -49.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 72.0, 9, c.lightened(0.25))

func _on_body_entered(body: Node2D) -> void:
	if is_entered:
		return
	if body is Player:
		trigger(body as Player)

func trigger(_player: Player) -> void:
	if is_entered:
		return
	is_entered = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	portal_entered.emit(form_type, self)
	AssetJuice.burst(self, global_position, get_portal_color(), 20, 160.0, 0.48)
	if is_inside_tree():
		var tw := create_tween()
		if tw:
			tw.set_parallel(true)
			tw.tween_property(self, "scale", Vector2(2.2, 2.2), 0.22)
			tw.tween_property(self, "modulate:a", 0.0, 0.22)
			tw.chain().tween_callback(queue_free)
			return
	queue_free()
