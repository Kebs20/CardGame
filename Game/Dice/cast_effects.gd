extends Node3D
var charge:=0.0
var direction:=0.0
var held:Node3D
var active:=false
var elapsed:=0.0
var sparks:Array[MeshInstance3D]=[]
var trail:Array[Vector3]=[]
var trail_tick:=0.0
var released:=false
func _ready():
 for i in range(22):
  var node:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3.ONE*.035;node.mesh=box
  var material:=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  material.albedo_color=Color("ffdf94");material.emission_enabled=true;material.emission=Color("ffbf66");material.emission_energy_multiplier=1.5
  node.material_override=material;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(node);node.hide();sparks.append(node)
func follow(body:Node3D,power:float,curve:float,throwing:bool):
 held=body;charge=power;direction=curve;active=true
 if throwing and not released:released=true;trail.clear()
func stop():
 active=false;trail.clear()
 for spark in sparks:spark.hide()
func _process(delta:float):
 elapsed+=delta
 if not active or not is_instance_valid(held):return
 if released:
  trail_tick+=delta
  if trail_tick>=.018:
   trail_tick=0.;trail.push_front(held.global_position)
   if trail.size()>sparks.size():trail.pop_back()
  for i in range(sparks.size()):
   var spark:=sparks[i];spark.visible=i<trail.size() and charge>.18
   if spark.visible:
    spark.global_position=trail[i]+Vector3(sin(float(i)*2.1)*.025,cos(float(i)*1.9)*.025,0.)
    spark.scale=Vector3.ONE*(1.-float(i)/float(sparks.size()))*(.70+charge*.7)
 else:
  for i in range(sparks.size()):
   var spark:=sparks[i];spark.visible=charge>.12 and i<int(6.+charge*16.)
   if spark.visible:
    var a:float=float(i)*TAU/22.+elapsed*(4.+charge*9.)*(1. if direction>=0. else -1.)
    var radius:float=.57+sin(elapsed*2.+i)*.055
    spark.global_position=held.global_position+Vector3(cos(a)*radius,sin(a*.6)*.18,sin(a)*radius)
    spark.scale=Vector3.ONE*(.55+charge*.75)
