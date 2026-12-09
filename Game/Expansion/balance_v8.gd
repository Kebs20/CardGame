extends RefCounted
static func apply(cards: Dictionary) -> void:
	cards.warrior.health = 3
	cards.raider.health = 2
	cards.revenant.health = 2
	cards.keeper.cost = 4
	cards.blackguard.health = 4
	cards.lancer.cost = 3
	cards.sentinel.cost = 4
	cards.slime.health = 2
	cards.berserker.health = 1
	cards.study.cost = 3
	cards.tower.cost = 3
	cards.spore_tower.cost = 3
	cards.archery_school.cost = 5
	cards.archery_school.health = 2
	cards.well.health = 2
	cards.monster_well.health = 2
	cards.monk.health = 3
	cards.shaman.health = 3
	cards.castle.aura_health = 1
	cards.castle.description = "Occupa 2 lane adiacenti. Alleati nelle due lane: +1 HP. Vita condivisa: 5."
	cards.cottage.effects[0].trigger = EffectData.Trigger.PLAY
	cards.cottage.effects[0].amount = 2
	cards.cottage.description = "Quando entra: cura il tuo Hero di 2 HP. Nessuna cura ricorrente."
	cards.warrior.description = "Prima linea: 2 ATK / 3 HP. Protegge il Support alleato."
	cards.lancer.description = "3 ATK / 3 HP. Attacca dopo tutte le altre creature."
	cards.blackguard.description = "Combattente corazzato: 3 ATK / 4 HP."
