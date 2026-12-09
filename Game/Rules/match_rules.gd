class_name MatchRules
extends Node

const E = preload("res://Game/Rules/effect_data.gd")
var game
var catalog := CardCatalog.new()
var discard: Array = [[], []]
var fatigue: Array[int] = [0, 0]
var environments: Array = [null, null, null, null]
var last_end_round: int = -1
var last_start_round: int = -1
var event_depth: int = 0

func setup(controller) -> void:
	game = controller

func units_in_lane(side: int, lane: int) -> Array:
	if lane < 0 or lane >= game.lanes.size():
		return []
	var fronts: Array = game.player_front_slots if side == 0 else game.enemy_front_slots
	var backs: Array = game.player_back_slots if side == 0 else game.enemy_back_slots
	var result: Array = []
	for slot in [fronts[lane], backs[lane]]:
		if game._is_unit_alive(slot.current_unit):
			result.append(slot.current_unit)
	return result

func fusion_target(data: CardData, side: int, lane: int):
	if not data.has_keyword(&"Fusion") or data.family == &"":
		return null
	for unit in units_in_lane(side, lane):
		if unit.card_data.family == data.family and unit.card_data.has_keyword(&"Fusion"):
			if unit.fusion_stage < data.fusion_max_stage and unit.ooze >= data.fusion_required_ooze:
				return unit
	return null

func legal_reason(data: CardData, side: int, lane: int, check_hand: bool = true) -> String:
	if data == null or side < 0 or side > 1 or lane < 0 or lane >= 4:
		return "Bersaglio non valido."
	if game.game_over:
		return "La partita è terminata."
	if side == 0 and not game.player_can_act:
		return "Attendi il tuo turno."
	var role: int = game.player_role if side == 0 else game.enemy_role
	if not game._card_allowed_in_phase(data, role, game.current_phase):
		return "Tipo di carta non giocabile in questa fase."
	if data.faction != role:
		return "Questa carta appartiene alla fazione avversaria."
	var energy: int = game.player_energy if side == 0 else game.enemy_energy
	if energy < data.cost:
		return "Energia insufficiente: servono %d." % data.cost
	if check_hand:
		var found: bool = data in game.enemy_hand if side == 1 else false
		if side == 0:
			for card in game.cards:
				if card.data == data:
					found = true
		if not found:
			return "La carta non è nella tua mano."
	match data.card_type:
		CardData.CardType.CREATURE:
			var terrain_slot = game.player_back_slots[lane] if side==0 else game.enemy_back_slots[lane]
			if not terrain_slot.terrain_allows(data):
				return "Acqua: servono Volante, Anfibio o Barca."
			if fusion_target(data, side, lane) != null:
				return ""
			var slot = game.player_back_slots[lane] if side == 0 else game.enemy_back_slots[lane]
			if not slot.can_accept_card(data):
				return "Lane piena o combinazione non valida. Fusion richiede 2 Ooze."
		CardData.CardType.STRUCTURE:
			var slot = game.lanes[lane].player_structure_slot if side == 0 else game.lanes[lane].enemy_structure_slot
			if slot.water_blocked:
				return "Non puoi costruire in acqua."
			if data.card_id == &"castle":
				var second = slot.castle_partner()
				if second == null or second.water_blocked or not second.is_empty():
					return "Il Castello richiede due slot Structure adiacenti liberi, su terra."
			if not slot.is_empty() or data.summon_scene == null:
				return "Lo slot Structure è occupato."
		CardData.CardType.SPELL:
			if data.effects.is_empty():
				return "La carta non ha effetti."
			var has_valid_effect: bool = false
			var revive_blocked: bool = false
			var has_hostile_targeted_effect: bool = false
			var has_valid_hostile_target: bool = false
			var hostile_targets: Array[int] = [
				E.Target.ENEMY_FRONT, E.Target.ENEMY_LANE, E.Target.ENEMY_ADJACENT,
				E.Target.ALL_ENEMIES, E.Target.ENEMY_HERO, E.Target.ENEMY_STRUCTURE
			]
			for raw_effect in data.effects:
				if not (raw_effect is EffectData):
					continue
				var spell_effect: EffectData = raw_effect
				if spell_effect.trigger != E.Trigger.PLAY:
					continue
				if spell_effect.kind == E.Kind.REVIVE:
					if _last_discarded_creature(side) != null and hand_size(side) < game.max_hand_size:
						has_valid_effect = true
					else:
						revive_blocked = true
					continue
				if spell_effect.kind in [E.Kind.ENERGY, E.Kind.DRAW, E.Kind.CREATE_CARD]:
					has_valid_effect = true
					continue

				var effect_targets := _targets(spell_effect.target, side, lane, null)
				if spell_effect.target in hostile_targets:
					has_hostile_targeted_effect = true
					if not effect_targets.is_empty():
						has_valid_hostile_target = true
				if not effect_targets.is_empty():
					has_valid_effect = true

			# Una spell offensiva/combinata deve avere almeno un bersaglio nemico
			# reale. Questo evita, per esempio, Soul Drain usata come sola cura;
			# allo stesso tempo Spore Cloud resta valida se il bersaglio è in una
			# lane adiacente anziché esattamente in quella selezionata.
			if has_hostile_targeted_effect and not has_valid_hostile_target:
				return "Nessun bersaglio nemico valido in questa lane."
			if not has_valid_effect:
				if revive_blocked:
					return "Servono una creatura negli scarti e spazio in mano."
				return "Nessun bersaglio valido in questa lane."
	return ""

