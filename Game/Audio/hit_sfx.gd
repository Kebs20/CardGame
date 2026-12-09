extends Node

# Impact SFX router. Gameplay code keeps its original take_damage() signatures.
# A damage source may arm the next impact category immediately before damage;
# the existing play_hit() call consumes it and resets to generic.

const IMPACT_GENERIC: StringName = &"generic"
const IMPACT_MELEE: StringName = &"melee"
const IMPACT_BOW: StringName = &"bow"
const IMPACT_SPELL: StringName = &"spell"

const GENERIC_HIT: AudioStream = preload("res://Game/Sounds/hit.wav")
const SWORD_HITS = [
	preload("res://Game/Sounds/Fantasy/sword_hit_1.wav"),
	preload("res://Game/Sounds/Fantasy/sword_hit_2.wav"),
	preload("res://Game/Sounds/Fantasy/sword_hit_3.wav"),
]
const BOW_HITS = [
	preload("res://Game/Sounds/Fantasy/bow_hit_1.wav"),
]
const SPELL_HITS = [
	preload("res://Game/Sounds/Fantasy/spell_hit_1.wav"),
]

const MELEE_UNIT_IDS: Array[StringName] = [
	&"goblin", &"raider", &"scout", &"bomber", &"berserker",
	&"skeleton", &"revenant", &"lancer", &"sentinel",
]
const BOW_UNIT_IDS: Array[StringName] = [
	&"archer", &"keeper",
]

const VOICE_COUNT: int = 12
const GENERIC_VOLUME_DB: float = -6.0
const MELEE_VOLUME_DB: float = -5.0
const BOW_VOLUME_DB: float = -5.5
const SPELL_VOLUME_DB: float = -6.5

var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _armed_kind: StringName = IMPACT_GENERIC


func _ready() -> void:
	for i in range(VOICE_COUNT):
		var player := AudioStreamPlayer.new()
		player.name = "ImpactVoice%d" % (i + 1)
		add_child(player)
		_voices.append(player)


func impact_kind_for_card(data) -> StringName:
	if data == null:
		return IMPACT_GENERIC
	if data.attack_sound in [&"magic", &"fire", &"bomb"]:
		return IMPACT_SPELL
	var card_id: StringName = data.card_id
	if card_id in BOW_UNIT_IDS:
		return IMPACT_BOW
	if card_id in MELEE_UNIT_IDS:
		return IMPACT_MELEE
	return IMPACT_GENERIC


func arm_next(kind: StringName) -> void:
	_armed_kind = kind


func play_hit() -> void:
	var kind: StringName = _armed_kind
	_armed_kind = IMPACT_GENERIC
	var event: StringName = {IMPACT_MELEE:&"metal_impact",IMPACT_BOW:&"arrow_impact",IMPACT_SPELL:&"spell_impact"}.get(kind,&"impact")
	BoardAudio.play(event)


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


func _play(stream: AudioStream, volume_db: float, pitch_jitter: float) -> void:
	if stream == null:
		return
	var player := _voice()
	if player == null:
		return
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


func _play_random(streams: Array, volume_db: float, pitch_jitter: float) -> void:
	if streams.is_empty():
		return
	_play(streams.pick_random(), volume_db, pitch_jitter)
