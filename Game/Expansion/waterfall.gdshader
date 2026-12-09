shader_type spatial;
render_mode unshaded,cull_disabled;
void fragment(){
 vec2 p=floor(UV*64.);
 float band=mod(p.x+floor(sin(p.y*.06+TIME*.6)*1.2),17.);
 float trail=mod(p.y-floor(TIME*22.)+mod(p.x*7.,31.),37.);
 vec3 top=vec3(.18,.49,.57);
 vec3 c=mix(top,vec3(.20,.54,.64),smoothstep(0.,.28,UV.y));
 if(band<4. && trail<25.)c=mix(c,vec3(.38,.72,.78),smoothstep(-.10,.25,UV.y)*.8);
 if(band<1. && trail<12.)c=vec3(.65,.86,.86);
 float lip=(1.-smoothstep(.02,.10,abs(UV.y)))*step(5.,mod(p.x,13.));
 c=mix(c,vec3(.61,.83,.81),lip*.45);
 ALBEDO=c;
}
