class_name BossEncounter
extends Node2D

## Multi-Phase World Boss Encounter + Finish Portal controller for Riftosaur 2.0.
## Supports 4 distinct World Bosses:
##   Stage 1: IRON REX (Plains)
##   Stage 2: CANOPY HYDRA (Jungle)
##   Stage 3: FROST WYRM (Frozen)
##   Stage 4: MAGMA TITAN (Volcanic)

const CombatProjectileScript = preload("res://scripts/objects/combat_projectile.gd")
const GemScene = preload("res://scenes/objects/collectible_gem.tscn")

signal boss_started(stage_id: int, boss_name: String, max_hp: int, color: Color)
signal boss_hp_changed(current_hp: int, max_hp: int, phase: int)
signal boss_phase_changed(new_phase: int, boss_name: String)
signal boss_damaged(amount: int, source: String, world_pos: Vector2)
signal boss_defeated(stage_id: int, boss_name: String, fight_time: float)
signal finish_portal_crossed(stage_id: int)
signal counter_orb_reflected(world_pos: Vector2)

const BOSS_CATALOG: Dictionary = {
	1: {
		"name": "IRON REX",
		"title": "ARMORED APEX TYRANT",
		"max_hp": 18,
		"color": Color(1.0, 0.52, 0.18),
		"accent": Color(1.0, 0.85, 0.28),
		"attack_interval": 2.15
	},
	2: {
		"name": "CANOPY HYDRA",
		"title": "VENOM JUNGLE SERPENT",
		"max_hp": 22,
		"color": Color(0.24, 0.92, 0.48),
		"accent": Color(0.85, 1.0, 0.25),
		"attack_interval": 1.95
	},
	3: {
		"name": "FROST WYRM",
		"title": "GLACIER RIFT DRAGON",
		"max_hp": 26,
		"color": Color(0.35, 0.82, 1.0),
		"accent": Color(0.85, 0.96, 1.0),
		"attack_interval": 1.80
	},
	4: {
		"name": "MAGMA TITAN",
		"title": "CALDERA OVERLORD",
		"max_hp": 32,
		"color": Color(1.0, 0.26, 0.22),
		"accent": Color(1.0, 0.72, 0.16),
		"attack_interval": 1.65
	}
}

var player: Player = null
var fx_container: Node2D = null

var active: bool = false
var stage_id: int = 1
var boss_name: String = "IRON REX"
var max_hp: int = 18
var current_hp: int = 18
var phase: int = 1
var boss_color: Color = Color(1.0, 0.52, 0.18)
var boss_accent: Color = Color(1.0, 0.85, 0.28)
var spawn_finish_portal_on_kill: bool = true

var _fight_time: float = 0.0
var _attack_timer: float = 1.4
var _attack_interval: float = 2.0
var _telegraph_timer: float = 0.0
var _pending_attack_lane: int = 0 # 0 = low (jump), 1 = high (slide), 2 = diagonal meteor
var _orb_timer: float = 2.6
var _bob_phase: float = 0.0
var _hit_flash: float = 0.0
var _boss_world_pos: Vector2 = Vector2.ZERO

var _projectiles: Array[Dictionary] = [] # Boss hazardous attacks
var _counter_orbs: Array[Dictionary] = [] # Golden orbs player hits/touches to blast boss!
var _finish_portal_active: bool = false
var _finish_portal_x: float = 0.0
var _finish_portal_crossed_flag: bool = false
var _finish_spin: float = 0.0

func _ready() -> void:
	z_index = 13
	add_to_group("active_boss")

func bind(p_player: Player, p_fx: Node2D) -> void:
	player = p_player
	fx_container = p_fx

func reset() -> void:
	active = false
	current_hp = 0
	phase = 1
	_fight_time = 0.0
	_telegraph_timer = 0.0
	_hit_flash = 0.0
	_projectiles.clear()
	_counter_orbs.clear()
	_finish_portal_active = false
	_finish_portal_crossed_flag = false
	queue_redraw()

func is_alive() -> bool:
	return active and current_hp > 0

func get_target_position() -> Vector2:
	return _boss_world_pos

