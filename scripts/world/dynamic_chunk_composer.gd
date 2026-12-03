class_name DynamicChunkComposer
extends RefCounted

## Algorithmic procedural chunk composer for Riftosaur 2.0.
## Builds fresh, physics-fair 480px gameplay segments on top of chunk_01_empty.tscn
## so no two runs ever share identical obstacle layouts, starting from meter 1.

const BaseChunkScene = preload("res://scenes/obstacles/chunks/chunk_01_empty.tscn")
const LowCactusScene = preload("res://scenes/obstacles/obstacle_ground_low.tscn")
const OverhangScene = preload("res://scenes/obstacles/obstacle_overhang.tscn")
const CrateScene = preload("res://scenes/obstacles/obstacle_crate_block.tscn")
const CrawlerScene = preload("res://scenes/obstacles/obstacle_crawler.tscn")
const BarrierScene = preload("res://scenes/obstacles/obstacle_wooden_barrier.tscn")
const PterodactylScene = preload("res://scenes/obstacles/obstacle_pterodactyl.tscn")
const StormCloudScene = preload("res://scenes/obstacles/obstacle_storm_cloud.tscn")
const LavaPitScene = preload("res://scenes/obstacles/hazard_lava_pit.tscn")
const BounceMushroomScene = preload("res://scenes/objects/bounce_mushroom.tscn")
const BounceLaunchpadScene = preload("res://scenes/objects/bounce_launchpad.tscn")
const PlatformOneWayScene = preload("res://scenes/objects/platform_one_way.tscn")
const PlatformSolidScene = preload("res://scenes/objects/platform_solid.tscn")
const GemScene = preload("res://scenes/objects/collectible_gem.tscn")
const RiftRingScript = preload("res://scripts/objects/rift_ring.gd")

enum Archetype {
	SPLIT_LANE_ACTION = 0,
	BOUNCE_AERIAL = 1,
	COMBAT_SWARM = 2,
	RHYTHM_HURDLE_MIX = 3,
	HIGH_RISK_TERRACE = 4,
	BIOME_SIGNATURE = 5
}

var _last_archetype: int = -1

func reset() -> void:
	_last_archetype = -1

func compose_chunk(
	rng: RandomNumberGenerator,
	distance_m: float,
	speed: float,
	world_id: String,
	mode: int,
	is_opening: bool = false,
	avoid_overhang: bool = false,
	last_global_hazard_x: float = -500.0,
	chunk_world_x: float = 0.0
) -> Node2D:
	var chunk := BaseChunkScene.instantiate() as Node2D
	if chunk == null:
		return null

	var hazards_root := chunk.get_node_or_null("Hazards") as Node2D
	if hazards_root == null:
		hazards_root = Node2D.new()
		hazards_root.name = "Hazards"
		chunk.add_child(hazards_root)

	var objects_root := Node2D.new()
	objects_root.name = "DynamicObjects"
	chunk.add_child(objects_root)

	var collectibles_root := Node2D.new()
	collectibles_root.name = "Collectibles"
	chunk.add_child(collectibles_root)

	var arch := _pick_archetype(rng, distance_m, world_id, is_opening)
	_last_archetype = arch

	var min_gap: float = maxf(138.0, speed * 0.56)
	var min_first_x: float = maxf(96.0, (last_global_hazard_x + min_gap) - chunk_world_x)
	min_first_x = clampf(min_first_x, 96.0, 210.0)

	match arch:
		Archetype.SPLIT_LANE_ACTION:
			_build_split_lane(rng, hazards_root, objects_root, collectibles_root, min_first_x, min_gap, distance_m, avoid_overhang)
		Archetype.BOUNCE_AERIAL:
			_build_bounce_aerial(rng, hazards_root, objects_root, collectibles_root, min_first_x, min_gap, distance_m)
		Archetype.COMBAT_SWARM:
			_build_combat_swarm(rng, hazards_root, objects_root, collectibles_root, min_first_x, min_gap, distance_m, mode)
		Archetype.HIGH_RISK_TERRACE:
			_build_high_risk_terrace(rng, hazards_root, objects_root, collectibles_root, min_first_x, min_gap, avoid_overhang)
		Archetype.BIOME_SIGNATURE:
			_build_biome_signature(rng, hazards_root, objects_root, collectibles_root, min_first_x, min_gap, world_id, avoid_overhang)
		_:
			_build_rhythm_mix(rng, hazards_root, objects_root, collectibles_root, min_first_x, min_gap, distance_m, avoid_overhang)

	if "pattern_name" in chunk:
		chunk.pattern_name = "dynamic_arch_%d" % arch
	return chunk

