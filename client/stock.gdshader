shader_type canvas_item;
uniform bool inset=false;
uniform vec2 bounds=vec2(100.,140.);
varying vec2 st;
void vertex(){st=VERTEX/bounds;}
void fragment(){
 vec4 base=COLOR;
 vec2 p=st-vec2(.5);
 vec3 paper=mix(vec3(1.,1.,.992),vec3(.86,.875,.92),dot(p,p));
 paper+=.026*(1.-smoothstep(.45,.46,st.y+.48*st.x));
 paper-=.08*smoothstep(bounds.y-3.,bounds.y,st.y*bounds.y);
 if(inset)paper*=vec3(1.,.96,.81);
 COLOR=vec4(paper,base.a);
}
