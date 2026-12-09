class_name CardCatalog
extends RefCounted

const E = preload("res://Game/Rules/effect_data.gd")
const FACTION_NAMES: Array[String] = ["SELVAGGI", "CONCORDIA"]
const COLORS: Array[Color] = [
	Color("8995a7"),
	Color("7bae55"),
	Color("43b890"),
	Color("68bceb"),
	Color("e0804c"),
	Color("ad87cd")
]

# Set base v1: 30 carte per fazione, 20 HP Hero, mano iniziale 5 / max 7.
# L'energia resta volutamente senza cap e cresce con il numero del round.
var cards: Dictionary = {}

func effect(
	kind: int,
	target: int,
	amount: int,
	trigger: int = E.Trigger.PLAY,
	duration: int = 0,
	health_amount: int = 0,
	card_key: StringName = &""
) -> EffectData:
	var result := EffectData.new()
	result.kind = kind
	result.target = target
	result.amount = amount
	result.trigger = trigger
	result.duration = duration
	result.health_amount = health_amount
	result.card_key = card_key
	return result

func _base(key: StringName, path: String) -> CardData:
	var data: CardData = load(path).duplicate(true)
	data.card_id = key
	cards[key] = data
	return data

func _variant(
	key: StringName,
	source: StringName,
	title: String,
	realm: int,
	cost: int,
	atk: int,
	hp: int,
	description: String
) -> CardData:
	var data: CardData = cards[source].duplicate(true)
	data.card_id = key
	data.card_name = title
	data.legacy_theme = realm
	data.cost = cost
	data.attack = atk
	data.health = hp
	data.description = description
	data.theme_color = COLORS[realm]
	data.effects.clear()
	data.keywords.clear()
	data.charge_threshold = 0
	data.family = &""
	cards[key] = data
	return data

func _action(
	key: StringName,
	title: String,
	realm: int,
	cost: int,
	description: String,
	effects: Array,
	environment: bool = false
) -> CardData:
	var data := CardData.new()
	data.card_id = key
	data.card_name = title
	data.legacy_theme = realm
	data.cost = cost
	data.card_type = CardData.CardType.ENVIRONMENT if environment else CardData.CardType.SPELL
	data.description = description
	data.theme_color = COLORS[realm]
	data.effects.assign(effects)
	cards[key] = data
	return data

