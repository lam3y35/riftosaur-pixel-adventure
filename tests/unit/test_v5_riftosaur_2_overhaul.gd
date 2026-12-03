extends RefCounted

## Unit tests for Riftosaur 2.0 Core Gameplay Overhaul:
## - True procedural opening variety (zero repeated obstacle positions across fresh runs)
## - Permanent Rift Strike attack, True Fever Overdrive smash, & Trap survival bounty
## - Survivor Weapon Evolution XP, Level-Up choices, Double Jump, Sawblades, Plasma, Tesla
## - Rift Portals & Dimensions (Gravity-Flip, Cyber Rift-Mech armor eject, Plasma Surfboard)
## - 4-World Stage Campaign, Multi-Phase Boss Fights, Counter-Orbs, Finish Portal & 3-Star Save

const RunnerScene = preload("res://scenes/gameplay/endless_runner.tscn")
const CrawlerScene = preload("res://scenes/obstacles/obstacle_crawler.tscn")
const CactusScene = preload("res://scenes/obstacles/obstacle_ground_low.tscn")

func get_test_name() -> String:
	return "Riftosaur2OverhaulTest"

func _clean_saves() -> void:
	for path in ["user://save_game.json", "user://save_game.bak"]:
		var abs_p := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(abs_p)

func _create_runner() -> EndlessRunner:
	_clean_saves()
	var tree := Engine.get_main_loop() as SceneTree
	var r := RunnerScene.instantiate() as EndlessRunner
	tree.root.add_child(r)
	if r.save_service:
		r.save_service.data = r.save_service.get_default_data()
	return r

func _destroy_runner(r: EndlessRunner) -> void:
	if r and is_instance_valid(r):
		if r.get_parent():
			r.get_parent().remove_child(r)
		r.free()
	_clean_saves()

func _collect_hazard_signatures(r: EndlessRunner) -> String:
	var sigs: Array[String] = []
	for ch in r.chunk_pool:
		if not is_instance_valid(ch):
			continue
		var stack: Array[Node] = [ch]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			for child in cur.get_children():
				stack.append(child)
			if cur is Hazard:
				sigs.append("%s@%.0f,%.0f" % [(cur as Hazard).hazard_name, (cur as Node2D).global_position.x, (cur as Node2D).global_position.y])
	sigs.sort()
	return "|".join(sigs)

func test_dynamic_opening_chunks_differ_across_runs() -> Variant:
	var r := _create_runner()
	r.hud.select_mode(1)
	r.run_seed = 111111
	r.start_new_run()
	var sig_a := _collect_hazard_signatures(r)

	r.run_seed = 987654
	r.start_new_run()
	var sig_b := _collect_hazard_signatures(r)
	_destroy_runner(r)

	if sig_a.is_empty() or sig_b.is_empty():
		return "Expected dynamically composed opening chunks to contain hazards"
	if sig_a == sig_b:
		return "Expected different seeds to generate different opening obstacle layouts! Got identical: %s" % sig_a
	return true

func test_permanent_rift_strike_and_overdrive_smash() -> Variant:
	var r := _create_runner()
	r.hud.select_mode(1)
	r.begin_run()

	# Place a Crawler right in front of the player and trigger Rift Strike
	var crawler := CrawlerScene.instantiate() as Hazard
	crawler.position = r.player.global_position + Vector2(55.0, 0.0)
	r.chunk_container.add_child(crawler)
	var ok := r.player.trigger_attack()
	if not ok or not crawler.is_destroyed:
		_destroy_runner(r)
		return "Permanent Rift Strike must destroy Crawler in front and start cooldown"
	if r.player.can_attack():
		_destroy_runner(r)
		return "Rift Strike must respect cooldown immediately after use"

	# Trigger True Fever Overdrive and ram a Solid Cactus without losing a heart!
	var hearts_before: int = r.player.current_hearts
	r.player.start_overdrive(5.0)
	r.player.invulnerability_timer = 0.0
	var cactus := CactusScene.instantiate() as Hazard
	cactus.position = r.player.global_position + Vector2(10.0, 0.0)
	r.chunk_container.add_child(cactus)
	r.player.hit_hazard("Hit by Cactus", false, cactus)
	var survived_and_smashed: bool = (r.player.current_hearts == hearts_before and cactus.is_destroyed)

	# Ending overdrive grants brief grace invulnerability
	r.player.end_overdrive()
	var has_grace: bool = r.player.invulnerability_timer >= 0.5
	_destroy_runner(r)

	if not survived_and_smashed:
		return "True Fever Overdrive must smash Solid Cactus without losing hearts"
	if not has_grace:
		return "Ending Overdrive must grant >=0.5s safety grace shield"
	return true

