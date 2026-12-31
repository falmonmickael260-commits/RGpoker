shader_type canvas_item;
uniform vec3 tint:source_color=vec3(.078,.412,.808);
uniform bool moving=false;
void fragment(){
 vec4 tex=texture(TEXTURE,UV);
 float mask=smoothstep(.004,.04,tex.g-max(tex.b,tex.r));
 float grain=tex.g;
 float highlight=1.;
 if(moving)highlight+=.038*cos(3.2*UV.x+TIME*.65);
 COLOR=vec4(mix(tex.rgb,grain*tint*2.16*highlight*(1.-1.12*dot(UV-.5,UV-.5)),mask),tex.a);
}
