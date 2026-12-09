class_name Unit3D
extends Node3D

var dice_damage: int = -1
var visual_contact := Vector3.ZERO

const DEATH_DUST_SCENE = preload("res://Game/Effects/death_dust_3d.tscn")

signal attack_impact(damage: int)
signal died

@export var attack_hit_frame: int = 0
@export var requires_stance: bool = false

@export_group("Shared Hurt FX")
@export_range(1, 6, 1) var hurt_ticks: int = 1
@export_range(0.01, 0.3, 0.01) var hurt_flash_duration: float = 0.09
@export_range(0.01, 0.3, 0.01) var hurt_recover_duration: float = 0.15
@export_range(0.1, 1.0, 0.05) var hurt_opacity: float = 0.85
@export_range(1.0, 8.0, 0.25) var hurt_brightness: float = 1.7
var hurt_tween: Tween
var hurt_base_modulate: Color = Color.WHITE
var hurt_active: bool = false
var hurt_base_scale: Vector3 = Vector3.ONE

# Board sprites come from sheets with very different frame sizes.
# IMPORTANT: scaling is based on the CHARACTER BODY only. Weapons, bows,
# spears, hats/plumes and transparent padding must NOT be included in
# body_reference_height_px. This keeps the characters themselves at a
# coherent size even when their equipment sticks far outside the body.
@export_group("Visual Body Scale")
@export var body_target_height: float = 0.90
@export var body_reference_height_px: float = 0.0
@export var hover_height: float = 0.0

@export_group("Shared Death FX")
# Multiplier applied to the BODY height. The weapon/frame size is ignored.
@export_range(0.25, 3.0, 0.05) var death_effect_scale: float = 1.15

@export_group("Spawn Animation")
@export_range(0.05, 0.6, 0.01) var spawn_pop_duration: float = 0.22
@export_range(0.05, 0.6, 0.01) var spawn_settle_duration: float = 0.14
@export_range(0.0, 0.6, 0.01) var spawn_lift: float = 0.22
@export_range(0.05, 1.0, 0.05) var spawn_start_scale: float = 0.30
@export_range(1.0, 1.5, 0.01) var spawn_overshoot_scale: float = 1.18

var spawn_tween: Tween
var in_stance: bool = false
var stance_round: int = -1
var combat_round: int = -1
var last_attack_round: int = -1

var card_data = null
var controller = null
var board_lane: int = -1
var source_cards: Array = []
var charge: int = 0
var ooze: int = 0
var fusion_stage: int = 1
var poison: Array[Dictionary] = []
var modifiers: Array[Dictionary] = []
var aura_attack_bonus: int = 0
var aura_health_bonus: int = 0
var round_attack_bonus: int = 0
var unit_name: String = ""
var attack: int = 0
var max_health: int = 1
var health: int = 1
var team: int = 0

var dead: bool = false
var attacking: bool = false
var taking_hit: bool = false

var attack_target = null
var attack_hit_done: bool = false
var current_real_hit_frame: int = 0

# Set by the player timing minigame immediately before this unit attacks.
# It affects only this one base attack and is reset as soon as impact resolves.
var defense_reduction: int = 0
var attack_timing_multiplier: float = 1.0
var attack_timing_grade: String = "NORMAL"

@onready var sprite: AnimatedSprite3D = $Sprite
@onready var stats_label: Label3D = $StatsLabel
@onready var base_sprite_offset: Vector2 = sprite.offset


func _normalize_board_visual_size() -> void:
	if sprite == null:
		return

	if body_reference_height_px <= 0.0:
		return

	# Only the body reference is normalized. A long spear/bow therefore does
	# not make the owner smaller.
	sprite.pixel_size = body_target_height / body_reference_height_px


func set_lane_facing(flip: bool) -> void:
	sprite.flip_h = flip
	sprite.offset = base_sprite_offset
	if flip:
		sprite.offset.x = -base_sprite_offset.x

