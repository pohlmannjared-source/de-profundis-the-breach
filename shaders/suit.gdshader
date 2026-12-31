shader_type spatial;
render_mode diffuse_burley;
// Operator coverall: baked folds, swappable colour and camouflage.
uniform vec3 col : source_color = vec3(0.2); uniform int pattern = 0; uniform float dirt = 0.4; uniform float blood = 0.0;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D ao : filter_linear_mipmap; uniform sampler2D p1 : filter_linear_mipmap; uniform sampler2D p2 : filter_linear_mipmap; uniform sampler2D noisepack : repeat_enable, filter_linear_mipmap; uniform sampler2D fabric_n : hint_normal, repeat_enable, filter_linear_mipmap;
void fragment(){
	vec4 n1 = texture(noisepack, UV*2.1); vec4 n2 = texture(noisepack, UV*7.0); float a = texture(ao,UV).r; vec3 c = col;
	if(pattern == 4){ // US Army field camo: soft blotches in five earth colours
		float g = texture(noisepack, UV*3.0).r; vec3 m1 = texture(noisepack, UV*vec2(4.0,6.5)+0.17).rgb, m2 = texture(noisepack, UV*vec2(7.0,11.0)+0.53).rgb;
		c = mix(vec3(0.205,0.172,0.108), vec3(0.150,0.146,0.082), smoothstep(0.40,0.60,g));
		c = mix(c, vec3(0.088,0.100,0.050), smoothstep(0.54,0.57,m1.r)); c = mix(c, vec3(0.118,0.080,0.044), smoothstep(0.58,0.61,m1.g));
		c = mix(c, vec3(0.300,0.262,0.175), smoothstep(0.64,0.66,m2.r)); c = mix(c, vec3(0.045,0.036,0.024), smoothstep(0.67,0.69,m2.g));
	} else if(pattern > 0){ vec3 q1 = texture(p1,UV).rgb, q2 = texture(p2,UV).rgb; int k = pattern-1; c = mix(c, col*0.38+vec3(0.004), smoothstep(0.4,0.6,q1[k])); c = mix(c, mix(col*1.7+vec3(0.03), vec3(0.16,0.14,0.10), 0.35), smoothstep(0.4,0.6,q2[k])); }
	c *= 0.82+0.36*n2.g; float d = clamp(smoothstep(0.45,0.80,n1.r*0.7+n1.g*0.3)+ (1.0-a)*0.8,0.0,1.0)*dirt; c = mix(c, c*0.35+vec3(0.007,0.005,0.003), d);
	float b = smoothstep(0.62-0.25*blood,0.68-0.2*blood,n1.r*0.6+n2.r*0.4)*step(0.01,blood); c = mix(c, vec3(0.055,0.004,0.003), b*0.92);
	ALBEDO = c*mix(0.45,1.0,a); ROUGHNESS = mix(0.90-0.10*n2.g, 0.35, b); SPECULAR = 0.35; AO = a; AO_LIGHT_AFFECT = 0.35; RIM = 0.25; RIM_TINT = 0.7;
	vec3 f = texture(fabric_n, UV*vec2(46.0,30.0)).xyz, m = texture(nrm,UV).xyz; NORMAL_MAP = vec3(clamp(m.xy+(f.xy-0.5)*0.35,0.0,1.0),1.0); NORMAL_MAP_DEPTH = 1.15;
}
