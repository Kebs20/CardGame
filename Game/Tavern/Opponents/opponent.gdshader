shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D art:source_color,filter_nearest;
uniform sampler2D grip_mask:filter_nearest;
uniform vec4 region;
uniform vec2 sheet_size=vec2(1536.);
uniform float phase=0.;
uniform int pose_index=0;
uniform int character_index=0;
uniform int card_count=0;
uniform float arriving=0.;
uniform float grip_count=5.;
uniform float hurt=0.;
uniform float gesture=0.;
uniform vec2 fan_pivot;
uniform vec2 picked_pivot;
vec4 back(vec2 p){
 if(p.x<0.||p.x>1.||p.y<0.||p.y>1.)return vec4(0.);
 p=(floor(p*vec2(24.,36.))+.5)/vec2(24.,36.);
 float edge=min(min(p.x,1.-p.x),min(p.y,1.-p.y));
 vec3 col=vec3(.20,.08,.12);
 if(edge<.045)col=vec3(.055,.025,.028);
 else if(edge<.10)col=vec3(.72,.46,.19);
 else if(edge<.14)col=vec3(.075,.038,.052);
 else{float d=abs(p.x-.5)*1.35+abs(p.y-.5);
 if(d<.28&&d>.21)col=vec3(.68,.43,.17);
 if(d<.075)col=vec3(.90,.72,.37);}
 return vec4(col,1.);
}
vec4 card(vec2 p,vec2 pivot,float angle){
 vec2 v=p-pivot;
 v=mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)))*v;
 return back(v/vec2(.153,.253)+vec2(.5,1.));
}
float left_arm(vec2 p){
 return smoothstep(.10,.35,p.x)*(1.-smoothstep(.48,.58,p.x))*smoothstep(.55,.73,p.y);
}
float right_arm(vec2 p){
 return smoothstep(.54,.67,p.x)*(1.-smoothstep(.82,1.01,p.x))*smoothstep(.55,.73,p.y);
}
void vertex(){
 // Entire illustration, cards and foreground fingers share these coordinates.
 float torso=clamp(VERTEX.y*.45,0.,1.);
 VERTEX.y+=sin(TIME*1.5+phase)*.009*torso;
 VERTEX.z-=sin(hurt*3.14159)*.17*torso;
 VERTEX.x+=sin(hurt*18.)*hurt*.065*torso;
 VERTEX.y-=sin(hurt*3.14159)*.08*torso;
 VERTEX.z+=gesture*.14*torso;
 VERTEX.x-=gesture*.035*torso;
}
void fragment(){
 vec2 panel=(UV*sheet_size-region.xy)/region.zw;
 vec2 local=(panel*384.-vec2(35.25))/313.5;
 // A continuous forearm deformation closes the grip for one card and opens
 // it for a full hand. Weight dies out at the elbows, keeping shoulders fixed.
 float spread=clamp((grip_count-1.)/6.,0.,1.);
 float dx=(pose_index<2&&card_count>0)?mix(.022,-.018,spread):0.;
 vec2 source=local;
 for(int k=0;k<3;k++)source=local-vec2(dx*(left_arm(source)-right_arm(source)),0.);
 vec2 pixel=region.xy+vec2(35.25)+(floor(source*313.5/2.)+.5)*2.;
 pixel=clamp(pixel,region.xy+1.,region.xy+region.zw-1.);
 vec4 body=texture(art,pixel/sheet_size);
 body.rgb*=vec3(1.,.94,.85);
 // Suppress neighbouring cape fragments at atlas cell boundaries.
 vec2 sample_panel=(pixel-region.xy)/384.;
 body.a*=step(.004,sample_panel.x)*step(sample_panel.x,.996)*step(.004,sample_panel.y)*step(sample_panel.y,.996);
 
 vec4 composed=body;
 vec2 pivot=fan_pivot;
 for(int i=0;i<7;i++){
  if(i>=card_count)break;
  float f=float(i)-float(card_count-1)*.5;
  vec4 c=card(local,pivot+vec2(f*.021,abs(f)*.002),f*.115);
  composed=mix(composed,c,c.a);
 }
 if(arriving>0.){
  vec4 c=card(local,picked_pivot,pose_index==2?-.16:.13);
  composed=mix(composed,c,c.a);
 }
 float fingers=texture(grip_mask,pixel/sheet_size).a;
 // Native fingers and thumb cover the lower corners; no rounded cutout.
 composed=mix(composed,body,fingers*body.a);
 ALBEDO=mix(composed.rgb,vec3(1.,.24,.10),smoothstep(.75,1.,hurt)*.36);ALPHA=composed.a;ALPHA_SCISSOR_THRESHOLD=.75;
}
