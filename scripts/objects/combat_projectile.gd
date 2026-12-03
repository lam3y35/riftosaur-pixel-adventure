class_name CombatProjectile
extends Area2D

## Crisp procedural pixel projectile for Rift Strike Ember Bolts, Auto-Fire Plasma Spit,
## Homing Meteor Volleys, Rift-Mech Twin Lasers, and Reflected Boss Counter-Beams.

signal hit_target(target: Node, damage: int, source: String)

enum ProjectileKind {
	EMBER_BOLT = 0,
	PLASMA_SPIT = 1,
	HOMING_METEOR = 2,
	MECH_LASER = 3,
	COUNTER_BEAM = 4
}

@export var kind: int = ProjectileKind.EMBER_BOLT
@export var damage: int = 1
@export var speed: float = 520.0
@export var pierce: int = 1
@export var max_lifetime: float = 1.25
@export var source_tag: String = "rift_strike"

var velocity: Vector2 = Vector2(520.0, 0.0)
var owner_player: Player = null
var _age: float = 0.0
var _hit_ids: Array[int] = []

func _ready() -> void:
	z_index = 12
	collision_layer = 0
	collision_mask = 0
	add_to_group("player_projectiles")

	if velocity.length_squared() < 1.0:
		velocity = Vector2(speed, 0.0)
	queue_redraw()

func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= max_lifetime:
		queue_free()
		return

	# Homing logic for Homing Meteor or Counter-Beam
	if kind == ProjectileKind.HOMING_METEOR or kind == ProjectileKind.COUNTER_BEAM:
		var target_pos := _find_homing_target_pos()
		if target_pos != Vector2.INF:
			var desired_dir: Vector2 = (target_pos - global_position).normalized()
			var turn_rate: float = 14.0 if kind == ProjectileKind.COUNTER_BEAM else 8.5
			velocity = velocity.normalized().lerp(desired_dir, clampf(turn_rate * delta, 0.0, 1.0)).normalized() * speed

	global_position += velocity * delta
	rotation = velocity.angle()
	queue_redraw()

	_check_hits()

func _find_homing_target_pos() -> Vector2:
	if not is_inside_tree():
		return Vector2.INF
	# Priority 1: Active Boss!
	var bosses := get_tree().get_nodes_in_group("active_boss")
	for b in bosses:
		if is_instance_valid(b) and b is Node2D and b.has_method("is_alive") and b.is_alive():
			return b.get_target_position() if b.has_method("get_target_position") else (b as Node2D).global_position

	# Priority 2: Closest destructible enemy ahead
	var best_pos := Vector2.INF
	var best_dist := 340.0
	for h in get_tree().get_nodes_in_group("hazards"):
		if is_instance_valid(h) and h is Hazard and not h.is_destroyed:
			if h.category == Hazard.Category.AIRBORNE or h.category == Hazard.Category.CRAWLER or h.category == Hazard.Category.BREAKABLE or h.category == Hazard.Category.PROJECTILE:
				var dx: float = h.global_position.x - global_position.x
				if dx >= -10.0 and dx <= 340.0:
					var d: float = global_position.distance_to(h.global_position)
					if d < best_dist:
						best_dist = d
						best_pos = h.global_position
	return best_pos

