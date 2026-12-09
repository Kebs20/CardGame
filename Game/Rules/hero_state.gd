class_name HeroState
extends RefCounted

signal changed
var max_health: int = 20
var health: int = 20:
	set(value):
		health = clampi(value, 0, max_health)
		changed.emit()

func take_damage(amount: int) -> void:
	var applied: int = maxi(0, amount)
	if applied <= 0:
		return
	HitSfx.play_hit()
	health -= applied

func heal(amount: int) -> void:
	if amount>0 and health<max_health:BoardAudio.play(&"heal")
	health += maxi(0, amount)

func is_alive() -> bool:
	return health > 0
