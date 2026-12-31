shader_type canvas_item;
// The crop is local to the TextureRect so all twelve portraits can share the atlas.
varying vec2 point;
uniform float diameter=90.;
uniform vec4 rim:source_color=vec4(.9,.7,.4,1.);
void vertex(){point=2.*VERTEX/diameter-1.;}
void fragment(){
 vec4 face=COLOR;
 float r=length(point);
 float aa=max(fwidth(r),.001);
 vec3 base=mix(vec3(.032,.052,.065),rim.rgb*.48,smoothstep(-1.,1.,point.y));
 vec3 paint=mix(base,face.rgb,face.a);
 vec3 metal=rim.rgb*(.81-.27*point.y+.21*cos(10.*point.x-4.*point.y));
 paint=mix(paint,vec3(.02,.035,.038),smoothstep(.866,.888,r));
 paint=mix(paint,metal,smoothstep(.90,.92,r)-smoothstep(.974,1.,r));
 COLOR=vec4(paint,1.-smoothstep(1.-aa,1.,r));
}
