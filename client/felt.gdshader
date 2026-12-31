shader_type canvas_item;
uniform bool motion = false;
uniform vec3 dye : source_color = vec3(0.1,0.28,0.45);
void fragment(){
 vec4 tex=texture(TEXTURE,UV);
 float felt=smoothstep(.012,.055,tex.g-max(tex.b,tex.r))*smoothstep(.405,.46,UV.y);
 vec2 delta=(UV-vec2(.5,.66))*vec2(1.45,2.4);
 float light=1.15-.42*smoothstep(.15,.92,length(delta));
 if(motion) light+=.045*sin(TIME*.7+delta.x*3.);
 COLOR=vec4(mix(tex.rgb,dye*tex.g*6.0*light,felt),tex.a);
}
