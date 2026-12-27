shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear;
uniform float stress=0.0; uniform float hurt=0.0; uniform float nvg=0.0; uniform float black=0.0; uniform float mask=0.0; uniform float o2=0.0; uniform float burn=0.0;
float h(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
void fragment(){
	vec2 uv=SCREEN_UV, c=uv-0.5; float r2=dot(c,c); float wob=stress*0.004; uv+=vec2(sin(TIME*1.7+uv.y*9.0),cos(TIME*1.3+uv.x*7.0))*wob;
	float ca=(0.0012+0.006*stress+0.010*hurt)*r2*4.0; vec3 col=vec3(texture(scr,uv+c*ca).r,texture(scr,uv).g,texture(scr,uv-c*ca).b);
	float gr=h(uv*vec2(1601.0,901.0)+fract(TIME)*61.0)-0.5; float l=dot(col,vec3(0.3,0.59,0.11));
	if(nvg>0.0){ float b=pow(l,0.45)*2.1+0.02; b=1.15*(1.0-exp(-b*1.25)); b+=gr*0.07*(1.2-b); b*=0.97+0.03*sin(SCREEN_UV.y*1400.0); vec3 g=b*vec3(0.30,1.0,0.46); float a=1.7; vec2 q=c*vec2(a,1.0); float tube=smoothstep(0.80,0.64,min(length(q-vec2(0.17,0.0)),length(q+vec2(0.17,0.0)))); col=mix(col,g*tube,nvg); }
	else col+=gr*(0.030+0.05*stress)*(0.4+0.6*(1.0-l));
	col*=1.0-r2*(0.75+1.1*stress+1.6*o2); col=mix(col,vec3(l*0.9),clamp(stress*0.45+o2*0.6,0.0,0.85)); col=mix(col,vec3(0.30,0.0,0.0)*(0.4+l),hurt*smoothstep(0.02,0.42,r2));
	col+=vec3(0.50,0.015,0.010)*burn*smoothstep(0.16,0.46,r2)*(0.50+0.50*sin(TIME*6.5)); // the corners pulse red while something is killing you
	if(mask>0.0){ float e=smoothstep(0.36,0.50,length(c*vec2(0.86,1.05))+0.03*sin(atan(c.y,c.x)*3.0)); col*=1.0-e*0.93*mask; }
	COLOR=vec4(col*(1.0-black),1.0);
}
