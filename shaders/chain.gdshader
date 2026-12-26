shader_type spatial;
render_mode cull_disabled;
varying vec3 op; varying vec3 on;
void vertex(){ op=VERTEX; on=NORMAL; }
void fragment(){
	vec2 p = abs(on.x)>0.7 ? op.zy : (abs(on.z)>0.7 ? op.xy : op.xz); p*=19.0; vec2 q=vec2(p.x+p.y,p.x-p.y)*0.7071; vec2 f=abs(fract(q)-0.5); float d=0.5-max(f.x,f.y); float aa=fwidth(q.x)*0.8;
	float a=1.0-smoothstep(0.055-aa*0.0,0.055+aa,d); ALPHA=mix(a,0.24,smoothstep(0.25,0.9,aa)); ALPHA_SCISSOR_THRESHOLD=0.35; if(aa>0.5) ALPHA=0.36;
	ALBEDO=vec3(0.17,0.15,0.13); METALLIC=0.6; ROUGHNESS=0.5;
}