func start_boss(p_stage_id: int, p_spawn_finish: bool = true) -> void:
	stage_id = clampi(p_stage_id, 1, 4)
	spawn_finish_portal_on_kill = p_spawn_finish
	var cfg: Dictionary = BOSS_CATALOG.get(stage_id, BOSS_CATALOG[1])
	boss_name = str(cfg["name"])
	max_hp = int(cfg["max_hp"])
	current_hp = max_hp
	phase = 1
	boss_color = cfg["color"]
	boss_accent = cfg["accent"]
	_attack_interval = float(cfg["attack_interval"])
	_attack_timer = 1.35
	_telegraph_timer = 0.0
	_orb_timer = 2.4
	_fight_time = 0.0
	_hit_flash = 0.0
	_projectiles.clear()
	_counter_orbs.clear()
	_finish_portal_active = false
	_finish_portal_crossed_flag = false
	active = true
	if is_instance_valid(player):
		_boss_world_pos = Vector2(player.global_position.x + 285.0, 142.0)
	boss_started.emit(stage_id, boss_name, max_hp, boss_color)
	boss_hp_changed.emit(current_hp, max_hp, phase)
	queue_redraw()

func take_boss_damage(amount: int, source: String = "attack") -> void:
	if not is_alive():
		return
	var dmg: int = maxi(amount, 1)
	current_hp = maxi(current_hp - dmg, 0)
	_hit_flash = 0.14
	boss_damaged.emit(dmg, source, _boss_world_pos)
	boss_hp_changed.emit(current_hp, max_hp, phase)

	if current_hp > 0 and phase == 1 and current_hp <= int(ceilf(float(max_hp) * 0.5)):
		phase = 2
		_attack_interval = maxf(_attack_interval * 0.74, 1.05)
		boss_phase_changed.emit(2, boss_name)

	if current_hp <= 0:
		_on_defeated()
	queue_redraw()

func _on_defeated() -> void:
	active = false
	_projectiles.clear()
	_counter_orbs.clear()
	var defeat_pos := _boss_world_pos
	AssetJuice.burst(self, defeat_pos, boss_accent, 24, 190.0, 0.65)
	AssetJuice.burst(self, defeat_pos, boss_color, 24, 160.0, 0.58)

	# Shower victory gems ahead!
	if is_instance_valid(player) and is_instance_valid(fx_container):
		for i in range(10):
			var g := GemScene.instantiate() as Node2D
			if g:
				g.position = Vector2(player.global_position.x + 95.0 + float(i * 18), 185.0 - sin(float(i) * 0.7) * 28.0)
				fx_container.add_child(g)

	if spawn_finish_portal_on_kill and is_instance_valid(player):
		_finish_portal_active = true
		_finish_portal_crossed_flag = false
		_finish_portal_x = player.global_position.x + 280.0
		_finish_spin = 0.0

	boss_defeated.emit(stage_id, boss_name, _fight_time)
	queue_redraw()

func tick(delta: float, is_running: bool, rng: RandomNumberGenerator) -> void:
	if not is_running or not is_instance_valid(player):
		return
	if player.state_machine.current_state == PlayerStateMachine.State.DEAD:
		return

	# Check Finish Portal crossing after Boss Defeat!
	if _finish_portal_active:
		_finish_spin += delta * 5.2
		if not _finish_portal_crossed_flag and player.global_position.x >= _finish_portal_x - 14.0:
			_finish_portal_crossed_flag = true
			_finish_portal_active = false
			finish_portal_crossed.emit(stage_id)
		queue_redraw()
		return

	if not is_alive():
		return

	_fight_time += delta
	_bob_phase += delta * (4.4 if phase == 2 else 3.0)
	if _hit_flash > 0.0:
		_hit_flash = maxf(_hit_flash - delta, 0.0)

	# Keep boss locked smoothly to right edge of viewport
	var target_y: float = 136.0 + sin(_bob_phase) * (20.0 if phase == 2 else 14.0)
	_boss_world_pos = Vector2(player.global_position.x + 275.0, target_y)

	# 1. Telegraph & fire attacks
	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		if _telegraph_timer <= 0.0:
			_fire_boss_attack()
	else:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_attack_timer = _attack_interval
			_pending_attack_lane = int(rng.randi() % (3 if phase == 2 or stage_id >= 3 else 2))
			_telegraph_timer = 0.55

	# 2. Spawn Golden Counter-Orbs player can jump/slash into to blast boss!
	_orb_timer -= delta
	if _orb_timer <= 0.0:
		_orb_timer = 3.1 if phase == 2 else 3.6
		var orb_y: float = 172.0 if (rng.randi() % 2 == 0) else 198.0
		_counter_orbs.append({
			"pos": Vector2(player.global_position.x + 340.0, orb_y),
			"vx": player.current_speed * 0.45,
			"radius": 13.0,
			"age": 0.0
		})

	# 3. Update Boss Projectiles & check collision with Player
	for i in range(_projectiles.size() - 1, -1, -1):
		var pr: Dictionary = _projectiles[i]
		pr["age"] += delta
		pr["pos"] += pr["vel"] * delta
		if pr["age"] > 4.5 or pr["pos"].x < player.global_position.x - 140.0 or pr["pos"].y > 248.0:
			_projectiles.remove_at(i)
			continue
		var hit_r: float = float(pr["radius"]) + (7.0 if player.state_machine.current_state == PlayerStateMachine.State.SLIDE else 11.0)
		var p_center: Vector2 = player.global_position + (Vector2(0.0, 6.0) if player.state_machine.current_state == PlayerStateMachine.State.SLIDE else Vector2.ZERO)
		if p_center.distance_to(pr["pos"]) <= hit_r:
			_projectiles.remove_at(i)
			if player.is_overdrive_active:
				# Overdrive reflects/destroys boss shots harmlessly!
				AssetJuice.burst(self, pr["pos"], boss_accent, 10, 120.0, 0.3)
			else:
				player.hit_hazard("Hit by %s" % boss_name, false, null)

	# 4. Update Counter-Orbs (touching or attacking reflects a 4-DMG laser back at Boss!)
	for i in range(_counter_orbs.size() - 1, -1, -1):
		var orb: Dictionary = _counter_orbs[i]
		orb["age"] += delta
		orb["pos"].x += (float(orb["vx"]) - 120.0) * delta
		if orb["age"] > 5.0 or orb["pos"].x < player.global_position.x - 90.0:
			_counter_orbs.remove_at(i)
			continue
		if player.global_position.distance_to(orb["pos"]) <= float(orb["radius"]) + 18.0:
			var o_pos: Vector2 = orb["pos"]
			_counter_orbs.remove_at(i)
			_launch_counter_beam(o_pos)

	queue_redraw()

