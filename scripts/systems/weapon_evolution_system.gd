class_name WeaponEvolutionSystem
extends Node2D

## Survivor-style mid-run Weapon Evolution & Auto-Attack controller for Riftosaur 2.0.
## Tracks run XP shards, triggers snappy 1-tap 3-card evolution drafts, and runs
## orbiting Bone Sawblades, Auto-Fire Plasma Spit / Homing Meteors, Tesla Rift Arcs,
## Sky Claws (Double Jump + Dive Shockwave), and Apex Overdrive passives.

const ProjectileScript = preload("res://scripts/objects/combat_projectile.gd")

signal xp_changed(current_xp: int, next_level_xp: int, combat_level: int)
signal level_up_choices_ready(combat_level: int, choices: Array)
signal evolution_applied(evo_id: String, new_level: int, info: Dictionary)
signal tesla_arc_fired(points: Array)

const EVOLUTION_CATALOG: Dictionary = {
	"bone_saw": {
		"id": "bone_saw",
		"name": "BONE SAWBLADES",
		"tag": "SAW",
		"color": Color(1.0, 0.56, 0.22),
		"max_level": 3,
		"descs": [
			"2 orbiting sawblades shred nearby foes",
			"3 faster sawblades + wider orbit",
			"EVO: 4 INFERNO CHAKRAMS (2 DMG)"
		]
	},
	"plasma_spit": {
		"id": "plasma_spit",
		"name": "PLASMA SPIT",
		"tag": "PLASMA",
		"color": Color(0.28, 0.94, 1.0),
		"max_level": 3,
		"descs": [
			"Auto-fires plasma bolts ahead",
			"Twin spread plasma burst!",
			"EVO: HOMING METEOR VOLLEY"
		]
	},
	"tesla_arc": {
		"id": "tesla_arc",
		"name": "TESLA RIFT ARC",
		"tag": "TESLA",
		"color": Color(0.58, 0.72, 1.0),
		"max_level": 3,
		"descs": [
			"Zaps nearest enemy ahead with lightning",
			"Chain lightning strikes 2 targets!",
			"EVO: 4-TARGET THUNDER STORM"
		]
	},
	"sky_claws": {
		"id": "sky_claws",
		"name": "SKY CLAWS",
		"tag": "CLAWS",
		"color": Color(0.35, 1.0, 0.65),
		"max_level": 3,
		"descs": [
			"Unlocks MID-AIR DOUBLE JUMP!",
			"Dive landings unleash Smash Shockwave",
			"EVO: Kills reset Air-Jump + 2x Dive Blast"
		]
	},
	"apex_overdrive": {
		"id": "apex_overdrive",
		"name": "APEX OVERDRIVE",
		"tag": "APEX",
		"color": Color(1.0, 0.84, 0.22),
		"max_level": 3,
		"descs": [
			"Overdrive triggers at 8x combo (+2s)",
			"Every 10 enemy kills heals +1 Heart!",
			"EVO: Perma-Magnet + Explosive Kills"
		]
	}
}

const XP_THRESHOLDS: Array[int] = [6, 13, 22, 34, 48, 65, 85, 110]

var player: Player = null
var fx_container: Node2D = null
var combat_level: int = 1
var current_xp: int = 0
var next_level_xp: int = 6
var levels: Dictionary = {} # evo_id -> int (0..3)
var kills_for_heal_counter: int = 0

var _saw_angle: float = 0.0
var _plasma_timer: float = 0.0
var _tesla_timer: float = 0.0
var _active_bolts: Array[Dictionary] = [] # Visual lightning arcs

func _ready() -> void:
	z_index = 14
	reset()

func bind(p_player: Player, p_fx: Node2D) -> void:
	player = p_player
	fx_container = p_fx

func reset() -> void:
	combat_level = 1
	current_xp = 0
	next_level_xp = XP_THRESHOLDS[0]
	levels.clear()
	for k in EVOLUTION_CATALOG.keys():
		levels[k] = 0
	kills_for_heal_counter = 0
	_saw_angle = 0.0
	_plasma_timer = 0.6
	_tesla_timer = 1.0
	_active_bolts.clear()
	_sync_player_passives()
	xp_changed.emit(current_xp, next_level_xp, combat_level)
	queue_redraw()

func get_level(evo_id: String) -> int:
	return int(levels.get(evo_id, 0))