func _ready() -> void:
	_normalize_board_visual_size()
	base_sprite_offset.y = preload("res://Game/Units/sprite_grounding.gd").idle_offset(sprite.sprite_frames)
	sprite.offset = base_sprite_offset
	sprite.position.y = 0.015 + hover_height
	stats_label.font = PixelUI.FONT
	stats_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stats_label.no_depth_test = true
	stats_label.render_priority = 30
	stats_label.font_size = 48
	stats_label.pixel_size = 0.005
	stats_label.hide() # Readable, fixed-size badges are projected by the UI.
	sprite.frame_changed.connect(_on_sprite_frame_changed)
	sprite.animation_finished.connect(_on_sprite_animation_finished)

	if sprite.sprite_frames.has_animation("attack"):
		sprite.sprite_frames.set_animation_loop("attack", false)

	if sprite.sprite_frames.has_animation("hit"):
		sprite.sprite_frames.set_animation_loop("hit", false)

	if requires_stance and sprite.sprite_frames.has_animation("stance"):
		sprite.sprite_frames.set_animation_loop("stance", false)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or is_zero_approx(global_basis.determinant()):
		return
	# Same screen-facing baseline for every unit, without perspective drift.
	var camera_up := global_basis.orthonormalized().inverse() * camera.global_basis.y
	_update_ground_contact(camera)
	stats_label.position = camera_up * (body_target_height + hover_height + 0.32)

func _update_ground_contact(camera: Camera3D) -> void:
	var grounding=preload("res://Game/Units/sprite_grounding.gd")
	var frame:=sprite.frame if sprite.animation==&"idle" else 0
	var foot:Vector2=grounding.frame_contact(sprite.sprite_frames,&"idle",frame)
	sprite.offset.y=foot.y if sprite.animation==&"idle" else base_sprite_offset.y
	var x:float=(sprite.offset.x+(-foot.x if sprite.flip_h else foot.x))*sprite.pixel_size
	visual_contact=global_position+camera.global_basis.x*x
	if is_instance_valid(controller) and is_instance_valid(controller.table_map):
		var surface:float=controller.table_map.surface_y(visual_contact)
		sprite.position.y=(surface+.012-global_position.y)/maxf(.001,global_basis.y.length())+hover_height
		visual_contact.y=surface+.009
	else:
		visual_contact.y=global_position.y

func set_team(value: int) -> void:
	team = value

func setup(data) -> void:
	card_data = data
	source_cards = [data]
	unit_name = data.card_name
	attack = data.attack
	max_health = data.health
	health = max_health
	update_stats()
	if requires_stance:
		in_stance = true
		update_stats()
	play_idle()

func begin_combat_round(round_id: int) -> void:
	if dead or combat_round == round_id:
		return
	combat_round = round_id
	if requires_stance and stance_round < 0:
		stance_round = round_id
		in_stance = true
		play_idle()
	update_stats()

func can_attack_this_round() -> bool:
	if dead or last_attack_round == combat_round:
		return false
	if not requires_stance:
		return true
	return stance_round >= 0 and combat_round > stance_round and last_attack_round != combat_round

func play_idle() -> void:
	if dead:
		return
	if in_stance and sprite.sprite_frames.has_animation("stance"):
		if sprite.animation != "stance":
			sprite.play("stance")
		return
	if sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")

func update_stats() -> void:
	stats_label.text = "A %s | %d HP\nD %s" % [DiceRules.attack_text(card_data,attack),health,DiceRules.defense_text(card_data)]
	stats_label.font_size = 32
	if card_data != null and card_data.has_keyword(&"Charge"):
		stats_label.text += "\nCharge %d/%d" % [charge, card_data.charge_threshold]
	if card_data != null and card_data.has_keyword(&"Fusion"):
		stats_label.text += " | Ooze %d" % ooze
	if not poison.is_empty():
		stats_label.text += "\nPOISON"
	if requires_stance and in_stance:
		stats_label.text += "\nREADY" if can_attack_this_round() else "\nSTANCE"

func set_attack_timing(multiplier: float, grade: String = "NORMAL") -> void:
	attack_timing_multiplier = clampf(multiplier, 0.1, 4.0)
	attack_timing_grade = grade


