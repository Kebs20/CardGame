shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_back;
uniform vec4 pigment:source_color=vec4(.3,.16,.08,1.);
uniform float material_kind=0.;
varying vec3 world;
varying vec3 facing;
float hash(vec3 p){return fract(sin(dot(p,vec3(12.9898,78.233,45.164)))*43758.5453);}
float soft_noise(vec3 p){
 vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
vec2 grain_uv(vec3 p){
 if(abs(facing.y)>.55)return p.xz;
 return vec2(p.y,abs(facing.x)>abs(facing.z)?p.z:p.x);
}
float relief(vec3 p){
 if(material_kind<.5){
  vec2 v=grain_uv(p);
  float bend=sin(v.x*.9)*.028+sin(v.x*2.8)*.011;
  float line=sin((v.y+bend)*78.+sin(v.x*3.2)*.32);
  return line*.0035+soft_noise(p*8.)*.003;
 }
 if(material_kind>3.5&&material_kind<4.5)return soft_noise(p*5.)*.018+hash(floor(p*24.))*.003;
 if(material_kind>4.5&&material_kind<5.5)return (sin(p.x*120.)+sin(p.z*120.))*.0013;
 return soft_noise(p*9.)*.004;
}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;facing=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec3 p=floor(world*40.)/40.;
 float coarse=soft_noise(p*2.7),fine=hash(floor(p*40.));
 vec3 color=pigment.rgb;
 ROUGHNESS=.83;METALLIC=0.;SPECULAR=.45;AO=1.;
 if(material_kind<.5){
  vec2 v=grain_uv(p);float bend=sin(v.x*.9)*.028+sin(v.x*2.8)*.011;
  float veins=sin((v.y+bend)*78.+sin(v.x*3.2)*.32);
  float dark=pow(max(0.,veins),5.)*.22;
  float wear=soft_noise(vec3(v.x*.55,v.y*7.,0.));
  color*=.86+coarse*.26-dark;
  color+=vec3(.045,.026,.011)*smoothstep(.63,.88,wear);
  vec2 k=vec2(fract(v.x/3.6)-.52,fract(v.y/.72)-.52)*vec2(2.1,4.5);
  float knot=length(k);
  color*=1.-(1.-smoothstep(.02,.10,knot))*.42;
  color*=1.-step(.78,sin(knot*85.))*(1.-smoothstep(.08,.24,knot))*.15;
  ROUGHNESS=(world.y<-2.99?.76:.58)+coarse*.13+dark*.20;
  CLEARCOAT=.06;CLEARCOAT_ROUGHNESS=.45;
 }else if(material_kind<1.5){
  color*=.87+coarse*.22;
  color=mix(color,color*vec3(.75,.67,.54),smoothstep(.47,.84,soft_noise(p*.65))*.18);
  color+=vec3(.006)*step(.92,fine);
  ROUGHNESS=.94;
 }else if(material_kind<2.5){
  color*=.85+coarse*.20;
  METALLIC=.86;ROUGHNESS=.24+coarse*.20;
  float patina=step(.76,soft_noise(p*6.));color=mix(color,color*vec3(.48,.65,.62),patina*.32);
 }else if(material_kind<3.5){
  EMISSION=pigment.rgb*3.8;color=pigment.rgb;ROUGHNESS=.20;
 }else if(material_kind<4.5){
  color*=.75+coarse*.40;ROUGHNESS=.88;
  color+=vec3(.027,.019,.011)*step(.88,fine);
 }else if(material_kind<5.5){
  float weave=(step(.5,fract(p.x*20.))+step(.5,fract(p.z*20.)))*.025;
  color*=.93+coarse*.11+weave;ROUGHNESS=.97;SPECULAR=.18;
 }else if(material_kind<6.5){
  color*=.90+coarse*.15;METALLIC=.12;ROUGHNESS=.12;CLEARCOAT=.75;CLEARCOAT_ROUGHNESS=.08;
 }else{color*=.75+coarse*.4;ROUGHNESS=1.;}
 if(material_kind<2.5||(material_kind>3.5&&material_kind<5.5)){
  vec3 normal=normalize(facing);
  vec3 t=normalize(cross(abs(normal.y)<.95?vec3(0,1,0):vec3(0,0,1),normal));
  vec3 b=cross(normal,t);float e=.025;
  float h=relief(p),dt=(relief(p+t*e)-h)/e,db=(relief(p+b*e)-h)/e;
  NORMAL=normalize(mat3(VIEW_MATRIX)*(normal-t*clamp(dt,-.25,.25)-b*clamp(db,-.25,.25)));
 }
 ALBEDO=color;
}