func _check_hits() -> void:
	if not is_inside_tree():
		return

	var hit_radius: float = 20.0 if kind == ProjectileKind.COUNTER_BEAM else (16.0 if kind == ProjectileKind.HOMING_METEOR else 14.0)

	# 1. Check Boss hits
	for b in get_tree().get_nodes_in_group("active_boss"):
		if is_instance_valid(b) and b is Node2D and b.has_method("take_boss_damage") and b.has_method("is_alive") and b.is_alive():
			var bpos: Vector2 = b.get_target_position() if b.has_method("get_target_position") else (b as Node2D).global_position
			if global_position.distance_to(bpos) <= hit_radius + 26.0:
				var bid: int = b.get_instance_id()
				if not _hit_ids.has(bid):
					_hit_ids.append(bid)
					b.take_boss_damage(damage, source_tag)
					hit_target.emit(b, damage, source_tag)
					AssetJuice.burst(self, global_position, _get_primary_color(), 10, 120.0, 0.3)
					pierce -= 1
					if pierce <= 0:
						queue_free()
						return

	# 2. Check Hazard / Enemy hits
	for h in get_tree().get_nodes_in_group("hazards"):
		if is_instance_valid(h) and h is Hazard and not h.is_destroyed:
			var can_hit: bool = (
				h.category == Hazard.Category.BREAKABLE
				or h.category == Hazard.Category.AIRBORNE
				or h.category == Hazard.Category.CRAWLER
				or h.category == Hazard.Category.PROJECTILE
				or (kind == ProjectileKind.MECH_LASER and h.category == Hazard.Category.SOLID)
			)
			if not can_hit:
				continue
			var hid: int = h.get_instance_id()
			if _hit_ids.has(hid):
				continue
			if global_position.distance_to(h.global_position) <= hit_radius + 14.0:
				_hit_ids.append(hid)
				if h.has_method("take_damage"):
					h.take_damage(damage, source_tag, owner_player)
				else:
					h.destroy_hazard()
					if is_instance_valid(owner_player):
						owner_player.hazard_broken.emit(h, source_tag)
				hit_target.emit(h, damage, source_tag)
				AssetJuice.burst(self, global_position, _get_primary_color(), 8, 110.0, 0.28)
				pierce -= 1
				if pierce <= 0:
					queue_free()
					return

	# 3. Check Trap shatter (Rift Strike / Mech Laser can smash Traps for bonus!)
	if kind == ProjectileKind.EMBER_BOLT or kind == ProjectileKind.MECH_LASER:
		for tr in get_tree().get_nodes_in_group("trap_pickups"):
			if is_instance_valid(tr) and tr is TrapPickup and not tr.is_triggered:
				if global_position.distance_to(tr.global_position) <= hit_radius + 12.0:
					tr.is_triggered = true
					tr.set_deferred("monitoring", false)
					AssetJuice.burst(tr, tr.global_position, Color(1.0, 0.88, 0.25), 12, 130.0, 0.35)
					hit_target.emit(tr, damage, "trap_shatter")
					tr.queue_free()
					pierce -= 1
					if pierce <= 0:
						queue_free()
						return

func _get_primary_color() -> Color:
	match kind:
		ProjectileKind.PLASMA_SPIT:
			return Color(0.28, 0.94, 1.0, 1.0)
		ProjectileKind.HOMING_METEOR:
			return Color(1.0, 0.45, 0.16, 1.0)
		ProjectileKind.MECH_LASER:
			return Color(0.98, 0.25, 0.55, 1.0)
		ProjectileKind.COUNTER_BEAM:
			return Color(1.0, 0.94, 0.25, 1.0)
		_:
			return Color(1.0, 0.62, 0.18, 1.0)

func _draw() -> void:
	var c := _get_primary_color()
	var glow := Color(c.r, c.g, c.b, 0.38)
	match kind:
		ProjectileKind.MECH_LASER:
			draw_rect(Rect2(-12.0, -3.5, 24.0, 7.0), glow)
			draw_rect(Rect2(-10.0, -2.0, 20.0, 4.0), c)
			draw_rect(Rect2(-6.0, -1.0, 14.0, 2.0), Color.WHITE)
		ProjectileKind.COUNTER_BEAM:
			draw_circle(Vector2.ZERO, 10.5, glow)
			draw_circle(Vector2.ZERO, 6.5, c)
			draw_circle(Vector2.ZERO, 3.5, Color.WHITE)
		ProjectileKind.HOMING_METEOR:
			draw_circle(Vector2.ZERO, 8.5, glow)
			draw_circle(Vector2.ZERO, 5.2, c)
			draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(-3, -4), Vector2(-3, 4)]), Color(1.0, 0.85, 0.28, 0.85))
			draw_circle(Vector2(1.5, 0), 2.5, Color.WHITE)
		_:
			draw_rect(Rect2(-8.0, -4.0, 16.0, 8.0), glow)
			draw_colored_polygon(PackedVector2Array([Vector2(-7, -2.5), Vector2(4, -3.0), Vector2(9, 0.0), Vector2(4, 3.0), Vector2(-7, 2.5)]), c)
			draw_rect(Rect2(-3.0, -1.2, 8.0, 2.4), Color.WHITE)
