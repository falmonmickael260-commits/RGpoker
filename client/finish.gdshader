shader_type canvas_item;
uniform vec2 bounds=vec2(200.,80.);
uniform vec4 top:source_color=vec4(.2,.2,.2,1.);
uniform vec4 bottom:source_color=vec4(.02,.02,.02,1.);
varying vec2 st;
void vertex(){st=VERTEX/bounds;}
void fragment(){
 vec4 base=COLOR;
 float v=clamp(st.y,0.,1.);
 vec3 shade=mix(top.rgb,bottom.rgb,smoothstep(0.,1.,v));
 shade+=.043*(1.-smoothstep(0.,.75,abs(st.x-.48)))*(1.-v);
 shade+=.16*(1.-smoothstep(.4,2.,v*bounds.y));
 shade*=1.-.25*(1.-smoothstep(1.,4.,(1.-v)*bounds.y));
 COLOR=vec4(shade,base.a);
}
