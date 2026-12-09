shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
void fragment(){
 vec2 p=floor(UV*vec2(40.,40.))/vec2(40.,40.);
 float t=floor(TIME*10.)/10.;
 float y=1.-p.y;
 float x=p.x-.5;
 float sway=sin(y*8.-t*4.)*.055*y;
 float width=(1.-y)*.38;
 float tongues=.06*sin(x*34.+t*5.)+.05*sin(x*21.-t*3.);
 float inside=step(abs(x+sway),width)*step(y,.65+tongues+ .18*cos(x*9.));
 vec3 color=vec3(.91,.24,.045);
 if(abs(x+sway)<width*.68 && y<.58+tongues)color=vec3(1.,.57,.12);
 if(abs(x+sway)<width*.36 && y<.32+tongues)color=vec3(1.,.86,.36);
 ALBEDO=color;ALPHA=inside*step(.035,y);
}
