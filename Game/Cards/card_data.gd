class_name CardData
extends Resource

@export var attack_dice_count: int = 0
@export var attack_dice_sides: int = 0
@export var attack_dice_bonus: int = 0
@export var defense_dice_count: int = 1
@export var defense_dice_sides: int = 2


enum CardType {
	CREATURE,
	STRUCTURE,
	SPELL,
	ENVIRONMENT
}


enum StructureEffect {
	NONE,
	ENERGY_ON_ROUND_START,
	DAMAGE_ENEMY_AFTER_COMBAT
}


# Regola di condivisione della lane, stile Team-Up di PvZ Heroes.
# NORMAL  = creatura normale.
# SUPPORT = può condividere la lane con un'altra creatura alleata.
#
# IMPORTANTE:
# manteniamo NORMAL = 0 e SUPPORT = 1, quindi i vecchi .tres che
# avevano SINGLE_FRONT = 0 / SUPPORT_FRONT_BACK = 1 continuano a
# leggere correttamente il valore senza dover essere ricreati.
enum PlacementRule {
	NORMAL,
	SUPPORT
}


enum CombatType {
	MELEE,
	RANGED_RANDOM
}


@export var card_name: String = ""
@export_multiline var description: String = ""

@export var card_type: CardType = CardType.CREATURE

@export_range(0, 99, 1) var attack: int = 0
@export_range(1, 99, 1) var health: int = 1
@export_range(0, 99, 1) var cost: int = 0

@export var artwork: Texture2D
@export var summon_scene: PackedScene

# Texture 2D mostrata fisicamente sul tavolo per le Structure.
# Se vuota, viene usato artwork.
@export var board_texture: Texture2D

@export var structure_effect: StructureEffect = StructureEffect.NONE
@export_range(0, 99, 1) var effect_value: int = 0


# ============================================================
# CREATURE PLACEMENT / COMBAT
# ============================================================

# NORMAL:
#   In una lane vuota viene sempre messa nello slot BACK.
#   Può condividere una lane solo se l'altra creatura ha SUPPORT.
#
# SUPPORT:
#   Può condividere una lane con un'altra creatura.
#   Quando viene aggiunta dietro una creatura normale già presente,
#   la creatura normale viene spostata automaticamente in FRONT e
#   il SUPPORT resta in BACK.
@export var placement_rule: PlacementRule = PlacementRule.NORMAL


# MELEE:
#   Combatte normalmente contro il nemico davanti.
#
# RANGED_RANDOM:
#   Lane vuota -> Hero; solo/FRONT -> bersaglio di lane; BACK con alleato -> random.
#   I bersagli validi sono creature e Structure vive, mai alleati.
@export var combat_type: CombatType = CombatType.MELEE


# Se true e nella stessa lane non c'è alcun nemico, questa unità
# preferisce colpire direttamente l'Hero.
@export var hero_priority_if_lane_empty: bool = false

# Higher values act first. Ties: lane order, alternating first side, FRONT/BACK.
@export var attack_priority: int = 0
@export var attack_sound: StringName = &""
@export var projectile_texture: Texture2D

enum Faction { MONSTER, HUMAN }
@export var card_id: StringName = &""
@export var faction: Faction = Faction.MONSTER
# Internal palette seed for older card variants, never a deck restriction.
var legacy_theme: int = 0
@export var family: StringName = &""
@export var keywords: Array[StringName] = []
@export var effects: Array[Resource] = []
@export var charge_threshold: int = 0
@export var fusion_required_ooze: int = 2
@export var fusion_max_stage: int = 2
@export var aura_attack: int = 0
@export var aura_health: int = 0
@export var aura_adjacent: bool = false
@export var theme_color: Color = Color(0.35, 0.55, 0.45)

func has_keyword(keyword: StringName) -> bool:
	return keyword in keywords or (keyword == &"Support" and placement_rule == PlacementRule.SUPPORT)

# Explicit movement traits; no ordinary ground troop is silently water-capable.
func can_enter_water() -> bool:
	return has_keyword(&"Flying") or has_keyword(&"Amphibious") or has_keyword(&"Boat")
