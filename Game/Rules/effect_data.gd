class_name EffectData
extends Resource

enum Trigger { PLAY, ROUND_START, ROUND_END, ATTACK, DEATH, CHARGE }
enum Kind { DAMAGE, HEAL, BUFF, POISON, ENERGY, DRAW, CREATE_CARD, REVIVE }
enum Target { SELF, ALLY_FRONT, ENEMY_FRONT, ALLY_LANE, ENEMY_LANE, ALLY_ADJACENT, ENEMY_ADJACENT, ALL_ALLIES, ALL_ENEMIES, OWN_HERO, ENEMY_HERO, ENEMY_STRUCTURE }

@export var trigger: Trigger = Trigger.PLAY
@export var kind: Kind = Kind.DAMAGE
@export var target: Target = Target.ENEMY_FRONT
@export var amount: int = 1
@export var health_amount: int = 0
# Zero = permanent. Timed buffs expire after this many end-of-round steps.
@export var duration: int = 0
@export var card_key: StringName = &""