func get_active_summary() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in EVOLUTION_CATALOG.keys():
		var lv: int = get_level(k)
		if lv > 0:
			var info: Dictionary = EVOLUTION_CATALOG[k]
			out.append({
				"id": k,
				"tag": info["tag"],
				"level": lv,
				"color": info["color"]
			})
	return out

func add_xp(amount: int, allow_draft: bool = true) -> bool:
	if amount <= 0:
		return false
	current_xp += amount
	var leveled := false
	if current_xp >= next_level_xp:
		current_xp -= next_level_xp
		combat_level += 1
		var idx: int = mini(combat_level - 1, XP_THRESHOLDS.size() - 1)
		next_level_xp = XP_THRESHOLDS[idx]
		leveled = true
		if allow_draft:
			var choices := generate_choices(3)
			if not choices.is_empty():
				level_up_choices_ready.emit(combat_level, choices)
	xp_changed.emit(current_xp, next_level_xp, combat_level)
	return leveled

func generate_choices(count: int = 3) -> Array:
	var pool: Array[String] = []
	for k in EVOLUTION_CATALOG.keys():
		if get_level(k) < int(EVOLUTION_CATALOG[k]["max_level"]):
			pool.append(k)
	if pool.is_empty():
		return []
	pool.shuffle()
	var picked: Array = []
	for i in range(mini(count, pool.size())):
		var id: String = pool[i]
		var info: Dictionary = EVOLUTION_CATALOG[id]
		var next_lv: int = get_level(id) + 1
		var descs: Array = info["descs"]
		picked.append({
			"id": id,
			"name": info["name"],
			"tag": info["tag"],
			"color": info["color"],
			"next_level": next_lv,
			"is_evo": next_lv >= 3,
			"desc": descs[clampi(next_lv - 1, 0, descs.size() - 1)]
		})
	return picked

func apply_evolution(evo_id: String) -> bool:
	if not EVOLUTION_CATALOG.has(evo_id):
		return false
	var max_lv: int = int(EVOLUTION_CATALOG[evo_id]["max_level"])
	var cur: int = get_level(evo_id)
	if cur >= max_lv:
		return false
	var new_lv: int = cur + 1
	levels[evo_id] = new_lv
	_sync_player_passives()
	evolution_applied.emit(evo_id, new_lv, EVOLUTION_CATALOG[evo_id])
	queue_redraw()
	return true

func _sync_player_passives() -> void:
	if player == null:
		return
	var claws_lv: int = get_level("sky_claws")
	player.max_air_jumps = 1 if claws_lv >= 1 else 0
	player.dive_shockwave_level = 2 if claws_lv >= 3 else (1 if claws_lv >= 2 else 0)
	var apex_lv: int = get_level("apex_overdrive")
	if apex_lv >= 3:
		player.passive_magnet = true
		player.is_magnet_active = true

func get_overdrive_combo_threshold() -> int:
	return 8 if get_level("apex_overdrive") >= 1 else 10

func get_overdrive_duration() -> float:
	return 8.0 if get_level("apex_overdrive") >= 1 else 6.0

func record_enemy_kill() -> bool:
	# Returns true if Vampiric heal triggered!
	if player and get_level("sky_claws") >= 3:
		player.air_jumps_used = 0
	if get_level("apex_overdrive") >= 2:
		kills_for_heal_counter += 1
		if kills_for_heal_counter >= 10:
			kills_for_heal_counter = 0
			if player and player.current_hearts < player.max_hearts:
				player.heal_heart(1)
				return true
	return false

func tick(delta: float, is_running: bool) -> void:
	# Fade lightning bolts
	for i in range(_active_bolts.size() - 1, -1, -1):
		_active_bolts[i]["age"] += delta
		if _active_bolts[i]["age"] >= _active_bolts[i]["life"]:
			_active_bolts.remove_at(i)

	if not is_running or player == null or player.state_machine.current_state == PlayerStateMachine.State.DEAD:
		if not _active_bolts.is_empty():
			queue_redraw()
		return

	# 1. Orbiting Bone Sawblades
	var saw_lv: int = get_level("bone_saw")
	if saw_lv > 0:
		var rot_spd: float = 5.4 + float(saw_lv) * 1.4
		_saw_angle += delta * rot_spd
		_process_sawblade_hits(saw_lv)

	# 2. Auto-Fire Plasma Spit / Homing Meteors
	var plasma_lv: int = get_level("plasma_spit")
	if plasma_lv > 0:
		_plasma_timer -= delta
		if _plasma_timer <= 0.0:
			_plasma_timer = 1.15 if plasma_lv == 1 else (0.95 if plasma_lv == 2 else 0.85)
			_fire_plasma(plasma_lv)

	# 3. Tesla Rift Arc
	var tesla_lv: int = get_level("tesla_arc")
	if tesla_lv > 0:
		_tesla_timer -= delta
		if _tesla_timer <= 0.0:
			_tesla_timer = 2.0 if tesla_lv == 1 else (1.7 if tesla_lv == 2 else 1.45)
			_fire_tesla(tesla_lv)

	if saw_lv > 0 or not _active_bolts.is_empty():
		queue_redraw()

