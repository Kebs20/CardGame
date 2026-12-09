extends Node3D

const E=preload("res://Game/Rules/effect_data.gd")
const BURST=preload("res://Game/Effects/spell_burst.gd")
const ROOT="res://Game/Effects/PixelSpells/"
const SPELLS={
	&"acid":"acid", &"venom":"poison", &"raise":"revive",
	&"curse":"wither", &"drain":"absorb", &"fireball":"fire",
	&"fury":"attack", &"growth":"growth", &"surge":"energy",
	&"bolt":"bolt", &"study":"insight",
}
const GLOWS={
	"acid":Color("c2dc57"), "poison":Color("81c755"),
	"wither":Color("b693db"), "absorb":Color("dd94da"),
	"heal":Color("ffb5bd"), "fire":Color("ffac56"),
	"attack":Color("ff957e"), "growth":Color("9ee888"),
	"energy":Color("ffe29a"), "bolt":Color("c8bdff"),
	"insight":Color("b6e8ff"), "revive":Color("b7e779"),
	"defense":Color("a3dbff"),
}
var game
var animations: Dictionary={}
var frames_cache: Dictionary={}
var emitted_count := 0
# One record per recipient, for presentation diagnostics. No gameplay RNG is used.
var recent: Array[Dictionary]=[]

func setup(controller) -> void:
	game=controller
	animations=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"animations.json"))
	# Preload atlases during map selection, not at the first spell's impact.
	for key in animations:frames_cache[key]=build_frames(key)

func build_frames(key: String) -> SpriteFrames:
	var definition: Dictionary=animations[key]
	var texture: Texture2D=load(ROOT+definition.texture)
	var frames:=SpriteFrames.new()
	frames.set_animation_loop(&"default",false)
	frames.set_animation_speed(&"default",float(definition.fps))
	for rectangle in definition.regions:
		var frame:=AtlasTexture.new()
		frame.atlas=texture
		frame.region=Rect2(rectangle[0],rectangle[1],rectangle[2],rectangle[3])
		frames.add_frame(&"default",frame)
	return frames

func effect_key(data: CardData, effect: EffectData) -> String:
	# Multi-effect spells use each effect's own visual, e.g. drain followed by heal.
	if effect.kind==E.Kind.HEAL:return "heal"
	if SPELLS.has(data.card_id):return SPELLS[data.card_id]
	match effect.kind:
		E.Kind.POISON:return "poison"
		E.Kind.ENERGY:return "energy"
		E.Kind.DRAW,E.Kind.CREATE_CARD:return "insight"
		E.Kind.REVIVE:return "revive"
		E.Kind.BUFF:
			return "wither" if effect.amount<0 else ("growth" if effect.health_amount>0 else "attack")
	return "bolt"

func hero_position(side: int) -> Vector3:
	var slots: Array=game.player_back_slots if side==0 else game.enemy_back_slots
	var center: Vector3=(slots[1].global_position+slots[2].global_position)*.5
	return center+Vector3(0,.50,.65 if side==0 else -.65)

func recipient_position(target, side: int) -> Vector3:
	if target is HeroState:
		return hero_position(0 if target==game.heroes[0] else 1)
	if target is Unit3D:
		var contact: Vector3=target.visual_contact
		if contact==Vector3.ZERO:contact=target.global_position
		var camera: Camera3D=get_viewport().get_camera_3d()
		var up: Vector3=camera.global_basis.y if camera!=null else Vector3.UP
		return contact+up*target.body_target_height*.50+Vector3.UP*target.hover_height
	if target is Node3D:return target.global_position+Vector3.UP*.50
	return hero_position(side)

func play_effect(data: CardData, effect: EffectData, side: int, targets: Array) -> void:
	if data.card_type!=CardData.CardType.SPELL:return
	var key:=effect_key(data,effect)
	for target in targets:
		if not is_instance_valid(target):continue
		if target is Node and target.get("dead")==true:continue
		var target_side: int=side
		if target is HeroState:target_side=0 if target==game.heroes[0] else 1
		elif target is Unit3D:target_side=target.team
		elif target is Structure3D:target_side=target.owner_side
		var at:=recipient_position(target,side)
		if key=="poison" and target is Unit3D:
			at=target.visual_contact+Vector3.UP*.025
		var width:=1.85
		if target is Unit3D:width=clampf(target.body_target_height*2.1,1.55,2.30)
		if key=="bolt":width*=1.10
		if key=="fire":width=2.10
		var tint:=Color("cbb0f3") if key=="wither" else Color.WHITE
		spawn(key,at,width,tint)
		recent.append({"card":data.card_id,"effect":key,"target_id":target.get_instance_id(),
			"side":target_side,"position":at})
		if recent.size()>64:recent.pop_front()
		if target is HeroState and is_instance_valid(game.hud):
			game.hud.flash_spell(target_side,GLOWS[key])

func spawn(key: String, at: Vector3, width: float, tint: Color=Color.WHITE) -> Node3D:
	var node:=BURST.new()
	node.name="Spell_"+key
	add_child(node)
	# Keep the artwork just in front of its target's billboard, with depth testing.
	var camera: Camera3D=get_viewport().get_camera_3d()
	if camera!=null:at+=camera.global_basis.z*.09
	node.setup(frames_cache[key],at,width,tint,GLOWS[key])
	var offset: Array=animations[key].get("offset",[0,0])
	node.sprite.offset=Vector2(offset[0],offset[1])
	emitted_count+=1
	return node

func clear() -> void:
	for child in get_children():child.queue_free()
	recent.clear()