func _init() -> void:
	# ========================================================
	# BASE CREATURES / STRUCTURES
	# ========================================================
	_base(&"slime", "res://Game/Units/Slime/slime.tres")
	_base(&"goblin", "res://Game/Units/Goblin/goblin.tres")
	_base(&"skeleton", "res://Game/Units/Skeleton/skeleton.tres")
	_base(&"archer", "res://Game/Units/Human_Archer/human_archer.tres")
	_base(&"lancer", "res://Game/Units/Human_Lancer/human_lancer.tres")
	_base(&"well", "res://Game/Units/Mana_Well/mana_well.tres")
	_base(&"tower", "res://Game/Units/Archer_Tower/archer_tower.tres")
	_base(&"monster_well", "res://Game/Units/Mana_Well/mana_well.tres")
	_base(&"spore_tower", "res://Game/Units/Spore_Tower/spore_tower.tres")

	# Baseline identities.
	cards.goblin.card_name = "Goblin"
	cards.goblin.cost = 2
	cards.goblin.attack = 2
	cards.goblin.health = 3
	cards.goblin.description = "Combattente base affidabile: 2 ATK / 3 HP."

	cards.skeleton.card_name = "Skeleton"
	cards.skeleton.cost = 1
	cards.skeleton.attack = 2
	cards.skeleton.health = 2
	cards.skeleton.description = "Unità aggressiva economica: fragile, ma efficiente."

	cards.archer.card_name = "Archer"
	cards.archer.cost = 2
	cards.archer.attack = 2
	cards.archer.health = 1
	cards.archer.attack_priority = 0
	cards.archer.keywords.assign([&"Support"])
	cards.archer.description = "Solo o FRONT: stessa corsia. BACK protetto: nemico casuale. Corsia vuota: eroe."

	cards.lancer.card_name = "Lancer"
	cards.lancer.cost = 2
	cards.lancer.attack = 3
	cards.lancer.health = 3
	cards.lancer.attack_priority = -100
	cards.lancer.description = "3/3 efficiente. Attacca dopo tutte le altre creature."

	cards.well.card_name = "Mana Well"
	cards.well.cost = 3
	cards.well.health = 4
	cards.well.description = "Structure. Dall'inizio del round successivo: +1 Energia finché resta viva."

	cards.tower.card_name = "Archer Tower"
	cards.tower.cost = 2
	cards.tower.health = 4
	cards.tower.effect_value = 1
	cards.tower.description = "Structure. Dopo il combat: 1 danno alla prima creatura nemica della lane."

	cards.monster_well.card_name = "Dark Well"
	cards.monster_well.cost = 3
	cards.monster_well.health = 4
	cards.monster_well.description = "Structure. Dall'inizio del round successivo: +1 Energia finché resta viva."

	cards.spore_tower.card_name = "Spore Tower"
	cards.spore_tower.cost = 2
	cards.spore_tower.health = 4
	cards.spore_tower.effect_value = 1
	cards.spore_tower.description = "Structure. Dopo il combat: 1 danno alla prima creatura nemica della lane."

	# ========================================================
	# MONSTER CARDS
	# ========================================================
	cards.slime.family = &"Slime"
	cards.slime.keywords.assign([&"Fusion", &"Charge"])
	cards.slime.legacy_theme = 1
	cards.slime.cost = 1
	cards.slime.attack = 1
	cards.slime.health = 3
	cards.slime.charge_threshold = 2
	cards.slime.fusion_required_ooze = 2
	cards.slime.fusion_max_stage = 2
	cards.slime.description = "Fusion: dopo aver accumulato 2 Ooze, un altro Slime lo evolve in Big Slime. Charge 2: crea Mini Slime."
	cards.slime.effects.assign([
		effect(E.Kind.CREATE_CARD, E.Target.SELF, 1, E.Trigger.CHARGE, 0, 0, &"mini_slime")
	])

	_variant(&"mini_slime", &"slime", "Mini Slime", 1, 0, 1, 1,
		"Token 1/1 gratuito creato dallo Slime.")
	cards.mini_slime.keywords.clear()
	cards.mini_slime.family = &""
	cards.mini_slime.charge_threshold = 0

	var raider := _variant(&"raider", &"goblin", "Goblin Raider", 1, 2, 2, 3,
		"Charge 3: infligge 2 danni alla Structure nemica della lane.")
	raider.keywords.assign([&"Charge"])
	raider.charge_threshold = 3
	raider.effects.assign([
		effect(E.Kind.DAMAGE, E.Target.ENEMY_STRUCTURE, 2, E.Trigger.CHARGE)
	])

	var scout := _variant(&"scout", &"goblin", "Goblin Scout", 2, 1, 1, 2,
		"Inizio round: si cura di 1 HP.")
	scout.effects.assign([
		effect(E.Kind.HEAL, E.Target.SELF, 1, E.Trigger.ROUND_START)
	])

	var bomber := _variant(&"bomber", &"goblin", "Goblin Bomber", 4, 3, 3, 2,
		"Morte: 1 danno ai nemici della sua lane e delle lane adiacenti.")
	bomber.effects.assign([
		effect(E.Kind.DAMAGE, E.Target.ENEMY_LANE, 1, E.Trigger.DEATH),
		effect(E.Kind.DAMAGE, E.Target.ENEMY_ADJACENT, 1, E.Trigger.DEATH)
	])

	var berserker := _variant(&"berserker", &"goblin", "Ash Berserker", 4, 1, 3, 2,
		"Quando entra: il tuo Hero subisce 2 danni.")
	berserker.effects.assign([
		effect(E.Kind.DAMAGE, E.Target.OWN_HERO, 2)
	])

	var revenant := _variant(&"revenant", &"skeleton", "Revenant", 5, 2, 2, 3,
		"Morte: pesca 1 carta.")
	revenant.effects.assign([
		effect(E.Kind.DRAW, E.Target.OWN_HERO, 1, E.Trigger.DEATH)
	])

	_action(&"acid", "Acid Splash", 1, 1,
		"Infligge 2 danni alla prima creatura nemica della lane.",
		[effect(E.Kind.DAMAGE, E.Target.ENEMY_FRONT, 2)])

	_action(&"venom", "Spore Cloud", 1, 3,
		"Avvelena i nemici della lane e delle lane adiacenti: 1 danno per 2 fine round.",
		[
			effect(E.Kind.POISON, E.Target.ENEMY_LANE, 1, E.Trigger.PLAY, 2),
			effect(E.Kind.POISON, E.Target.ENEMY_ADJACENT, 1, E.Trigger.PLAY, 2)
		])

	_action(&"bog", "Toxic Bog", 1, 2,
		"Environment condiviso. Fine round: 1 danno a tutte le creature nella lane.",
		[
			effect(E.Kind.DAMAGE, E.Target.ALLY_LANE, 1, E.Trigger.ROUND_END),
			effect(E.Kind.DAMAGE, E.Target.ENEMY_LANE, 1, E.Trigger.ROUND_END)
		], true)

	_action(&"raise", "Raise Dead", 5, 2,
		"Riporta in mano l'ultima creatura dei tuoi scarti.",
		[effect(E.Kind.REVIVE, E.Target.OWN_HERO, 1)])

	_action(&"curse", "Wither", 5, 2,
		"La prima creatura nemica della lane perde 2 ATK fino alla fine del round.",
		[effect(E.Kind.BUFF, E.Target.ENEMY_FRONT, -2, E.Trigger.PLAY, 1)])

	_action(&"drain", "Soul Drain", 5, 3,
		"2 danni alla prima creatura nemica della lane. Cura il tuo Hero di 2.",
		[
			effect(E.Kind.DAMAGE, E.Target.ENEMY_FRONT, 2),
			effect(E.Kind.HEAL, E.Target.OWN_HERO, 2)
		])

	_action(&"fireball", "Fireball", 4, 2,
		"Infligge 2 danni all'Hero avversario e 1 al tuo Hero.",
		[
			effect(E.Kind.DAMAGE, E.Target.ENEMY_HERO, 2),
			effect(E.Kind.DAMAGE, E.Target.OWN_HERO, 1)
		])

	_action(&"fury", "Battle Fury", 4, 2,
		"La prima creatura alleata della lane ottiene +3 ATK fino alla fine del round.",
		[effect(E.Kind.BUFF, E.Target.ALLY_FRONT, 3, E.Trigger.PLAY, 1)])

	_action(&"burning", "Burning Ground", 4, 3,
		"Environment condiviso. Fine round: 2 danni a tutte le creature nella lane.",
		[
			effect(E.Kind.DAMAGE, E.Target.ALLY_LANE, 2, E.Trigger.ROUND_END),
			effect(E.Kind.DAMAGE, E.Target.ENEMY_LANE, 2, E.Trigger.ROUND_END)
		], true)

	_action(&"graveyard", "Restless Ground", 5, 2,
		"Environment condiviso. Fine round: entrambi gli Hero subiscono 1 danno.",
		[
			effect(E.Kind.DAMAGE, E.Target.OWN_HERO, 1, E.Trigger.ROUND_END),
			effect(E.Kind.DAMAGE, E.Target.ENEMY_HERO, 1, E.Trigger.ROUND_END)
		], true)

	# ========================================================
	# HUMAN CARDS
	# ========================================================
	var keeper := _variant(&"keeper", &"archer", "Grove Keeper", 2, 3, 2, 3,
		"Da BACK: nemico casuale. Attaccando cura di 1 gli alleati adiacenti.")
	keeper.keywords.assign([&"Support"])
	keeper.effects.assign([
		effect(E.Kind.HEAL, E.Target.ALLY_ADJACENT, 1, E.Trigger.ATTACK)
	])

	var sentinel := _variant(&"sentinel", &"lancer", "Crystal Sentinel", 3, 3, 3, 5,
		"Difensore resistente. Attacca dopo le altre creature.")
	sentinel.attack_priority = -100

	var banner := _variant(&"banner", &"well", "Forest Banner", 2, 2, 0, 4,
		"Structure. Gli alleati nelle lane adiacenti hanno +1 HP finché resta viva.")
	banner.structure_effect = CardData.StructureEffect.NONE
	banner.aura_health = 1
	banner.aura_adjacent = true

	_action(&"growth", "Wild Growth", 2, 2,
		"La prima creatura alleata della lane ottiene +1 ATK e +2 HP permanenti.",
		[effect(E.Kind.BUFF, E.Target.ALLY_FRONT, 1, E.Trigger.PLAY, 0, 2)])

	_action(&"grove", "Healing Grove", 2, 1,
		"Environment condiviso. Inizio round: cura di 1 tutte le creature nella lane.",
		[
			effect(E.Kind.HEAL, E.Target.ALLY_LANE, 1, E.Trigger.ROUND_START),
			effect(E.Kind.HEAL, E.Target.ENEMY_LANE, 1, E.Trigger.ROUND_START)
		], true)

	_action(&"surge", "Crystal Surge", 3, 1,
		"Ottieni 2 Energia immediatamente.",
		[effect(E.Kind.ENERGY, E.Target.OWN_HERO, 2)])

	_action(&"bolt", "Crystal Bolt", 3, 2,
		"Infligge 3 danni alla prima creatura nemica della lane.",
		[effect(E.Kind.DAMAGE, E.Target.ENEMY_FRONT, 3)])

	_action(&"study", "Crystal Insight", 3, 2,
		"Pesca 2 carte. Le carte oltre il limite della mano vengono scartate.",
		[effect(E.Kind.DRAW, E.Target.OWN_HERO, 2)])

	var field := _action(&"field", "Crystal Field", 3, 1,
		"Environment condiviso. Tutte le creature nella lane hanno +1 ATK.", [], true)
	field.aura_attack = 1

	# ========================================================
	# FACTIONS / CARD FRAME COLORS / FALLBACK ARTWORK
	# ========================================================
	var human_keys: Array[StringName] = [
		&"archer", &"lancer", &"keeper", &"sentinel",
		&"well", &"tower", &"banner",
		&"growth", &"grove", &"surge", &"bolt", &"study", &"field"
	]

	preload("res://Game/Expansion/expansion_catalog.gd").add(self)
	preload("res://Game/Bestiary/bestiary_catalog.gd").add(self)
	preload("res://Game/Expansion/balance_v8.gd").apply(cards)
	human_keys.append_array(preload("res://Game/Bestiary/bestiary_catalog.gd").HUMAN_KEYS)
	human_keys.append_array(preload("res://Game/Expansion/expansion_catalog.gd").HUMAN_KEYS)

	for key in cards:
		var data: CardData = cards[key]
		if data.card_type == CardData.CardType.STRUCTURE:
			data.health = mini(data.health,5 if key == &"castle" else 3)
			data.keywords.append(&"Assedio 1")
		data.faction = CardData.Faction.HUMAN if key in human_keys else CardData.Faction.MONSTER
		data.theme_color = Color("68bceb") if data.faction == CardData.Faction.HUMAN else Color("b99263")
		if data.artwork == null and data.summon_scene != null:
			var state: SceneState = data.summon_scene.get_state()
			for i in range(state.get_node_count()):
				for j in range(state.get_node_property_count(i)):
					if state.get_node_property_name(i, j) == &"sprite_frames":
						var frames: SpriteFrames = state.get_node_property_value(i, j)
						if frames != null and frames.has_animation(&"idle") and frames.get_frame_count(&"idle") > 0:
							data.artwork = frames.get_frame_texture(&"idle", 0)
							break

	DiceRules.configure(cards)

func build_deck(faction: int) -> Array[CardData]:
	var keys: Array[StringName] = preload("res://Game/Expansion/expansion_catalog.gd").deck(faction)

	var result: Array[CardData] = []
	for key in keys:
		result.append(cards[key].duplicate(true))
	return result
