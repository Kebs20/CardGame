shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float strength=.4;
void fragment(){
 float d=length((UV-.5)*2.);
 ALBEDO=vec3(.035,.02,.015);
 ALPHA=(1.-smoothstep(.4,1.,d))*strength;
}
