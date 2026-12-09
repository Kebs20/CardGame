extends Node3D

const NAMES = ["BRANN · IL CAPITANO", "ILYRA · LA CARTOGRAFA", "ROOK · IL BARO", "ORSO · L'ALCHIMISTA"]
var opponent_index := 0
var opponent_name := ""
var lights: Array[OmniLight3D] = []
var motes: Array[MeshInstance3D] = []
var elapsed := 0.0
var hurt_time:=0.0
var previous_health:=20
var controller:Node
var sitting_y:=0.0
var field_lean:=0.0
func _ready() -> void:
 var hall=preload("res://Game/Tavern/Models/lantern_inn.glb").instantiate()
 add_child(hall);_surfaces(hall)
 var finish:=CanvasLayer.new();finish.layer=0;add_child(finish)
 var screen:=ColorRect.new();screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
 finish.add_child(screen);screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var shader:=ShaderMaterial.new();shader.shader=preload("res://Game/Tavern/pixel_finish.gdshader")
 screen.material=shader
 var rng:=RandomNumberGenerator.new();rng.randomize()
 opponent_index=rng.randi_range(0,3)
 build_opponent(opponent_index)
 controller=get_parent().get_parent().get_parent()
 if not Engine.is_editor_hint():
  previous_health=controller.heroes[1].health
  controller.heroes[1].changed.connect(_hero_changed)
 var layout:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://Game/Tavern/layout.json"))
 for point in layout.lamps:
  var light:=OmniLight3D.new();light.position=Vector3(point[0],point[2]-.45,point[1]);light.light_color=Color("ffc487")
  light.light_energy=2.0;light.omni_range=13.;light.shadow_enabled=true
  light.omni_shadow_mode=OmniLight3D.SHADOW_CUBE;light.shadow_blur=1.7;light.light_size=.32
  add_child(light);lights.append(light)
 for point in layout.get("table_lamps",[]):
  var light:=OmniLight3D.new();light.position=Vector3(point[0],point[2]+.12,point[1]);light.light_color=Color("ffd5a0")
  light.light_energy=1.15;light.omni_range=5.;light.shadow_enabled=true;light.light_size=.20;light.shadow_blur=1.7
  add_child(light)
 var hearth_light:=OmniLight3D.new();hearth_light.position=Vector3(-8,-1.85,-29.8);hearth_light.light_color=Color("ff9a48")
 hearth_light.light_energy=2.6;hearth_light.omni_range=8.;hearth_light.shadow_enabled=true;hearth_light.light_size=.55;add_child(hearth_light)
 for group in layout.groups:
  var candle_light:=OmniLight3D.new();candle_light.position=Vector3(group.x,-.28,group.z-.15)
  candle_light.light_color=Color("ffcd88");candle_light.light_energy=.38;candle_light.omni_range=3.2;add_child(candle_light)
 var probe:=ReflectionProbe.new();probe.position=Vector3(3,1,-13);probe.size=Vector3(38,12,42);probe.box_projection=true;probe.interior=true
 probe.intensity=.62;add_child(probe)
 var fire:=MeshInstance3D.new();var flame:=QuadMesh.new();flame.size=Vector2(1.8,1.4)
 fire.mesh=flame;fire.position=Vector3(-8,-2.05,-30.05)
 var flame_material:=ShaderMaterial.new();flame_material.shader=preload("res://Game/Tavern/hearth.gdshader")
 fire.material_override=flame_material;add_child(fire)
 fire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for i in range(22):
  var mote:=MeshInstance3D.new();var cube:=BoxMesh.new();cube.size=Vector3.ONE*.022
  mote.mesh=cube;var mat:=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.albedo_color=Color("b69b68");mote.material_override=mat
  mote.set_meta("home",Vector3(rng.randf_range(-12,20),rng.randf_range(-1.,3.),rng.randf_range(-29.,-7.)))
  mote.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(mote);motes.append(mote)

func _surfaces(node:Node) -> void:
 if node is MeshInstance3D:
  for s in range(node.mesh.get_surface_count()):
   var source=node.mesh.surface_get_material(s)
   var mat:=ShaderMaterial.new();mat.shader=preload("res://Game/Tavern/inn_surface.gdshader")
   mat.set_shader_parameter("pigment",source.albedo_color)
   var name:String=source.resource_name
   var kind:=0. if "Oak" in name else 1.
   if name in ["Iron","Brass"]:kind=2.
   elif name in ["Light","Ember"]:kind=3.
   elif name=="Stone":kind=4.
   elif name in ["Felt","Velvet","Rug","Linen"]:kind=5.
   elif name in ["Glass","BottleAmber"]:kind=6.
   elif name=="Charcoal":kind=7.
   mat.set_shader_parameter("material_kind",kind)
   node.set_surface_override_material(s,mat)
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  # Emissive panes must let the lamp illuminate the room, rather than
  # trapping its point light inside an opaque self-shadowing cube.
  if node.mesh.get_surface_count()>0 and node.mesh.surface_get_material(0).resource_name in ["Light","Ember"]:
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.gi_mode=GeometryInstance3D.GI_MODE_STATIC
 for child in node.get_children():_surfaces(child)

