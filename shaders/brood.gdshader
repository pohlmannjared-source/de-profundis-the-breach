shader_type spatial;
render_mode diffuse_burley;
// Skin mantle that thins into translucent sacs. COLOR.r = how far up a sac we are, COLOR.g = occlusion, COLOR.b = which sac.
uniform sampler2D noisepack : repeat_enable, filter_linear_mipmap; uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 op; varying vec3 on;
void vertex(){ op = VERTEX; on = NORMAL; float p = sin(TIME*(1.1+COLOR.b*1.7)+COLOR.b*40.0); VERTEX += NORMAL*p*0.0022*COLOR.r; }
vec4 tri(sampler2D t, vec3 p, vec3 w){ return texture(t,p.zy)*w.x+texture(t,p.xz)*w.y+texture(t,p.xy)*w.z; }
void fragment(){
	vec3 w = pow(abs(on),vec3(4.0)); w /= w.x+w.y+w.z; vec4 n1 = tri(noisepack,op*3.1,w), n2 = tri(noisepack,op*11.0,w);
	float sac = smoothstep(0.18,0.75,COLOR.r), ao = COLOR.g, f = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.2);
	float vein = 1.0-smoothstep(0.0,0.055,abs(n1.g-0.5)); vein = max(vein,(1.0-smoothstep(0.0,0.05,abs(n2.r-0.5)))*0.6);
	float body = smoothstep(0.50,0.62,tri(noisepack,op*5.0+COLOR.b*3.0,w).r); // something curled up inside
	vec3 skin = mix(vec3(0.050,0.026,0.021),vec3(0.105,0.052,0.040),n1.r)*(0.65+0.6*n2.g);
	vec3 mem = mix(vec3(0.34,0.120,0.055),vec3(0.20,0.035,0.030),f); mem = mix(mem,vec3(0.10,0.018,0.020),vein*0.75); mem *= mix(1.0,0.45,body*(1.0-f));
	ALBEDO = mix(skin,mem,sac)*mix(0.35,1.0,ao); ROUGHNESS = mix(0.46+0.2*n2.b,0.16+0.12*n2.g,sac); SPECULAR = 0.55; AO = ao; AO_LIGHT_AFFECT = 0.4;
	float pulse = 0.7+0.3*sin(TIME*(1.1+COLOR.b*1.7)+COLOR.b*40.0);
	EMISSION = vec3(0.95,0.27,0.07)*sac*(1.0-f)*(1.0-body*0.85)*(1.0-vein*0.7)*0.26*pulse; BACKLIGHT = vec3(0.40,0.10,0.05)*sac; RIM = 0.3; RIM_TINT = 0.6;
	NORMAL_MAP = tri(nrm,op*4.0,w).xyz; NORMAL_MAP_DEPTH = mix(0.75,0.22,sac);
}
