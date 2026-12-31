shader_type canvas_item;
// Preserve the light on the brass chips and keep the labels on a navy background.
void fragment() {
 vec3 base=COLOR.rgb;
 float brass=smoothstep(.04,.36,base.r-base.b);
 float luma=dot(base,vec3(.25,.55,.2));
 vec3 scene=mix(vec3(.03,.24,.53)*luma,base,brass);
 float edge=pow(abs(UV.x-.5)*2.,2.);
 vec3 sky=mix(vec3(.018,.04,.092),vec3(.045,.15,.31),1.-smoothstep(.0,.84,length((UV-vec2(.51,-.04))*vec2(1.15,1.))));
 COLOR=vec4(sky+scene*(.10+.35*edge+.08*(1.-UV.y)),1.);
}
