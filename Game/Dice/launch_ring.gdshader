shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float charge=0.;
void fragment(){
 vec2 p=(floor(UV*64.)+.5)/64.*2.-1.;
 float r=length(p);
 float ring=step(abs(r-.68),.042)+step(abs(r-.82),.018)*.40;
 float pulse=.68+.20*sin(TIME*4.);
 ALBEDO=mix(vec3(.96,.78,.35),vec3(1.,.94,.64),charge);
 EMISSION=ALBEDO*.38;
 ALPHA=clamp(ring,0.,1.)*pulse;
}
