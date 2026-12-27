shader_type spatial;
render_mode diffuse_burley;
// What they grow on the walls. COLOR.r = how far it stands off the wall, COLOR.g = occlusion, COLOR.b = 0 in the middle, 1 at the rim.
// Old growth is dark, dry and scabbed onto the wall; new growth is wet, thin-skinned and lets light through.
uniform sampler2D noisepack : repeat_enable, filter_linear_mipmap; uniform sampler2D nrm : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 op; varying vec3 on;
void vertex(){ op = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; on = normalize(mat3(MODEL_MATRIX)*NORMAL); VERTEX += NORMAL*sin(TIME*0.9+op.x*2.3+op.y*1.7+op.z*2.1)*0.0035*smoothstep(0.35,1.0,COLOR.r); }
vec4 tri(sampler2D t, vec3 p, vec3 w){ return texture(t,p.zy)*w.x+texture(t,p.xz)*w.y+texture(t,p.xy)*w.z; }
float ridge(float n, float w){ return 1.0-smoothstep(0.0,w,abs(n-0.5)); }
void fragment(){
	vec3 w = pow(abs(on),vec3(4.0)); w /= w.x+w.y+w.z;
	vec4 a = tri(noisepack,op*0.55,w), b = tri(noisepack,op*1.2,w), c = tri(noisepack,op*2.6,w);
	float ao = COLOR.g, hi = clamp(COLOR.r+(b.r-0.5)*0.35,0.0,1.0), rim = COLOR.b, f = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.4);
	float vein = ridge(b.g,0.035)*0.9, thread = ridge(c.r,0.04)*0.35, fibre = ridge(tri(noisepack,op*vec3(1.6,0.35,1.6),w).r,0.10);
	float fat = smoothstep(0.56,0.70,a.g)*(1.0-smoothstep(0.75,1.0,hi)); // pale, waxy patches
	vec3 scab = mix(vec3(0.016,0.007,0.006),vec3(0.038,0.015,0.012),c.g), meat = mix(vec3(0.050,0.010,0.009),vec3(0.092,0.021,0.017),b.b), skin = mix(vec3(0.120,0.040,0.032),vec3(0.082,0.022,0.024),a.r), wax = vec3(0.150,0.092,0.060);
	float grown = smoothstep(0.06,0.42,hi), fresh = smoothstep(0.45,0.92,hi);
	vec3 col = mix(scab,meat,grown); col = mix(col,skin,fresh*0.85); col = mix(col,wax,fat*0.16*grown); col = mix(col,col*0.55,fibre*0.45*grown*(1.0-fresh));
	col = mix(col,vec3(0.055,0.012,0.022),vein*mix(0.25,0.72,grown)); col = mix(col,vec3(0.120,0.018,0.020),thread*0.6*fresh); col *= mix(0.88,1.08,c.b); col = mix(col,scab,smoothstep(0.62,1.0,rim)*(1.0-fresh)*0.7);
	float wet = clamp(grown*0.55+fresh*0.35+(a.b-0.45)*0.9,0.0,1.0);
	ALBEDO = col*0.62*mix(0.30,1.0,ao); ROUGHNESS = mix(0.88,0.30+0.10*b.g,wet); SPECULAR = mix(0.25,0.50,wet); AO = ao; AO_LIGHT_AFFECT = 0.45;
	BACKLIGHT = vec3(0.30,0.055,0.030)*fresh*(1.0-vein*0.7); RIM = 0.18*fresh; RIM_TINT = 0.7;
	NORMAL_MAP = tri(nrm,op*mix(1.5,0.9,fresh),w).xyz; NORMAL_MAP_DEPTH = mix(1.15,0.30,fresh)+vein*0.25;
}
