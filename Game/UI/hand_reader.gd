extends Control
var game
var card:Control
var current:CardData
func setup(controller) -> void:
	game=controller;name="HandReader";z_index=220
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	position=Vector2(12,160);size=Vector2(260,378)
	card=preload("res://Game/Cards/card.tscn").instantiate()
	add_child(card);game.setup_card_geometry(card);game.set_mouse_ignore_recursive(card)
	card.scale=Vector2.ONE*1.18
	hide()
func _process(_delta:float) -> void:
	var source:Control=game.hovered_card
	visible=is_instance_valid(source) and not game.cinematic_active and not game.unit_inspector.visible and not game.hud.overlay.visible and game.dragged_card==null and not game.dice_table.active
	if not visible:return
	if current!=source.data:
		current=source.data;card.data=current;card.update_card()
