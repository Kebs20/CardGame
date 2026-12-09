extends RefCounted
const E = preload("res://Game/Rules/effect_data.gd")
const HUMAN_KEYS := [&"rogue",&"warrior",&"pawn",&"monk",&"barracks",&"archery_school",&"monastery",&"cottage",&"castle"]

static func troop(catalog, key: StringName, title: String, cost: int, atk: int, hp: int, description: String) -> CardData:
	var data: CardData = catalog._variant(key,&"goblin",title,3,cost,atk,hp,description)
	data.summon_scene = load("res://Game/Expansion/Units/"+String(key)+"/unit.tscn")
	var image := AtlasTexture.new()
	image.atlas = load("res://Game/Expansion/Units/"+String(key)+"/idle.png")
	image.region = Rect2(0,0,192,192)
	data.artwork = image
	return data

static func building(catalog, key: StringName, title: String, cost: int, hp: int, skin: String, description: String) -> CardData:
	var data: CardData = catalog._variant(key,&"well",title,3,cost,0,hp,description)
	data.structure_effect = CardData.StructureEffect.NONE
	data.effect_value = 0
	data.board_texture = load("res://Game/Expansion/Buildings/"+skin+".png")
	data.artwork = data.board_texture
	return data

static func add(catalog) -> void:
	var rogue := troop(catalog,&"rogue","Rogue",2,2,2,"Attacco rapido: agisce prima delle truppe normali nel tuo combattimento.")
	rogue.attack_priority = 50
	rogue.keywords.assign([&"Quick Strike"])
	var boar := troop(catalog,&"winged_boar","Cinghiale Alato",4,3,3,"Volante: può stare anche in acqua. Il soffio colpisce una volta nella sua lane.")
	boar.keywords.assign([&"Flying"])
	troop(catalog,&"warrior","Guerriero",2,2,4,"Prima linea: resiste ai colpi e protegge il Support alleato.")
	var pawn := troop(catalog,&"pawn","Boscaiolo",1,1,2,"Quando entra: cura il tuo Hero di 1 HP.")
	pawn.effects.assign([catalog.effect(E.Kind.HEAL,E.Target.OWN_HERO,1)])
	var monk := troop(catalog,&"monk","Monaco",3,0,4,"BACK: cura di 2 HP gli alleati nella lane. Non attacca. FRONT con 0 ATK: solo difesa.")
	monk.placement_rule = CardData.PlacementRule.SUPPORT
	monk.keywords.assign([&"Support"])
	monk.effects.assign([catalog.effect(E.Kind.HEAL,E.Target.ALLY_LANE,2,E.Trigger.ATTACK)])
	troop(catalog,&"blackguard","Guardia Oscura",3,3,5,"Combattente corazzato: alta resistenza, nessun effetto speciale.")
	var shaman := troop(catalog,&"shaman","Sciamano",3,0,4,"BACK: cura di 2 HP gli alleati nella lane. Non attacca. FRONT con 0 ATK: solo difesa.")
	shaman.placement_rule = CardData.PlacementRule.SUPPORT
	shaman.keywords.assign([&"Support"])
	shaman.effects.assign([catalog.effect(E.Kind.HEAL,E.Target.ALLY_LANE,2,E.Trigger.ATTACK)])
	troop(catalog,&"pillager","Predone",2,3,2,"Attaccante fragile con ascia: forte pressione nelle lane libere.")
	var barracks := building(catalog,&"barracks","Caserma",3,4,"Blue/Barracks","Gli alleati nella stessa lane hanno +1 ATK finche resta in campo.")
	barracks.aura_attack = 1
	var archery := building(catalog,&"archery_school","Arcieria",4,3,"Blue/Archery","Fine round: aggiunge un Archer alla tua mano. Lo devi giocare pagando il suo costo.")
	archery.effects.assign([catalog.effect(E.Kind.CREATE_CARD,E.Target.OWN_HERO,1,E.Trigger.ROUND_END,0,0,&"archer")])
	var monastery := building(catalog,&"monastery","Monastero",3,4,"Blue/Monastery","Inizio round: cura di 1 HP gli alleati nella stessa lane.")
	monastery.effects.assign([catalog.effect(E.Kind.HEAL,E.Target.ALLY_LANE,1,E.Trigger.ROUND_START)])
	var cottage := building(catalog,&"cottage","Casa del Villaggio",2,3,"Blue/House1","Inizio round: cura il tuo Hero di 1 HP.")
	cottage.effects.assign([catalog.effect(E.Kind.HEAL,E.Target.OWN_HERO,1,E.Trigger.ROUND_START)])
	var castle := building(catalog,&"castle","Castello",5,7,"Blue/Castle","Occupa 2 lane adiacenti. Gli alleati in entrambe hanno +2 HP. Vita condivisa: 5.")
	castle.aura_adjacent = false
	castle.aura_health = 2
	var camp := building(catalog,&"warcamp","Campo di Guerra",3,4,"Black/Barracks","Gli alleati nella stessa lane hanno +1 ATK finche resta in campo.")
	camp.aura_attack = 1
	var shrine := building(catalog,&"dark_shrine","Santuario Oscuro",3,2,"Black/Monastery","Quando viene distrutto: aggiunge uno Sciamano alla mano. Va giocato pagando il costo.")
	shrine.effects.assign([catalog.effect(E.Kind.CREATE_CARD,E.Target.OWN_HERO,1,E.Trigger.DEATH,0,0,&"shaman")])
	# Previously invisible buildings now have a coherent, separate board sprite.
	for pair in [[&"well","Blue/House3"],[&"monster_well","Black/House3"],[&"spore_tower","Purple/Tower"],[&"banner","Blue/Monastery"]]:
		catalog.cards[pair[0]].board_texture = load("res://Game/Expansion/Buildings/"+pair[1]+".png")
		catalog.cards[pair[0]].artwork = catalog.cards[pair[0]].board_texture

static func deck(faction: int) -> Array[StringName]:
	if faction == CardData.Faction.HUMAN:
		return [&"quill_duelist",&"quill_duelist",&"redcap_smith",&"redcap_smith",&"rogue",&"rogue",&"warrior",&"archer",&"pawn",
		 &"bamboo_master",&"amber_slinger",&"moss_tortoise",&"moss_tortoise",&"hive_sentinel",&"hive_sentinel",&"puffer_sapper",&"monk",&"oak_bear",&"horn_guardian",
		 &"tower",&"barracks",&"castle",&"growth",&"grove",&"surge",&"bolt",&"bolt",&"study",&"field",&"cottage"]
	return [&"slime",&"scout",&"sand_viper",&"sand_viper",&"night_bat",&"night_bat",&"marsh_spearman",&"marsh_spearman",&"goblin",
	 &"ember_imp",&"reef_brute",&"tide_hunter",&"tide_hunter",&"widow",&"frill_trickster",&"bone_hexer",&"winged_boar",&"winged_boar",&"club_ogre",&"shaman",
	 &"spore_tower",&"warcamp",&"dark_shrine",&"acid",&"venom",&"raise",&"curse",&"drain",&"fury",&"burning"]
