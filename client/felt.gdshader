shader_type canvas_item;
uniform vec3 dye : source_color = vec3(0.1,0.28,0.45);
void fragment(){
 vec4 tex=texture(TEXTURE,UV);
 float felt=smoothstep(.012,.055,tex.g-max(tex.b,tex.r))*smoothstep(.405,.46,UV.y);
 COLOR=vec4(mix(tex.rgb,dye*tex.g*6.0,felt),tex.a);
}
