extends Node3D
# Public hand size only. Card identities never enter this presentation node.
var cards: Array[MeshInstance3D] = []
var game: Node
var inn: Node
var draw_time:=0.
var drawing:=false
var draw_queue:=0
var flying_card: MeshInstance3D
var last_count:=-1
var grip_count:=5.0
var play_queue:Array[Dictionary]=[]
var pending_source:Node3D
var playing:=false
var play_time:=0.0
var play_target:=Vector3.ZERO
var play_start:=Vector3.ZERO
var played_card:MeshInstance3D
const HAND:=Vector3(.02,.05,-4.95)
const DECK:=Vector3(-1.05,-.723,-4.10)
var material:=ShaderMaterial.new()

func _ready():
 inn=get_parent();game=inn.get_parent().get_parent().get_parent()
 material.shader=preload("res://Game/Tavern/card_back.gdshader")
 for i in range(5):
  var card:=_card();card.name="DeckCard"+str(i)
  card.position=DECK+Vector3(0,i*.008,0);card.rotation_degrees=Vector3(-90,0,-7)
 flying_card=_card();flying_card.name="DrawnCard";flying_card.hide()
 played_card=_card();played_card.name="PlayedCard";played_card.hide()

func _card() -> MeshInstance3D:
 var card:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2(.34425,.56925)
 card.mesh=quad;card.material_override=material;card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(card);return card

func notify_draw() -> void:
 if game.round_number>0:draw_queue+=1

func _sync(count:int):
 while cards.size()>count:
  var card=cards.pop_back();card.queue_free()
 while cards.size()<count:
  var card:=_card();card.name="HeldCard"+str(cards.size());cards.append(card);card.hide()
 for i in range(count):
  var f:=float(i)-float(count-1)*.5
  cards[i].position=HAND+Vector3(f*.105,-absf(f)*.015,-absf(f)*.018+float(i)*.003)
  cards[i].rotation_degrees=Vector3(-8,0,-f*8.)
 last_count=count
 inn.actor_material.set_shader_parameter("card_count",count)

func notify_play(target:Vector3,source:Node3D=null):
 if is_instance_valid(source):source.hide()
 play_queue.append({"target":to_local(target),"source":source})

func presentation_busy()->bool:
 return playing or drawing or draw_queue>0 or not play_queue.is_empty()

func _process(delta:float):
 if Engine.is_editor_hint() or not is_instance_valid(game):return
 var count:int=game.enemy_hand.size()+play_queue.size()
 var presented_count:int=maxi(0,count-draw_queue-(1 if drawing else 0))
 grip_count=move_toward(grip_count,float(presented_count),delta*12.)
 inn.actor_material.set_shader_parameter("grip_count",grip_count)
 for child in get_children():
  if String(child.name).begins_with("DeckCard"):
   child.visible=int(String(child.name).trim_prefix("DeckCard"))<game.enemy_deck.size()
 if count==0 and not playing:
  draw_queue=0;drawing=false;flying_card.hide()
 if not playing and not drawing and not play_queue.is_empty():
  playing=true;play_time=0.
  var entry:Dictionary=play_queue.pop_front()
  play_target=entry.target;pending_source=entry.source;played_card.scale=Vector3.ONE
 if playing:
  _play_step(delta,game.enemy_hand.size()+play_queue.size())
  return
 if not drawing and draw_queue>0:
  draw_queue-=1;drawing=true;draw_time=0.;flying_card.show()
 if drawing:
  draw_time+=delta
  var t:=clampf((draw_time-.22)/.14,0.,1.)
  # The short approach stops at the reaching palm; thereafter the illustrated
  # hand and picked card share the same registered plane.
  var pickup:Vector3=inn.picked_card_position()
  flying_card.position=DECK.lerp(pickup,t)+Vector3.UP*sin(t*PI)*.16
  flying_card.rotation_degrees=Vector3(lerpf(-90.,0.,t),0.,-8.)
  flying_card.visible=draw_time>=.22 and draw_time<.36
  inn.actor_material.set_shader_parameter("arriving",1. if draw_time>=.36 else 0.)
  inn.set_opponent_pose(2 if draw_time<.45 else 3)
  _sync(maxi(0,count-draw_queue-1))
  if draw_time>=1.12:
   drawing=false;flying_card.hide();_sync(maxi(0,count-draw_queue));inn.set_opponent_pose(0);inn.actor_material.set_shader_parameter("arriving",0.)
 else:
  inn.actor_material.set_shader_parameter("gesture",0.)
  inn.actor_material.set_shader_parameter("arriving",0.)
  _sync(count)
  inn.set_opponent_pose(1 if fmod(inn.elapsed+inn.opponent_index*.9,4.3)>.4 and fmod(inn.elapsed+inn.opponent_index*.9,4.3)<.54 else 0)

func _play_step(delta:float,count:int):
 play_time+=delta
 inn.actor_material.set_shader_parameter("gesture",sin(clampf(play_time/1.30,0.,1.)*PI))
 _sync(maxi(0,count-draw_queue))
 inn.set_opponent_pose(3 if play_time<.20 or play_time>.84 else 2)
 inn.actor_material.set_shader_parameter("arriving",1. if play_time<.70 else 0.)
 # A deliberate hand gesture commits directly to the destination. No card
 # flies or drags across the board, and the real unit appears at the commit.
 played_card.hide()
 if play_time>=.70:
  if is_instance_valid(pending_source):pending_source.show()
  pending_source=null
 if play_time>=1.30:
  playing=false;inn.actor_material.set_shader_parameter("arriving",0.);inn.actor_material.set_shader_parameter("gesture",0.);inn.set_opponent_pose(0)

func _exit_tree():
 if is_instance_valid(pending_source):pending_source.show()
 for entry in play_queue:
  if is_instance_valid(entry.source):entry.source.show()
