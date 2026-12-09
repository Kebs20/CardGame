extends Node

# Central SFX router for gameplay actions. The generic body-impact sound remains
# in HitSfx; this autoload adds the action/cast layer (swing, bow release, spell,
# placement) so hits have context without every damage source sounding identical.

const VOICE_COUNT: int = 16

const SWORD_ATTACKS = [
	preload("res://Game/Sounds/Fantasy/sword_attack_1.ogg"),
	preload("res://Game/Sounds/Fantasy/sword_attack_2.ogg"),
	preload("res://Game/Sounds/Fantasy/sword_attack_3.ogg"),
]

const BOW_ATTACKS = [
	preload("res://Game/Sounds/Fantasy/bow_attack_1.ogg"),
	preload("res://Game/Sounds/Fantasy/bow_attack_2.ogg"),
]

const FIREBALL = [
	preload("res://Game/Sounds/Fantasy/fireball_1.ogg"),
	preload("res://Game/Sounds/Fantasy/fireball_2.ogg"),
	preload("res://Game/Sounds/Fantasy/fireball_3.ogg"),
]

const FIREBUFF = [
	preload("res://Game/Sounds/Fantasy/firebuff_1.ogg"),
	preload("res://Game/Sounds/Fantasy/firebuff_2.ogg"),
]

const FIRESPRAY = [
	preload("res://Game/Sounds/Fantasy/firespray_1.ogg"),
	preload("res://Game/Sounds/Fantasy/firespray_2.ogg"),
]

const SPELL_IMPACTS = [
	preload("res://Game/Sounds/Fantasy/spell_impact_1.ogg"),
	preload("res://Game/Sounds/Fantasy/spell_impact_2.ogg"),
	preload("res://Game/Sounds/Fantasy/spell_impact_3.ogg"),
]

const WATERSPRAY = [
	preload("res://Game/Sounds/Fantasy/waterspray_1.ogg"),
	preload("res://Game/Sounds/Fantasy/waterspray_2.ogg"),
]

const ICE_FREEZE = [
	preload("res://Game/Sounds/Fantasy/ice_freeze_1.ogg"),
	preload("res://Game/Sounds/Fantasy/ice_freeze_2.ogg"),
]

const ICE_THROW = [
	preload("res://Game/Sounds/Fantasy/ice_throw_1.ogg"),
	preload("res://Game/Sounds/Fantasy/ice_throw_2.ogg"),
]

const ICE_WALL = [
	preload("res://Game/Sounds/Fantasy/ice_wall_1.ogg"),
	preload("res://Game/Sounds/Fantasy/ice_wall_2.ogg"),
]

const CREATURE_PLACE: AudioStream = preload("res://Game/Sounds/Fantasy/creature_place.ogg")
const STRUCTURE_PLACE: AudioStream = preload("res://Game/Sounds/Fantasy/structure_place.ogg")

# IDs whose current artwork/animation clearly represents a weapon swing.
const SWORD_UNIT_IDS: Array[StringName] = [
	&"goblin", &"raider", &"scout", &"bomber", &"berserker",
	&"skeleton", &"revenant", &"lancer", &"sentinel",
]

const BOW_UNIT_IDS: Array[StringName] = [
	&"archer", &"keeper",
]

# Mix values are intentionally lower than HitSfx (-5 dB): action sounds sit
# behind the actual impact instead of masking it.
const UNIT_ATTACK_DB: float = -8.0
const BOW_ATTACK_DB: float = -7.0
const SPELL_DB: float = -8.5
const PLACE_DB: float = -12.0

var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0


func _ready() -> void:
	for i in range(VOICE_COUNT):
		var player := AudioStreamPlayer.new()
		player.name = "GameSfxVoice%d" % (i + 1)
		add_child(player)
		_voices.append(player)


func _voice() -> AudioStreamPlayer:
	for player in _voices:
		if not player.playing:
			return player

	if _voices.is_empty():
		return null

	var player := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	player.stop()
	return player


func _play(stream: AudioStream, volume_db: float, pitch_jitter: float = 0.03) -> void:
	if stream == null:
		return

	var player := _voice()
	if player == null:
		return

	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


func _play_random(streams: Array, volume_db: float, pitch_jitter: float = 0.03) -> void:
	if streams.is_empty():
		return
	_play(streams.pick_random(), volume_db, pitch_jitter)


func play_unit_attack(data) -> void:
	if data == null:
		return

	var sound: StringName = data.attack_sound
	var event: StringName = {&"sword":&"blade",&"spear":&"blade",&"hammer":&"heavy",&"club":&"heavy",&"staff":&"staff",&"shell":&"heavy",&"claw":&"bite",&"bite":&"bite",&"sling":&"sling",&"wing":&"wing",&"hiss":&"hiss"}.get(sound,&"")
	if event != &"":BoardAudio.play(event);return
	if sound in [&"fire",&"bomb"]:_play_random(FIREBALL,-14.);return
	if sound==&"magic":_play_random(SPELL_IMPACTS,-14.);return
	if data.card_id in BOW_UNIT_IDS:play_bow_attack()
	elif data.card_id in [&"slime",&"mini_slime",&"mega_slime"]:BoardAudio.play(&"slime")
	elif data.card_id==&"winged_boar":BoardAudio.play(&"wing")
	else:BoardAudio.play(&"blade")


func play_bow_attack() -> void:
	_play_random(BOW_ATTACKS, BOW_ATTACK_DB, 0.02)


func play_card(data, is_fusion: bool = false) -> void:
	if data == null:
		return

	if is_fusion:
		_play_random(SPELL_IMPACTS, SPELL_DB - 1.0, 0.05)
		return

	match data.card_type:
		CardData.CardType.CREATURE:
			BoardAudio.play(&"card_play")
		CardData.CardType.STRUCTURE:
			BoardAudio.play(&"structure")
		CardData.CardType.SPELL, CardData.CardType.ENVIRONMENT:
			_play_spell(data.card_id)


func _play_spell(card_id: StringName) -> void:
	match card_id:
		&"fireball":
			_play_random(FIREBALL, SPELL_DB, 0.02)
		&"fury":
			_play_random(FIREBUFF, SPELL_DB, 0.02)
		&"burning":
			_play_random(FIRESPRAY, SPELL_DB, 0.02)
		&"acid", &"bog", &"growth", &"grove":
			_play_random(WATERSPRAY, SPELL_DB - 1.0, 0.03)
		&"surge":
			_play_random(ICE_FREEZE, SPELL_DB, 0.02)
		&"bolt":
			_play_random(ICE_THROW, SPELL_DB, 0.02)
		&"field":
			_play_random(ICE_WALL, SPELL_DB - 1.0, 0.02)
		&"venom", &"raise", &"curse", &"drain", &"graveyard", &"study":
			_play_random(SPELL_IMPACTS, SPELL_DB, 0.05)
		_:
			_play_random(SPELL_IMPACTS, SPELL_DB - 2.0, 0.05)