func legal_lanes(data: CardData, side: int, check_hand: bool = true) -> Array[int]:
	var result: Array[int] = []
	for lane in range(4):
		if legal_reason(data, side, lane, check_hand).is_empty():
			result.append(lane)
	return result

func play(data: CardData, side: int, lane: int, placement_position: int = -1) -> bool:
	var reason := legal_reason(data, side, lane)
	if not reason.is_empty():
		game.set_feedback(reason)
		return false
	var source = null
	var fusion = fusion_target(data, side, lane)
	match data.card_type:
		CardData.CardType.CREATURE:
			if fusion != null:
				_fuse(fusion, data)
				source = fusion
			else:
				var before: Array = units_in_lane(side, lane)
				var slot = game.player_back_slots[lane] if side == 0 else game.enemy_back_slots[lane]
				if not slot.place_card(data, game, placement_position):
					return false
				for unit in units_in_lane(side, lane):
					if unit not in before:
						source = unit
						register_unit(unit, side, lane)
		CardData.CardType.STRUCTURE:
			var slot = game.lanes[lane].player_structure_slot if side == 0 else game.lanes[lane].enemy_structure_slot
			if not slot.place_card(data, game):
				return false
			source = slot.current_structure
			source.died.connect(_structure_died.bind(source))
		CardData.CardType.ENVIRONMENT:
			if environments[lane] != null:
				var old: Dictionary = environments[lane]
				discard[old.side].append(old.data)
			environments[lane] = {"data": data, "side": side}
			game.update_environment_visual(lane)
		CardData.CardType.SPELL:
			discard[side].append(data)
	# Consume before resolving effects: draws can use the vacated hand space,
	# death triggers cannot replay the card, and costs are paid exactly once.
	if side == 0:
		game.player_energy -= data.cost
		game.consume_player_card(data)
	else:
		game.enemy_energy -= data.cost
		game.enemy_hand.erase(data)
		var hand=game.get_node_or_null("World3D/PixelStage/LanternInn/OpponentHand")
		if hand!=null:
			var target:Vector3=source.global_position if is_instance_valid(source) else game.enemy_back_slots[lane].global_position
			hand.notify_play(target, source if is_instance_valid(source) and fusion==null else null)
	GameSfx.call_deferred("play_card", data, fusion != null)
	refresh_auras()
	trigger(data, E.Trigger.PLAY, side, lane, source)
	game.set_feedback(("FUSION: " if fusion != null else "") + data.card_name)
	game.refresh_match_ui()
	if data.card_type == CardData.CardType.CREATURE and is_instance_valid(source) and not source.dead:
		game.queue_summon_reveal(source, data, side)
	return true

func register_unit(unit, side: int, lane: int) -> void:
	unit.controller = game
	unit.board_lane = lane
	unit.team = side
	unit.died.connect(_unit_died.bind(unit))

