shader_type spatial;
render_mode diffuse_burley;
uniform vec3 col : source_color = vec3(0.1);
uniform float rough = 0.9; uniform float weave = 0.5; uniform float scale = 9.0; uniform float dirt = 0.5;
uniform sampler2D fabric_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D noisepack : filter_linear_mipmap, repeat_enable;
varying vec3 op; varying vec3 on;
void vertex(){ op=VERTEX; on=NORMAL; }
void fragment(){
	vec3 n=normalize(on), w=pow(abs(n),vec3(5.0)); w/=w.x+w.y+w.z; vec3 q=op*scale; vec3 z=op*2.2;
	vec4 a=texture(noisepack,z.zy)*w.x+texture(noisepack,z.xz)*w.y+texture(noisepack,z.xy)*w.z;
	vec2 nx=(texture(fabric_n,q.zy).xy*2.0-1.0)*weave, ny=(texture(fabric_n,q.xz).xy*2.0-1.0)*weave, nz=(texture(fabric_n,q.xy).xy*2.0-1.0)*weave;
	vec3 pn=normalize(n+vec3(0.0,nx.y,nx.x)*w.x+vec3(ny.x,0.0,ny.y)*w.y+vec3(nz.x,nz.y,0.0)*w.z);
	float d=smoothstep(0.42,0.75,a.r*0.7+a.g*0.3)*dirt+(1.0-COLOR.g)*0.6;
	ALBEDO=mix(col*(0.8+0.4*a.g),col*0.35+vec3(0.008,0.006,0.004),clamp(d,0.0,1.0))*mix(0.5,1.0,COLOR.g); ROUGHNESS=rough-0.12*a.g; SPECULAR=0.35; AO=COLOR.g; RIM=0.25; RIM_TINT=0.6;
	NORMAL=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(pn,0.0)).xyz);
}
