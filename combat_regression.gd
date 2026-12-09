extends SceneTree

var game
var failures: int = 0
var started: int
var action: String = ""
var intervention_done: bool = false

func _initialize() -> void:
	started = Time.get_ticks_msec()
	run.call_deferred()

func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() - started > 90000:
		push_error("REGRESSION watchdog: suite exceeded 90 seconds")
		quit(2)
	if is_instance_valid(game) and is_instance_valid(game.attack_timing_ui) and game.attack_timing_ui.active and not intervention_done:
		intervention_done = true
		match action:
			"hide": game.attack_timing_ui.hide()
			"disable": game.attack_timing_ui.set_process(false)
			"free_ui": game.attack_timing_ui.queue_free()
			"block": game.attack_timing_ui._finish_timing("BLOCK", 1.0)
			"perfect": game.attack_timing_ui._finish_timing("PERFECT BLOCK", 1.0)
			"attack_perfect": game.attack_timing_ui._finish_timing("PERFECT", 1.5)
			"kill_attacker": game.enemy_back_slots[0].current_unit.take_damage(1000)
			"kill_target": game.player_back_slots[0].current_unit.take_damage(1000)
			"change_lane": game.enemy_back_slots[0].current_unit.board_lane = 2
			"change_target_lane": game.player_back_slots[0].current_unit.board_lane = 2
			"phase": game.current_phase = game.Phase.END_ROUND
			"pause": paused = true
			"free_attacker": game.enemy_back_slots[0].current_unit.queue_free()
			"free_target": game.player_back_slots[0].current_unit.queue_free()
	return false

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func fresh() -> void:
	paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(game):
		game.queue_free()
		await process_frame
	game = load("res://Game/General/game.tscn").instantiate()
	root.add_child(game)
	game.current_phase = game.Phase.COMBAT
	game.round_number = 1
	game.attacking_side = 1
	game.timing_timeout = 0.2
	game.timing_result_hold = 0.0
	game.attack_focus_duration = 0.02
	game.attack_focus_return_duration = 0.02
	action = ""
	intervention_done = false

func spawn_unit(side: int, ranged: bool = false):
	var slot = game.player_back_slots[0] if side == 0 else game.enemy_back_slots[0]
	slot._spawn_and_assign(game.human_archer if ranged else game.goblin)
	var unit = slot.current_unit
	unit.controller = game
	unit.board_lane = 0
	unit.attack = 5
	unit.max_health = 100
	unit.health = 100
	unit.begin_combat_round(game.round_number)
	return unit

func run() -> void:
	for mode in ["none", "hide", "disable", "free_ui", "block", "perfect", "kill_attacker", "kill_target", "free_attacker", "free_target", "change_lane", "change_target_lane", "phase"]:
		await fresh()
		var enemy = spawn_unit(1)
		var target = spawn_unit(0)
		action = mode
		var time: int = Time.get_ticks_msec()
		await game._attack_unit_directly(enemy, target)
		check(Time.get_ticks_msec() - time < 6000, "bounded melee: " + mode)
		if is_instance_valid(target) and mode in ["none", "hide", "disable", "free_ui", "block", "perfect"]:
			var expected: int = 97 if mode == "perfect" else (96 if mode == "block" else 95)
			check(target.health == expected, "damage melee: " + mode + " actual=" + str(target.health))
		await game._return_attack_camera()
		await create_timer(0.15).timeout
		check(not game.attack_focus.focused, "camera restored: " + mode)
	for ranged in [false, true]:
		for kind in ["hero", "structure", "unit"]:
			await fresh()
			var enemy = spawn_unit(1, ranged)
			action = "perfect"
			var target = null
			if kind == "unit":
				target = spawn_unit(0)
				if ranged: await game._ranged_attack_unit(enemy, target)
				else: await game._attack_unit_directly(enemy, target)
				check(target.health == 97, "perfect defense unit ranged=" + str(ranged))
			elif kind == "structure":
				game.lanes[0].player_structure_slot.place_card(game.mana_well, game)
				target = game._get_player_structure(0)
				target.health = 2
				await game._attack_structure(enemy, target)
				check(game.player_health == 19, "defense before structure overflow ranged=" + str(ranged))
			else:
				if ranged: await game._ranged_attack_hero(enemy, false)
				else: await game.enemy_unit_attack_player(enemy)
				check(game.player_health == 17, "perfect defense hero ranged=" + str(ranged))
	await fresh()
	var player = spawn_unit(0)
	var victim = spawn_unit(1)
	action = "attack_perfect"
	await game._attack_unit_directly(player, victim)
	check(victim.health == 92, "attack PERFECT multiplier retained")
	await fresh()
	spawn_unit(0)
	spawn_unit(1, true)
	await game.resolve_combat()
	check(not game.combat_running and game.pending_projectiles == 0, "complete combat no input")
	await fresh()
	var defender = spawn_unit(0)
	game.lanes[0].enemy_structure_slot.place_card(game.archer_tower, game)
	action = "perfect"
	await game._resolve_structure_after_combat_effects()
	check(defender.health == 99 and intervention_done, "enemy Archer Tower defense")
	await fresh()
	defender = spawn_unit(0)
	game.lanes[0].enemy_structure_slot.place_card(game.spore_tower, game)
	action = "perfect"
	await game._resolve_structure_after_combat_effects()
	check(defender.health == 99 and intervention_done, "enemy Spore Tower defense")
	for mode in ["zero_time", "pause", "stalled_animation", "death_in_animation"]:
		await fresh()
		var enemy = spawn_unit(1, true)
		if mode == "zero_time": Engine.time_scale = 0.0
		if mode == "pause": action = "pause"
		if mode == "stalled_animation": enemy.sprite.speed_scale = 0.0
		if mode == "death_in_animation":
			create_timer(0.3, true, false, true).timeout.connect(func():
				if is_instance_valid(enemy): enemy.queue_free())
		var time: int = Time.get_ticks_msec()
		await game._ranged_attack_hero(enemy, false)
		check(Time.get_ticks_msec() - time < 6000, "bounded attack: " + mode)
		if mode != "death_in_animation":
			check(game.player_health == 15, "single fallback damage: " + mode)
		paused = false
		Engine.time_scale = 1.0
		await game._return_attack_camera()
	await fresh()
	var enemy = spawn_unit(1)
	game.attack_focus_enabled = false
	var original: Transform3D = game.camera.global_transform
	var fov: float = game.camera.fov
	await game.enemy_unit_attack_player(enemy)
	check(game.camera.global_transform == original and game.camera.fov == fov, "disabled camera stays unchanged")
	await fresh()
	spawn_unit(0)
	spawn_unit(1)
	game.timing_timeout = 1.6
	var time: int = Time.get_ticks_msec()
	await game.resolve_combat()
	check(not game.combat_running and Time.get_ticks_msec() - time < 12000, "production timeout full combat")
	game.queue_free()
	await process_frame
	print("REGRESSION COMPLETE failures=", failures)
	quit(0 if failures == 0 else 1)