func _fuse(unit, data: CardData) -> void:
	unit.fusion_stage += 1
	unit.ooze -= data.fusion_required_ooze
	unit.source_cards.append(data)
	# A 1/3 Slime becomes 3/7; damage already suffered is preserved.
	unit.max_health += data.health + 1
	unit.health += data.health + 1
	unit.unit_name = "Big Slime"
	unit._recompute_attack()
	unit.sprite.scale = Vector3.ONE * 1.2
	unit.update_stats()

func _unit_died(unit) -> void:
	for card in unit.source_cards:
		discard[unit.team].append(card)
	trigger(unit.card_data, E.Trigger.DEATH, unit.team, unit.board_lane, unit)
	refresh_auras()
	game.refresh_match_ui()

func _structure_died(structure) -> void:
	discard[structure.owner_side].append(structure.card_data)
	trigger(structure.card_data, E.Trigger.DEATH, structure.owner_side, structure.lane_index, structure)
	refresh_auras()
	game.refresh_match_ui()

func hand_size(side: int) -> int:
	return game.cards.size() if side == 0 else game.enemy_hand.size()

func add_to_hand(data: CardData, side: int) -> void:
	if hand_size(side) >= game.max_hand_size:
		discard[side].append(data)
		game.set_feedback("Mano piena: %s scartata." % data.card_name)
	elif side == 0:
		game.create_card(data)
		game.layout_hand()
	else:
		game.enemy_hand.append(data)
		var hand=game.get_node_or_null("World3D/PixelStage/LanternInn/OpponentHand")
		if hand!=null:hand.notify_draw()

func draw(side: int) -> void:
	if game.game_over:
		return
	var deck: Array[CardData] = game.player_deck if side == 0 else game.enemy_deck
	if deck.is_empty():
		fatigue[side] += 1
		game.heroes[side].take_damage(fatigue[side])
		game.set_feedback("Mazzo esaurito: %d danni da fatica." % fatigue[side])
		game.check_game_over()
	else:
		BoardAudio.play(&"draw",0. if side==0 else -5.)
		add_to_hand(deck.pop_back(), side)
	game.refresh_match_ui()

func _last_discarded_creature(side: int):
	for i in range(discard[side].size() - 1, -1, -1):
		if discard[side][i].card_type == CardData.CardType.CREATURE:
			return discard[side][i]
	return null

func _targets(target: int, side: int, lane: int, source) -> Array:
	match target:
		E.Target.SELF:
			return [source] if is_instance_valid(source) else []
		E.Target.OWN_HERO:
			return [game.heroes[side]]
		E.Target.ENEMY_HERO:
			return [game.heroes[1 - side]]
		E.Target.ALLY_FRONT, E.Target.ENEMY_FRONT:
			var unit = game._get_frontmost_unit(side if target == E.Target.ALLY_FRONT else 1 - side, lane)
			return [unit] if game._is_unit_alive(unit) else []
		E.Target.ENEMY_STRUCTURE:
			var structure = game._get_enemy_structure(lane) if side == 0 else game._get_player_structure(lane)
			return [structure] if structure != null else []
		E.Target.ALLY_LANE, E.Target.ENEMY_LANE:
			return units_in_lane(side if target == E.Target.ALLY_LANE else 1 - side, lane)
		E.Target.ALLY_ADJACENT, E.Target.ENEMY_ADJACENT:
			var result: Array = []
			for neighbor in [lane - 1, lane + 1]:
				result.append_array(units_in_lane(side if target == E.Target.ALLY_ADJACENT else 1 - side, neighbor))
			return result
		E.Target.ALL_ALLIES, E.Target.ALL_ENEMIES:
			return game._get_all_alive_units(side if target == E.Target.ALL_ALLIES else 1 - side)
	return []

func trigger(data: CardData, when: int, side: int, lane: int, source) -> void:
	if data == null or game.game_over:
		return
	event_depth += 1
	for effect in data.effects:
		if effect.trigger == when:
			# Snapshot recipients before damage can remove a unit. Only accepted
			# spell plays reach here, and visuals never decide costs or outcomes.
			if data.card_type==CardData.CardType.SPELL and when==E.Trigger.PLAY and is_instance_valid(game.spell_effects):
				game.spell_effects.play_effect(data,effect,side,_targets(effect.target,side,lane,source))
			_apply_effect(effect, side, lane, source)
	event_depth -= 1
	if event_depth == 0:
		game.refresh_match_ui()
		game.check_game_over()