func _fire_boss_attack() -> void:
	if not is_instance_valid(player):
		return
	var base_rel_vx: float = player.current_speed - 245.0 # Moves left smoothly relative to runner
	match _pending_attack_lane:
		0: # Ground Shockwave -> Jump over!
			_projectiles.append({
				"pos": Vector2(_boss_world_pos.x - 28.0, 218.0),
				"vel": Vector2(base_rel_vx - 55.0, 0.0),
				"radius": 10.0,
				"color": boss_color,
				"age": 0.0,
				"kind": "wave"
			})
		1: # Mid-High Bolt -> Slide under!
			_projectiles.append({
				"pos": Vector2(_boss_world_pos.x - 28.0, 198.0),
				"vel": Vector2(base_rel_vx - 65.0, 0.0),
				"radius": 9.5,
				"color": boss_accent,
				"age": 0.0,
				"kind": "bolt"
			})
		_: # Diagonal Meteor / Ice Shard from above!
			_projectiles.append({
				"pos": Vector2(_boss_world_pos.x - 20.0, 74.0),
				"vel": Vector2(base_rel_vx - 20.0, 140.0),
				"radius": 11.0,
				"color": boss_color.lightened(0.2),
				"age": 0.0,
				"kind": "meteor"
			})

func _launch_counter_beam(origin_pos: Vector2) -> void:
	var target_parent: Node = fx_container if is_instance_valid(fx_container) else get_parent()
	if target_parent:
		var beam := CombatProjectileScript.new()
		beam.kind = CombatProjectileScript.ProjectileKind.COUNTER_BEAM
		beam.damage = 4
		beam.speed = 680.0
		beam.velocity = (_boss_world_pos - origin_pos).normalized() * 680.0
		beam.pierce = 1
		beam.max_lifetime = 1.4
		beam.owner_player = player
		beam.source_tag = "counter_orb"
		beam.global_position = origin_pos
		target_parent.add_child(beam)
	else:
		take_boss_damage(4, "counter_orb")
	counter_orb_reflected.emit(origin_pos)