func _pick_archetype(rng: RandomNumberGenerator, distance_m: float, world_id: String, is_opening: bool) -> int:
	var pool: Array[int] = [
		Archetype.RHYTHM_HURDLE_MIX,
		Archetype.SPLIT_LANE_ACTION,
		Archetype.COMBAT_SWARM,
		Archetype.BOUNCE_AERIAL
	]
	if not is_opening:
		pool.append(Archetype.HIGH_RISK_TERRACE)
		pool.append(Archetype.BIOME_SIGNATURE)
	if world_id != "plains" and distance_m > 60.0:
		pool.append(Archetype.BIOME_SIGNATURE)

	var filtered: Array[int] = []
	for a in pool:
		if a != _last_archetype:
			filtered.append(a)
	if filtered.is_empty():
		filtered = pool
	return filtered[int(rng.randi() % filtered.size())]

func _spawn(scene: PackedScene, parent: Node2D, pos: Vector2) -> Node2D:
	if scene == null or parent == null:
		return null
	var inst := scene.instantiate() as Node2D
	if inst:
		inst.position = pos
		parent.add_child(inst)
	return inst

func _spawn_gem_arc(parent: Node2D, start_x: float, count: int, spacing: float, base_y: float, arc_h: float) -> void:
	for i in range(count):
		var t: float = float(i) / float(maxi(count - 1, 1))
		var y: float = base_y - sin(t * PI) * arc_h
		_spawn(GemScene, parent, Vector2(start_x + float(i) * spacing, y))

func _spawn_rift_ring(parent: Node2D, pos: Vector2) -> void:
	var ring := RiftRingScript.new()
	ring.position = pos
	parent.add_child(ring)

func _build_rhythm_mix(rng: RandomNumberGenerator, hazards: Node2D, _objs: Node2D, gems: Node2D, start_x: float, min_gap: float, distance_m: float, avoid_overhang: bool) -> void:
	var x1: float = clampf(start_x + rng.randf_range(0.0, 56.0), 100.0, 185.0)
	var roll1 := int(rng.randi() % 4)
	if roll1 == 0:
		_spawn(LowCactusScene, hazards, Vector2(x1, 230.0))
		_spawn_gem_arc(gems, x1 - 24.0, 3, 24.0, 188.0, 22.0)
	elif roll1 == 1:
		_spawn(CrawlerScene, hazards, Vector2(x1 + 25.0, 222.0))
		_spawn_gem_arc(gems, x1 - 15.0, 3, 24.0, 182.0, 16.0)
	elif roll1 == 2 and not avoid_overhang:
		_spawn(OverhangScene, hazards, Vector2(x1 + 20.0, 230.0))
		_spawn_gem_arc(gems, x1 - 10.0, 3, 24.0, 214.0, 0.0)
	else:
		_spawn(BarrierScene, hazards, Vector2(x1 + 10.0, 214.0))
		_spawn_gem_arc(gems, x1 - 18.0, 3, 24.0, 178.0, 18.0)

	var x2: float = x1 + maxf(min_gap, rng.randf_range(155.0, 210.0))
	if x2 <= 405.0:
		var roll2 := int(rng.randi() % 4)
		if roll2 == 0 and not avoid_overhang:
			_spawn(OverhangScene, hazards, Vector2(x2, 230.0))
		elif roll2 == 1:
			_spawn(PterodactylScene, hazards, Vector2(x2, rng.randf_range(168.0, 192.0)))
		elif roll2 == 2 and distance_m > 40.0:
			_spawn(CrawlerScene, hazards, Vector2(x2, 222.0))
		else:
			_spawn(LowCactusScene, hazards, Vector2(x2, 230.0))

