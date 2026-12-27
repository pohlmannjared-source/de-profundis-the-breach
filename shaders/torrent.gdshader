shader_type spatial;
// Water standing behind a gate, coming out under it, running over the sill and falling. One strip of mesh, bent here.
// UV2.x: which part (0 tunnel, 1 on the flat, 2 falling)   UV2.y: 0..1 along that part   UV.x: -1..1 across   UV.y: 1 top, 0 bottom edge
render_mode depth_draw_always, cull_disabled;
uniform sampler2D water_n : hint_normal, repeat_enable, filter_linear_mipmap; uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear_mipmap; uniform sampler2D dep : hint_depth_texture, repeat_disable;
uniform float head=2.5; uniform float gate=0.0; uniform float run=0.3; uniform float w0=1.18; uniform float w1=1.4; uniform float level=-1.0; uniform float flow=0.0; uniform float side=1.0;
varying float along; varying float air; varying float acr; varying float fade_;
float jet(){ return min(gate,head*0.74); }
void vertex(){
	float j=jet(), T=UV2.y, open_=step(0.004,j), s; vec3 p=VERTEX; float y, w=w0, q=UV.x; float amp=flow*0.05+0.004;
	if(UV2.x<0.5){ // behind the gate: p already lies on the centre line, NORMAL points across it
		s=-p.y; float free_=smoothstep(0.7,1.0,j/max(head*0.74,0.01)); float k=smoothstep(0.02,0.25+2.2*free_,s); y=mix(max(j,0.0),head,mix(1.0,k,open_))+s*0.030*flow; y=max(y,level);
		vec3 n=NORMAL; p=vec3(p.x,0.0,p.z)+n*q*w0; along=-s; air=flow*0.55*(1.0-smoothstep(0.0,5.0,s))*open_; }
	else if(UV2.x<1.5){ w=mix(w0,w1,pow(T,0.8)); float x=T*run; y=mix(j,j*0.34+0.012,pow(T,0.55)); float lap=smoothstep(-0.12,0.10,level); y=max(y,level+0.012*(1.0-T)+0.004); p=vec3(side*x,0.0,q*w); along=x; air=flow*mix(0.75,0.45,T)+0.12; }
	else { float d=max(-level,0.0), tt=sqrt(2.0*d/9.8)*T*1.06, v=0.7+1.7*sqrt(j); w=w1*(1.0+0.12*T); p=vec3(side*(run+v*tt),0.0,q*w); y=(j*0.34+0.012)*(1.0-0.5*T)-4.9*tt*tt; if(level>=-0.03) y=level-0.05; along=run+v*tt+4.9*tt*tt; air=0.55+0.35*T; }
	float rip=(textureLod(water_n,vec2(along*0.23-TIME*(0.25+flow*0.75),q*w*0.31),0.0).r-0.5)+(textureLod(water_n,vec2(along*0.61-TIME*(0.4+flow*1.1),q*w*0.73+0.3),0.0).g-0.5)*0.6;
	y+=rip*amp*(2.0+2.0*step(1.5,UV2.x)); if(UV.y<0.5) y=UV2.x>1.5?y-0.05:min(y,-0.06);
	if(UV2.x>0.5&&open_<0.5) y=-0.12;
	p.y=y; VERTEX=p; acr=q*w; NORMAL=vec3(0.0,1.0,0.0); fade_=UV2.x;
}
void fragment(){
	vec3 g=normalize(cross(dFdx(VERTEX),dFdy(VERTEX))); if(g.z<0.0) g=-g; float sp=0.35+flow*1.5+0.5*step(1.5,fade_);
	vec2 u=vec2(along,acr); vec3 a=texture(water_n,u*vec2(0.30,0.62)-vec2(TIME*sp*0.55,0.0)).xyz*2.0-1.0, b=texture(water_n,u*vec2(0.85,1.7)-vec2(TIME*sp*1.15,TIME*0.02)).xyz*2.0-1.0, c=texture(water_n,u*vec2(0.22,3.1)-vec2(TIME*sp*0.8,0.0)).xyz*2.0-1.0;
	vec2 n=(a.xy+b.xy)*(0.20+0.35*flow); vec3 N=normalize(g+(VIEW_MATRIX*vec4(n.x,0.0,n.y,0.0)).xyz*0.8);
	vec3 e=texture(water_n,u*vec2(0.09,0.35)-vec2(TIME*sp*0.42,0.0)).xyz*2.0-1.0; float m=0.5+0.34*c.x+0.24*a.y+0.16*b.x+0.55*e.x; // long streaks, torn up by smaller ones, in patches
	float f=smoothstep(0.80-0.42*air,1.10-0.30*air,m)*smoothstep(0.02,0.40,air); f*=0.55+0.45*clamp(0.5+b.y,0.0,1.0);
	float d=texture(dep,SCREEN_UV).r; vec4 q=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,d,1.0); float z=clamp(-q.z/q.w+VERTEX.z,0.0,4.0);
	vec3 bg=textureLod(scr,SCREEN_UV+n*0.06*clamp(z*2.0,0.0,1.0),0.6).rgb; float k=z+air*0.18;
	EMISSION=bg*exp(-k*vec3(2.1,2.0,2.7))*(1.0-f); ALBEDO=mix(vec3(0.030,0.031,0.018)*(1.0-exp(-k*2.5)),vec3(0.30,0.31,0.26),f); NORMAL=N; ROUGHNESS=mix(0.06,0.55,f); SPECULAR=0.6; METALLIC=0.0;
	float wd=fade_<0.5?9.0:mix(w0,w1,clamp(along/max(run,0.05),0.0,1.0)); ALPHA=fade_<0.5?1.0:smoothstep(0.0,0.16+0.16*fade_,wd*(fade_>1.5?1.1:1.0)-abs(acr)+a.y*0.10)*(fade_<0.5?1.0:0.97);
}
