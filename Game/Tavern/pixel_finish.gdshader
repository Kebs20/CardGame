shader_type canvas_item;
uniform sampler2D screen_texture:hint_screen_texture,filter_nearest;
void fragment(){
 vec2 viewport=1./SCREEN_PIXEL_SIZE;
 float cell=max(1.,floor(viewport.y/540.));
 // Preserve the board's native sprite pixels and small unit labels.
 if(SCREEN_UV.x>.18 && SCREEN_UV.x<.82 && SCREEN_UV.y>.18 && SCREEN_UV.y<.94)cell=1.;
 vec2 uv=(floor(SCREEN_UV*viewport/cell)+.5)*cell/viewport;
 vec3 c=texture(screen_texture,uv).rgb;
 float vignette=smoothstep(.32,.79,length(SCREEN_UV-vec2(.5)))*.16;
 COLOR=vec4(c*(1.-vignette),1.);
}
