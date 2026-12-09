extends SceneTree

var game
var failures: int = 0
var capture: bool = false
var start: int

func _initialize() -> void:
	start = Time.get_ticks_msec()
	capture = "--capture" in OS.get_cmdline_user_args()
	run.call_deferred()

func _process(_dt: float) -> bool:
	if Time.get_ticks_msec() - start > 60000:
		quit(2)
	return false

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok: failures += 1

func shot(label: String) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("res://../" + label + ".png")

func spawn(side: int, lane: int, data: CardData):
	var slot = game.player_back_slots[lane] if side == 0 else game.enemy_back_slots[lane]
	slot._spawn_and_assign(data)
	var unit = slot.current_unit
	game.rules.register_unit(unit, side, lane)
	unit.begin_combat_round(1)
	return unit

func run() -> void:
	game = load("res://Game/General/game.tscn").instantiate()
	root.add_child(game)
	game.map_selection.hide()
	game.current_phase = game.Phase.TRICKSTER_DEPLOY
	game.round_number = 1
	game.player_role = game.Role.TRICKSTER
	game.enemy_role = game.Role.WARDEN
	game.player_can_act = true
	game.player_energy = 10
	game.enemy_energy = 10
	game._choose_first_attacker()
	await game._begin_trickster_deploy()
	check(game.current_phase == game.Phase.TRICKSTER_DEPLOY and game.player_can_act, "monsters deploy first independent of first attacker")
	var first: int = game.first_attack_side
	game.hud.show_first_attacker(first)
	check(game.hud.overlay.visible, "starting attacker announced")
	game.hud.overlay.hide()
	game.hud.show_turn_banner("ATTACK!")
	check(game.hud.turn_banner.visible and game.hud.turn_banner.text == "ATTACK!", "turn banner appears")
	await create_timer(0.7).timeout
	check(not game.hud.turn_banner.visible, "turn banner clears without input")
	for turn in range(1, 5):
		game.round_number = turn
		game._choose_first_attacker()
		check(game.first_attack_side == first and game.attacking_side == (first + turn - 1) % 2, "first attacker chosen once; alternating turn " + str(turn))
	game.round_number = 1
	for lane in game.lanes: lane.show()
	await game.table_map.reveal_map(-1)
	var player = spawn(0, 1, game.rules.catalog.cards.goblin)
	var enemy = spawn(1, 1, game.rules.catalog.cards.archer)
	var other = spawn(0, 3, game.rules.catalog.cards.slime)
	for data in [game.rules.catalog.cards.goblin, game.rules.catalog.cards.slime, game.rules.catalog.cards.archer]:
		game.create_card(data)
	game.layout_hand()
	game.refresh_match_ui()
	await create_timer(0.4).timeout
	await shot("board")
	var original: Transform3D = game.camera.global_transform
	var player_position: Vector3 = player.global_position
	var enemy_position: Vector3 = enemy.global_position
	for side in [0, 1]:
		game.attacking_side = side
		game.current_phase = game.Phase.COMBAT
		var queue: Array = game._build_combat_queue()
		check(not queue.is_empty(), "combat queue nonempty")
		for entry in queue:
			check(entry.side == side, "only attacking side queued: " + str(side))
		game._set_cinematic(true)
		game._set_duel_visibility(player, enemy)
		game.attack_focus.focus(player_position if side == 0 else enemy_position, enemy_position if side == 0 else player_position, side)
		await create_timer(0.35).timeout
		var left: Vector2 = game.camera.unproject_position(player_position + Vector3.UP * 0.4)
		var right: Vector2 = game.camera.unproject_position(enemy_position + Vector3.UP * 0.4)
		check(left.x < root.get_visible_rect().size.x * 0.5 and right.x > root.get_visible_rect().size.x * 0.5, "player left / enemy right side=" + str(side))
		check(not other.visible and player.visible and enemy.visible, "nonparticipants hidden visually")
		game.attack_timing_ui.begin_timing(Vector3.ZERO, side == 1)
		check(is_equal_approx(game.attack_timing_ui.ring_center.x, root.get_visible_rect().size.x * 0.5), "wheel centered")
		check(game.timing_revolution_time <= 0.25, "fast needle")
		await shot("attack" if side == 0 else "defense")
		await game._return_attack_camera()
		check(other.visible and not game.cinematic_active and game.camera.global_transform == original, "board and actors restored")
	check(player.global_position == player_position and enemy.global_position == enemy_position, "cinematics preserve gameplay positions")
	game.current_phase = game.Phase.TRICKSTER_DEPLOY
	game._set_cinematic(true)
	game.attack_focus.summon(player)
	game.summon_reveal.reveal(player.card_data, 0)
	await create_timer(0.4).timeout
	check(game.summon_reveal.portrait.texture != null and game.summon_reveal.description.text == player.card_data.description, "summon artwork and description")
	await shot("summon")
	game.summon_reveal.dismiss()
	await game._return_attack_camera()
	game.summon_reveal_hold = 0.3
	game.summon_camera_duration = 0.05
	for side in [0, 1]:
		var unit = player if side == 0 else enemy
		game.queue_summon_reveal(unit, unit.card_data, side)
		await game._wait_summon_presentations()
		check(not game.summon_running and not game.cinematic_active and not game.summon_reveal.visible, "summon completion side=" + str(side))
	var hand_count: int = game.cards.size()
	var energy: int = game.player_energy
	await game.play_card(game.cards[0], game.player_back_slots[2])
	check(game.cards.size() == hand_count - 1 and game.player_energy == energy - 2, "real player placement charged once")
	check(game._is_unit_alive(game.player_back_slots[2].current_unit) and not game.action_in_progress and game.summon_queue.is_empty(), "real player placement finishes reveal before unlocking")
	game.current_phase = game.Phase.WARDEN_MAIN
	game.enemy_hand.clear()
	game.enemy_hand.append(game.rules.catalog.cards.archer)
	check(game.rules.play(game.rules.catalog.cards.archer, 1, 2), "AI placement accepted")
	check(game.summon_queue.size() == 1, "AI placement queues reveal")
	await game._wait_summon_presentations()
	check(game.summon_queue.is_empty() and not game.cinematic_active, "AI reveal completes")
	game.queue_summon_reveal(player, player.card_data, 0)
	create_timer(0.1).timeout.connect(func(): game.summon_reveal.queue_free())
	await game._wait_summon_presentations()
	check(not game.summon_running and not game.cinematic_active, "summon UI removal bounded")
	game.queue_free()
	await process_frame
	print("PRESENTATION COMPLETE failures=", failures)
	quit(0 if failures == 0 else 1)
