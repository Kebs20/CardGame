extends Control

var game
var badges:Dictionary={}
var refresh_time:=0.0

func setup(controller) -> void:
	game=controller;name="BoardBadges";z_index=40
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _make(actor:Node3D) -> Dictionary:
	var panel:=PanelContainer.new();panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new());add_child(panel)
	var stack:=VBoxContainer.new();stack.add_theme_constant_override("separation",0)
	stack.mouse_filter=Control.MOUSE_FILTER_IGNORE;panel.add_child(stack)
	var life_row:=HBoxContainer.new();life_row.alignment=BoxContainer.ALIGNMENT_CENTER
	life_row.mouse_filter=Control.MOUSE_FILTER_IGNORE;stack.add_child(life_row)
	var health:=PixelSymbols.stat(life_row,"health","",16,16)
	var combat_row:=HBoxContainer.new();combat_row.alignment=BoxContainer.ALIGNMENT_CENTER
	combat_row.add_theme_constant_override("separation",8)
	combat_row.mouse_filter=Control.MOUSE_FILTER_IGNORE;stack.add_child(combat_row)
	var attack:=PixelSymbols.stat(combat_row,"attack","",16,16)
	var defense:=PixelSymbols.stat(combat_row,"defense","",16,16)
	for label in [health,attack,defense]:
		label.get_parent().add_theme_constant_override("separation",2)
		label.add_theme_color_override("font_color",Color("fff4dc"))
		label.add_theme_color_override("font_outline_color",Color("18252b"))
		label.add_theme_constant_override("outline_size",2)
	return {"actor":actor,"panel":panel,"attack":attack,"defense":defense,"health":health}

func _process(delta:float) -> void:
	if game==null or game.rules==null:return
	refresh_time+=delta
	if refresh_time>=.1:
		refresh_time=0.
		var actors:Array=[]
		for side in [0,1]:
			for lane in range(game.lanes.size()):actors.append_array(game.rules.units_in_lane(side,lane))
		for lane in game.lanes:
			for slot in [lane.player_structure_slot,lane.enemy_structure_slot]:
				if is_instance_valid(slot.current_structure):actors.append(slot.current_structure)
		for actor in actors:
			if is_instance_valid(actor) and not actor.dead and actor.card_data!=null:
				var id:int=actor.get_instance_id()
				if not badges.has(id):badges[id]=_make(actor)
		for id in badges.keys():
			var actor=badges[id].actor
			if not is_instance_valid(actor) or actor.dead or actor not in actors:
				badges[id].panel.queue_free();badges.erase(id);continue
			var badge:Dictionary=badges[id]
			var power:int=actor.attack if actor is Unit3D else -1
			badge.attack.text=DiceRules.attack_text(actor.card_data,power)
			badge.defense.text=DiceRules.defense_text(actor.card_data)
			badge.health.text=str(actor.health)
	var obscured:bool=(is_instance_valid(game.dice_table) and game.dice_table.active) or game.unit_inspector.visible
	for badge in badges.values():
		var actor=badge.actor
		if not is_instance_valid(actor):badge.panel.hide();continue
		var height:float=actor.body_target_height+actor.hover_height+.05 if actor is Unit3D else 1.0
		if actor.get_node_or_null("ArcherAnchor")!=null:height=1.8
		var anchor:Vector3=actor.global_position+game.camera.global_basis.y*height
		var point:Vector2=game.camera.unproject_position(anchor)
		badge.panel.visible=not obscured and not actor.dead and actor.is_visible_in_tree() and not game.camera.is_position_behind(anchor) and get_viewport_rect().has_point(point)
		badge.panel.reset_size()
		badge.panel.position=(point-Vector2(badge.panel.size.x*.5,badge.panel.size.y+4)).round()
	var visible_badges:Array=[]
	for badge in badges.values():
		if badge.panel.visible:visible_badges.append(badge)
	visible_badges.sort_custom(func(a,b):return a.panel.position.y>b.panel.position.y)
	var occupied:Array[Rect2]=[]
	for badge in visible_badges:
		var rect:=Rect2(badge.panel.position,badge.panel.size)
		for attempt in range(16):
			var shift:=0.
			for other in occupied:
				if rect.grow(1.).intersects(other):shift=maxf(shift,rect.end.y-other.position.y+3.)
			if shift==0.:break
			rect.position.y-=shift
		badge.panel.position=rect.position.round();occupied.append(rect)