func _get_saw_positions(saw_lv: int) -> Array[Vector2]:
	var count: int = 2 if saw_lv == 1 else (3 if saw_lv == 2 else 4)
	var radius: float = 34.0 if saw_lv == 1 else (42.0 if saw_lv == 2 else 48.0)
	var out: Array[Vector2] = []
	for i in range(count):
		var a: float = _saw_angle + (TAU * float(i) / float(count))
		out.append(player.global_position + Vector2(cos(a), sin(a)) * radius)
	return out

func _process_sawblade_hits(saw_lv: int) -> void:
	if not is_inside_tree():
		return
	var positions := _get_saw_positions(saw_lv)
	var dmg: int = 2 if saw_lv >= 3 else 1
	var hit_r: float = 16.0 if saw_lv >= 3 else 13.0

	for h in get_tree().get_nodes_in_group("hazards"):
		if not is_instance_valid(h) or not (h is Hazard) or h.is_destroyed:
			continue
		if h.category == Hazard.Category.SOLID or h.category == Hazard.Category.ENVIRONMENTAL:
			continue
		for spos in positions:
			if spos.distance_to(h.global_position) <= hit_r + 12.0:
				if h.has_method("take_damage"):
					h.take_damage(dmg, "bone_saw", player)
				else:
					h.destroy_hazard()
					player.hazard_broken.emit(h, "bone_saw")
				break

	# Sawblades also shred bosses if close
	for b in get_tree().get_nodes_in_group("active_boss"):
		if is_instance_valid(b) and b.has_method("take_boss_damage") and b.has_method("is_alive") and b.is_alive():
			var bpos: Vector2 = b.get_target_position() if b.has_method("get_target_position") else (b as Node2D).global_position
			for spos in positions:
				if spos.distance_to(bpos) <= hit_r + 24.0:
					b.take_boss_damage(dmg, "bone_saw")
					break

func _fire_plasma(plasma_lv: int) -> void:
	var target_parent: Node = fx_container if is_instance_valid(fx_container) else get_parent()
	if target_parent == null:
		return
	if plasma_lv == 1:
		_spawn_projectile(target_parent, ProjectileScript.ProjectileKind.PLASMA_SPIT, Vector2(540.0, 0.0), 1, 1)
	elif plasma_lv == 2:
		_spawn_projectile(target_parent, ProjectileScript.ProjectileKind.PLASMA_SPIT, Vector2(540.0, -70.0), 1, 1)
		_spawn_projectile(target_parent, ProjectileScript.ProjectileKind.PLASMA_SPIT, Vector2(540.0, 55.0), 1, 1)
	else:
		_spawn_projectile(target_parent, ProjectileScript.ProjectileKind.HOMING_METEOR, Vector2(520.0, -90.0), 2, 2)
		_spawn_projectile(target_parent, ProjectileScript.ProjectileKind.HOMING_METEOR, Vector2(520.0, 60.0), 2, 2)

func _spawn_projectile(parent: Node, pkind: int, vel: Vector2, dmg: int, prc: int) -> void:
	var proj := ProjectileScript.new()
	proj.kind = pkind
	proj.damage = dmg
	proj.speed = vel.length()
	proj.velocity = vel
	proj.pierce = prc
	proj.owner_player = player
	proj.source_tag = "auto_weapon"
	proj.global_position = player.global_position + Vector2(16.0, -4.0)
	parent.add_child(proj)

