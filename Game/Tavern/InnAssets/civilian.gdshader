shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D art:source_color,filter_nearest;
uniform vec4 region;
uniform vec2 sheet_size=vec2(1536.,1024.);
uniform float phase=0.;
uniform float speaking=0.;
void vertex(){
 // Face the camera POSITION around the vertical axis, including side tables.
 vec3 up=vec3(0.,1.,0.);
 vec3 forward=normalize(vec3(CAMERA_POSITION_WORLD.x-MODEL_MATRIX[3].x,0.,CAMERA_POSITION_WORLD.z-MODEL_MATRIX[3].z));
 vec3 right=cross(up,forward);
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(right*length(MODEL_MATRIX[0].xyz),0.),vec4(up*length(MODEL_MATRIX[1].xyz),0.),vec4(forward*length(MODEL_MATRIX[2].xyz),0.),MODEL_MATRIX[3]);
 float top=clamp(VERTEX.y/2.4,0.,1.);
 VERTEX.x+=sin(TIME*1.8+phase)*.022*top*speaking;
 VERTEX.y+=sin(TIME*1.5+phase)*.009*top;
}
void fragment(){
 vec2 p=UV*sheet_size;
 p=region.xy+(floor((p-region.xy)/3.)+.5)*3.;
 p=clamp(p,region.xy+1.5,region.xy+region.zw-1.5);
 vec4 c=texture(art,p/sheet_size);
 ALBEDO=c.rgb*vec3(.95,.89,.79);ALPHA=c.a;ALPHA_SCISSOR_THRESHOLD=.70;
}
