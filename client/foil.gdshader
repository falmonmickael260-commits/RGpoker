shader_type canvas_item;
// Local UV for the metal finish comes from the vertex position instead of the font atlas.
uniform vec2 bounds=vec2(400.,80.);
uniform bool shimmer=false;
varying vec2 coord;
void vertex(){coord=VERTEX/bounds;}
void fragment(){
 vec4 base=COLOR;
 float v=clamp(coord.y,0.,1.);
 vec3 col=mix(vec3(.83,.57,.23),vec3(1.,.925,.66),smoothstep(.0,.32,v));
 col=mix(col,vec3(.86,.61,.27),smoothstep(.36,.88,v));
 col+=vec3(.10,.09,.055)*smoothstep(.89,1.,v);
 if(shimmer)col+=vec3(.3,.25,.19)*(1.-smoothstep(.0,.16,abs(coord.x+v*.14-mod(TIME*.48,3.)+.6)));
 COLOR=vec4(col,base.a);
}