func play_attack_animation(target = null) -> void:
	if is_healer() and attack<=0:return
	if dead or attacking or not can_attack_this_round():
		return

	var hit_deadline: int = Time.get_ticks_msec() + 1500
	while taking_hit and not dead and Time.get_ticks_msec() < hit_deadline:
		await get_tree().process_frame
	if taking_hit and not dead:
		push_warning("Hit-state timeout on %s; clearing stale hit state." % unit_name)
		taking_hit = false

	if dead:
		return

	attacking = true
	attack_target = target
	attack_hit_done = false
	last_attack_round = combat_round
	if requires_stance:
		last_attack_round = combat_round
		stance_round = -1
		in_stance = false
		update_stats()

	if (
		not sprite.sprite_frames.has_animation("attack")
		or sprite.sprite_frames.get_frame_count("attack") <= 0
	):
		_apply_attack_damage()
		attacking = false
		attack_target = null
		return

	var frame_count: int = sprite.sprite_frames.get_frame_count("attack")
	current_real_hit_frame = clamp(attack_hit_frame, 0, frame_count - 1)

	sprite.stop()
	sprite.play("attack")
	_on_sprite_frame_changed()

	# Safety only: an animation must never be able to hold COMBAT forever.
	var attack_fps: float = maxf(1.0, sprite.sprite_frames.get_animation_speed("attack"))
	var attack_timeout: float = maxf(0.75, (float(frame_count) / attack_fps) + 0.75)
	var attack_deadline: int = Time.get_ticks_msec() + int(minf(attack_timeout, 3.0) * 1000.0)
	while attacking and not dead and Time.get_ticks_msec() < attack_deadline:
		await get_tree().process_frame

	if attacking and not dead:
		push_warning("Attack animation timeout on %s; forcing combat to continue." % unit_name)
		if not attack_hit_done:
			_apply_attack_damage()
		attacking = false
		attack_target = null
		attack_hit_done = false
		play_idle()

func _on_sprite_frame_changed() -> void:
	if dead or not attacking:
		return
	if sprite.animation != "attack":
		return
	if attack_hit_done:
		return
	if sprite.frame >= current_real_hit_frame:
		_apply_attack_damage()

func _apply_attack_damage() -> void:
	if attack_hit_done:
		return

	attack_hit_done = true
	# The controller rolls once before animation. A zero is a valid full block.
	var final_damage: int = maxi(0,dice_damage)
	dice_damage = -1
	defense_reduction = 0
	attack_timing_multiplier = 1.0
	attack_timing_grade = "NORMAL"

	# Audio is fire-and-forget and never awaited by combat.
	GameSfx.call_deferred("play_unit_attack", card_data)
	attack_impact.emit(final_damage)
	if controller != null and is_instance_valid(controller):
		controller.rules.trigger(card_data, EffectData.Trigger.ATTACK, team, board_lane, self)

	if attack_target == null:
		return

	if not is_instance_valid(attack_target):
		return

	if attack_target.get("dead") == true:
		return

	if final_damage>0 and attack_target.has_method("take_damage"):
		HitSfx.arm_next(HitSfx.impact_kind_for_card(card_data))
		attack_target.take_damage(final_damage)

func take_damage(amount: int) -> void:
	if dead or amount <= 0:
		return

	HitSfx.play_hit()
	var puff = preload("res://Game/Expansion/pixel_effect.gd").spawn(get_parent(),"impact",position+Vector3(0,.40,0))
	puff.pixel_size=.004
	puff.sprite_frames.set_animation_speed(&"default",22.0)
	if is_instance_valid(controller):controller.apply_siege_pressure(self)
	health -= amount
	health = max(health, 0)
	update_stats()

	if health <= 0:
		die()
		return
	if card_data != null and card_data.has_keyword(&"Fusion"):
		ooze += 1
		update_stats()

	play_hit_animation()

