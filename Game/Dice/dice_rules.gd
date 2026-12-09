class_name DiceRules
extends RefCounted

# Pure arithmetic and AI expectations. Visible combat reads physical landing faces.
# resolve() remains available for off-screen simulations.
var rng := RandomNumberGenerator.new()
const HELP := "A = dado di attacco; D = dado di difesa. Danno = attacco - difesa, minimo 0. 1d1: 0 oppure 1; gli altri dadi: da 1 al numero indicato. I bonus ATK si sommano al tiro. Sul d4 si legge la faccia frontale."

func _init() -> void:
	rng.randomize()

static func base_profile(power: int) -> Dictionary:
	if power <= 0:return {"count":0,"sides":0,"bonus":0}
	if power <= 4:return {"count":1,"sides":2+power*2,"bonus":0}
	return {"count":1,"sides":10,"bonus":power-4}

static func configure(cards: Dictionary) -> void:
	for data in cards.values():
		if data.card_type not in [CardData.CardType.CREATURE,CardData.CardType.STRUCTURE]:continue
		var power: int = data.attack
		if data.card_type==CardData.CardType.STRUCTURE:power=data.effect_value if data.structure_effect==CardData.StructureEffect.DAMAGE_ENEMY_AFTER_COMBAT else 0
		var p := base_profile(power)
		data.attack_dice_count=p.count
		data.attack_dice_sides=p.sides
		data.attack_dice_bonus=p.bonus
		data.defense_dice_count=1
		data.defense_dice_sides=4 if data.card_id in [&"warrior",&"sentinel",&"blackguard",&"horn_guardian",&"moss_tortoise",&"oak_bear",&"club_ogre",&"castle"] else 2
		if data.card_id in [&"monk",&"shaman",&"bone_hexer",&"ember_imp"]:data.defense_dice_sides=1
	# Remove flat-base wording that would contradict the new visible dice.
	cards.goblin.description="Combattente affidabile. Attacco 1d6, difesa 1d2."
	cards.warrior.description="Prima linea: difesa 1d4. Protegge il Supporto alleato."
	cards.lancer.description="Attacco 1d8. Agisce dopo le altre creature."
	cards.blackguard.description="Combattente corazzato: attacco 1d8 e difesa 1d4."
	cards.tower.description="Dopo il combattimento: attacca con 1d4 la prima creatura nemica della lane."
	cards.spore_tower.description=cards.tower.description
	cards.slime.description="Fusion: con 2 Ooze, un altro Slime lo evolve. Charge 2: crea Mini Slime."

static func attack_profile(data: CardData, effective_power: int = -1) -> Dictionary:
	if data == null:return base_profile(maxi(0,effective_power))
	if data.card_type==CardData.CardType.STRUCTURE and data.structure_effect!=CardData.StructureEffect.DAMAGE_ENEMY_AFTER_COMBAT:return base_profile(0)
	var base_power: int = data.effect_value if data.card_type==CardData.CardType.STRUCTURE else data.attack
	var power: int = base_power if effective_power<0 else effective_power
	if power<=0:return base_profile(0)
	if data.attack_dice_count==0:return base_profile(power)
	return {"count":data.attack_dice_count,"sides":data.attack_dice_sides,"bonus":data.attack_dice_bonus+power-base_power}

static func defense_profile(data: CardData = null) -> Dictionary:
	if data==null:return {"count":1,"sides":2,"bonus":0}
	return {"count":data.defense_dice_count,"sides":data.defense_dice_sides,"bonus":0}

static func notation(p: Dictionary) -> String:
	if p.count<=0:return "0"
	return "%dd%d"%[p.count,p.sides]+("%+d"%p.bonus if p.bonus!=0 else "")

static func attack_text(data: CardData, power: int = -1) -> String:
	return notation(attack_profile(data,power))

static func defense_text(data: CardData = null) -> String:
	return notation(defense_profile(data))

func roll_pool(profile: Dictionary) -> Array[int]:
	var faces: Array[int]=[]
	if profile.count>0:
		faces.append(rng.randi_range(0,1) if profile.sides==1 else rng.randi_range(1,profile.sides))
	return faces

static func resolve_faces(attack: Dictionary, defense: Dictionary, a: Array, d: Array) -> Dictionary:
	var atk: int = int(attack.bonus) if attack.count>0 else 0
	var block: int = int(defense.bonus) if defense.count>0 else 0
	for value in a:atk+=int(value)
	for value in d:block+=int(value)
	atk=maxi(0,atk);block=maxi(0,block)
	return {"attack":attack.duplicate(),"defense":defense.duplicate(),"attack_faces":a.duplicate(),"defense_faces":d.duplicate(),"attack_total":atk,"defense_total":block,"damage":maxi(0,atk-block)}

func resolve(attack: Dictionary, defense: Dictionary) -> Dictionary:
	return resolve_faces(attack,defense,roll_pool(attack),roll_pool(defense))

static func expected_damage(attack: Dictionary, defense: Dictionary) -> float:
	# Exact convolution handles multiple dice and zero-damage blocks for AI.
	var sums_a: Dictionary={0:1.0}
	var sums_d: Dictionary={0:1.0}
	for pair in [[attack,sums_a],[defense,sums_d]]:
		var p: Dictionary=pair[0]
		var sums: Dictionary=pair[1]
		for i in range(p.count):
			var next: Dictionary={}
			for sum_value in sums:
				for face in (range(0,2) if p.sides==1 else range(1,p.sides+1)):next[sum_value+face]=float(next.get(sum_value+face,0.))+float(sums[sum_value])/float(2 if p.sides==1 else p.sides)
			sums.clear();sums.merge(next)
	var expected:=0.0
	for a in sums_a:
		for d in sums_d:expected+=float(maxi(0,maxi(0,a+int(attack.bonus))-maxi(0,d+int(defense.bonus))))*sums_a[a]*sums_d[d]
	return expected