func _apply_effect(effect: EffectData, side: int, lane: int, source) -> void:
	match effect.kind:
		E.Kind.ENERGY:
			if side == 0:
				game.give_player_energy_now(effect.amount)
			else:
				game.give_enemy_energy_now(effect.amount)
			return
		E.Kind.DRAW:
			for i in range(effect.amount):
				draw(side)
			return
		E.Kind.CREATE_CARD:
			if catalog.cards.has(effect.card_key):
				for i in range(effect.amount):
					add_to_hand(catalog.cards[effect.card_key].duplicate(true), side)
			return
		E.Kind.REVIVE:
			var card = _last_discarded_creature(side)
			if card != null and hand_size(side) < game.max_hand_size:
				discard[side].erase(card)
				add_to_hand(card, side)
			return
	for target in _targets(effect.target, side, lane, source):
		if not is_instance_valid(target):
			continue
		if target is Node and target.get("dead") == true:
			continue
		match effect.kind:
			E.Kind.DAMAGE:
				HitSfx.arm_next(HitSfx.IMPACT_SPELL)
				if target is Structure3D:
					game._on_structure_attack_impact(effect.amount, target)
				else:
					target.take_damage(effect.amount)
			E.Kind.HEAL:
				if target.has_method("heal"):
					target.heal(effect.amount)
			E.Kind.BUFF:
				if target is Unit3D:
					BoardAudio.play(&"buff")
					target.add_modifier(effect.amount, effect.health_amount, effect.duration)
			E.Kind.POISON:
				if target is Unit3D:
					target.poison.append({"damage": effect.amount, "rounds": maxi(1, effect.duration)})
					target.update_stats()

func round_start() -> void:
	if last_start_round == game.round_number:
		return
	last_start_round = game.round_number
	_trigger_board(E.Trigger.ROUND_START)

func _trigger_board(when: int) -> void:
	# Snapshot: new entities from an effect don't gain another trigger this step.
	var snapshot: Array = []
	for side in range(2):
		for unit in game._get_all_alive_units(side):
			snapshot.append({"node": unit, "side": side, "lane": unit.board_lane, "data": unit.card_data})
		for lane in range(4):
			var structure = game._get_player_structure(lane) if side == 0 else game._get_enemy_structure(lane)
			if structure != null and structure.lane_index==lane:
				snapshot.append({"node": structure, "side": side, "lane": lane, "data": structure.card_data})
	for entry in snapshot:
		if game.game_over:
			return
		if is_instance_valid(entry.node) and not entry.node.dead:
			trigger(entry.data, when, entry.side, entry.lane, entry.node)
	for lane in range(4):
		if game.game_over:
			return
		if environments[lane] != null:
			var environment: Dictionary = environments[lane]
			trigger(environment.data, when, environment.side, lane, null)

func round_end() -> void:
	if last_end_round == game.round_number or game.game_over:
		return
	last_end_round = game.round_number
	for side in range(2):
		for unit in game._get_all_alive_units(side):
			if not game._is_unit_alive(unit):
				continue
			if unit.card_data.has_keyword(&"Charge") and unit.card_data.charge_threshold > 0:
				unit.charge += 1
				if unit.charge >= unit.card_data.charge_threshold:
					unit.charge = 0
					trigger(unit.card_data, E.Trigger.CHARGE, side, unit.board_lane, unit)
				unit.update_stats()
	_trigger_board(E.Trigger.ROUND_END)
	for side in range(2):
		for unit in game._get_all_alive_units(side):
			if game.game_over:
				return
			var retained: Array[Dictionary] = []
			for poison in unit.poison:
				HitSfx.arm_next(HitSfx.IMPACT_SPELL)
				unit.take_damage(poison.damage)
				poison.rounds -= 1
				if poison.rounds > 0:
					retained.append(poison)
				if unit.dead:
					break
			if not unit.dead:
				unit.poison = retained
				unit.expire_modifiers()
	refresh_auras()
	game.refresh_match_ui()
	game.check_game_over()