func _fire_tesla(tesla_lv: int) -> void:
	if not is_inside_tree():
		return
	var max_targets: int = 1 if tesla_lv == 1 else (2 if tesla_lv == 2 else 4)
	var targets: Array = []

	# Boss is always a valid target if in range
	for b in get_tree().get_nodes_in_group("active_boss"):
		if is_instance_valid(b) and b.has_method("take_boss_damage") and b.has_method("is_alive") and b.is_alive():
			var bpos: Vector2 = b.get_target_position() if b.has_method("get_target_position") else (b as Node2D).global_position
			if absf(bpos.x - player.global_position.x) <= 340.0:
				targets.append({"node": b, "pos": bpos, "is_boss": true, "dist": player.global_position.distance_to(bpos)})

	for h in get_tree().get_nodes_in_group("hazards"):
		if is_instance_valid(h) and h is Hazard and not h.is_destroyed:
			if h.category == Hazard.Category.SOLID or h.category == Hazard.Category.ENVIRONMENTAL:
				continue
			var dx: float = h.global_position.x - player.global_position.x
			if dx >= -20.0 and dx <= 300.0:
				targets.append({"node": h, "pos": h.global_position, "is_boss": false, "dist": player.global_position.distance_to(h.global_position)})

	if targets.is_empty():
		return
	targets.sort_custom(func(a, b): return float(a["dist"]) < float(b["dist"]))

	var chain_pts: Array[Vector2] = [player.global_position + Vector2(6.0, -6.0)]
	var dmg: int = 2 if tesla_lv >= 3 else 1
	var hit_count: int = mini(max_targets, targets.size())
	for i in range(hit_count):
		var t: Dictionary = targets[i]
		chain_pts.append(t["pos"])
		if t["is_boss"]:
			t["node"].take_boss_damage(dmg, "tesla_arc")
		else:
			var hz: Hazard = t["node"] as Hazard
			if hz.has_method("take_damage"):
				hz.take_damage(dmg, "tesla_arc", player)
			else:
				hz.destroy_hazard()
				player.hazard_broken.emit(hz, "tesla_arc")

	_active_bolts.append({
		"pts": chain_pts,
		"age": 0.0,
		"life": 0.22,
		"color": Color(0.55, 0.88, 1.0) if tesla_lv < 3 else Color(0.85, 0.55, 1.0)
	})
	tesla_arc_fired.emit(chain_pts)
	queue_redraw()

func _draw() -> void:
	# Draw Orbiting Bone Sawblades
	var saw_lv: int = get_level("bone_saw")
	if saw_lv > 0 and is_instance_valid(player) and player.state_machine.current_state != PlayerStateMachine.State.DEAD:
		var positions := _get_saw_positions(saw_lv)
		var is_evo: bool = saw_lv >= 3
		var r: float = 8.0 if is_evo else 6.0
		var col: Color = Color(1.0, 0.42, 0.16, 0.95) if is_evo else Color(0.96, 0.92, 0.78, 0.95)
		var glow: Color = Color(1.0, 0.55, 0.18, 0.35) if is_evo else Color(1.0, 0.85, 0.45, 0.28)
		for spos in positions:
			var lp: Vector2 = to_local(spos)
			draw_circle(lp, r + 3.0, glow)
			draw_circle(lp, r, col)
			# 4 spinning teeth
			for t in range(4):
				var ang: float = _saw_angle * 2.5 + float(t) * (PI * 0.5)
				var tip: Vector2 = lp + Vector2(cos(ang), sin(ang)) * (r + 3.0)
				draw_line(lp, tip, Color.WHITE, 2.0)
			draw_circle(lp, 2.4, Color(0.14, 0.12, 0.18))

	# Draw Tesla Lightning Arcs
	for bolt in _active_bolts:
		var alpha: float = clampf(1.0 - float(bolt["age"]) / float(bolt["life"]), 0.0, 1.0)
		var pts: Array = bolt["pts"]
		var c: Color = bolt["color"]
		c.a = alpha
		for i in range(pts.size() - 1):
			var p0: Vector2 = to_local(pts[i])
			var p1: Vector2 = to_local(pts[i + 1])
			var mid: Vector2 = (p0 + p1) * 0.5 + Vector2(randf_range(-8.0, 8.0), randf_range(-10.0, 10.0))
			draw_line(p0, mid, Color(c.r, c.g, c.b, alpha * 0.45), 4.5)
			draw_line(mid, p1, Color(c.r, c.g, c.b, alpha * 0.45), 4.5)
			draw_line(p0, mid, Color(1.0, 1.0, 1.0, alpha), 1.8)
			draw_line(mid, p1, Color(1.0, 1.0, 1.0, alpha), 1.8)