func _draw() -> void:
	# 1. Draw Victory Finish Portal!
	if _finish_portal_active:
		var px: float = _finish_portal_x
		var py: float = 178.0
		draw_set_transform(Vector2(px, py), 0.0, Vector2(0.5, 1.0))
		draw_circle(Vector2.ZERO, 52.0, Color(1.0, 0.88, 0.25, 0.28))
		draw_arc(Vector2.ZERO, 44.0, 0.0, TAU, 28, Color(1.0, 0.92, 0.28, 0.98), 5.0)
		draw_arc(Vector2.ZERO, 32.0, _finish_spin, _finish_spin + PI * 1.5, 22, Color(0.32, 1.0, 0.82, 0.95), 3.5)
		draw_arc(Vector2.ZERO, 20.0, -_finish_spin * 1.4, -_finish_spin * 1.4 + PI * 1.3, 18, Color.WHITE, 2.5)
		draw_set_transform(Vector2.ZERO, 0.0)
		var fnt := ThemeDB.fallback_font
		if fnt:
			draw_string(fnt, Vector2(px - 42.0, py - 56.0), "★ FINISH! ★", HORIZONTAL_ALIGNMENT_CENTER, 84.0, 10, Color(1.0, 0.96, 0.45))
		return

	if not is_alive():
		return

	# 2. Draw Articulated Procedural Pixel Boss Silhouette
	var bp: Vector2 = _boss_world_pos
	var body_col: Color = Color.WHITE if _hit_flash > 0.0 else (boss_color.lightened(0.18) if phase == 2 else boss_color)
	var dark_col: Color = body_col.darkened(0.42)
	var eye_col: Color = Color(1.0, 0.18, 0.25) if phase == 2 else boss_accent

	# Enrage aura behind boss
	if phase == 2:
		draw_circle(bp, 42.0 + sin(_bob_phase * 2.5) * 4.0, Color(1.0, 0.22, 0.18, 0.24))

	# Main armored torso & jaws facing left toward player
	draw_rect(Rect2(bp.x - 24.0, bp.y - 26.0, 52.0, 48.0), dark_col)
	draw_rect(Rect2(bp.x - 20.0, bp.y - 22.0, 44.0, 40.0), body_col)
	# Snout / Jaws extending left
	var jaw_open: float = 7.0 if _telegraph_timer > 0.0 else (2.5 + absf(sin(_bob_phase)) * 3.0)
	draw_rect(Rect2(bp.x - 42.0, bp.y - 16.0, 24.0, 13.0), body_col)
	draw_rect(Rect2(bp.x - 38.0, bp.y + 1.0 + jaw_open, 20.0, 9.0), dark_col)
	# Glowing core / teeth
	draw_circle(Vector2(bp.x - 28.0, bp.y - 1.0), 5.0 + (3.0 if _telegraph_timer > 0.0 else 0.0), eye_col)
	# Glowing angry eye
	draw_rect(Rect2(bp.x - 24.0, bp.y - 15.0, 8.0, 5.0), Color(0.08, 0.06, 0.12))
	draw_rect(Rect2(bp.x - 23.0, bp.y - 14.0, 5.0, 3.0), eye_col)
	# Dorsal spikes / horns
	for s in range(3):
		var sx: float = bp.x - 10.0 + float(s * 14)
		draw_colored_polygon(PackedVector2Array([Vector2(sx, bp.y - 22.0), Vector2(sx + 5.0, bp.y - 34.0), Vector2(sx + 10.0, bp.y - 22.0)]), boss_accent)

	# Telegraph warning laser line!
	if _telegraph_timer > 0.0:
		var warn_y: float = 218.0 if _pending_attack_lane == 0 else (198.0 if _pending_attack_lane == 1 else 135.0)
		var pulse_a: float = 0.45 + absf(sin(_telegraph_timer * 24.0)) * 0.45
		draw_line(Vector2(bp.x - 36.0, warn_y), Vector2(bp.x - 320.0, warn_y), Color(1.0, 0.25, 0.22, pulse_a), 2.5)

	# 3. Draw Boss Projectiles
	for pr in _projectiles:
		var pos: Vector2 = pr["pos"]
		var r: float = float(pr["radius"])
		var c: Color = pr["color"]
		draw_circle(pos, r + 4.0, Color(c.r, c.g, c.b, 0.35))
		draw_circle(pos, r, c)
		draw_circle(pos, r * 0.48, Color.WHITE)

	# 4. Draw Golden Counter-Orbs ("HIT TO BLAST BOSS!")
	for orb in _counter_orbs:
		var pos: Vector2 = orb["pos"]
		var r: float = float(orb["radius"])
		draw_circle(pos, r + 5.0, Color(1.0, 0.92, 0.25, 0.32))
		draw_arc(pos, r + 2.0, _bob_phase * 2.0, _bob_phase * 2.0 + PI * 1.4, 16, Color(0.32, 0.98, 1.0, 0.95), 2.0)
		draw_circle(pos, r * 0.72, Color(1.0, 0.92, 0.22, 0.98))
		draw_circle(pos, r * 0.35, Color.WHITE)
