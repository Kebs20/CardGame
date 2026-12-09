shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D atlas : source_color,filter_nearest,repeat_disable;
uniform vec2 quadrant=vec2(0.);
uniform vec2 repeat_count=vec2(1.);
uniform vec4 tint : source_color=vec4(1.);
uniform float pixel_grid=40.;
float hash(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
varying vec3 world;
varying vec3 face_normal;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;face_normal=MODEL_NORMAL_MATRIX*NORMAL;}
void fragment(){
 vec2 tile=UV*repeat_count;
 vec2 p=floor(fract(tile)*pixel_grid);
 vec3 c;
 if(quadrant.x>.5 && quadrant.y<.5){
  c=vec3(.24,.15,.082);
  float patch=hash(floor(tile*5.));
  if(patch>.78)c=vec3(.25,.16,.09);
  if(patch<.13)c=vec3(.23,.14,.075);
 }else if(quadrant.x>.5){c=vec3(.20,.22,.23);if(mod(p.y,12.)<1.)c*=.8;
 }else{
  float row=floor(p.y/10.);
  float joint=mod(p.x+mod(row,2.)*pixel_grid*.5,pixel_grid);
  float grain=hash(floor(tile)+vec2(row,0.));
  c=mix(vec3(.25,.115,.047),vec3(.40,.22,.095),grain);
  if(mod(p.y,10.)<1. || joint<1.)c=vec3(.13,.061,.035);
  else if(mod(p.y,10.)<2.)c*=1.15;
  if(mod(p.y,10.)==6. && mod(p.x+row*7.,23.)<8.)c*=.93;
 }
 float pool=exp(-distance(world.xz,vec2(7.4,-12.5))*.32)*.38+exp(-distance(world.xz,vec2(-6.8,-8.1))*.28)*.18;
 float shade=quadrant.y<.5 && quadrant.x<.5 ? .48 : .76;
 c*=shade+pool;
 float face_light=.68+.32*max(0.,dot(normalize(face_normal),normalize(vec3(-.5,1.,.6))));
 ALBEDO=c*tint.rgb*face_light;

}
