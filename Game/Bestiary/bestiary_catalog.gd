extends RefCounted
const E = preload("res://Game/Rules/effect_data.gd")
const HUMAN_KEYS: Array[StringName] = [&"puffer_sapper",&"horn_guardian",&"quill_duelist",&"bamboo_master",&"redcap_smith",&"amber_slinger",&"moss_tortoise",&"hive_sentinel",&"oak_bear"]
static func add(catalog) -> void:
	var night_bat: CardData = catalog._variant(&"night_bat",&"goblin","Pipistrello Notturno",3,2,2,1,"Volante. Attacco rapido nel tuo combattimento.")
	night_bat.summon_scene = load("res://Game/Bestiary/Units/night_bat/unit.tscn")
	night_bat.attack_priority = 50
	night_bat.attack_sound = &"wing"
	night_bat.keywords.assign([&"Flying",&"Quick Strike"])
	var marsh_spearman: CardData = catalog._variant(&"marsh_spearman",&"goblin","Lanciere Palustre",3,2,2,2,"Anfibio: combatte anche nella lane acquatica.")
	marsh_spearman.summon_scene = load("res://Game/Bestiary/Units/marsh_spearman/unit.tscn")
	marsh_spearman.attack_priority = 0
	marsh_spearman.attack_sound = &"spear"
	marsh_spearman.keywords.assign([&"Amphibious"])
	var bone_hexer: CardData = catalog._variant(&"bone_hexer",&"goblin","Stregone d’Ossa",3,4,2,3,"Supporto. Quando attacca: il primo nemico della lane perde 1 ATK per il round.")
	bone_hexer.summon_scene = load("res://Game/Bestiary/Units/bone_hexer/unit.tscn")
	bone_hexer.attack_priority = 0
	bone_hexer.attack_sound = &"magic"
	bone_hexer.placement_rule = CardData.PlacementRule.SUPPORT
	bone_hexer.combat_type = CardData.CombatType.RANGED_RANDOM
	bone_hexer.keywords.assign([&"Support"])
	bone_hexer.effects.assign([catalog.effect(E.Kind.BUFF,E.Target.ENEMY_FRONT,-1,E.Trigger.ATTACK,1)])
	bone_hexer.projectile_texture = load("res://Game/Bestiary/Units/bone_hexer/projectile.png")
	var ember_imp: CardData = catalog._variant(&"ember_imp",&"goblin","Folletto delle Braci",3,3,2,2,"Supporto. Quando entra: 1 danno al primo nemico della lane.")
	ember_imp.summon_scene = load("res://Game/Bestiary/Units/ember_imp/unit.tscn")
	ember_imp.attack_priority = 0
	ember_imp.attack_sound = &"fire"
	ember_imp.placement_rule = CardData.PlacementRule.SUPPORT
	ember_imp.combat_type = CardData.CombatType.RANGED_RANDOM
	ember_imp.keywords.assign([&"Support"])
	ember_imp.effects.assign([catalog.effect(E.Kind.DAMAGE,E.Target.ENEMY_FRONT,1,E.Trigger.PLAY,0)])
	ember_imp.projectile_texture = load("res://Game/Bestiary/Units/ember_imp/projectile.png")
	var reef_brute: CardData = catalog._variant(&"reef_brute",&"goblin","Bruto della Scogliera",3,3,3,4,"Anfibio. Attacca dopo le truppe normali.")
	reef_brute.summon_scene = load("res://Game/Bestiary/Units/reef_brute/unit.tscn")
	reef_brute.attack_priority = -100
	reef_brute.attack_sound = &"club"
	reef_brute.keywords.assign([&"Amphibious"])
	var tide_hunter: CardData = catalog._variant(&"tide_hunter",&"goblin","Cacciatore di Marea",3,3,2,2,"Anfibio e Supporto. Da BACK protetto colpisce un nemico casuale.")
	tide_hunter.summon_scene = load("res://Game/Bestiary/Units/tide_hunter/unit.tscn")
	tide_hunter.attack_priority = 0
	tide_hunter.attack_sound = &"spear"
	tide_hunter.placement_rule = CardData.PlacementRule.SUPPORT
	tide_hunter.combat_type = CardData.CombatType.RANGED_RANDOM
	tide_hunter.keywords.assign([&"Amphibious",&"Support"])
	tide_hunter.projectile_texture = load("res://Game/Bestiary/Units/tide_hunter/projectile.png")
	var puffer_sapper: CardData = catalog._variant(&"puffer_sapper",&"goblin","Guastatore Palla",3,4,2,3,"Anfibio e Supporto. Alla morte: 1 danno ai nemici della lane.")
	puffer_sapper.summon_scene = load("res://Game/Bestiary/Units/puffer_sapper/unit.tscn")
	puffer_sapper.attack_priority = 0
	puffer_sapper.attack_sound = &"bomb"
	puffer_sapper.placement_rule = CardData.PlacementRule.SUPPORT
	puffer_sapper.combat_type = CardData.CombatType.RANGED_RANDOM
	puffer_sapper.keywords.assign([&"Amphibious",&"Support"])
	puffer_sapper.effects.assign([catalog.effect(E.Kind.DAMAGE,E.Target.ENEMY_LANE,1,E.Trigger.DEATH,0)])
	puffer_sapper.projectile_texture = load("res://Game/Bestiary/Units/puffer_sapper/projectile.png")
	var horn_guardian: CardData = catalog._variant(&"horn_guardian",&"goblin","Guardiano Cornuto",3,6,5,6,"Lento. Quando attacca: 1 danno extra alla struttura nemica della lane.")
	horn_guardian.summon_scene = load("res://Game/Bestiary/Units/horn_guardian/unit.tscn")
	horn_guardian.attack_priority = -100
	horn_guardian.attack_sound = &"hammer"
	horn_guardian.effects.assign([catalog.effect(E.Kind.DAMAGE,E.Target.ENEMY_STRUCTURE,1,E.Trigger.ATTACK,0)])
	var quill_duelist: CardData = catalog._variant(&"quill_duelist",&"goblin","Duellante Spinoso",3,1,1,2,"Attacco rapido: agisce prima delle truppe normali nel tuo combattimento.")
	quill_duelist.summon_scene = load("res://Game/Bestiary/Units/quill_duelist/unit.tscn")
	quill_duelist.combat_type = CardData.CombatType.RANGED_RANDOM
	quill_duelist.projectile_texture = load("res://Game/Bestiary/Units/quill_duelist/projectile.png")
	quill_duelist.attack_priority = 50
	quill_duelist.attack_sound = &"sword"
	quill_duelist.keywords.assign([&"Quick Strike"])
	var bamboo_master: CardData = catalog._variant(&"bamboo_master",&"goblin","Maestro del Bambu",3,3,2,3,"Inizio round: recupera 1 HP, senza superare la vita massima.")
	bamboo_master.summon_scene = load("res://Game/Bestiary/Units/bamboo_master/unit.tscn")
	bamboo_master.attack_priority = 0
	bamboo_master.attack_sound = &"staff"
	bamboo_master.effects.assign([catalog.effect(E.Kind.HEAL,E.Target.SELF,1,E.Trigger.ROUND_START,0)])
	var redcap_smith: CardData = catalog._variant(&"redcap_smith",&"goblin","Fabbro Cremisi",3,2,1,2,"Quando entra: la prima creatura alleata della lane ottiene +1 ATK.")
	redcap_smith.summon_scene = load("res://Game/Bestiary/Units/redcap_smith/unit.tscn")
	redcap_smith.attack_priority = 0
	redcap_smith.attack_sound = &"hammer"
	redcap_smith.effects.assign([catalog.effect(E.Kind.BUFF,E.Target.ALLY_FRONT,1,E.Trigger.PLAY,0)])
	var amber_slinger: CardData = catalog._variant(&"amber_slinger",&"goblin","Fromboliere Ambra",3,3,3,1,"Supporto fragile. Da BACK protetto colpisce un nemico casuale.")
	amber_slinger.summon_scene = load("res://Game/Bestiary/Units/amber_slinger/unit.tscn")
	amber_slinger.attack_priority = 0
	amber_slinger.attack_sound = &"sling"
	amber_slinger.placement_rule = CardData.PlacementRule.SUPPORT
	amber_slinger.combat_type = CardData.CombatType.RANGED_RANDOM
	amber_slinger.keywords.assign([&"Support"])
	amber_slinger.projectile_texture = load("res://Game/Bestiary/Units/amber_slinger/projectile.png")
	var moss_tortoise: CardData = catalog._variant(&"moss_tortoise",&"goblin","Testuggine Muschiosa",3,3,1,6,"Anfibio. Grande resistenza; attacca dopo le truppe normali.")
	moss_tortoise.summon_scene = load("res://Game/Bestiary/Units/moss_tortoise/unit.tscn")
	moss_tortoise.attack_priority = -100
	moss_tortoise.attack_sound = &"shell"
	moss_tortoise.keywords.assign([&"Amphibious"])
	var widow: CardData = catalog._variant(&"widow",&"goblin","Vedova Viola",3,3,1,3,"Quando attacca: avvelena il primo nemico della lane, 1 danno per 2 fine round.")
	widow.summon_scene = load("res://Game/Bestiary/Units/widow/unit.tscn")
	widow.attack_priority = 0
	widow.attack_sound = &"bite"
	widow.effects.assign([catalog.effect(E.Kind.POISON,E.Target.ENEMY_FRONT,1,E.Trigger.ATTACK,2)])
	var hive_sentinel: CardData = catalog._variant(&"hive_sentinel",&"goblin","Sentinella dell’Alveare",3,3,2,3,"Volante: può combattere anche sopra l’acqua.")
	hive_sentinel.summon_scene = load("res://Game/Bestiary/Units/hive_sentinel/unit.tscn")
	hive_sentinel.attack_priority = 0
	hive_sentinel.attack_sound = &"wing"
	hive_sentinel.keywords.assign([&"Flying"])
	var frill_trickster: CardData = catalog._variant(&"frill_trickster",&"goblin","Ingannatore Crestato",3,3,2,3,"Quando entra: il primo nemico della lane perde 2 ATK per il round.")
	frill_trickster.summon_scene = load("res://Game/Bestiary/Units/frill_trickster/unit.tscn")
	frill_trickster.attack_priority = 0
	frill_trickster.attack_sound = &"hiss"
	frill_trickster.effects.assign([catalog.effect(E.Kind.BUFF,E.Target.ENEMY_FRONT,-2,E.Trigger.PLAY,1)])
	var sand_viper: CardData = catalog._variant(&"sand_viper",&"goblin","Vipera delle Dune",3,2,2,1,"Quando attacca: avvelena il primo nemico della lane, 1 danno a fine round.")
	sand_viper.summon_scene = load("res://Game/Bestiary/Units/sand_viper/unit.tscn")
	sand_viper.attack_priority = 0
	sand_viper.attack_sound = &"bite"
	sand_viper.effects.assign([catalog.effect(E.Kind.POISON,E.Target.ENEMY_FRONT,1,E.Trigger.ATTACK,1)])
	var oak_bear: CardData = catalog._variant(&"oak_bear",&"goblin","Orso della Quercia",3,5,4,6,"Difensore terrestre resistente. Nessun effetto aggiuntivo.")
	oak_bear.summon_scene = load("res://Game/Bestiary/Units/oak_bear/unit.tscn")
	oak_bear.attack_priority = 0
	oak_bear.attack_sound = &"claw"
	var club_ogre: CardData = catalog._variant(&"club_ogre",&"goblin","Ogre Spaccapietra",3,6,6,7,"Attacca dopo le truppe normali. Alto costo, colpo pesante.")
	club_ogre.summon_scene = load("res://Game/Bestiary/Units/club_ogre/unit.tscn")
	club_ogre.attack_priority = -100
	club_ogre.attack_sound = &"club"
