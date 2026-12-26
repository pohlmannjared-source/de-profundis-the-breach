shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0,0.12,0.05); uniform int kind=0;
varying vec3 od;
void vertex(){ od = VERTEX; }
void fragment(){ // collimated reticle: depends on view angle, not position on the lens
	vec3 v=normalize((inverse(MODEL_MATRIX)*INV_VIEW_MATRIX*vec4(-VIEW,0.0)).xyz); vec2 a=v.xy/max(-v.z,0.01)*1000.0; float r=length(a); float m;
	if(kind==0) m=smoothstep(3.2,2.0,r)+0.9*smoothstep(1.6,0.7,abs(r-26.0)); else m=smoothstep(0.9,0.4,abs(a.x))*step(abs(a.y),30.0)*step(3.0,r)+smoothstep(0.9,0.4,abs(a.y))*step(abs(a.x),30.0)*step(3.0,r)+smoothstep(1.4,0.8,r);
	m=clamp(m,0.0,1.0); ALBEDO=mix(vec3(0.02,0.05,0.06),col*3.0,m); ALPHA=max(m,0.10);
}
