shader_type spatial;
render_mode unshaded,cull_disabled;
void fragment(){
 vec2 p=(floor(UV*vec2(24.,36.))+.5)/vec2(24.,36.);
 float edge=min(min(p.x,1.-p.x),min(p.y,1.-p.y));
 vec3 col=vec3(.22,.12,.16);
 if(edge<.075)col=vec3(.75,.55,.28);
 else if(edge<.115)col=vec3(.085,.065,.08);
 else{
  float d=abs(p.x-.5)*1.35+abs(p.y-.5);
  if(d<.28 && d>.21)col=vec3(.77,.58,.31);
  if(d<.075)col=vec3(.95,.81,.49);
  if(mod(floor(p.x*24.)+floor(p.y*36.),4.)<1.)col*=.83;
 }
 ALBEDO=col;
}