func refresh_auras() -> void:
	for side in range(2):
		for lane in range(4):
			var atk: int = 0
			var hp: int = 0
			if environments[lane] != null:
				atk += environments[lane].data.aura_attack
				hp += environments[lane].data.aura_health
			for index in range(4):
				var building = game._get_player_structure(index) if side == 0 else game._get_enemy_structure(index)
				if building == null or building.lane_index!=index:
					continue
				var card: CardData = building.card_data
				if card.card_id==&"castle":
					if lane in building.occupied_lanes:hp+=card.aura_health
					continue
				if (card.aura_adjacent and absi(index - lane) == 1) or (not card.aura_adjacent and index == lane):
					atk += card.aura_attack
					hp += card.aura_health
			for unit in units_in_lane(side, lane):
				unit.set_aura(atk, hp)

func best_legal_reason(data: CardData, side: int = 0) -> String:
	if data == null:
		return "Carta non valida."
	if not legal_lanes(data, side, false).is_empty():
		return ""
	var counts: Dictionary = {}
	var order: Array[String] = []
	for lane in range(4):
		var reason := legal_reason(data, side, lane, false)
		if reason.is_empty():
			continue
		if not counts.has(reason):
			counts[reason] = 0
			order.append(reason)
		counts[reason] = int(counts[reason]) + 1
	var best_reason := "Nessun bersaglio valido."
	var best_count := -1
	for reason in order:
		if int(counts[reason]) > best_count:
			best_count = int(counts[reason])
			best_reason = reason
	return best_reason

func choose_ai_play() -> Dictionary:
	var best: Dictionary = {}
	var best_score: float = -INF
	var reserve: int = _ai_desired_trick_reserve()

	for data in game.enemy_hand:
		for lane in legal_lanes(data, 1):
			var score := _ai_score_play(data, lane)

			# I Mostri agiscono due volte: in DEPLOY devono evitare di bruciare
			# tutta l'energia quando hanno un trick realmente utile da conservare.
			if (
				game.current_phase == game.Phase.TRICKSTER_DEPLOY
				and game.enemy_role == game.Role.TRICKSTER
				and data.card_type in [CardData.CardType.CREATURE, CardData.CardType.STRUCTURE]
			):
				var remaining: int = game.enemy_energy - data.cost
				if remaining < reserve:
					score -= float(reserve - remaining) * 1.7

			# Piccolo rumore evita partite identiche senza trasformare l'AI in random.
			score += randf_range(-0.08, 0.08)
			if score > best_score:
				best_score = score
				best = {"data": data, "lane": lane, "score": score}

	# Sotto questa soglia è meglio passare che giocare una carta dannosa.
	return best if best_score >= 0.35 else {}

