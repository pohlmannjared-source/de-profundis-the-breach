shader_type spatial;
uniform sampler2D tread_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tread_h : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noisepack : filter_linear_mipmap, repeat_enable;
uniform float clean = 0.0; // 1 = no rust (the station itself)
varying vec3 op;
void vertex(){ op=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; TANGENT=vec3(1.0,0.0,0.0); BINORMAL=vec3(0.0,0.0,1.0); op=VERTEX; }
void fragment(){
	vec2 uv=op.xz*5.5; float h=texture(tread_h,uv).r; vec4 a=texture(noisepack,op.xz*0.4); vec4 b=texture(noisepack,op.xz*1.9);
	float r=smoothstep(0.60,0.68,a.r*0.6+b.g*0.4-h*0.12)*(1.0-clean); vec3 c=mix(vec3(0.16,0.155,0.15)+h*0.22*b.g, mix(vec3(0.05,0.018,0.008),vec3(0.2,0.07,0.025),b.g), r);
	ALBEDO=c*mix(0.4,1.0,COLOR.g)*mix(0.6+0.4*smoothstep(0.3,0.6,a.g+h*0.4),1.25,clean); METALLIC=mix(0.75,0.0,r); ROUGHNESS=mix(0.42+0.25*b.r-h*0.12,0.9,r); NORMAL_MAP=texture(tread_n,uv).rgb; NORMAL_MAP_DEPTH=0.9; AO=COLOR.g;
}
