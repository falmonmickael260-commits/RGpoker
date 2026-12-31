shader_type canvas_item;
uniform bool inset=false;
void fragment(){
 vec4 base=texture(TEXTURE,UV);
 vec2 p=UV-vec2(.5);
 float edge=length(p);
 vec3 paper=mix(vec3(1.,.998,.987),vec3(.895,.895,.91),edge*edge);
 float band=smoothstep(.28,.29,UV.y+.51*UV.x);
 paper+=.026*(1.-band);
 if(inset)paper*=vec3(1.,.96,.81);
 COLOR=vec4(paper,base.a)*COLOR;
}
