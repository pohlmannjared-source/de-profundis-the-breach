shader_type spatial;
uniform int kind = 0; uniform float power = 1.0;
varying vec3 op; varying vec3 on;
void vertex(){ op=VERTEX; on=NORMAL; }
float h1(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void fragment(){
	vec2 p = abs(on.y)>0.6 ? vec2(op.x,-op.z) : vec2(op.x*0.98+op.z*0.17,op.y); vec3 c=vec3(0.0); float t=TIME;
	vec2 g=abs(fract(p*20.0)-0.5); float grid=smoothstep(0.47,0.5,max(g.x,g.y));
	if(kind==0){ // seismograph traces
		c+=vec3(0.02,0.10,0.09)*grid; for(int i=0;i<4;i++){ float y0=float(i)*0.095; float yy=mod(p.y+0.02,0.38)-y0-0.03; float s=p.x*26.0+t*0.8; float a=pow(abs(sin(s*0.21+float(i)*2.0)),12.0)*0.030+0.004; float w=(sin(s*3.7+float(i))+sin(s*8.3)*0.6+sin(s*17.0)*0.4)*a; c+=vec3(0.15,0.95,0.75)*smoothstep(0.0035,0.0,abs(yy-w)); }
	} else if(kind==1){ // depth contour map
		vec2 q=p*3.1; float v=sin(q.x*1.7+sin(q.y*2.1))+sin(q.y*1.9+cos(q.x*1.3)*1.5)+0.4*sin(q.x*5.0+q.y*3.0); float r=abs(fract(v*3.0)-0.5); float l=smoothstep(0.08,0.0,r/ max(fwidth(v*3.0),0.02)*0.05); c+=mix(vec3(0.02,0.30,0.32),vec3(0.35,0.95,0.80),smoothstep(-1.5,1.8,v))*l*0.8+vec3(0.0,0.05,0.055)*grid; float d=length(p-vec2(0.18,0.05)); c+=vec3(1.0,0.35,0.08)*(smoothstep(0.012,0.006,abs(d-0.05-0.10*fract(t*0.35)))*(1.0-fract(t*0.35))+smoothstep(0.012,0.008,d)); c+=vec3(0.02,0.05,0.05);
	} else { // scrolling log text
		vec2 q=vec2(p.x*46.0,p.y*30.0-floor(t*1.5)); vec2 id=floor(q), f=fract(q); float ln=h1(vec2(3.0,id.y)); float on_=step(h1(id+vec2(0.0,7.0)),0.72)*step(fract(p.x*0.9+0.5),0.25+ln*0.7); vec2 s=floor(f*vec2(4.0,5.0)); float ch=step(0.45,h1(id*1.7+s))*step(f.x,0.78)*step(0.18,f.y)*step(f.y,0.86); c+=mix(vec3(0.3,0.9,0.5),vec3(1.0,0.6,0.15),step(0.93,ln))*ch*on_; c+=vec3(0.005,0.02,0.012);
	}
	c*=0.82+0.18*sin(p.y*900.0); c*=0.93+0.07*sin(t*37.0);
	ALBEDO=vec3(0.01); ROUGHNESS=0.18; EMISSION=c*1.6*power;
}