func _build_split_lane(rng: RandomNumberGenerator, hazards: Node2D, objs: Node2D, gems: Node2D, start_x: float, min_gap: float, _distance_m: float, avoid_overhang: bool) -> void:
	var plat_x: float = clampf(start_x + rng.randf_range(18.0, 70.0), 125.0, 220.0)
	var plat_y: float = rng.randf_range(168.0, 184.0)
	_spawn(PlatformOneWayScene, objs, Vector2(plat_x, plat_y))
	_spawn_gem_arc(gems, plat_x - 24.0, 4, 20.0, plat_y - 22.0, 8.0)

	# Ground hazard below/after platform so upper lane is a clean bypass
	var gx: float = clampf(plat_x + rng.randf_range(-10.0, 40.0), 120.0, 280.0)
	if (rng.randi() % 2 == 0) and not avoid_overhang:
		_spawn(OverhangScene, hazards, Vector2(gx, 230.0))
	else:
		_spawn(LowCactusScene, hazards, Vector2(gx, 230.0))

	# Second action beat near exit: aerial enemy or boost ring
	var x2: float = maxf(gx + min_gap, 330.0)
	if x2 <= 415.0:
		if rng.randi() % 2 == 0:
			_spawn(PterodactylScene, hazards, Vector2(x2, rng.randf_range(150.0, 186.0)))
		else:
			_spawn(BarrierScene, hazards, Vector2(x2, 214.0))
			_spawn_rift_ring(objs, Vector2(x2, 148.0))

func _build_bounce_aerial(rng: RandomNumberGenerator, hazards: Node2D, objs: Node2D, gems: Node2D, start_x: float, _min_gap: float, _distance_m: float) -> void:
	var pad_x: float = clampf(start_x + rng.randf_range(0.0, 45.0), 108.0, 175.0)
	var pad_scene := BounceMushroomScene if (rng.randi() % 2 == 0) else BounceLaunchpadScene
	_spawn(pad_scene, objs, Vector2(pad_x, 230.0))

	# Hazard right after pad that bouncing cleanly leaps over
	_spawn(LowCactusScene, hazards, Vector2(pad_x + rng.randf_range(66.0, 92.0), 230.0))

	# High reward trail + Rift Boost Ring + optional high ledge
	_spawn_rift_ring(objs, Vector2(pad_x + 115.0, rng.randf_range(122.0, 146.0)))
	_spawn_gem_arc(gems, pad_x + 70.0, 4, 28.0, 142.0, 20.0)

	if rng.randi() % 2 == 0:
		_spawn(PlatformSolidScene, objs, Vector2(pad_x + 185.0, 172.0))
	else:
		_spawn(PterodactylScene, hazards, Vector2(minf(pad_x + 225.0, 405.0), 178.0))

func _build_combat_swarm(rng: RandomNumberGenerator, hazards: Node2D, objs: Node2D, gems: Node2D, start_x: float, min_gap: float, distance_m: float, mode: int) -> void:
	# Action-packed destructible enemy wave that rewards Rift Strike, stomping, and Auto-Weapons!
	var x1: float = clampf(start_x + rng.randf_range(8.0, 52.0), 115.0, 185.0)
	if rng.randi() % 2 == 0:
		_spawn(CrawlerScene, hazards, Vector2(x1, 222.0))
	else:
		_spawn(BarrierScene, hazards, Vector2(x1, 214.0))

	var x2: float = x1 + maxf(min_gap * 0.88, 128.0)
	if x2 <= 395.0:
		var enemy2 := int(rng.randi() % 3)
		if enemy2 == 0:
			_spawn(PterodactylScene, hazards, Vector2(x2, rng.randf_range(162.0, 192.0)))
		elif enemy2 == 1:
			_spawn(CrawlerScene, hazards, Vector2(x2, 222.0))
		else:
			_spawn(BarrierScene, hazards, Vector2(x2, 214.0))

	# High bonus Pterodactyl or Ring in Medium/Hard once past 50m
	if (mode >= 1 or distance_m > 50.0) and x2 + 95.0 <= 425.0:
		_spawn(PterodactylScene, hazards, Vector2(x2 + 95.0, 148.0))
	_spawn_gem_arc(gems, x1 + 26.0, 3, 26.0, 184.0, 18.0)
	if rng.randi() % 3 == 0:
		_spawn_rift_ring(objs, Vector2(clampf(x1 + 78.0, 180.0, 340.0), 144.0))

