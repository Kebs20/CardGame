shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D art : source_color,filter_nearest;
uniform vec2 image_size=vec2(1536.0,1024.0);
void fragment(){
 vec2 uv=(floor(UV*image_size/6.0)*6.0+3.0)/image_size;
 vec4 c=texture(art,uv);
 ALBEDO=pow(floor(pow(c.rgb,vec3(1.0/2.2))*16.0+.5)/16.0,vec3(2.2));
 ALPHA=c.a;
 ALPHA_SCISSOR_THRESHOLD=.5;
}