func test_weapon_evolutions_and_double_jump() -> Variant:
	var r := _create_runner()
	r.hud.select_mode(1)
	r.begin_run()

	# Verify baseline has 0 air jumps (preserves original movement physics tests)
	if r.player.max_air_jumps != 0:
		_destroy_runner(r)
		return "Baseline max_air_jumps must start at 0 before Sky Claws evolution"

	# Add XP to trigger level up and apply Sky Claws (Lv1 unlocks Mid-Air Double Jump!)
	var leveled := r.weapon_evo.add_xp(10, false)
	if not leveled or r.weapon_evo.combat_level < 2:
		_destroy_runner(r)
		return "Adding 10 XP must level up WeaponEvolutionSystem to LV 2+"

	r.weapon_evo.apply_evolution("sky_claws")
	if r.player.max_air_jumps != 1:
		_destroy_runner(r)
		return "Sky Claws Lv1 must unlock max_air_jumps == 1"

	# Verify Plasma Spit & Bone Sawblades evolutions can be leveled to Lv3 EVO cleanly
	r.weapon_evo.apply_evolution("bone_saw")
	r.weapon_evo.apply_evolution("bone_saw")
	r.weapon_evo.apply_evolution("bone_saw")
	r.weapon_evo.apply_evolution("plasma_spit")
	r.weapon_evo.tick(1.3, true)
	var saw_lv: int = r.weapon_evo.get_level("bone_saw")
	_destroy_runner(r)

	if saw_lv != 3:
		return "Expected Bone Sawblades to evolve cleanly to Lv3, got %d" % saw_lv
	return true

func test_rift_portals_gravity_mech_and_surfboard() -> Variant:
	var r := _create_runner()
	r.hud.select_mode(1)
	r.begin_run()

	# 1. Gravity-Flip Dimension
	r.rift_dim.start_dimension(Player.RiftForm.GRAVITY_FLIP, 8.0)
	r.player.flip_gravity()
	var flipped_ok: bool = (r.player.gravity_dir < 0.0 and r.player.sprite.flip_v == true)
	r.rift_dim.end_dimension()
	var restored_ok: bool = (r.player.gravity_dir > 0.0 and r.player.sprite.flip_v == false and r.player.rift_form == Player.RiftForm.NONE)

	# 2. Cyber Rift-Mech Armor Eject
	r.rift_dim.start_dimension(Player.RiftForm.MECH_SUIT, 8.0)
	var hearts_before: int = r.player.current_hearts
	r.player.invulnerability_timer = 0.0
	var cactus := CactusScene.instantiate() as Hazard
	r.chunk_container.add_child(cactus)
	r.player.hit_hazard("Hit by Cactus", false, cactus)
	var mech_saved: bool = (r.player.current_hearts == hearts_before and r.player.rift_form == Player.RiftForm.NONE and cactus.is_destroyed)

	# 3. Plasma Surfboard wave bounds
	r.rift_dim.start_dimension(Player.RiftForm.PLASMA_SURF, 8.0)
	r.player.jump_held = true
	r.player._physics_process(1.0 / 60.0)
	var surf_up: bool = r.player.velocity.y < -150.0
	r.rift_dim.end_dimension()

	_destroy_runner(r)
	if not flipped_ok or not restored_ok:
		return "Gravity-Flip must invert gravity_dir/flip_v and restore cleanly on exit"
	if not mech_saved:
		return "Cyber Rift-Mech armor must absorb 1 hit, smash hazard, and eject safely"
	if not surf_up:
		return "Plasma Surfboard must carve upward when jump is held"
	return true

func test_stage_campaign_boss_fight_and_finish_portal() -> Variant:
	var r := _create_runner()
	r.hud.select_mode(1)
	r.hud.rift2_ui.select_campaign_stage(1)
	r.begin_run()

	# Start Stage 1 Boss (Iron Rex)
	r.boss_encounter.start_boss(1, true)
	if not r.boss_encounter.is_alive() or r.boss_encounter.boss_name != "IRON REX":
		_destroy_runner(r)
		return "Stage 1 Boss must start alive as IRON REX"

	# Damage past 50% -> Phase 2 Enrage
	r.boss_encounter.take_boss_damage(10, "rift_strike")
	if r.boss_encounter.phase != 2:
		_destroy_runner(r)
		return "Boss must enter Phase 2 Enrage at <=50% HP"

	# Finish off Boss -> spawns Finish Portal
	r.boss_encounter.take_boss_damage(20, "counter_orb")
	if r.boss_encounter.is_alive() or not r.boss_encounter._finish_portal_active:
		_destroy_runner(r)
		return "Defeating Stage Campaign Boss must spawn the Finish Portal"

	# Cross Finish Portal -> Stage Clear + unlocks Stage 2 + persists stars!
	r.player.global_position.x = r.boss_encounter._finish_portal_x + 10.0
	r.boss_encounter.tick(1.0 / 60.0, true, r.level_generator.rng)
	var unlocked: int = r.save_service.get_campaign_unlocked_stage()
	var stars: int = r.save_service.get_stage_stars(1)
	var bosses_slain: int = r.save_service.get_bosses_defeated()
	var victory_shown: bool = r.hud.rift2_ui.is_victory_open()
	_destroy_runner(r)

	if not victory_shown or unlocked < 2 or stars < 1 or bosses_slain < 1:
		return "Stage Clear must show victory screen, unlock Stage 2 (%d), award stars (%d), and increment bosses_defeated (%d)" % [unlocked, stars, bosses_slain]
	return true