func _ai_score_play(data: CardData, lane: int) -> float:
	var score: float = 0.0
	var enemy_unit = game._get_frontmost_unit(0, lane)
	var own_unit = game._get_frontmost_unit(1, lane)
	var enemy_structure = game._get_player_structure(lane)
	var own_structure = game._get_enemy_structure(lane)

	match data.card_type:
		CardData.CardType.CREATURE:
			var enemy_data: CardData = enemy_unit.card_data if enemy_unit != null else (enemy_structure.card_data if enemy_structure != null else null)
			var projected: float = DiceRules.expected_damage(DiceRules.attack_profile(data),DiceRules.defense_profile(enemy_data))
			score += projected * 0.95
			score += float(data.defense_dice_sides-2)*0.24
			score += float(data.health) * 0.52
			score -= float(data.cost) * 0.72

			if fusion_target(data, 1, lane) != null:
				score += 6.5

			if enemy_unit != null:
				# Preferisce contestare creature pericolose e trade favorevoli.
				score += float(enemy_unit.attack) * 0.28
				if projected >= enemy_unit.health:
					score += 1.8 + float(enemy_unit.attack) * 0.22
				if DiceRules.expected_damage(DiceRules.attack_profile(enemy_unit.card_data,enemy_unit.attack),DiceRules.defense_profile(data)) >= data.health:
					score -= 0.55
			elif enemy_structure != null:
				score += 0.8 + projected * 0.18
			else:
				# Lane aperta = pressione diretta sull'Hero.
				score += 1.0 + projected * 0.32

			if own_unit != null and data.has_keyword(&"Support"):
				score += 1.25
			if own_structure != null and enemy_unit != null:
				score += 0.8
			if data.attack_priority < 0:
				score -= 0.18

		CardData.CardType.STRUCTURE:
			score += float(data.health) * 0.40
			score -= float(data.cost) * 0.72
			if data.structure_effect == CardData.StructureEffect.ENERGY_ON_ROUND_START:
				# Ramp è molto forte presto e perde valore a partita avanzata.
				score += 1.8 + maxf(0.0, 6.0 - float(game.round_number)) * 0.32
			elif data.structure_effect == CardData.StructureEffect.DAMAGE_ENEMY_AFTER_COMBAT:
				score += 1.0 + (1.6 if enemy_unit != null else 0.25)
			if data.aura_health != 0 or data.aura_attack != 0:
				for adjacent in [lane - 1, lane + 1]:
					if adjacent >= 0 and adjacent < 4:
						score += float(units_in_lane(1, adjacent).size()) * 0.75
			if enemy_unit != null:
				score -= float(enemy_unit.attack) * 0.12

		CardData.CardType.SPELL:
			score -= float(data.cost) * 0.72

		CardData.CardType.ENVIRONMENT:
			score -= float(data.cost) * 0.55
			if environments[lane] != null:
				var current: Dictionary = environments[lane]
				if current.data.card_id == data.card_id:
					return -10.0
				# Sostituire il proprio Environment costa più che cancellarne uno nemico.
				score += 0.45 if int(current.side) == 0 else -0.85
			# Le aure degli Environment sono condivise: conta il vantaggio netto.
			var own_count: int = units_in_lane(1, lane).size()
			var enemy_count: int = units_in_lane(0, lane).size()
			score += float((own_count - enemy_count) * data.aura_attack) * 0.8
			score += float((own_count - enemy_count) * data.aura_health) * 0.45

	for effect in data.effects:
		if effect is EffectData:
			score += _ai_score_effect(effect, data, lane)

	# Non premiare automaticamente carte costose: a parità di valore l'AI
	# preferisce lasciare energia per una seconda giocata.
	score -= float(data.cost) * 0.08
	return score

func _ai_score_effect(effect: EffectData, data: CardData, lane: int) -> float:
	var score: float = 0.0
	var trigger_discount := _ai_trigger_discount(effect.trigger, data.card_type)

	match effect.kind:
		E.Kind.ENERGY:
			# Il costo della carta viene già sottratto nel punteggio base.
			score = float(effect.amount) * 1.15

		E.Kind.DRAW:
			var free_slots: int = maxi(0, game.max_hand_size - game.enemy_hand.size())
			var useful_draws: int = mini(effect.amount, free_slots)
			score = float(useful_draws) * 1.35
			if game.enemy_deck.is_empty():
				score -= 1.5

		E.Kind.CREATE_CARD:
			var free_slots: int = maxi(0, game.max_hand_size - game.enemy_hand.size())
			score = float(mini(effect.amount, free_slots)) * 1.1

		E.Kind.REVIVE:
			var revived = _last_discarded_creature(1)
			if revived != null and game.enemy_hand.size() < game.max_hand_size:
				score = 1.5 + float(revived.attack) * 0.35 + float(revived.health) * 0.18
			else:
				score = -4.0

		E.Kind.DAMAGE, E.Kind.HEAL, E.Kind.BUFF, E.Kind.POISON:
			var targets := _targets(effect.target, 1, lane, null)

			# Effetti SELF futuri non hanno ancora un nodo sorgente quando l'AI
			# valuta la carta: stimiamo direttamente il loro valore.
			if targets.is_empty() and effect.target == E.Target.SELF:
				match effect.kind:
					E.Kind.HEAL:
						score = float(effect.amount) * 0.55
					E.Kind.BUFF:
						score = float(effect.amount) * 0.8 + float(effect.health_amount) * 0.45
					E.Kind.DAMAGE, E.Kind.POISON:
						score = -float(effect.amount)
				return score * trigger_discount

			if targets.is_empty():
				return -0.6 if effect.trigger == E.Trigger.PLAY else 0.0

			for target in targets:
				if not is_instance_valid(target):
					continue
				var alignment := _ai_target_alignment(effect.target)
				match effect.kind:
					E.Kind.DAMAGE:
						var value := _ai_damage_value(target, effect.amount)
						score += -float(alignment) * value
					E.Kind.HEAL:
						var value := _ai_heal_value(target, effect.amount)
						score += float(alignment) * value
					E.Kind.BUFF:
						var buff_value := float(effect.amount) * 1.10 + float(effect.health_amount) * 0.52
						if effect.duration > 0:
							buff_value *= 0.90
						# Un buff d'attacco temporaneo vale di più se trasforma subito
						# una lane aperta in danno all'Hero durante il combat corrente.
						if target is Unit3D and alignment == 1 and effect.amount > 0:
							var opposing = game._get_frontmost_unit(0, target.board_lane)
							var opposing_structure = game._get_player_structure(target.board_lane)
							if opposing == null and opposing_structure == null:
								buff_value += float(effect.amount) * 0.55
						score += float(alignment) * buff_value
					E.Kind.POISON:
						var ticks: int = maxi(1, effect.duration)
						var poison_value := float(effect.amount * ticks) * 0.58
						if target is Unit3D and target.health <= effect.amount * ticks:
							poison_value += 0.8
						score += -float(alignment) * poison_value

	# Lethal diretto all'Hero avversario viene sempre prima del value normale.
	if (
		effect.kind == E.Kind.DAMAGE
		and effect.target == E.Target.ENEMY_HERO
		and game.player_health <= effect.amount
	):
		score += 100.0

	return score * trigger_discount