var actor: Sprite3D
var atlas: AtlasTexture
var actor_material: ShaderMaterial
var pose:=-1
var grips:Array=JSON.parse_string(FileAccess.get_file_as_string("res://Game/Tavern/Opponents/grips.json"))
func build_opponent(index:int) -> void:
 opponent_index=clampi(index,0,3);opponent_name=NAMES[opponent_index]
 var old=get_node_or_null("OpponentSprite")
 if old!=null:remove_child(old);old.queue_free()
 actor=Sprite3D.new();actor.name="OpponentSprite"
 atlas=AtlasTexture.new();atlas.atlas=preload("res://Game/Tavern/Opponents/registered_poses.png")
 atlas.filter_clip=true;actor.texture=atlas
 var cell:=Vector2(atlas.atlas.get_size())/4.
 actor.pixel_size=2.25/313.5;actor.offset.y=313.5*.5
 var seat=find_child("OpponentPoseAnchor",true,false)
 actor.position=to_local(seat.global_position) if seat!=null else Vector3(0,-.45,-5.12)
 # Register the native waist against the front of the armchair. The table
 # covers the portrait's lower edge; no mismatched lower-body illustration.
 # Native waist pixels are below the felt, including the empty-table intro.
 actor.position.y-=[.565,.450,.515,.640][opponent_index]
 sitting_y=actor.position.y
 actor.position.y+=field_lean*.34
 actor.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 actor.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
 actor_material=ShaderMaterial.new();actor_material.shader=preload("res://Game/Tavern/Opponents/opponent.gdshader")
 actor_material.set_shader_parameter("art",atlas.atlas)
 actor_material.set_shader_parameter("grip_mask",preload("res://Game/Tavern/Opponents/grip_masks.png"))
 actor_material.set_shader_parameter("sheet_size",atlas.atlas.get_size())
 actor_material.set_shader_parameter("phase",float(opponent_index))
 actor_material.set_shader_parameter("card_count",0)
 actor.material_override=actor_material;actor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(actor)
 # Cards and fingers are composited in one sprite plane; no offset duplicate.
 pose=-1;set_opponent_pose(0)
 if get_node_or_null("OpponentHand")==null:
  var hand=preload("res://Game/Tavern/opponent_hand.gd").new();hand.name="OpponentHand";add_child(hand)

func set_opponent_pose(value:int):
 if hurt_time>.25 and value<2:value=1
 if value==pose:return
 pose=value
 var cell:=Vector2(atlas.atlas.get_size())/4.
 atlas.region=Rect2(Vector2(pose,opponent_index)*cell,cell)
 actor_material.set_shader_parameter("region",Vector4(atlas.region.position.x,atlas.region.position.y,cell.x,cell.y))
 actor_material.set_shader_parameter("pose_index",pose)
 actor_material.set_shader_parameter("character_index",opponent_index)
 var grip:Dictionary=grips[opponent_index][pose]
 actor_material.set_shader_parameter("fan_pivot",Vector2(grip.fan[0],grip.fan[1]))
 actor_material.set_shader_parameter("picked_pivot",Vector2(grip.picked[0],grip.picked[1]))

func _process(delta:float) -> void:
 elapsed+=delta
 # Relax into the chair before selection, then lean in to see the summoned
 # field. Both poses keep the finite portrait waist behind its foreground.
 if is_instance_valid(controller):
  field_lean=move_toward(field_lean,1. if controller.table_map.visible else 0.,delta*1.8)
  actor.position.y=sitting_y+field_lean*.34
 hurt_time=maxf(0.,hurt_time-delta)
 if is_instance_valid(actor_material):actor_material.set_shader_parameter("hurt",hurt_time/.65)
 for i in range(lights.size()):lights[i].light_energy=2.0+.07*sin(elapsed*2.1+i)+.04*sin(elapsed*4.7+i)
 for i in range(motes.size()):
  var home:Vector3=motes[i].get_meta("home")
  motes[i].position=home+Vector3(sin(elapsed*.16+i)*.30,fmod(elapsed*.045+i*.13,1.2),cos(elapsed*.12+i)*.18)

func _hero_changed():
 var current:int=controller.heroes[1].health
 if current<previous_health:hurt_time=.65
 previous_health=current

func picked_card_position()->Vector3:
 var grip:Dictionary=grips[opponent_index][2]
 var pivot:=Vector2(grip.picked[0],grip.picked[1])
 var centre:Vector2=pivot+Vector2(sin(-.16)*.253*.5,-cos(-.16)*.253*.5)
 var torso:float=(35.25+(1.-centre.y)*313.5)/384.
 var lean:float=actor_material.get_shader_parameter("gesture")
 return actor.position+Vector3((centre.x-.5)*2.25-lean*.035*torso,(1.-centre.y)*2.25,.018+lean*.14*torso)
