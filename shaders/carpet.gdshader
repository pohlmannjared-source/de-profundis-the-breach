shader_type spatial;
// Office carpet tiles, half a metre square, laid quarter-turned. World space, so every room lines up with itself.
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noisepack : filter_linear_mipmap, repeat_enable;
uniform float size = 0.5;
uniform float worn = 0.55;
uniform float dirt = 0.6;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn = normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz); }
float h21(vec2 p){ p = fract(p*vec2(0.1031,0.1137)+0.17); p += dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x*7.13); }
void fragment(){
	vec2 u = wp.xz/size; vec2 id = floor(u); vec2 f = fract(u); float h = h21(id); float odd = mod(id.x+id.y,2.0);
	vec2 gx = dFdx(u), gy = dFdy(u); vec2 t = odd > 0.5 ? vec2(f.y,-f.x) : f; vec2 tx = odd > 0.5 ? vec2(gx.y,-gx.x) : gx, ty = odd > 0.5 ? vec2(gy.y,-gy.x) : gy;
	t.x += floor(h*12.0)/12.0; t.y += fract(h*7.7);
	vec3 c = textureGrad(alb,t,tx,ty).rgb; vec2 n2 = textureGrad(nrm,t,tx,ty).xy*2.0-1.0; if(odd > 0.5) n2 = vec2(-n2.y,n2.x);
	vec4 ma = texture(noisepack, wp.xz*0.055); vec4 mb = texture(noisepack, wp.xz*0.21+0.37); vec4 mc = texture(noisepack, wp.xz*1.3);
	c *= 0.90+0.20*h;                                                     // batches never match
	float w = smoothstep(0.50,0.72, ma.r*0.7+mb.r*0.3)*worn;               // trodden flat and grey where people walked
	float g = dot(c,vec3(0.3,0.5,0.2)); c = mix(c, vec3(g)*vec3(1.22,1.18,1.10)+0.004, w*0.7); n2 *= 1.0-0.55*w;
	float d = smoothstep(0.52,0.78, mb.g*0.45+ma.r*0.55)*dirt; c = mix(c, c*vec3(0.60,0.52,0.42), d);
	float st = smoothstep(0.755,0.82, mb.r*0.72+ma.b*0.28); c *= 1.0-0.34*st;   // coffee, mostly
	c = mix(c, vec3(0.16,0.145,0.12), smoothstep(0.80,0.95,mc.g)*0.10);
	vec2 e = min(f,1.0-f)*size; float aa = max(fwidth(wp.x)+fwidth(wp.z),0.0008); float seam = 1.0-smoothstep(0.0012,0.0012+aa*1.2+0.0022,min(e.x,e.y)); float far = clamp(0.004/aa,0.0,1.0);
	c *= 1.0-0.50*seam*far; n2 += seam*far*0.6*vec2(e.x < e.y ? (f.x < 0.5 ? 1.0 : -1.0) : 0.0, e.y <= e.x ? (f.y < 0.5 ? -1.0 : 1.0) : 0.0);
	float lift = step(0.965,h21(id+7.3)); c *= 1.0+0.10*lift;
	c *= vec3(1.08,1.0,0.90);
	float ao = COLOR.g; vec3 n = normalize(wn); float up = smoothstep(0.5,0.9,abs(n.y));
	ALBEDO = c*mix(0.55,1.0,ao); ROUGHNESS = mix(0.96,0.80,w); SPECULAR = 0.18; AO = ao; AO_LIGHT_AFFECT = 0.35;
	RIM = 0.10; RIM_TINT = 0.6;
	NORMAL = normalize((VIEW_MATRIX*vec4(normalize(n+vec3(n2.x,0.0,-n2.y)*1.1*up),0.0)).xyz);
}
