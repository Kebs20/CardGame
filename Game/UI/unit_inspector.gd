extends Control

var game
var selected:Node3D
var panel:PanelContainer
var heading:Label
var portrait:TextureRect
var facts:RichTextLabel
var image_cache:Dictionary={}
var view_sprite
var clock:=0.0

func setup(controller) -> void:
	game=controller;z_index=600;set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var shade:=ColorRect.new();shade.color=Color(.015,.025,.03,.78)
	add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:close())
	var center:=CenterContainer.new();center.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(center);center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel=PanelContainer.new();panel.custom_minimum_size=Vector2(680,480)
	panel.add_theme_stylebox_override("panel",PixelUI.paper());center.add_child(panel)
	var stack:=VBoxContainer.new();stack.add_theme_constant_override("separation",12);panel.add_child(stack)
	heading=Label.new();heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color",PixelUI.INK);heading.add_theme_font_size_override("font_size",30)
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stack.add_child(heading)
	var row:=HBoxContainer.new();row.size_flags_vertical=Control.SIZE_EXPAND_FILL;row.add_theme_constant_override("separation",24);stack.add_child(row)
	portrait=TextureRect.new();portrait.custom_minimum_size=Vector2(220,290)
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;row.add_child(portrait)
	facts=RichTextLabel.new();facts.custom_minimum_size=Vector2(370,290);facts.bbcode_enabled=true
	facts.size_flags_horizontal=Control.SIZE_EXPAND_FILL;facts.scroll_active=true
	facts.add_theme_font_size_override("normal_font_size",22);facts.add_theme_font_size_override("bold_font_size",22)
	facts.add_theme_color_override("default_color",PixelUI.INK);row.add_child(facts)
	var button:=Button.new();button.text="TORNA AL TAVOLO   ·   ESC";button.custom_minimum_size.y=48
	button.pressed.connect(close);stack.add_child(button)
	hide()

func open(unit:Node3D) -> void:
	if not is_instance_valid(unit) or unit.card_data==null:return
	selected=unit;game.cancel_drag();game.hud.inspecting=true
	var data:CardData=unit.card_data
	heading.text=data.card_name
	var power:int=unit.attack if unit is Unit3D else -1
	var side:int=unit.team if unit is Unit3D else unit.owner_side
	var text="[b]%s · %s[/b]\n%s %d energia\n\n%s [b]Attacco[/b] %s\n%s [b]Difesa[/b] %s\n%s [b]Vita[/b] %d / %d\n\n%s"%["ALLEATO" if side==0 else "AVVERSARIO",CardCatalog.FACTION_NAMES[data.faction],PixelSymbols.bbcode("energy"),data.cost,PixelSymbols.bbcode("attack"),DiceRules.attack_text(data,power),PixelSymbols.bbcode("defense"),DiceRules.defense_text(data),PixelSymbols.bbcode("health"),unit.health,unit.max_health,data.description]
	if not data.keywords.is_empty():text+="\n\n[b]TRATTI[/b]\n"+", ".join(data.keywords)
	if data.card_type==CardData.CardType.STRUCTURE:text+="\n\nAssedio 1: al primo colpo subito da una truppa alleata nella lane, perde 1 HP. Una volta per combattimento."
	if unit is Unit3D:
		if not unit.poison.is_empty():text+="\n\n[color=#825036]AVVELENATO[/color]"
		if unit.charge>0:text+="\nCarica: %d"%unit.charge
	facts.text=text+"\n\n[color=#79644e]Danno = attacco − difesa, minimo 0.[/color]"
	facts.scroll_to_line(0);clock=0.;view_sprite=unit.get_node_or_null("Sprite")
	_update_portrait();show()

func close() -> void:
	hide();selected=null;view_sprite=null
	if game!=null:
		game.hud.inspecting=false;game.left_was_down=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func _unhandled_input(event:InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT)):
		close();get_viewport().set_input_as_handled()

func _process(delta:float) -> void:
	if not visible:return
	if not is_instance_valid(selected) or selected.dead:close();return
	clock+=delta;_update_portrait()

func _update_portrait() -> void:
	if not is_instance_valid(view_sprite):portrait.texture=selected.card_data.artwork;return
	var texture:Texture2D
	if view_sprite is AnimatedSprite3D:
		var frames:SpriteFrames=view_sprite.sprite_frames
		var anim:StringName=&"idle" if frames.has_animation(&"idle") else frames.get_animation_names()[0]
		texture=frames.get_frame_texture(anim,int(clock*frames.get_animation_speed(anim))%frames.get_frame_count(anim))
	else:texture=view_sprite.texture
	if texture==null:return
	var key=texture.get_instance_id()
	if not image_cache.has(key):
		var source:Image=texture.atlas.get_image() if texture is AtlasTexture else texture.get_image()
		if source.is_compressed():source.decompress()
		if texture is AtlasTexture:source=source.get_region(Rect2i(texture.region))
		var rect:Rect2i=source.get_used_rect()
		image_cache[key]=ImageTexture.create_from_image(source.get_region(rect)) if rect.has_area() else texture
	portrait.texture=image_cache[key]

func pick(point:Vector2) -> Node3D:
	var candidates:Array=[]
	for side in [0,1]:
		for lane in range(game.lanes.size()):candidates.append_array(game.rules.units_in_lane(side,lane))
	for lane in game.lanes:
		for slot in [lane.player_structure_slot,lane.enemy_structure_slot]:
			if is_instance_valid(slot.current_structure) and not slot.current_structure.dead and slot.current_structure not in candidates:candidates.append(slot.current_structure)
	var best:Node3D=null;var nearest:=INF
	for unit in candidates:
		var sprite=unit.get_node_or_null("Sprite")
		if sprite==null or not sprite.is_visible_in_tree() or game.camera.is_position_behind(unit.global_position):continue
		var height:float=unit.body_target_height if unit is Unit3D else 1.1
		var base:Vector3=unit.global_position+Vector3.UP*(unit.hover_height if unit is Unit3D else .25)
		var foot:Vector2=game.camera.unproject_position(base)
		var head:Vector2=game.camera.unproject_position(base+game.camera.global_basis.y*height)
		var h:float=maxf(28.,foot.distance_to(head));var w:float=h*.9
		var rect:=Rect2(Vector2(foot.x-w*.5,minf(foot.y,head.y)),Vector2(w,h)).grow(5)
		var distance:float=game.camera.global_position.distance_to(base)
		if rect.has_point(point) and distance<nearest:best=unit;nearest=distance
	return best