func _build_high_risk_terrace(rng: RandomNumberGenerator, hazards: Node2D, objs: Node2D, gems: Node2D, start_x: float, _min_gap: float, avoid_overhang: bool) -> void:
	var cx: float = clampf(start_x + rng.randf_range(0.0, 35.0), 110.0, 165.0)
	_spawn(CrateScene, objs, Vector2(cx, 230.0))
	_spawn(PlatformOneWayScene, objs, Vector2(cx + 115.0, 166.0))
	_spawn_gem_arc(gems, cx + 82.0, 4, 22.0, 140.0, 10.0)
	_spawn_rift_ring(objs, Vector2(cx + 205.0, 134.0))

	# Lower route hazard so upper terrace pays off
	if not avoid_overhang and rng.randi() % 2 == 0:
		_spawn(OverhangScene, hazards, Vector2(cx + 135.0, 230.0))
	else:
		_spawn(CrawlerScene, hazards, Vector2(cx + 155.0, 222.0))

	if cx + 240.0 <= 410.0:
		_spawn(LowCactusScene, hazards, Vector2(cx + 240.0, 230.0))

func _build_biome_signature(rng: RandomNumberGenerator, hazards: Node2D, objs: Node2D, gems: Node2D, start_x: float, min_gap: float, world_id: String, avoid_overhang: bool) -> void:
	var x1: float = clampf(start_x + rng.randf_range(10.0, 50.0), 120.0, 190.0)
	match world_id:
		"volcanic":
			_spawn(LavaPitScene, hazards, Vector2(x1, 230.0))
			_spawn_gem_arc(gems, x1 - 18.0, 3, 24.0, 178.0, 22.0)
			if x1 + min_gap <= 400.0:
				_spawn(PterodactylScene, hazards, Vector2(x1 + min_gap, 172.0))
			_spawn_rift_ring(objs, Vector2(x1 + 55.0, 142.0))
		"frozen":
			if not avoid_overhang:
				_spawn(OverhangScene, hazards, Vector2(x1, 230.0))
				_spawn_gem_arc(gems, x1 - 24.0, 4, 22.0, 214.0, 0.0)
			else:
				_spawn(BarrierScene, hazards, Vector2(x1, 214.0))
			if x1 + min_gap <= 405.0:
				_spawn(StormCloudScene, hazards, Vector2(x1 + min_gap, 152.0))
				_spawn(CrawlerScene, hazards, Vector2(x1 + min_gap, 222.0))
		"jungle":
			_spawn(BounceMushroomScene, objs, Vector2(x1, 230.0))
			_spawn(PlatformOneWayScene, objs, Vector2(x1 + 120.0, 152.0))
			_spawn_gem_arc(gems, x1 + 88.0, 5, 18.0, 126.0, 10.0)
			_spawn(CrawlerScene, hazards, Vector2(x1 + 115.0, 222.0))
			_spawn_rift_ring(objs, Vector2(x1 + 210.0, 128.0))
		_:
			# Plains Tailwind: Boost Ring + quick hurdle + aerial duel
			_spawn_rift_ring(objs, Vector2(x1 + 20.0, 154.0))
			_spawn(LowCactusScene, hazards, Vector2(x1 + 20.0, 230.0))
			_spawn_gem_arc(gems, x1 - 6.0, 3, 26.0, 166.0, 18.0)
			if x1 + min_gap <= 405.0:
				_spawn(CrawlerScene, hazards, Vector2(x1 + min_gap, 222.0))