func _ai_trigger_discount(trigger: int, card_type: int) -> float:
	match trigger:
		E.Trigger.PLAY:
			return 1.0
		E.Trigger.ATTACK:
			return 0.72
		E.Trigger.DEATH:
			return 0.62
		E.Trigger.CHARGE:
			return 0.48
		E.Trigger.ROUND_START, E.Trigger.ROUND_END:
			return 0.88 if card_type == CardData.CardType.ENVIRONMENT else 0.62
	return 0.6

func _ai_target_alignment(target: int) -> int:
	#  1 = alleato / proprio Hero
	# -1 = nemico / Hero avversario
	match target:
		E.Target.SELF, E.Target.ALLY_FRONT, E.Target.ALLY_LANE, E.Target.ALLY_ADJACENT, E.Target.ALL_ALLIES, E.Target.OWN_HERO:
			return 1
		_:
			return -1

func _ai_damage_value(target, amount: int) -> float:
	if target == game.heroes[0] or target == game.heroes[1]:
		var health_ratio: float = float(target.health) / float(maxi(1, target.max_health))
		# Danno Hero diventa progressivamente più importante vicino al lethal.
		return float(amount) * (1.05 + (1.0 - health_ratio) * 0.85)
	if target is Unit3D:
		var dealt: int = mini(amount, target.health)
		var value := float(dealt) * 0.72
		if amount >= target.health:
			value += 1.5 + float(target.attack) * 0.35
		return value
	if target is Structure3D:
		var dealt: int = mini(amount, target.health)
		var value := float(dealt) * 0.48
		if amount >= target.health:
			value += 1.2
		return value
	return float(amount) * 0.5

func _ai_heal_value(target, amount: int) -> float:
	if target == game.heroes[0] or target == game.heroes[1]:
		var missing: int = target.max_health - target.health
		return float(mini(amount, missing)) * 0.9
	if target is Unit3D or target is Structure3D:
		var missing: int = target.max_health - target.health
		return float(mini(amount, missing)) * 0.62
	return 0.0

func _ai_desired_trick_reserve() -> int:
	if game.current_phase != game.Phase.TRICKSTER_DEPLOY:
		return 0
	if game.enemy_role != game.Role.TRICKSTER:
		return 0

	var best_cost: int = 0
	var best_score: float = 1.5
	for data in game.enemy_hand:
		if data.card_type not in [CardData.CardType.SPELL, CardData.CardType.ENVIRONMENT]:
			continue
		if data.cost > game.enemy_energy:
			continue
		for lane in range(4):
			var score := _ai_score_play(data, lane)
			if score > best_score:
				best_score = score
				best_cost = data.cost
	return mini(best_cost, 3)
