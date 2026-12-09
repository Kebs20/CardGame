shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D water_texture : source_color,filter_nearest,repeat_enable;
void fragment(){
 vec2 p=floor(UV*64.);
 vec2 cell=floor((p+vec2(TIME*1.5,0.))/vec2(36.,24.));
 float seed=fract(sin(dot(cell,vec2(17.13,91.7)))*4375.21);
 vec2 local=mod(p+vec2(floor(TIME*1.5),0.),vec2(36.,24.));
 float dash=step(.48,seed)*step(5.,local.x)*(1.-step(14.,local.x))*(1.-step(1.,local.y));
 vec3 base=vec3(.18,.49,.57);
 ALBEDO=mix(base,vec3(.42,.68,.72),dash*(.28+.12*sin(TIME*.8+seed*6.28)));
}