func play_hit_animation() -> void:
	if dead:
		return
	# Shared feedback for EVERY creature, including attacking and Stance units.
	# Leave animation, frame, timing, material and gameplay state untouched.
	if not hurt_active:
		hurt_base_modulate = sprite.modulate
		hurt_base_scale = sprite.scale
	if hurt_tween != null and hurt_tween.is_valid():
		hurt_tween.kill()
	hurt_active = true
	sprite.scale = hurt_base_scale * Vector3(1.04, 0.94, 1.0)
	sprite.modulate = Color(hurt_brightness, hurt_brightness,
		hurt_brightness, hurt_base_modulate.a * hurt_opacity)
	hurt_tween = create_tween()
	var flash_color: Color = sprite.modulate
	for tick in range(hurt_ticks):
		if tick > 0:
			hurt_tween.tween_property(sprite, "modulate", flash_color, 0.0)
		hurt_tween.tween_interval(hurt_flash_duration)
		hurt_tween.tween_property(sprite, "modulate", hurt_base_modulate,
			hurt_recover_duration)
	hurt_tween.parallel().tween_property(sprite, "scale", hurt_base_scale,
		hurt_recover_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	hurt_tween.tween_callback(_finish_hurt_flash)


func _finish_hurt_flash() -> void:
	sprite.scale = hurt_base_scale
	sprite.modulate = hurt_base_modulate
	hurt_active = false
	hurt_tween = null

func die() -> void:
	if not dead:BoardAudio.play(&"death")
	if dead:
		return

	dead = true
	if hurt_tween != null and hurt_tween.is_valid():
		hurt_tween.kill()
	if spawn_tween != null and spawn_tween.is_valid():
		spawn_tween.kill()
	hurt_active = false
	in_stance = false
	attacking = false
	taking_hit = false
	attack_target = null
	stats_label.visible = false

	# Every creature uses the same Tiny Swords dust death effect. The
	# original character disappears immediately, so individual death sheets
	# are no longer needed.
	_spawn_shared_death_effect()
	sprite.visible = false
	died.emit()
	queue_free()


func _spawn_shared_death_effect() -> void:
	if DEATH_DUST_SCENE == null:
		return

	var effect = DEATH_DUST_SCENE.instantiate()
	var host: Node = get_tree().current_scene

	if host == null:
		host = get_parent()

	if host == null:
		effect.queue_free()
		return

	host.add_child(effect)

	if effect is Node3D:
		(effect as Node3D).global_position = global_position

	if effect.has_method("configure"):
		var visual_world_offset: Vector2 = sprite.offset * sprite.pixel_size
		effect.configure(
			body_target_height * death_effect_scale,
			visual_world_offset,
			sprite.render_priority + 2
		)


func _on_sprite_animation_finished() -> void:
	match sprite.animation:
		"attack":
			if not attacking or dead:
				return
			if not attack_hit_done:
				_apply_attack_damage()

			attacking = false
			attack_target = null
			attack_hit_done = false

			if not dead:
				play_idle()

		"hit":
			taking_hit = false
			if not dead:
				play_idle()


func wait_until_ready(max_wait: float = 2.5) -> void:
	var deadline: int = Time.get_ticks_msec() + int(clampf(max_wait, 0.0, 2.5) * 1000.0)
	while (
		is_instance_valid(self)
		and not dead
		and (attacking or taking_hit)
		and Time.get_ticks_msec() < deadline
	):
		await get_tree().process_frame
	if Time.get_ticks_msec() >= deadline and not dead:
		push_warning("Unit ready timeout on %s; clearing stale combat flags." % unit_name)
		attacking = false
		taking_hit = false
		attack_target = null
		play_idle()

func play_spawn_animation() -> void:
	if dead:
		return

	if spawn_tween != null and spawn_tween.is_valid():
		spawn_tween.kill()

	# Capture the lane formation's final position so the summon effect is purely
	# visual and can never alter gameplay placement.
	var final_position: Vector3 = position
	var base_modulate: Color = sprite.modulate if is_instance_valid(sprite) else Color.WHITE

	position = final_position + Vector3(0.0, -spawn_lift, 0.0)
	scale = Vector3.ONE * spawn_start_scale

	if is_instance_valid(sprite):
		# Short bright apparition, then settle back to the unit's real colours.
		sprite.modulate = Color(
			base_modulate.r * 1.55,
			base_modulate.g * 1.55,
			base_modulate.b * 1.55,
			maxf(0.25, base_modulate.a * 0.45)
		)

	spawn_tween = create_tween().set_parallel(true)
	spawn_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	spawn_tween.tween_property(
		self,
		"position",
		final_position + Vector3(0.0, spawn_lift * 0.18, 0.0),
		spawn_pop_duration
	)
	spawn_tween.tween_property(
		self,
		"scale",
		Vector3.ONE * spawn_overshoot_scale,
		spawn_pop_duration
	)
	if is_instance_valid(sprite):
		spawn_tween.tween_property(
			sprite,
			"modulate",
			base_modulate,
			spawn_pop_duration
		)

	spawn_tween.chain().set_parallel(true)
	spawn_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	spawn_tween.tween_property(
		self,
		"position",
		final_position,
		spawn_settle_duration
	)
	spawn_tween.tween_property(
		self,
		"scale",
		Vector3.ONE,
		spawn_settle_duration
	)
	spawn_tween.chain().tween_callback(func():
		if is_instance_valid(self) and not dead:
			position = final_position
			scale = Vector3.ONE
			if is_instance_valid(sprite):
				sprite.modulate = base_modulate
	)


func heal(amount: int) -> void:
	if not dead:
		if amount>0 and health<max_health:
			BoardAudio.play(&"heal")
			preload("res://Game/Expansion/pixel_effect.gd").spawn(self,"heal",Vector3(0,.45,0))
			var gain := Label3D.new()
			gain.text = "+%d HP" % mini(amount,max_health-health)
			gain.font = PixelUI.FONT
			gain.font_size = 48
			gain.pixel_size = .005
			gain.modulate = Color("baf784")
			gain.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			gain.no_depth_test = true
			add_child(gain)
			var view := get_viewport().get_camera_3d()
			gain.position = view.global_basis.y*.95+view.global_basis.x*.5 if view else Vector3(0,.95,0)
			var gain_tween := create_tween()
			gain_tween.tween_interval(.65)
			gain_tween.tween_property(gain,"modulate:a",0.0,.35)
			gain_tween.tween_callback(gain.queue_free)
		health = mini(max_health, health + maxi(amount, 0))
		update_stats()


func add_modifier(atk: int, hp: int, duration: int) -> void:
	# Retain unclamped debuffs so removing one restores the exact original ATK.
	round_attack_bonus += atk
	_recompute_attack()
	# Store the actual attack delta, including saturation at zero.
	modifiers.append({"attack": atk, "health": hp, "duration": duration})
	max_health = maxi(1, max_health + hp)
	health = clampi(health + maxi(0, hp), 1, max_health)
	update_stats()


func set_aura(atk: int, hp: int) -> void:
	var delta: int = hp - aura_health_bonus
	max_health = maxi(1, max_health + delta)
	health = mini(max_health, health + maxi(0, delta))
	aura_attack_bonus = atk
	aura_health_bonus = hp
	_recompute_attack()
	update_stats()


func expire_modifiers() -> void:
	var kept: Array[Dictionary] = []
	for modifier in modifiers:
		if modifier.duration == 0:
			kept.append(modifier)
			continue
		modifier.duration -= 1
		if modifier.duration > 0:
			kept.append(modifier)
		else:
			round_attack_bonus -= int(modifier.attack)
			max_health = maxi(1, max_health - int(modifier.health))
			health = mini(health, max_health)
	modifiers = kept
	_recompute_attack()
	update_stats()


func _recompute_attack() -> void:
	var base: int = card_data.attack if card_data != null else 0
	if fusion_stage > 1:
		base += (fusion_stage - 1) * (card_data.attack + 1)
	attack = maxi(0, base + round_attack_bonus + aura_attack_bonus)

func is_healer() -> bool:
	return card_data != null and card_data.card_id in [&"monk",&"shaman"]

func play_heal_animation() -> void:
	if dead or not can_attack_this_round():return
	last_attack_round = combat_round
	sprite.play(&"attack") # This sheet is Tiny Swords Monk/Heal, not a strike.
	var deadline := Time.get_ticks_msec()+1100
	var applied := false
	while not dead and Time.get_ticks_msec()<deadline:
		if not applied and sprite.frame>=5:
			applied = true
			if is_instance_valid(controller):controller.rules.trigger(card_data,EffectData.Trigger.ATTACK,team,board_lane,self)
		await get_tree().process_frame
	if not dead:
		if not applied and is_instance_valid(controller):controller.rules.trigger(card_data,EffectData.Trigger.ATTACK,team,board_lane,self)
		play_idle()
