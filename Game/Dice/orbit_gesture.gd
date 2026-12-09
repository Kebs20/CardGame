extends RefCounted
# Charge comes from angular travel around the pickup, not straight dragging.
var center:=Vector2.ZERO
var previous_radius:=Vector2.ZERO
var angle:=0.0
var direction:=0.0
var viewport_scale:=1.0
var last_turn:=0.0
func reset(at:Vector2,scale_value:float):
 center=at;previous_radius=Vector2.ZERO;angle=0.;direction=0.;last_turn=0.;viewport_scale=scale_value
func track(at:Vector2,relative:Vector2)->float:
 last_turn=0.
 var radius:Vector2=at-center
 if radius.length()<24.*viewport_scale or relative.length()<2.:
  previous_radius=Vector2.ZERO;return charge()
 if previous_radius.length()>0.:
  var turn:float=previous_radius.angle_to(radius)
  if absf(turn)<.75:
   last_turn=turn;angle+=turn;direction=move_toward(direction,signf(turn),absf(turn)*2.)
 previous_radius=radius
 return charge()
func charge()->float:return clampf(absf(angle)/(TAU*1.65),0.,1.)
