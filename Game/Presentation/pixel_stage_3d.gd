@tool
extends Node3D
# The exported room and its inhabitants consume the same authoring coordinates.
const CIVILIANS = preload("res://Game/Tavern/InnAssets/civilians.png")
const EXPANSION = preload("res://Game/Tavern/InnAssets/civilian_expansion.png")
var expansion_data:Array=JSON.parse_string(FileAccess.get_file_as_string("res://Game/Tavern/InnAssets/civilian_expansion.json"))
const PEOPLE_REGIONS := [Rect2(150,20,340,510),Rect2(600,100,350,410),Rect2(1020,105,410,405),Rect2(140,575,350,430),Rect2(585,555,400,445),Rect2(1115,505,295,510)]
const VISIBLE_FEET := [497.,409.,405.,420.,439.,496.]
var patrons:Array[Sprite3D]=[]
var clock:=0.0
var layout:Dictionary
func _ready():
 layout=JSON.parse_string(FileAccess.get_file_as_string("res://Game/Tavern/layout.json"))
 var room=preload("res://Game/Tavern/inn_room.gd").new()
 room.name="LanternInn";add_child(room)
 var b=layout.bartender
 _person("Bartender",0,Vector3(b[0],b[1],b[2]),4.45,false,0)
 for j in range(layout.groups.size()):
  var group:Dictionary=layout.groups[j]
  for i in range(2):
   # These sprites are cross-legged: their lower silhouette rests ON the bench.
   var pos:=Vector3(group.x+(-1.38 if i==0 else 1.38),-1.49,group.z-2.04)
   _person("Guest_%d_%d"%[j,i],int(group.people[i]),pos,2.65,i==1,float(j)*1.3+float(i)*3.2)
  _shadow(Vector3(group.x,-3.075,group.z),Vector2(3.0,2.2),.28)
 for i in range(layout.servers.size()):
  var s=layout.servers[i]
  var server:=_person("Server"+str(i),20+i,Vector3(s[0],s[1],s[2]),4.1,i==0,float(i)*2.)
  server.set_meta("server",true)
 _shadow(Vector3(0,-3.075,0),Vector2(4.3,4.8),.36)
 var world:=WorldEnvironment.new();var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR;env.background_color=Color("171723")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("a4aec6");env.ambient_light_energy=.28
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.ssao_enabled=true;env.ssao_radius=.95;env.ssao_intensity=1.65
 env.ssil_enabled=true;env.ssil_radius=2.0;env.ssil_intensity=.55
 env.ssr_enabled=true;env.ssr_max_steps=48;env.ssr_fade_in=.12;env.ssr_fade_out=1.8
 env.glow_enabled=true;env.glow_intensity=.24;env.glow_hdr_threshold=1.65
 world.environment=env;add_child(world)

func _process(delta:float):
 clock+=delta
 for i in range(patrons.size()):
  var actor:=patrons[i]
  var home:Vector3=actor.get_meta("home")
  # Feet and seated lower silhouette stay fixed; conversations alternate by pair.
  actor.position=home
  var phase:float=actor.get_meta("phase")
  actor.material_override.set_shader_parameter("speaking",smoothstep(.25,.7,sin(clock*.70+phase)))
  if actor.has_meta("server"):
   actor.position.z+=sin(clock*.18+phase)*1.7
   actor.flip_h=cos(clock*.18+phase)>0
   var contact:MeshInstance3D=actor.get_meta("contact")
   contact.position=Vector3(actor.position.x,-3.071,actor.position.z)

func _person(label:String,index:int,foot:Vector3,height:float,flipped:bool,phase:float)->Sprite3D:
 var actor:=Sprite3D.new();var texture:=AtlasTexture.new()
 var feet:float
 if index<6:
  texture.atlas=CIVILIANS;texture.region=PEOPLE_REGIONS[index];feet=VISIBLE_FEET[index]
 else:
  var info:Dictionary=expansion_data[index-6];var rect:Array=info.region
  texture.atlas=EXPANSION;texture.region=Rect2(rect[0],rect[1],rect[2],rect[3]);feet=info.feet
 texture.filter_clip=true
 actor.name=label;actor.texture=texture;actor.pixel_size=height/texture.get_height()
 actor.offset.y=feet-texture.get_height()*.5;actor.position=foot;actor.flip_h=flipped
 actor.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 actor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat:=ShaderMaterial.new();mat.shader=preload("res://Game/Tavern/InnAssets/civilian.gdshader")
 mat.set_shader_parameter("art",texture.atlas)
 mat.set_shader_parameter("sheet_size",texture.atlas.get_size())
 mat.set_shader_parameter("region",Vector4(texture.region.position.x,texture.region.position.y,texture.region.size.x,texture.region.size.y))
 mat.set_shader_parameter("phase",phase);actor.material_override=mat
 add_child(actor);actor.set_meta("home",foot);actor.set_meta("phase",phase);actor.set_meta("identity",index);patrons.append(actor)
 if index>=20:actor.set_meta("contact",_shadow(Vector3(foot.x,-3.071,foot.z),Vector2(.60,.36),.28))
 return actor

func _shadow(at:Vector3,radius:Vector2,strength:float)->MeshInstance3D:
 var mesh:=QuadMesh.new();mesh.size=radius*2.
 var node:=MeshInstance3D.new();node.mesh=mesh;node.position=at;node.rotation.x=-PI/2.
 var mat:=ShaderMaterial.new();mat.shader=preload("res://Game/Tavern/InnAssets/contact.gdshader")
 mat.set_shader_parameter("strength",strength);node.material_override=mat
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(node)
 return node
