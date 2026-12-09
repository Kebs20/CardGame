extends RefCounted
# Both shoreline and falling sheet use the actual clipped surface boundary.
static func build(board: Node3D, pond: PackedVector2Array) -> void:
 var holder := Node3D.new()
 holder.name="Waterfall"
 board.add_child(holder)
 var mesh := SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var spray_points: Array[Vector3] = []
 var length := 0.0
 var water_center := Vector2.ZERO
 for point in pond:water_center+=point
 water_center/=pond.size()
 for edge in range(pond.size()):
  var a := pond[edge]
  var b := pond[(edge+1)%pond.size()]
  if board._edge_clearance((a+b)*.5)>.025:continue
  var dir := (b-a).normalized()
  var outward := Vector2(-dir.y,dir.x)
  if outward.dot((a+b)*.5)<0:outward=-outward
  var count := maxi(1,ceili(a.distance_to(b)/.22))
  for step in range(count):
   var p := a.lerp(b,float(step)/count)
   var q := a.lerp(b,float(step+1)/count)
   var outward_p := p.normalized()
   var outward_q := q.normalized()
   var distance := p.distance_to(q)
   # Rounded lip overlaps the horizontal sheet at exactly the same height.
   var offsets := [-.12,-.045,.015,.07,.10,.11,.11]
   var ys := [-.016,-.016,-.024,-.060,-.12,-.30,-.72]
   var vs := [-.12,-.045,.015,.07,.15,.33,.75]
   for row in range(ys.size()-1):
    var points := [Vector3(p.x+outward_p.x*offsets[row],ys[row],p.y+outward_p.y*offsets[row]),
     Vector3(p.x+outward_p.x*offsets[row+1],ys[row+1],p.y+outward_p.y*offsets[row+1]),
     Vector3(q.x+outward_q.x*offsets[row+1],ys[row+1],q.y+outward_q.y*offsets[row+1]),
     Vector3(q.x+outward_q.x*offsets[row],ys[row],q.y+outward_q.y*offsets[row])]
    var uv := [Vector2(length,vs[row]),Vector2(length,vs[row+1]),Vector2(length+distance,vs[row+1]),Vector2(length+distance,vs[row])]
    for j in [0,1,2,0,2,3]:
     var vertex: Vector3 = points[j]
     if absf(vertex.y+.016)<.0001:
      var plane := Vector2(vertex.x,vertex.z)
      for attempt in range(24):
       if Geometry2D.is_point_in_polygon(plane,pond):break
       plane.x=move_toward(plane.x,water_center.x,.012)
      vertex.x=plane.x;vertex.z=plane.y
     mesh.set_uv(uv[j]);mesh.add_vertex(vertex)
   length+=distance
  if absf((a+b).x) > 5.0 and (a+b).y>-.5:
   spray_points.append(Vector3((a.x+b.x)*.5+outward.x*.10,-.65,(a.y+b.y)*.5+outward.y*.10))
 var fall := MeshInstance3D.new()
 fall.name="FallingWater"
 fall.mesh=mesh.commit()
 var mat := ShaderMaterial.new()
 mat.shader=preload("res://Game/Expansion/waterfall.gdshader")
 fall.material_override=mat
 fall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 holder.add_child(fall)
 var frames := SpriteFrames.new()
 frames.set_animation_speed(&"default",7)
 for i in range(9):
  var tile := AtlasTexture.new()
  tile.atlas=preload("res://Game/Expansion/Tavern/splash.png")
  tile.region=Rect2(i*192,0,192,192)
  frames.add_frame(&"default",tile)
 for i in range(spray_points.size()):
  var spray := AnimatedSprite3D.new()
  spray.name="Foam"+str(i)
  spray.sprite_frames=frames
  spray.pixel_size=.004
  spray.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  spray.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
  spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  spray.position=spray_points[i]
  holder.add_child(spray)
  spray.play();spray.frame=(i*2)%9
